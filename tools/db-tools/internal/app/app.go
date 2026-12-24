package app

import (
	"crypto/sha256"
	"errors"
	"fmt"
	"io"
	"sort"
	"strconv"
	"strings"

	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/catalog"
)

type configError string

func (e configError) Error() string { return string(e) }

const catalogHelp = "usage: db-catalog init PATH | validate | groups [postgres|oracle|vertica|h2|ssh] | connections GROUP | databases GROUP/CONNECTION | port GROUP | args GROUP/CONNECTION TOKEN | ssh-args GROUP/CONNECTION TOKEN PORT"

func groups() (map[string]catalog.Group, error) {
	path, err := sourcePath()
	if err != nil {
		return nil, err
	}
	return catalog.ReadGroups(path)
}
func keys[V any](m map[string]V) []string {
	a := make([]string, 0, len(m))
	for k := range m {
		a = append(a, k)
	}
	sort.Strings(a)
	return a
}
func account(m map[string]catalog.Group, ref string) (catalog.Group, catalog.Account, error) {
	gID, aID, ok := strings.Cut(ref, "/")
	if !ok || strings.Contains(aID, "/") {
		return catalog.Group{}, catalog.Account{}, errors.New("expected GROUP/CONNECTION")
	}
	g, ok := m[gID]
	if !ok {
		return g, catalog.Account{}, errors.New("unknown group")
	}
	a, ok := g.Connections[aID]
	if !ok {
		return g, a, errors.New("unknown connection")
	}
	return g, a, nil
}
func token(s string) string { return fmt.Sprintf("%x", sha256.Sum256([]byte(s))) }

// Catalog lists nonsensitive candidates and produces only the driver-specific
// argument fragments that Navi cannot safely express as static text.
func Catalog(args []string, w io.Writer) error {
	if len(args) == 0 || args[0] == "--help" || args[0] == "-h" {
		fmt.Fprintln(w, catalogHelp)
		return nil
	}
	if args[0] == "init" && len(args) == 2 {
		return initializeSource(args[1])
	}
	m, err := groups()
	if err != nil {
		return err
	}
	switch args[0] {
	case "validate":
		if len(args) == 1 {
			fmt.Fprintln(w, "Database catalog validated.")
			return nil
		}
	case "groups":
		if len(args) > 2 {
			break
		}
		f := ""
		if len(args) == 2 {
			f = args[1]
			switch f {
			case "postgres", "oracle", "vertica", "h2", "ssh":
			default:
				return errors.New("unknown driver filter")
			}
		}
		for _, id := range keys(m) {
			g := m[id]
			if f == "" || f == g.Driver || f == "ssh" && g.Driver != "h2" {
				fmt.Fprintln(w, id)
			}
		}
		return nil
	case "connections", "port":
		if len(args) != 2 {
			break
		}
		g, ok := m[args[1]]
		if !ok {
			return errors.New("unknown group")
		}
		if args[0] == "port" {
			if g.Driver == "h2" {
				return errors.New("SSH forwarding is not supported for H2")
			}
			fmt.Fprintln(w, g.Port)
		} else {
			for _, id := range keys(g.Connections) {
				fmt.Fprintln(w, id)
			}
		}
		return nil
	case "databases", "args", "ssh-args":
		if args[0] == "databases" && len(args) != 2 || args[0] == "args" && len(args) != 3 || args[0] == "ssh-args" && len(args) != 4 {
			break
		}
		g, a, err := account(m, args[1])
		if err != nil {
			return err
		}
		if args[0] == "databases" {
			dbs := append([]string(nil), a.Databases...)
			sort.Strings(dbs)
			for _, db := range dbs {
				fmt.Fprintf(w, "%s\t%s\n", token(db), db)
			}
			return nil
		}
		db := ""
		for _, d := range a.Databases {
			if token(d) == args[2] {
				db = d
				break
			}
		}
		if db == "" {
			return errors.New("unknown database")
		}
		c := catalog.Connection{Driver: g.Driver, Host: g.Host, Port: g.Port, Database: db, Username: a.Username, Params: g.Params}
		if err := safeTarget(c); err != nil {
			return err
		}
		prefix, target := "", ""
		if args[0] == "ssh-args" {
			p, err := strconv.Atoi(args[3])
			if err != nil {
				return errors.New("invalid local forwarding port")
			}
			prefix, target, err = sshTarget(&c, p)
			if err != nil {
				return err
			}
		}
		fragment, err := connectionArgs(c, args[1], target, true)
		if err != nil {
			return err
		}
		fmt.Fprintln(w, prefix+fragment)
		return nil
	}
	return errors.New(catalogHelp)
}

// Password returns a raw password for independent CLIs, or a single native
// Harlequin argument. In argument modes the failure output is an invalid CLI
// option, so an outer shell cannot silently attempt passwordless authentication.
func Password(args []string, w io.Writer) (err error) {
	if len(args) == 0 || args[0] == "--help" || args[0] == "-h" {
		fmt.Fprintln(w, "usage: db-password GROUP/CONNECTION [--option | --odbc-prefix PREFIX]")
		return nil
	}
	mode := ""
	if len(args) > 1 {
		mode = args[1]
	}
	if mode != "" {
		defer func() {
			if err != nil {
				fmt.Fprint(w, "--db-password-resolution-failed")
			}
		}()
	}
	if !(len(args) == 1 || len(args) == 2 && mode == "--option" || len(args) == 3 && mode == "--odbc-prefix") {
		return errors.New("invalid password lookup arguments")
	}
	m, err := groups()
	if err != nil {
		return err
	}
	g, a, err := account(m, args[0])
	if err != nil {
		return err
	}
	value := a.Password
	switch mode {
	case "--option":
		if g.Driver != "postgres" && g.Driver != "h2" {
			return errors.New("password option is unsupported for driver")
		}
		value = "--password=" + value
	case "--odbc-prefix":
		if !strings.HasSuffix(args[2], ";PWD=") {
			return errors.New("invalid ODBC prefix")
		}
		switch g.Driver {
		case "vertica":
			value = "{" + strings.ReplaceAll(value, "}", "}}") + "}"
		case "oracle":
		default:
			return errors.New("ODBC password is unsupported for driver")
		}
		value = args[2] + value
	}
	_, err = fmt.Fprint(w, value)
	return err
}

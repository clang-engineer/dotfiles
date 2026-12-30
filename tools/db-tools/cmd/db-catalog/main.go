package main

import (
	"crypto/sha256"
	"errors"
	"fmt"
	"io"
	"os"
	"sort"
	"strconv"

	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/db"
)

func main() {
	if err := run(os.Args[1:], os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

const catalogHelp = "usage: db-catalog init PATH | validate | ssh-hosts | drivers SSH_HOST | groups [postgres|oracle|vertica|h2|ssh] [SSH_HOST] | connections GROUP | databases GROUP/CONNECTION | port GROUP | args GROUP/CONNECTION TOKEN | ssh-args GROUP/CONNECTION TOKEN PORT | usql GROUP/CONNECTION TOKEN"

func keys[V any](m map[string]V) []string {
	a := make([]string, 0, len(m))
	for k := range m {
		a = append(a, k)
	}
	sort.Strings(a)
	return a
}
func token(s string) string { return fmt.Sprintf("%x", sha256.Sum256([]byte(s))) }

// run lists nonsensitive candidates and produces only the driver-specific
// argument fragments that Navi cannot safely express as static text. The usql
// command launches the native client without placing credentials in argv.
func run(args []string, w io.Writer) error {
	if len(args) == 0 || args[0] == "--help" || args[0] == "-h" {
		fmt.Fprintln(w, catalogHelp)
		return nil
	}
	if args[0] == "init" && len(args) == 2 {
		return db.InitializeSource(args[1])
	}
	m, err := db.LoadGroups()
	if err != nil {
		return err
	}
	switch args[0] {
	case "validate":
		if len(args) == 1 {
			fmt.Fprintln(w, "Database catalog validated.")
			return nil
		}
	case "ssh-hosts":
		if len(args) != 1 {
			break
		}
		hosts := make(map[string]struct{})
		for _, g := range m {
			if g.SSHHost != "" {
				hosts[g.SSHHost] = struct{}{}
			}
		}
		for _, host := range keys(hosts) {
			fmt.Fprintln(w, host)
		}
		return nil
	case "drivers":
		if len(args) != 2 || args[1] == "" {
			break
		}
		found := make(map[string]bool)
		for _, g := range m {
			if g.SSHHost == args[1] {
				found[g.Driver] = true
			}
		}
		for _, driver := range []string{"postgres", "oracle", "vertica"} {
			if found[driver] {
				fmt.Fprintln(w, driver)
			}
		}
		return nil
	case "groups":
		if len(args) > 3 {
			break
		}
		f := ""
		if len(args) >= 2 {
			f = args[1]
			switch f {
			case "postgres", "oracle", "vertica", "h2", "ssh":
			default:
				return errors.New("unknown driver filter")
			}
		}
		if len(args) == 3 && args[2] == "" {
			return errors.New("SSH host filter is empty")
		}
		for _, id := range keys(m) {
			g := m[id]
			if (f == "" || f == g.Driver || f == "ssh" && g.Driver != "h2") && (len(args) != 3 || g.SSHHost == args[2]) {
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
	case "databases", "args", "ssh-args", "usql":
		if args[0] == "databases" && len(args) != 2 || (args[0] == "args" || args[0] == "usql") && len(args) != 3 || args[0] == "ssh-args" && len(args) != 4 {
			break
		}
		g, a, err := db.LookupAccount(m, args[1])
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
		c := connection{Driver: g.Driver, Host: g.Host, Port: g.Port, Database: db, Username: a.Username, Params: g.Params}
		if err := safeTarget(c); err != nil {
			return err
		}
		if args[0] == "usql" {
			c.Password = a.Password
			return launchUsql(c, w)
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

package main

import (
	"errors"
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/db"
)

func main() {
	if err := run(os.Args[1:], os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

// run returns a raw password for independent CLIs, or a single native
// Harlequin argument. In argument modes the failure output is an invalid CLI
// option, so an outer shell cannot silently attempt passwordless authentication.
func run(args []string, w io.Writer) (err error) {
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
	m, err := db.LoadGroups()
	if err != nil {
		return err
	}
	g, a, err := db.LookupAccount(m, args[0])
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

package main

import (
	"fmt"
	"github.com/clang-engineer/dotfiles/tools/db-tools/internal/app"
	"os"
)

func main() {
	if err := app.Password(os.Args[1:], os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

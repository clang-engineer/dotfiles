package main

import (
	"fmt"
	"os"

	"github.com/clang-engineer/dotfiles/tools/harlequin-profile-generator/internal/app"
)

func main() {
	code, err := app.Run(os.Args[1:])
	if err != nil {
		fmt.Fprintf(os.Stderr, "harlequin-profile-generator: %v\n", err)
		os.Exit(1)
	}
	os.Exit(code)
}

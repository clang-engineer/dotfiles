// Package app generates native Harlequin configurations.
package app

import (
	"crypto/sha256"
	"fmt"
	"net"
	"net/url"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"

	"github.com/clang-engineer/dotfiles/tools/harlequin-profile-generator/internal/catalog"
)

type configError string

func (e configError) Error() string { return string(e) }

type connection = catalog.Connection

func usage() {
	fmt.Println("usage: harlequin-profile-generator [--help]")
	fmt.Println("       harlequin-profile-generator init --source PATH")
	fmt.Println("       harlequin-profile-generator init zsh")
	fmt.Println("       harlequin-profile-generator --list-groups")
	fmt.Println("       harlequin-profile-generator --list-connections GROUP")
	fmt.Println("       harlequin-profile-generator --list-databases GROUP CONNECTION")
	fmt.Println("       harlequin-profile-generator --render-command GROUP CONNECTION TOKEN")
	fmt.Println("       harlequin-profile-generator --list-forward-ports")
	fmt.Println("       harlequin-profile-generator --render-ssh-command SSH_HOST GROUP CONNECTION TOKEN [LOCAL_PORT]")
	fmt.Println("       harlequin-profile-generator --render-ssh-command-selected SSH_HOST LOCAL_PORT GROUP CONNECTION TOKEN")
	fmt.Println()
	fmt.Println("Generate Harlequin profiles from the registered connection catalog.")
}

func initZsh() string {
	return `#compdef harlequin-profile-generator

_harlequin_profile_generator() {
  if [[ CURRENT -eq 3 && "${words[2]}" == "init" ]]; then
    compadd zsh --source
  elif [[ CURRENT -eq 4 && "${words[2]}" == "init" && "${words[3]}" == "--source" ]]; then
    _files -/
  elif [[ CURRENT -eq 2 ]]; then
    compadd -- init --help
  fi
}

_harlequin() {
  local context state state_descr line
  local -A opt_args
  _arguments -s -S \
    '(-P --profile)-P+[select a saved profile]:profile:->profiles' \
    '(-P --profile)--profile=[select a saved profile]:profile:->profiles' \
    '--config-path=[use a config file]:config file:_files' \
    '*:database:_files'

  if [[ $state == profiles ]]; then
    local -a profiles config_args
    if [[ -n ${opt_args[--config-path]} ]]; then
      config_args=("${(Q)opt_args[--config-path]}")
    fi
    profiles=("${(@f)$(harlequin-profile-generator --complete-harlequin-profiles "${config_args[@]}" 2>/dev/null)}") || return
    compadd -a profiles
  fi
}

compdef _harlequin_profile_generator harlequin-profile-generator
compdef _harlequin harlequin
`
}

// Run executes a CLI command and returns its exit status without exiting the process.
func Run(args []string) (int, error) {
	if len(args) == 1 && (args[0] == "-h" || args[0] == "--help") {
		usage()
		return 0, nil
	}
	if len(args) == 2 && args[0] == "init" && args[1] == "zsh" {
		fmt.Print(initZsh())
		return 0, nil
	}
	if len(args) >= 1 && len(args) <= 2 && args[0] == "--complete-harlequin-profiles" {
		path := ""
		if len(args) == 2 {
			path = args[1]
		}
		profiles, err := harlequinProfiles(path)
		if err != nil {
			return 1, err
		}
		for _, profile := range profiles {
			fmt.Println(profile)
		}
		return 0, nil
	}
	if len(args) == 3 && args[0] == "init" && args[1] == "--source" {
		if err := initializeSource(args[2]); err != nil {
			return 1, err
		}
		fmt.Println("Source saved. Run harlequin-profile-generator to generate Harlequin profiles.")
		return 0, nil
	}
	if len(args) != 0 && ((args[0] == "--list-groups" && len(args) == 1) ||
		(args[0] == "--list-forward-ports" && len(args) == 1) ||
		(args[0] == "--list-connections" && len(args) == 2) ||
		(args[0] == "--list-databases" && len(args) == 3) ||
		(args[0] == "--render-command" && len(args) == 4) ||
		(args[0] == "--render-ssh-command" && (len(args) == 5 || len(args) == 6)) ||
		(args[0] == "--render-ssh-command-selected" && len(args) == 6)) {
		path, err := sourcePath()
		if err != nil {
			return 1, err
		}
		groups, err := catalog.ReadGroups(path)
		if err != nil {
			return 1, err
		}
		if args[0] == "--list-groups" {
			for _, id := range sortedKeys(groups) {
				fmt.Println(id)
			}
			return 0, nil
		}
		if args[0] == "--list-forward-ports" {
			ports := map[int]bool{}
			for _, group := range groups {
				if group.Driver != "h2" {
					ports[group.Port] = true
				}
			}
			ordered := make([]int, 0, len(ports))
			for port := range ports {
				ordered = append(ordered, port)
			}
			sort.Ints(ordered)
			for _, port := range ordered {
				fmt.Println(port)
			}
			return 0, nil
		}
		offset := 0
		if args[0] == "--render-ssh-command" {
			offset = 1
		}
		groupIndex := 1 + offset
		if args[0] == "--render-ssh-command-selected" {
			groupIndex = 3
		}
		group, ok := groups[args[groupIndex]]
		if !ok {
			return 1, configError("unknown group")
		}
		if args[0] == "--list-connections" {
			for _, alias := range sortedKeys(group.Connections) {
				fmt.Println(alias)
			}
			return 0, nil
		}
		accountIndex := 2 + offset
		if args[0] == "--render-ssh-command-selected" {
			accountIndex = 4
		}
		account, ok := group.Connections[args[accountIndex]]
		if !ok {
			return 1, configError("unknown connection")
		}
		if args[0] == "--list-databases" {
			databases := append([]string(nil), account.Databases...)
			sort.Strings(databases)
			for _, database := range databases {
				fmt.Printf("%x\t%s\n", sha256.Sum256([]byte(database)), database)
			}
			return 0, nil
		}
		var database string
		tokenIndex := 3 + offset
		if args[0] == "--render-ssh-command-selected" {
			tokenIndex = 5
		}
		for _, candidate := range account.Databases {
			if fmt.Sprintf("%x", sha256.Sum256([]byte(candidate))) == args[tokenIndex] {
				database = candidate
				break
			}
		}
		if database == "" {
			return 1, configError("unknown database")
		}
		conn := catalog.Connection{
			Driver: group.Driver, Host: group.Host, Port: group.Port,
			Database: database, Username: account.Username, Password: account.Password, Params: group.Params,
		}
		command, forwardedURL := "harlequin", ""
		if args[0] == "--render-ssh-command" || args[0] == "--render-ssh-command-selected" {
			var err error
			localPort := group.Port
			host := args[1]
			if len(args) == 6 {
				portIndex := 5
				if args[0] == "--render-ssh-command-selected" {
					portIndex = 2
				}
				localPort, err = strconv.Atoi(args[portIndex])
				if err != nil {
					return 1, configError("invalid local forwarding port")
				}
			}
			command, forwardedURL, err = sshCommand(&conn, host, localPort)
			if err != nil {
				return 1, err
			}
		}
		adapter := group.Driver
		if adapter == "vertica" {
			adapter = "odbc-vertica"
		} else if adapter == "oracle" {
			adapter = "odbc"
		}
		if adapter == "h2" {
			fmt.Printf("%s --adapter h2 --user %s --password %s %s\n", command, shellQuote(account.Username), shellQuote(account.Password), shellQuote(database))
		} else {
			if forwardedURL == "" {
				forwardedURL = catalog.URL(conn)
			}
			fmt.Printf("%s --adapter %s %s\n", command, adapter, shellQuote(forwardedURL))
		}
		return 0, nil
	}
	if len(args) != 0 {
		usage()
		return 2, nil
	}
	if _, err := syncCatalog(); err != nil {
		return 1, err
	}
	fmt.Printf("Generated Harlequin config: %s\n", filepath.Join(configBase(), "db", "harlequin.toml"))
	return 0, nil
}

var sshAlias = regexp.MustCompile(`^[A-Za-z0-9_][A-Za-z0-9_.-]*$`)

func sshCommand(conn *connection, host string, localPort int) (string, string, error) {
	if conn.Driver == "h2" {
		return "", "", configError("SSH forwarding is not supported for H2 JDBC URLs")
	}
	if !sshAlias.MatchString(host) {
		return "", "", configError("invalid SSH host alias")
	}
	// shortcut: contiguous local ports allow one Harlequin tunnel at a time; allocate ports if concurrent tunnels are needed.
	const loopback = "127.0.0.1"
	hosts := []string{conn.Host}
	if conn.Driver == "postgres" {
		hosts = strings.Split(conn.Host, ",")
		for _, key := range []string{"host", "hostaddr", "port"} {
			if _, ok := conn.Params[key]; ok {
				return "", "", configError("PostgreSQL address overrides are not supported with SSH forwarding")
			}
		}
	}
	if localPort < 1 || localPort > 65535 || len(hosts) > 65536-localPort {
		return "", "", configError("invalid local forwarding port or too many destinations")
	}
	for _, destination := range hosts {
		if !sshAlias.MatchString(destination) && net.ParseIP(destination) == nil {
			return "", "", configError("invalid SSH forwarding destination")
		}
	}
	command := "harlequin --ssh-host " + shellQuote(host)
	localHosts := make([]string, 0, len(hosts))
	localAddresses := make([]string, 0, len(hosts))
	for i, destination := range hosts {
		port := strconv.Itoa(localPort + i)
		forward := net.JoinHostPort(loopback, port) + ":" + net.JoinHostPort(destination, strconv.Itoa(conn.Port))
		command += " --ssh-forward " + shellQuote(forward)
		localHosts = append(localHosts, net.JoinHostPort(destination, port))
		localAddresses = append(localAddresses, loopback)
	}
	conn.Port = localPort
	if conn.Driver == "postgres" {
		if conn.Params == nil {
			conn.Params = make(map[string]string)
		}
		// Connect to loopback without changing the hostname used for TLS verification.
		conn.Params["hostaddr"] = strings.Join(localAddresses, ",")
		if len(hosts) > 1 {
			u := url.URL{Scheme: "postgresql", Host: strings.Join(localHosts, ","), Path: "/" + conn.Database}
			u.User = url.User(conn.Username)
			if conn.Password != "" {
				u.User = url.UserPassword(conn.Username, conn.Password)
			}
			q := url.Values{}
			for key, value := range conn.Params {
				q.Set(key, value)
			}
			u.RawQuery = q.Encode()
			return command, u.String(), nil
		}
	} else {
		conn.Host = loopback
	}
	return command, "", nil
}

// POSIX single quotes and backslash-escaped apostrophes work in Bash, Zsh, and Fish.
func shellQuote(value string) string {
	return "'" + strings.ReplaceAll(value, "'", "'\\''") + "'"
}

func sortedKeys[V any](items map[string]V) []string {
	keys := make([]string, 0, len(items))
	for key := range items {
		keys = append(keys, key)
	}
	sort.Strings(keys)
	return keys
}

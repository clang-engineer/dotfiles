function fish_greeting --description 'Welcome to the portable remote shell'
    status is-interactive; or return

    set -l banner (dirname (status current-filename))/../greeting/remote.txt
    set -l host (command hostname 2>/dev/null; or command uname -n)
    if test -r "$banner"
        command cat "$banner"
    else
        printf '%s\n' 'Portable Remote Shell'
    end
    printf '\n Host  : %s\n Shell : fish (xxh)\n\n' "$host"
end

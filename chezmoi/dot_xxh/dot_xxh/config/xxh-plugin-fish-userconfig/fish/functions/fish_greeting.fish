function fish_greeting --description 'Welcome to the portable remote shell'
    status is-interactive; or return

    set -l host (hostname 2>/dev/null)
    if test -z "$host"
        set host (uname -n)
    end

    printf '%s\n' '  /\_/\' ' ( o.o )   Portable Remote Shell' '  > ^ <    xxh · fish · vim' ''
    printf 'Connected to: %s\n\n' "$host"
end

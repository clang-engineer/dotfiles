function fish_greeting --description 'Welcome to the personal development shell'
    status is-interactive; or return

    set -l banner "$HOME/.local/share/dotfiles/greeting/local.txt"
    set -l host (command hostname 2>/dev/null; or command uname -n)
    if test -r "$banner"
        command cat "$banner"
    else
        printf '%s\n' 'Personal Development Shell'
    end
    printf '\n Host  : %s\n Shell : fish\n\n' "$host"
end

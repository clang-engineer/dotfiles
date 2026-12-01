# Remote xxh config: keep local secrets, tmux startup, and Fish 4.x bindings out.
fish_add_path "$HOME/.local/bin"

if not status is-interactive
    return
end

if command --query fzf
    fzf --fish | source
end
if command --query atuin
    atuin init fish | source
end
if command --query zoxide
    zoxide init fish | source
end
if command --query starship
    starship init fish | source
end

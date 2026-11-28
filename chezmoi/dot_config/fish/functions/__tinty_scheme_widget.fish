function __tinty_scheme_widget
    set -l input (commandline --current-process --cut-at-cursor)
    if not string match --quiet --regex '^\s*tinty\s+(apply|info)\s+[a-zA-Z0-9-]*$' -- "$input"
        commandline -f complete-and-search
        return
    end

    set -l rows (__tinty_ranked_schemes)
    if test (count $rows) -eq 0
        commandline -f repaint
        return
    end

    set -l family_row (printf '%s\n' $rows | awk -F '\t' '$1 == "F"' | fzf --no-multi --no-sort --layout=reverse \
        --border --height=85% --prompt='Family> ' --delimiter '\t' --with-nth 4 \
        --header='Stars ↓ · variant count · Enter: choose family' \
        --preview='CLICOLOR_FORCE=1 tinty info {2}' \
        --preview-window='right,60%,wrap')
    if test $status -eq 0; and test -n "$family_row"
        set -l fields (string split \t -- "$family_row")
        set -l id "$fields[2]"
        if test "$fields[5]" -gt 1
            set -l row (printf '%s\n' $rows | awk -F '\t' -v family="$fields[3]" '$1 == "V" && $3 == family' \
                | fzf --no-multi --no-sort --layout=reverse \
                    --border --height=85% --prompt='Variant> ' --delimiter '\t' --with-nth 4 \
                    --header='Family Stars · Base16/24 · light/dark · [TMUX]: native port · Enter: insert' \
                    --preview='CLICOLOR_FORCE=1 tinty info {2}' \
                    --preview-window='right,60%,wrap')
            if test $status -ne 0; or test -z "$row"
                commandline -f repaint
                return
            end
            set -l variant_fields (string split \t -- "$row")
            set id "$variant_fields[2]"
        end
        commandline --current-token --replace -- "$id"
    end
    commandline -f repaint
end

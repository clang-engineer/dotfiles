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

    set -l families (printf '%s\n' $rows | awk -F '\t' '$1 == "F"')
    set -l family_position 0
    while true
        set -l focus_args
        if test "$family_position" -gt 0
            set focus_args --bind "load:pos($family_position)"
        end
        set -l family_row (printf '%s\n' $families | fzf --no-multi --no-sort --layout=reverse \
            --border --height=85% --prompt='Family> ' --delimiter '\t' --with-nth 4 $focus_args \
            --header='Stars ↓ · variant count · Enter: choose family' \
            --preview='printf "Repository: %s\nCreated: %s\nLast push: %s\nScheme ID: %s\n\n" {6} {7} {8} {2}; CLICOLOR_FORCE=1 tinty info {2}' \
            --preview-window='right,60%,wrap')
        if test $status -ne 0; or test -z "$family_row"
            break
        end

        set -l fields (string split \t -- "$family_row")
        set family_position (contains --index -- "$family_row" $families)
        set -l id "$fields[2]"
        if test "$fields[5]" -gt 1
            set -l selection (printf '%s\n' $rows | awk -F '\t' -v family="$fields[3]" '$1 == "V" && $3 == family' \
                | fzf --no-multi --no-sort --layout=reverse --with-shell='sh -c' \
                    --border --height=85% --prompt='Variant> ' --delimiter '\t' --with-nth 4 \
                    --header="$fields[4] · Backspace: families" \
                    --bind 'backspace:transform:if [ -z "$FZF_QUERY" ]; then echo "print(__tinty_back__)+accept"; else echo backward-delete-char; fi' \
                    --preview='printf "Scheme ID: %s\n\n" {2}; CLICOLOR_FORCE=1 tinty info {2}' \
                    --preview-window='right,60%,wrap')
            if test $status -ne 0; or test (count $selection) -eq 0
                break
            end
            if test "$selection[1]" = __tinty_back__
                continue
            end
            set -l variant_fields (string split \t -- "$selection[1]")
            set id "$variant_fields[2]"
        end
        commandline --current-token --replace -- "$id"
        break
    end
    commandline -f repaint
end

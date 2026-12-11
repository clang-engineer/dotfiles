function __tinty_scheme_widget
    set -e __tinty_fzf_pending
    set -l input (commandline --current-process --cut-at-cursor)
    if not string match --quiet --regex '^\s*tinty\s+(apply|info)\s+[a-zA-Z0-9-]*$' -- "$input"
        if commandline --paging-mode
            # The next binding command runs after this queued editor action.
            set -g __tinty_fzf_pending 1
            commandline -f cancel
            return
        end
        commandline -f complete-and-search
        return
    end

    set -l current_id (command tinty current 2>/dev/null)
    set -l rows (__tinty_ranked_schemes "$current_id")
    if test (count $rows) -eq 0
        commandline -f repaint
        return
    end

    set -l families (printf '%s\n' $rows | awk -F '\t' '$1 == "F"')
    set -l light_families (printf '%s\n' $rows | awk -F '\t' '
        $1 == "F" { families[++n] = $0 }
        $1 == "V" && $5 == "light" && !light[$3] { light[$3] = $2 }
        END {
            OFS = "\t"
            for (i = 1; i <= n; i++) {
                $0 = families[i]
                if (light[$3]) { $2 = light[$3]; print }
            }
        }')
    set -l current_label
    if test -n "$current_id"
        set current_label "Current: $current_id"
        set -l current_row (printf '%s\n' $rows | awk -F '\t' -v id="$current_id" '$1 == "V" && $2 == id { print; exit }')
        if test -n "$current_row"
            set -l current_fields (string split \t -- "$current_row")
            set -l family_match (printf '%s\n' $families | awk -F '\t' -v family="$current_fields[3]" '$3 == family { print; exit }')
            set -l family_fields (string split \t -- "$family_match")
            set current_label "Current: $family_fields[8] · $current_id"
        end
    end
    set -l picker_args --no-multi --no-sort --layout=reverse --border --height=85% \
        --delimiter '\t' --with-nth 4 --preview-window='right,60%,wrap'
    if test -n "$current_label"
        set -a picker_args --border-label="$current_label" --border-label-pos=2
    end
    set -l family_position 0
    set -l family_query ""
    set -l light_only 0
    set -l family_accept 'transform:printf "print(%s)+accept" "$FZF_POS"'
    while true
        set -l visible_families $families
        set -l filter_label All
        if test "$light_only" -eq 1
            set visible_families $light_families
            set filter_label 'Light only'
        end
        set -l focus_args
        if test "$family_position" -gt 0
            set focus_args --bind "load:pos($family_position)"
        end
        set -l family_selection (printf '%s\n' $visible_families | fzf $picker_args $focus_args --prompt='Family> ' \
            --header="$filter_label · Ctrl-T: all/light" \
            --bind 'ctrl-t:print(0)+print(__tinty_light__)+accept' \
            --with-shell='sh -c' --print-query --query="$family_query" \
            --bind "enter:$family_accept" --bind "double-click:$family_accept" \
            --preview='printf "Repository: %s\nCreated: %s\nLast push: %s\nScheme ID: %s\n\n" {5} {6} {7} {2}; CLICOLOR_FORCE=1 tinty info {2}')
        set -l picker_status $status
        if test (count $family_selection) -lt 3
            break
        end

        set family_query "$family_selection[1]"
        set family_position "$family_selection[2]"
        if test "$family_selection[3]" = __tinty_light__
            set light_only (math "1 - $light_only")
            continue
        end
        if test "$picker_status" -ne 0
            break
        end
        set -l fields (string split \t -- "$family_selection[3]")
        set -l variant_header "$fields[4] · $filter_label · Backspace: families"
        set -l selection (printf '%s\n' $rows | awk -F '\t' -v family="$fields[3]" -v light="$light_only" '$1 == "V" && $3 == family && (!light || $5 == "light")' \
            | fzf $picker_args --with-shell='sh -c' --prompt='Variant> ' --header="$variant_header" \
                --bind 'backspace:transform:if [ -z "$FZF_QUERY" ]; then echo "print(__tinty_back__)+accept"; else echo backward-delete-char; fi' \
                --preview='printf "Scheme ID: %s\\n\\n" {2}; CLICOLOR_FORCE=1 tinty info {2}')
        if test $status -ne 0; or test (count $selection) -eq 0
            break
        end
        if test "$selection[1]" = __tinty_back__
            continue
        end
        set -l variant_fields (string split \t -- "$selection[1]")
        set -l id "$variant_fields[2]"
        commandline --current-token --replace -- "$id"
        break
    end
    commandline -f repaint
end

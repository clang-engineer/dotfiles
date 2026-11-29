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
    set -l current_id (command tinty current 2>/dev/null)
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
    set -l current_args
    if test -n "$current_label"
        set current_args --border-label="$current_label" --border-label-pos=2
    end
    set -l family_position 0
    while true
        set -l focus_args
        if test "$family_position" -gt 0
            set focus_args --bind "load:pos($family_position)"
        end
        set -l family_row (printf '%s\n' $families | fzf --no-multi --no-sort --layout=reverse \
            --border --height=85% --prompt='Family> ' --delimiter '\t' --with-nth 4 $focus_args $current_args \
            --preview='printf "Repository: %s\nCreated: %s\nLast push: %s\nScheme ID: %s\n\n" {5} {6} {7} {2}; CLICOLOR_FORCE=1 tinty info {2}' \
            --preview-window='right,60%,wrap')
        if test $status -ne 0; or test -z "$family_row"
            break
        end

        set -l fields (string split \t -- "$family_row")
        set family_position (contains --index -- "$family_row" $families)
        set -l variant_header "$fields[4] · Backspace: families"
        set -l selection (printf '%s\n' $rows | awk -F '\t' -v family="$fields[3]" '$1 == "V" && $3 == family' \
            | fzf --no-multi --no-sort --layout=reverse --with-shell='sh -c' \
                --border --height=85% --prompt='Variant> ' --delimiter '\t' --with-nth 4 $current_args \
                --header="$variant_header" \
                --bind 'backspace:transform:if [ -z "$FZF_QUERY" ]; then echo "print(__tinty_back__)+accept"; else echo backward-delete-char; fi' \
                --preview='printf "Scheme ID: %s\\n\\n" {2}; python3 -c \'import pathlib, subprocess, sys
try:
    import tomllib
    path = subprocess.check_output(["tinty", "config", "--config-path"], text=True, stderr=subprocess.DEVNULL).strip()
    items = tomllib.loads(pathlib.Path(path).read_text()).get("items", [])
    system = sys.argv[1].split("-", 1)[0]
    print("Configured compatibility (not file availability):")
    for item in items:
        supported = system in item.get("supported-systems", ["base16"])
        print(("  + " if supported else "  - ") + item["name"])
    print()
except (ImportError, OSError, ValueError, subprocess.SubprocessError, KeyError):
    print("Compatibility unavailable")
\' {2} 2>/dev/null || printf "Compatibility unavailable\\n"; CLICOLOR_FORCE=1 tinty info {2}' \
                --preview-window='right,60%,wrap')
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

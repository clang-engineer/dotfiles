function __tinty_refresh_rank_cache --argument-names cache url filter
    if test -f "$cache"; and test -n (find "$cache" -mtime -1 -print 2>/dev/null)
        return 0
    end
    mkdir -p (dirname "$cache"); or return 1
    set -l download (mktemp "$cache.XXXXXX"); or return 1
    curl -fsSL --connect-timeout 2 --max-time 3 "$url" | jq -e "$filter" > "$download"
    set -l result $pipestatus
    if test "$result[1]" -eq 0; and test "$result[2]" -eq 0
        if mv -f -- "$download" "$cache"
            return 0
        end
    end
    rm -f -- "$download"
    return 1
end

function __tinty_ranked_schemes
    set -l cache_home "$HOME/.cache"
    if set -q XDG_CACHE_HOME; and test -n "$XDG_CACHE_HOME"
        set cache_home "$XDG_CACHE_HOME"
    end
    set -l cache "$cache_home/tinted-theming/tinty/radar-ranks.json"

    __tinty_refresh_rank_cache "$cache" https://clang-engineer.github.io/data/rankings.json \
        '.categories[] | select(.id == "developer-color-themes" and (.items | type == "array"))'

    set -l stars '{}'
    if test -f "$cache"
        # Join families by name; same-name repositories use the highest Stars.
        set stars (jq -c '
            [.items[] | select((.id | type) == "string" and (.stars | type) == "number")
                | {key: (.id | split("/")[-1] | ascii_downcase
                    | sub("[.](nvim|vim)$"; "") | sub("-theme$"; "")
                    | gsub("[^a-z0-9]"; "")), value: .stars}]
            | sort_by(.key) | group_by(.key) | map(max_by(.value)) | from_entries
        ' "$cache" 2>/dev/null)
        or set stars '{}'
    end

    # Prefer centrally generated family matches; retain legacy ranks when unavailable.
    set -l family_cache "$cache_home/tinted-theming/tinty/theme-families.json"
    __tinty_refresh_rank_cache "$family_cache" https://clang-engineer.github.io/data/theme-families.json \
        'select(.version == 1 and (.families | type == "object") and (.schemes | type == "object"))'
    set -l families '{"schemes":{},"stars":{}}'
    if test -f "$family_cache"
        set families (jq -c '{schemes: .schemes, stars: (.families | with_entries(.value = .value.stars))}' "$family_cache" 2>/dev/null)
        or set families '{"schemes":{},"stars":{}}'
    end

    set -l config_home "$HOME/.config"
    if set -q XDG_CONFIG_HOME; and test -n "$XDG_CONFIG_HOME"
        set config_home "$XDG_CONFIG_HOME"
    end
    set -l native '[]'
    set -l registry "$config_home/tinted-theming/tinty/hooks/tmux/native-themes.json"
    if test -r "$registry"
        set native (jq -c '[.themes[].schemes[]] | unique' "$registry" 2>/dev/null)
        or set native '[]'
    end

    # The JSON ID can omit a variant suffix present in the applyable plain list.
    set -l ids (command tinty list | jq -Rsc 'split("\n") | map(select(length > 0))')
    command tinty list --json | jq -r --argjson ids "$ids" --argjson stars "$stars" --argjson families "$families" --argjson native "$native" '
        def leftpad($width): (" " * ([$width - length, 0] | max)) + .;
        def commas:
            tostring | split("") as $digits
            | [range(0; $digits | length) as $i
                | $digits[$i] + (if (($digits | length) - $i - 1) > 0
                    and ((($digits | length) - $i - 1) % 3) == 0
                    then "," else "" end)]
            | join("");
        def rank($id):
            ($id | sub("^base(16|24)-"; "")) as $slug
            | ($slug | split("-")) as $words
            | [range(1; ($words | length) + 1) as $n
                | {key: ($words[:$n] | join("")), next: ($words[$n] // "")}
                | select($stars[.key] != null)]
            | .[-1] // null
            | if . == null or ($stars[.next] != null)
                then {family: $slug, stars: 0}
                else {family: .key, stars: $stars[.key]} end;
        [.[] | select(.system == "base16") | . as $scheme
            | ($scheme.id as $id
                | if ($ids | index($id)) != null then $id
                  elif ($ids | index($id + "-" + $scheme.variant)) != null
                    then $id + "-" + $scheme.variant
                  else empty end) as $valid_id
            | (rank($valid_id)) as $legacy
            | ($families.schemes[$valid_id] // $legacy.family) as $family
            | . + {id: $valid_id, family: $family, stars: ($families.stars[$family] // $legacy.stars)}]
        | unique_by(.id) | sort_by(-.stars, .family, .id)[]
        | (.id | sub("^base16-"; "")) as $slug
        | .family as $family
        | (if $slug == $family then ""
           elif ($slug | startswith($family + "-")) then $slug[($family | length) + 1:]
           else $slug end) as $variant
        | "\(.id)\t\(if .stars > 0 then " " else "  " end)\((if .stars > 0 then (.stars | commas) else "-" end) | leftpad(7))  \($family)\(if $variant == "" then "" else " / " + $variant end)\(if .variant == "light" then "  [light]" else "" end)\(if ($native | index($slug)) != null then "  [TMUX]" else "" end)"
    '
end

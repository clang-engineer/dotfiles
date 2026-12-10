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

function __tinty_ranked_schemes --argument-names current_id
    set -l cache_home "$HOME/.cache"
    if set -q XDG_CACHE_HOME; and test -n "$XDG_CACHE_HOME"
        set cache_home "$XDG_CACHE_HOME"
    end
    set -l cache "$cache_home/tinted-theming/tinty/radar-ranks.json"

    __tinty_refresh_rank_cache "$cache" https://clang-engineer.github.io/data/rankings.json \
        '.categories[] | select(.id == "developer-color-themes" and (.items | type == "array"))'

    set -l ranks '{"stars":{},"repos":{}}'
    if test -f "$cache"
        # Join legacy ranks by name; keep repo dates for the family preview.
        set ranks (jq -c '
            .items as $items
            | {stars: ([$items[] | select((.id | type) == "string" and (.stars | type) == "number")
                | {key: (.id | split("/")[-1] | ascii_downcase
                    | sub("[.](nvim|vim)$"; "") | sub("-theme$"; "")
                    | gsub("[^a-z0-9]"; "")), value: .stars}]
                | sort_by(.key) | group_by(.key) | map(max_by(.value)) | from_entries),
               repos: ([$items[] | select((.id | type) == "string")
                   | {key: .id, value: {createdAt: .createdAt, pushedAt: .pushedAt}}]
                   | from_entries)}
        ' "$cache" 2>/dev/null)
        or set ranks '{"stars":{},"repos":{}}'
    end

    # Prefer centrally generated family matches; retain legacy ranks when unavailable.
    set -l family_cache "$cache_home/tinted-theming/tinty/theme-families.json"
    __tinty_refresh_rank_cache "$family_cache" https://clang-engineer.github.io/data/theme-families.json \
        'select(.version == 1 and (.families | type == "object") and (.schemes | type == "object"))'
    set -l families '{"schemes":{},"groups":{},"labels":{},"stars":{},"representatives":{}}'
    if test -f "$family_cache"
        set families (jq -c '{schemes: .schemes, groups: (.groups // {}), labels: (.labels // {}), stars: (.families | with_entries(.value = .value.stars)), representatives: (.families | with_entries(.value = .value.representative))}' "$family_cache" 2>/dev/null)
        or set families '{"schemes":{},"groups":{},"labels":{},"stars":{},"representatives":{}}'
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
    command tinty list --json | jq -r --arg current "$current_id" --argjson ids "$ids" --argjson ranks "$ranks" --argjson families "$families" --argjson native "$native" '
        def leftpad($width): (" " * ([$width - length, 0] | max)) + .;
        def commas:
            tostring | split("") as $digits
            | [range(0; $digits | length) as $i
                | $digits[$i] + (if (($digits | length) - $i - 1) > 0
                    and ((($digits | length) - $i - 1) % 3) == 0
                    then "," else "" end)]
            | join("");
        def stars_label: if . > 0 then " " + (. | commas | leftpad(7)) else "  " + ("-" | leftpad(7)) end;
        def scheme_slug($id; $system): $id | ltrimstr($system + "-");
        def system_order: if . == "base16" then 0 elif . == "base24" then 1 elif . == "tinted8" then 2 else 3 end;
        def system_label: if . == "base16" then "16" elif . == "base24" then "24" elif . == "tinted8" then "T8" else . end;
        def current_mark: if . then "* " else "  " end;
        def date: if type == "string" then .[:10] else "-" end;
        def rank($id; $system):
            scheme_slug($id; $system) as $slug
            | ($slug | split("-")) as $words
            | [range(1; ($words | length) + 1) as $n
                | {key: ($words[:$n] | join("")), next: ($words[$n] // "")}
                | select($ranks.stars[.key] != null)]
            | .[-1] // null
            | if . == null or ($ranks.stars[.next] != null)
                then {family: $slug, stars: 0}
                else {family: .key, stars: $ranks.stars[.key]} end;
        def variant_name:
            scheme_slug(.id; .system) as $slug
            | .family as $family
            | if $slug == $family then "default"
              elif ($slug | startswith($family + "-")) then $slug[($family | length) + 1:]
              else (.name // $slug) end;
        [.[] | select((.system | type) == "string" and (.system | length) > 0) | . as $scheme
            | ($scheme.id as $id
                | ($id, $id + "-dark", $id + "-light",
                   (if ($id | endswith("-dark")) then ($id | sub("-dark$"; "")) else empty end)) as $candidate
                | select(($ids | index($candidate)) != null)
                | $candidate) as $valid_id
            | . + {id: $valid_id, variant: (if $valid_id == $scheme.id or
                    $valid_id == ($scheme.id | sub("-dark$"; "")) then .variant
                    else ($valid_id | split("-")[-1]) end)}
            | ($families.groups[$valid_id] // null) as $group
            | (if $group != null then {family: $group, stars: 0}
               else rank($valid_id; $scheme.system) end) as $legacy
            | $families.schemes[$valid_id] as $matched
            | ($group // $matched // $legacy.family) as $family
            | . + {id: $valid_id, family: $family,
                stars: (if $matched != null then ($families.stars[$matched] // $legacy.stars)
                        elif $group != null then 0
                        else $legacy.stars end)}]
        | unique_by(.id) | group_by(.family)
        | map({family: .[0].family, rows: (sort_by(scheme_slug(.id; .system), (.system | system_order), .system, .id)),
               stars: ([.[].stars] | max)})
        | sort_by(-.stars, .family)[]
        | . as $group
        | ([$group.rows[] | scheme_slug(.id; .system)] | unique | length) as $variants
        | ($families.labels[$group.family] // $group.family) as $label
        | ($families.representatives[$group.family] // "-") as $repo
        | ($ranks.repos[$repo] // {}) as $activity
        | (if any($group.rows[]; .system == "tinted8") then "⁸" else " " end) as $t8
        | "F\t\($group.rows[0].id)\t\($group.family)\t\(any($group.rows[]; .id == $current) | current_mark)\($group.stars | stars_label)  \($t8) \($label)  (\($variants) variant\(if $variants == 1 then "" else "s" end))\t\($repo)\t\($activity.createdAt | date)\t\($activity.pushedAt | date)\t\($label)",
          ($group.rows[]
            | scheme_slug(.id; .system) as $slug
            | "V\t\(.id)\t\(.family)\t\((.id == $current) | current_mark)\(.system | system_label)  \(if .variant == "light" then "󰖨" else " " end) \(if ($native | index($slug)) != null then "" else " " end)  \(variant_name)\t\(.variant)")
    '
end

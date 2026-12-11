function __ghostty_ranked_fonts
    set -l fonts (command ghostty +list-fonts)
    or return 1
    set -l cache_home "$HOME/.cache"
    if set -q XDG_CACHE_HOME; and test -n "$XDG_CACHE_HOME"
        set cache_home "$XDG_CACHE_HOME"
    end
    set -l cache "$cache_home/ghostty/font-ranks.json"
    if not test -f "$cache"; or test (count (find "$cache" -mtime -1 -print 2>/dev/null)) -eq 0
        if mkdir -p (dirname "$cache")
            set -l download (mktemp "$cache.XXXXXX")
            if test -n "$download"
                curl -fsSL --connect-timeout 2 --max-time 3 https://clang-engineer.github.io/data/rankings.json \
                    | jq -e '.categories[] | select(.id == "coding-fonts" and (.items | type == "array"))' >"$download"
                set -l result $pipestatus
                if test "$result[1]" -eq 0; and test "$result[2]" -eq 0
                    mv -f -- "$download" "$cache"
                end
                rm -f -- "$download"
            end
        end
    end

    set -l ranks '{"items":[]}'
    if test -f "$cache"
        set ranks (jq -ec 'select(.id == "coding-fonts" and (.items | type == "array"))' "$cache" 2>/dev/null)
        or set ranks '{"items":[]}'
    end
    printf '%s\n' $fonts | awk '/^[^[:space:]]/' | jq -Rrs --argjson ranks "$ranks" '
        def key: ascii_downcase | gsub("[^a-z0-9]"; "");
        def commas: tostring | gsub("(?<digit>[0-9])(?=([0-9]{3})+$)"; "\(.digit),");
        def font_key:
            ascii_downcase
            | sub(" nerd font( mono| propo)?$"; "")
            | sub(" (nf|nl)$"; "")
            | key;
        def repository:
            if test("^meslolg[sml](dz)?$") then "andreberg/Meslo-Font"
            else ({
                maplemono: "subframe7536/maple-font",
                saucecodepro: "adobe-fonts/source-code-pro",
                fantasquesansm: "belluzj/fantasque-sans",
                ioskeleymonoterm: "ahatem/IoskeleyMono",
                martianmono: "evilmartians/mono",
                "3270": "rbanffy/3270font"
            }[.] // null) end;
        ($ranks.items
            | map(select((.id | type) == "string" and (.stars | type) == "number" and .stars >= 0))
            | sort_by(-.stars, .id) | to_entries
            | map(.value + {rank: (.key + 1)})) as $ranked
        | split("\n") | map(select(length > 0) | . as $font | font_key as $key
            | ($key | repository) as $repository
            | [$ranked[] | select(if $repository != null then .id == $repository
                else $key != "" and (.id | split("/")[-1] | key) == $key end)] as $matches
            | {font: $font, match: (if ($matches | length) == 1 then $matches[0] else null end)})
        | sort_by((if .match == null then 1 else 0 end), -(.match.stars // 0), .font)[]
        | [.font, (if .match == null then "순위 미확인"
            else "#\(.match.rank) ·  \(.match.stars | commas) Stars · \(.match.id)" end)] | @tsv
    '
end

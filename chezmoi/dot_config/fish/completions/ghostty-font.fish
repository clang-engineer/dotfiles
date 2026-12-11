command -q ghostty-font; or return

complete -c ghostty-font -f -k -a '(__ghostty_ranked_fonts)'

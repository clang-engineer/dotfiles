function fish_user_key_bindings
    if command --query rg-fzf
        bind \cf __rg_fzf_widget
    end
    if command --query tinty; and command --query fzf; and command --query jq
        # Let the reader cancel the pager before fzf inspects the command line.
        for mode in default insert
            bind -M $mode shift-tab \
                'if string match -qr "^\s*ghostty-font\s+" -- (commandline --current-process --cut-at-cursor); and commandline --paging-mode; commandline -f cancel; end' \
                'if string match -qr "^\s*ghostty-font\s+" -- (commandline --current-process --cut-at-cursor); fzf_complete --no-multi --no-sort; else; __tinty_scheme_widget; end' \
                'if set -q __tinty_fzf_pending; set -e __tinty_fzf_pending; fzf_complete; end'
        end
    end
end

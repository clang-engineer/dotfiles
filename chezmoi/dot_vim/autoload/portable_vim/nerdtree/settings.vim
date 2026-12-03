scriptencoding utf-8

function! portable_vim#nerdtree#settings#setup() abort
  " Match Snacks' glyphs; explorer.vim moves Git flags to the right edge.
  let g:NERDTreeGitStatusIndicatorMapCustom = {
        \ 'Modified': '○',
        \ 'Staged': '●',
        \ 'Untracked': '?',
        \ 'Renamed': '',
        \ 'Unmerged': '',
        \ 'Deleted': '',
        \ 'Dirty': '○',
        \ 'Ignored': '',
        \ }
  let g:NERDTreeGitStatusConcealBrackets = 1
  let g:NERDTreeGitStatusAlignIfConceal = 0
  let g:NERDTreeWinPos = 'left'
  let g:NERDTreeWinSize = 30
  let g:NERDTreeMinimalUI = 1
  let g:NERDTreeStatusline = 'Explorer'
  " Folder icons already distinguish open and closed directories.
  let g:NERDTreeDirArrowExpandable = ''
  let g:NERDTreeDirArrowCollapsible = ''
  let g:NERDTreeMapToggleHidden = 'H'
  let g:NERDTreeMapMenu = 'M'
  let g:NERDTreeIgnore = []
  " Leave Ctrl+j/k to vim-tmux-navigator, including inside the tree.
  let g:NERDTreeMapJumpNextSibling = ']s'
  let g:NERDTreeMapJumpPrevSibling = '[s'
endfunction

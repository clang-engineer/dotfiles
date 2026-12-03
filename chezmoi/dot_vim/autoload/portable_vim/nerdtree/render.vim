scriptencoding utf-8

" Snacks uses semantic colors for both the right-aligned status and filename.
" Vim themes may lack Neovim's diagnostic groups, so use their native roles.
let s:git_colors = [
      \ ['Modified', 'DiagnosticWarn', 'WarningMsg'],
      \ ['Staged', 'DiagnosticHint', 'Directory'],
      \ ['Untracked', 'NonText', 'NonText'],
      \ ['Deleted', 'Removed', 'DiffDelete'],
      \ ['Renamed', 'Special', 'Special'],
      \ ['Unmerged', 'DiagnosticError', 'ErrorMsg'],
      \ ['Ignored', 'NonText', 'NonText'],
      \ ]
function! s:GitColorLinks() abort
  let g:NERDTreeGitStatusHighlightingCustom = {}
  for [l:status, l:color, l:fallback] in s:git_colors
    let l:id = synIDtrans(hlID(l:color))
    if empty(synIDattr(l:id, 'fg', 'gui')) && empty(synIDattr(l:id, 'fg', 'cterm'))
      let l:id = synIDtrans(hlID(l:fallback))
    endif
    let l:gui = synIDattr(l:id, 'fg', 'gui')
    let l:cterm = synIDattr(l:id, 'fg', 'cterm')
    let l:attributes = 'gui=NONE cterm=NONE guibg=NONE ctermbg=NONE'
          \ . ' guifg=' . (empty(l:gui) ? 'NONE' : l:gui)
          \ . ' ctermfg=' . (empty(l:cterm) ? 'NONE' : l:cterm)
    execute 'highlight NERDTreeSnacksGit' . l:status . ' ' . l:attributes
    let g:NERDTreeGitStatusHighlightingCustom[l:status] = l:attributes
  endfor
  let g:NERDTreeGitStatusHighlightingCustom.Dirty = g:NERDTreeGitStatusHighlightingCustom.Modified
  let g:NERDTreeGitStatusHighlightingCustom.Clean =
        \ 'gui=NONE cterm=NONE guifg=NONE guibg=NONE ctermfg=NONE ctermbg=NONE'
endfunction

function! s:GitSyntax() abort
  for [l:status, l:color, l:fallback] in s:git_colors
    let l:glyph = g:NERDTreeGitStatusIndicatorMapCustom[l:status]
    execute 'syntax match NERDTreeSnacksGit' . l:status
          \ . ' #\%(' . g:NERDTreeNodeDelimiter . '\)\@<=.*\V' . escape(l:glyph, '\#')
          \ . '\m $# containedin=ALL contains=NERDTreeNodeDelimiters'
  endfor
  call s:GitColorLinks()
endfunction

function! s:RenderGit() abort
  " Keep the original name between NERDTree's delimiters for every path action.
  " Conceal only overflow, rather than truncating the name used by its parser.
  setlocal signcolumn=no
  for l:id in get(w:, 'snacks_git_conceal', [])
    call matchdelete(l:id)
  endfor
  let w:snacks_git_conceal = []
  let l:conceal = []
  let l:delimiter = g:NERDTreeNodeDelimiter
  let l:view = winsaveview()
  setlocal noreadonly modifiable
  try
    for l:lnum in range(1, line('$'))
      let l:parts = matchlist(getline(l:lnum), '^\(\s*\)\[\([^]]*\)\]\(' . l:delimiter . '.*\)$')
      if empty(l:parts)
        continue
      endif
      for [l:status, l:color, l:fallback] in s:git_colors
        let l:glyph = g:NERDTreeGitStatusIndicatorMapCustom[l:status]
        let l:flag = ' ' . l:glyph . ' '
        if stridx(l:parts[2], l:flag) < 0
          continue
        endif
        let l:flags = substitute(l:parts[2], '\V' . escape(l:flag, '\'), '', '')
        let l:body = l:parts[1] . (empty(l:flags) ? '' : '[' . l:flags . ']') . l:parts[3]
        let l:prefix = stridx(l:body, l:delimiter)
        let l:limit = max([0, winwidth(0) - strdisplaywidth(l:glyph) - 1])
        let l:width = 0
        let l:byte = 0
        for l:char in split(l:body, '\zs')
          if l:char !=# l:delimiter && !(l:byte < l:prefix && l:char =~# '[][]')
            let l:cells = strdisplaywidth(l:char, l:width)
            if l:width + l:cells > l:limit
              call add(l:conceal, [l:lnum, l:byte + 1, strlen(l:body) - l:byte])
              break
            endif
            let l:width += l:cells
          endif
          let l:byte += strlen(l:char)
        endfor
        call setline(l:lnum, l:body . l:delimiter . repeat(' ', l:limit - l:width) . l:glyph . ' ')
        break
      endfor
    endfor
    " matchaddpos accepts at most eight positions on older supported Vim builds.
    while !empty(l:conceal)
      call add(w:snacks_git_conceal, matchaddpos('Conceal', remove(l:conceal, 0, min([7, len(l:conceal) - 1])),
            \ 1000, -1, {'conceal': ''}))
    endwhile
  finally
    setlocal readonly nomodifiable
    call winrestview(l:view)
  endtry
  let w:snacks_git_width = winwidth(0)
endfunction

function! s:ResizeGit() abort
  let l:current = win_getid()
  let l:alternate = win_getid(winnr('#'))
  for l:window in getwininfo()
    if l:window.tabnr == tabpagenr() && getbufvar(l:window.bufnr, '&filetype') ==# 'nerdtree'
          \ && getwinvar(l:window.winnr, 'snacks_git_width', -1) != l:window.width
      noautocmd call win_gotoid(l:window.winid)
      call b:NERDTree.render()
    endif
  endfor
  noautocmd call win_gotoid(l:alternate)
  noautocmd call win_gotoid(l:current)
endfunction

function! portable_vim#nerdtree#render#setup() abort
  " Preserve Snacks Explorer's navigation and visibility keys in Vim's NERDTree.
  " Hide path decoration only; NERDTree still parses its original root line.
  if has('conceal')
    augroup portable_vim_explorer_heading
      autocmd!
      autocmd Syntax nerdtree syntax match NERDTreeSnacksRootParent
            \ #^[</]\%(.*/\)\?\ze[^/]\+/$# contained conceal containedin=NERDTreeCWD
      autocmd Syntax nerdtree syntax match NERDTreeSnacksRootSlash
            \ #.\zs/$# contained conceal containedin=NERDTreeCWD
    augroup END
  endif

  call s:GitColorLinks()

  " Extend the existing renderer once, including asynchronous Git refreshes.
  if !exists('s:nerdtree_render')
    let s:nerdtree_render = g:NERDTreeUI.render
    function! g:NERDTreeUI.render() dict abort
      call call(s:nerdtree_render, [], self)
      call s:RenderGit()
    endfunction
  endif

  augroup portable_vim_explorer_git_colors
    autocmd!
    autocmd Syntax nerdtree call s:GitSyntax()
    autocmd ColorScheme * call s:GitColorLinks()
    autocmd VimResized,WinEnter * call s:ResizeGit()
    autocmd CursorMoved,CursorHold * if &filetype ==# 'nerdtree' && get(w:, 'snacks_git_width', -1) != winwidth(0)
          \ | call b:NERDTree.render() | endif
    if exists('##WinResized')
      autocmd WinResized * call s:ResizeGit()
    endif
  augroup END
endfunction

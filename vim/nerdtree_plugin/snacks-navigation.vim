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

call NERDTreeAddKeyMap({ 'key': 'l', 'scope': 'all', 'callback': 'NERDTreeSnacksOpen', 'quickhelpText': 'open file / toggle directory' })
call NERDTreeAddKeyMap({ 'key': 'h', 'scope': 'Node', 'callback': 'NERDTreeSnacksClose', 'quickhelpText': 'close directory' })
call NERDTreeAddKeyMap({ 'key': '<BS>', 'scope': 'all', 'callback': 'NERDTreeSnacksUp', 'quickhelpText': 'move tree root up a directory' })
call NERDTreeAddKeyMap({ 'key': '.', 'scope': 'Node', 'callback': 'NERDTreeSnacksFocus', 'quickhelpText': 'focus selected directory' })
call NERDTreeAddKeyMap({ 'key': 'I', 'scope': 'all', 'callback': 'NERDTreeSnacksToggleIgnored', 'quickhelpText': 'toggle Git-ignored files', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': '/', 'scope': 'all', 'callback': 'NERDTreeSnacksSearch', 'quickhelpText': 'filter files by name' })
call NERDTreeAddPathFilter('NERDTreeSnacksSearchFilter')
call NERDTreeAddPathFilter('NERDTreeSnacksGitIgnored')
for s:key in [g:NERDTreeMapActivateNode, g:NERDTreeMapCustomOpen, '<2-LeftMouse>']
  call NERDTreeAddKeyMap({
        \ 'key': s:key, 'scope': 'FileNode', 'callback': 'NERDTreeSnacksOpenFile',
        \ 'quickhelpText': 'open file in editor', 'override': 1 })
endfor

let s:git_roots = {}
let s:ignored_by_repo = {}

highlight default link NERDTreeSnacksMatch Special
if has('textprop') && empty(prop_type_get('NERDTreeSnacksPrompt'))
  call prop_type_add('NERDTreeSnacksPrompt', {'highlight': 'Directory'})
endif
augroup portable_vim_explorer_colors
  autocmd!
  autocmd ColorScheme * highlight default link NERDTreeSnacksMatch Special
augroup END

function! NERDTreeSnacksOpen() abort
  call nerdtree#ui_glue#invokeKeyMap(g:NERDTreeMapActivateNode)
endfunction

function! NERDTreeSnacksOpenFile(node) abort
  let l:previous = winnr('#')
  let l:buffer = winbufnr(l:previous)
  " File-backed browsers (e.g. ZIP) are editor content, not extra sidebars.
  if l:previous != winnr() && getbufvar(l:buffer, '&buftype') ==# 'nofile'
        \ && filereadable(bufname(l:buffer))
        \ && !getwinvar(l:previous, '&previewwindow')
        \ && !getwinvar(l:previous, '&winfixwidth')
        \ && !getwinvar(l:previous, '&winfixheight')
        \ && empty(win_findbuf(bufnr(a:node.path.str())))
    if get(b:, 'NERDTreeZoomed', 0)
      call b:NERDTree.ui.toggleZoom()
    endif
    execute l:previous . 'wincmd w'
    call a:node.path.edit()
    if nerdtree#closeTreeOnOpen()
      call g:NERDTree.Close()
    endif
    return
  endif
  call a:node.activate({ 'reuse': 'all', 'where': 'p', 'keepopen': !nerdtree#closeTreeOnOpen() })
endfunction

function! NERDTreeSnacksUp() abort
  call nerdtree#ui_glue#upDir(0)
endfunction
function! NERDTreeSnacksFocus(node) abort
  call b:NERDTree.changeRoot(a:node)
endfunction

function! NERDTreeSnacksToggleIgnored() abort
  let b:snacks_show_ignored = !get(b:, 'snacks_show_ignored', 0)
  let s:ignored_by_repo = {}
  if !empty(get(b:, 'snacks_search_query', ''))
    if !s:SearchPaths()
      let b:snacks_show_ignored = !b:snacks_show_ignored
      return
    endif
    call s:FilterTree()
  else
    call b:NERDTree.render()
  endif
endfunction

function! s:GitRoot(dir) abort
  if !has_key(s:git_roots, a:dir)
    if isdirectory(a:dir . '/.git') || filereadable(a:dir . '/.git')
      let s:git_roots[a:dir] = a:dir
    else
      let l:parent = fnamemodify(a:dir, ':h')
      let s:git_roots[a:dir] = l:parent ==# a:dir ? '' : s:GitRoot(l:parent)
    endif
  endif
  return s:git_roots[a:dir]
endfunction

function! NERDTreeSnacksGitIgnored(params) abort
  if !executable('git') || get(b:, 'snacks_show_ignored', 0)
    return 0
  endif
  let l:path = a:params.path.str()
  let l:repo = s:GitRoot(fnamemodify(l:path, ':h'))
  if empty(l:repo)
    return 0
  endif
  if !has_key(s:ignored_by_repo, l:repo)
    let l:ignored = {}
    let l:output = system('git -C ' . shellescape(l:repo)
          \ . ' ls-files --others --ignored --exclude-standard --directory -z -- .')
    if v:shell_error == 0
      for l:relative in split(l:output, nr2char(1))
        let l:ignored[l:repo . '/' . substitute(l:relative, '/$', '', '')] = 1
      endfor
    endif
    let s:ignored_by_repo[l:repo] = l:ignored
  endif
  return has_key(s:ignored_by_repo[l:repo], l:path)
endfunction

function! NERDTreeSnacksClose(node) abort
  if a:node.isRoot()
    return
  endif
  let l:dir = a:node.path.isDirectory ? a:node : a:node.parent
  if !l:dir.isOpen
    let l:dir = l:dir.parent
  endif
  if l:dir.isRoot()
    return
  endif
  if exists('*WebDevIconsNERDTreeDirClose') && get(g:, 'DevIconsEnableFoldersOpenClose', 0)
    call WebDevIconsNERDTreeDirClose(l:dir)
  endif
  call l:dir.close()
  call b:NERDTree.render()
  call l:dir.putCursorHere(0, 0)
endfunction

" NERDTree filters paths during rendering. Keep it enabled for both Git ignores
" and the search query; turning it off would silently disable the search too.
function! NERDTreeSnacksSearchFilter(params) abort
  let l:root = a:params.nerdtree.root.path.str()
  if empty(get(b:, 'snacks_search_query', '')) || get(b:, 'snacks_search_root', '') !=# l:root
    return 0
  endif
  return !has_key(get(b:, 'snacks_search_visible', {}), a:params.path.str())
endfunction

function! s:SearchPaths() abort
  if !executable('fd')
    echoerr 'Explorer filtering requires fd'
    return 0
  endif
  let l:root = b:NERDTree.root.path.str()
  let l:command = 'fd --type file --type directory --hidden --absolute-path --print0 '
        \ . (get(b:, 'snacks_show_ignored', 0) ? '--no-ignore ' : '')
        \ . '. ' . shellescape(l:root)
  let l:paths = system(l:command)
  if v:shell_error != 0
    echoerr 'Explorer could not list files with fd'
    return 0
  endif
  let b:snacks_search_root = l:root
  let b:snacks_search_paths = split(l:paths, nr2char(1))
  let b:snacks_search_paths_ready = 1
  return 1
endfunction

function! s:HighlightMatches() abort
  if exists('w:snacks_search_match')
    call matchdelete(w:snacks_search_match)
    unlet w:snacks_search_match
  endif
  let l:query = get(b:, 'snacks_search_query', '')
  if !empty(l:query)
    let w:snacks_search_match = matchadd('NERDTreeSnacksMatch', '\c\V' . escape(l:query, '\'), 20)
  endif
endfunction

" Use the sidebar's tabline space for input, leaving NERDTree's root and node
" lines untouched (its cursor/navigation logic parses those lines).
function! s:SearchBarText(active) abort
  let l:prefix = ' Explorer   '
  let l:query = get(b:, 'snacks_search_query', '')
  let l:available = max([0, winwidth(0) - strdisplaywidth(l:prefix) - a:active])
  while strdisplaywidth(l:query) > l:available
    let l:query = strcharpart(l:query, 1)
  endwhile
  let l:text = l:prefix . l:query . (a:active ? '▏' : '')
  if has('textprop')
    return [{'text': l:text, 'props': [{'col': strlen(' Explorer  ') + 1,
          \ 'length': strlen(''), 'type': 'NERDTreeSnacksPrompt'}]}]
  endif
  return l:text
endfunction

function! s:ShowSearchBar() abort
  if !exists('*popup_create') || &filetype !=# 'nerdtree' || !exists('b:NERDTree')
    return
  endif
  let l:position = win_screenpos(0)
  let l:options = {'line': max([1, l:position[0] - 1]), 'col': l:position[1],
        \ 'minwidth': winwidth(0), 'maxwidth': winwidth(0)}
  let l:popup = get(b:, 'snacks_search_popup', 0)
  if l:popup && !empty(popup_getpos(l:popup))
    call popup_move(l:popup, l:options)
    call popup_settext(l:popup, s:SearchBarText(get(b:, 'snacks_search_active', 0)))
  else
    let b:snacks_search_active = 0
    let b:snacks_search_popup = popup_create(s:SearchBarText(0), extend(l:options, {
          \ 'wrap': 0, 'highlight': 'TabLineFill', 'mapping': 1, 'padding': [0, 0, 0, 0],
          \ 'filtermode': 'n', 'filter': function('s:PassiveSearchKey', [win_getid()]),
          \ }))
  endif
  if !empty(get(b:, 'snacks_search_query', '')) && !exists('w:snacks_search_match')
    call s:HighlightMatches()
  endif
  if get(b:, 'snacks_search_dirty', 0) && !get(b:, 'snacks_search_active', 0)
        \ && !get(b:, 'snacks_search_timer', 0)
    call s:ScheduleSearch(win_getid())
  endif
endfunction

function! s:CloseSearchBar() abort
  if get(b:, 'snacks_search_timer', 0)
    call timer_stop(b:snacks_search_timer)
    let b:snacks_search_timer = 0
  endif
  if exists('b:snacks_search_popup')
    if !empty(popup_getpos(b:snacks_search_popup))
      call popup_close(b:snacks_search_popup)
    endif
    unlet b:snacks_search_popup
  endif
  let b:snacks_search_active = 0
  if exists('w:snacks_search_match')
    call matchdelete(w:snacks_search_match)
    unlet w:snacks_search_match
  endif
endfunction

function! NERDTreeSnacksSearchBar() abort
  call s:ShowSearchBar()
endfunction

function! s:FilterTree() abort
  let l:query = tolower(get(b:, 'snacks_search_query', ''))
  let l:root = b:NERDTree.root.path.str()
  let l:visible = {}
  if !empty(l:query)
    if !get(b:, 'snacks_search_paths_ready', 0) && !s:SearchPaths()
      return
    endif
    for l:path in get(b:, 'snacks_search_paths', [])
      if stridx(tolower(fnamemodify(l:path, ':t')), l:query) < 0
        continue
      endif
      let l:parent = l:path
      while stridx(l:parent, l:root . '/') == 0
        let l:visible[l:parent] = 1
        let l:parent = fnamemodify(l:parent, ':h')
      endwhile
    endfor
  endif
  let b:snacks_search_visible = l:visible
  if !empty(l:query)
    call b:NERDTree.root.openRecursively()
  endif
  call b:NERDTree.render()
  let b:snacks_search_dirty = 0
  call s:HighlightMatches()
  call s:ShowSearchBar()
endfunction

function! s:SearchRootChanged() abort
  if &filetype ==# 'nerdtree' && !empty(get(b:, 'snacks_search_query', '')) && s:SearchPaths()
    call s:FilterTree()
  endif
endfunction

augroup portable_vim_explorer_search
  autocmd!
  autocmd User NERDTreeNewRoot call s:SearchRootChanged()
  if exists('*popup_create')
    autocmd User NERDTreeInit call s:ShowSearchBar()
    autocmd BufWinEnter * call s:ShowSearchBar()
    autocmd BufWinLeave * if &filetype ==# 'nerdtree' | call s:CloseSearchBar() | endif
    if exists('##WinResized')
      autocmd WinResized * if &filetype ==# 'nerdtree' | call s:ShowSearchBar() | endif
    endif
    autocmd VimResized * if &filetype ==# 'nerdtree' | call s:ShowSearchBar() | endif
  endif
augroup END

" NERDTree expands and redraws the filtered tree; coalesce rapid keystrokes.
function! s:ApplySearch(tree, timer) abort
  if !win_id2win(a:tree)
    return
  endif
  let l:buffer = winbufnr(a:tree)
  if getbufvar(l:buffer, 'snacks_search_timer', 0) != a:timer
    return
  endif
  call setbufvar(l:buffer, 'snacks_search_timer', 0)
  call win_execute(a:tree, 'call NERDTreeSnacksSearchUpdate()')
endfunction

function! s:ScheduleSearch(tree) abort
  let l:buffer = winbufnr(a:tree)
  let l:pending = getbufvar(l:buffer, 'snacks_search_timer', 0)
  if l:pending
    call timer_stop(l:pending)
  endif
  if exists('*timer_start')
    call setbufvar(l:buffer, 'snacks_search_timer', timer_start(90, function('s:ApplySearch', [a:tree])))
  else
    call win_execute(a:tree, 'call NERDTreeSnacksSearchUpdate()')
  endif
endfunction

function! NERDTreeSnacksSearchUpdate() abort
  call s:FilterTree()
endfunction

function! s:PassiveSearchKey(tree, popup, key) abort
  if a:key ==# '/' && win_getid() == a:tree && &filetype ==# 'nerdtree'
    call NERDTreeSnacksSearch()
    return 1
  endif
  return 0
endfunction

function! s:SearchKey(tree, popup, key) abort
  if a:key ==# "\<Esc>" || a:key ==# "\<CR>" || a:key ==# "\<C-c>"
    if win_id2win(a:tree)
      let l:buffer = winbufnr(a:tree)
      let l:pending = getbufvar(l:buffer, 'snacks_search_timer', 0)
      if l:pending
        call timer_stop(l:pending)
        call s:ApplySearch(a:tree, l:pending)
      endif
    endif
    call setbufvar(winbufnr(a:tree), 'snacks_search_active', 0)
    call popup_setoptions(a:popup, {
          \ 'filter': function('s:PassiveSearchKey', [a:tree]), 'filtermode': 'n', 'mapping': 1 })
    call win_execute(a:tree, 'call NERDTreeSnacksSearchBar()')
    return 1
  endif
  if win_id2win(a:tree) == 0
    call popup_close(a:popup)
    return 1
  endif
  let l:buffer = winbufnr(a:tree)
  let l:query = getbufvar(l:buffer, 'snacks_search_query', '')
  if a:key ==# "\<BS>" || a:key ==# "\<C-h>"
    let l:query = strcharpart(l:query, 0, strchars(l:query) - 1)
  elseif a:key ==# "\<C-u>"
    let l:query = ''
  elseif strchars(a:key) == 1 && a:key !~# '^<'
    let l:query .= a:key
  else
    return 1
  endif
  call setbufvar(l:buffer, 'snacks_search_query', l:query)
  call setbufvar(l:buffer, 'snacks_search_dirty', 1)
  call win_execute(a:tree, 'call NERDTreeSnacksSearchBar()')
  call s:ScheduleSearch(a:tree)
  return 1
endfunction

function! NERDTreeSnacksSearch() abort
  if !executable('fd')
    echoerr 'Explorer filtering requires fd'
    return
  endif
  let b:snacks_search_paths_ready = 0
  if !exists('*popup_create')
    let b:snacks_search_query = input('Explorer / ', get(b:, 'snacks_search_query', ''))
    call s:FilterTree()
    return
  endif
  call s:ShowSearchBar()
  let b:snacks_search_active = 1
  call popup_setoptions(b:snacks_search_popup, {
        \ 'mapping': 0, 'filtermode': 'n', 'filter': function('s:SearchKey', [win_getid()]) })
  call popup_settext(b:snacks_search_popup, s:SearchBarText(1))
endfunction

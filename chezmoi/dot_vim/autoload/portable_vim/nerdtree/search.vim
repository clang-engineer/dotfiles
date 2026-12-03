scriptencoding utf-8

" NERDTree filters paths during rendering. Keep it enabled for both Git ignores
" and the search query; turning it off would silently disable the search too.
function! portable_vim#nerdtree#search#filter(params) abort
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
  let l:command = 'fd --type file --type directory --absolute-path --print0 '
        \ . (b:NERDTree.ui.getShowHidden() ? '--hidden ' : '')
        \ . (get(b:, 'snacks_show_ignored', 0) ? '--no-ignore ' : '')
        \ . '. ' . shellescape(l:root)
  let l:paths = system(l:command)
  if v:shell_error != 0
    echoerr 'Explorer could not list files with fd'
    return 0
  endif
  let b:snacks_search_root = l:root
  let b:snacks_search_hidden = b:NERDTree.ui.getShowHidden()
  let b:snacks_search_paths = map(split(l:paths, nr2char(1)),
        \ {_, path -> [path, strpart(path, strlen(l:root) + 1)]})
  let b:snacks_search_paths_ready = 1
  return 1
endfunction

function! s:HighlightMatches() abort
  if exists('w:snacks_search_match')
    call matchdelete(w:snacks_search_match)
    unlet w:snacks_search_match
  endif
  let l:terms = split(get(b:, 'snacks_search_query', ''))
  if !empty(l:terms)
    let l:patterns = map(l:terms, {_, term -> (term ==# tolower(term) ? '\c' : '\C')
          \ . '\V' . escape(term, '\')})
    let w:snacks_search_match = matchadd('NERDTreeSnacksMatch', join(l:patterns, '\|'), 20)
  endif
endfunction

" Show the saved query above the tree when input is not focused. A popup
" cannot receive Vim's real cursor, so editing happens in a prompt window.
function! s:SearchBarText() abort
  let l:prefix = ' Explorer   '
  let l:query = get(b:, 'snacks_search_query', '')
  let l:available = max([0, winwidth(0) - strdisplaywidth(l:prefix)])
  while strdisplaywidth(l:query) > l:available
    let l:query = strcharpart(l:query, 1)
  endwhile
  let l:text = l:prefix . l:query
  if has('textprop')
    return [{'text': l:text, 'props': [{'col': strlen(' Explorer  ') + 1,
          \ 'length': strlen(''), 'type': 'NERDTreeSnacksPrompt'}]}]
  endif
  return l:text
endfunction

function! s:ShowSearchBar() abort
  if !exists('*popup_create') || &filetype !=# 'nerdtree' || !exists('b:NERDTree')
        \ || get(b:, 'snacks_search_active', 0)
    return
  endif
  let l:position = win_screenpos(0)
  let l:options = {'line': max([1, l:position[0] - 1]), 'col': l:position[1],
        \ 'minwidth': winwidth(0), 'maxwidth': winwidth(0)}
  let l:popup = get(b:, 'snacks_search_popup', 0)
  if l:popup && !empty(popup_getpos(l:popup))
    call popup_move(l:popup, l:options)
    call popup_settext(l:popup, s:SearchBarText())
  else
    let b:snacks_search_popup = popup_create(s:SearchBarText(), extend(l:options, {
          \ 'wrap': 0, 'highlight': 'TabLineFill', 'mapping': 0, 'padding': [0, 0, 0, 0],
          \ }))
  endif
  if !empty(get(b:, 'snacks_search_query', '')) && !exists('w:snacks_search_match')
    call s:HighlightMatches()
  endif
  if get(b:, 'snacks_search_dirty', 0) && !get(b:, 'snacks_search_timer', 0)
    call s:ScheduleSearch(win_getid())
  endif
endfunction

function! s:CloseSearchBar() abort
  if !get(b:, 'snacks_search_active', 0) && get(b:, 'snacks_search_timer', 0)
    call timer_stop(b:snacks_search_timer)
    let b:snacks_search_timer = 0
  endif
  if exists('b:snacks_search_popup')
    let l:popup = b:snacks_search_popup
    unlet b:snacks_search_popup
    if !empty(popup_getpos(l:popup))
      call popup_close(l:popup)
    endif
  endif
  if exists('w:snacks_search_match')
    call matchdelete(w:snacks_search_match)
    unlet w:snacks_search_match
  endif
endfunction


" Snacks Explorer matches literal, space-separated terms against the relative path.
function! s:MatchesSearch(path, terms) abort
  for l:term in a:terms
    if stridx(l:term ==# tolower(l:term) ? tolower(a:path) : a:path, l:term) < 0
      return 0
    endif
  endfor
  return 1
endfunction

function! s:FilterTree() abort
  let l:query = trim(get(b:, 'snacks_search_query', ''))
  let l:terms = split(l:query)
  let l:root = b:NERDTree.root.path.str()
  let l:selected = g:NERDTreeFileNode.GetSelected()
  let l:visible = {}
  let l:matches = {}
  let l:directories = {}
  if !empty(l:terms)
    if (!get(b:, 'snacks_search_paths_ready', 0)
          \ || get(b:, 'snacks_search_hidden', -1) != b:NERDTree.ui.getShowHidden())
          \ && !s:SearchPaths()
      return
    endif
    for [l:path, l:relative] in get(b:, 'snacks_search_paths', [])
      if !s:MatchesSearch(l:relative, l:terms)
        continue
      endif
      let l:matches[l:path] = 1
      let l:visible[l:path] = 1
      let l:parent = fnamemodify(l:path, ':h')
      while stridx(l:parent, l:root . '/') == 0
        let l:visible[l:parent] = 1
        let l:directories[l:parent] = 1
        let l:parent = fnamemodify(l:parent, ':h')
      endwhile
    endfor
  endif
  let b:snacks_search_visible = l:visible
  " Cache directory nodes; repeated query updates need not traverse the tree.
  if get(b:, 'snacks_search_nodes_root', '') !=# l:root
    let b:snacks_search_nodes = {l:root: b:NERDTree.root}
    let b:snacks_search_nodes_root = l:root
  endif
  if !empty(l:terms)
    for l:path in sort(keys(l:directories), {a, b -> strlen(a) - strlen(b)})
      if !has_key(b:snacks_search_nodes, l:path)
        let l:parent = fnamemodify(l:path, ':h')
        let l:node = b:snacks_search_nodes[l:parent].getChild(g:NERDTreePath.New(l:path))
        if l:node ==# {}
          continue
        endif
        let b:snacks_search_nodes[l:path] = l:node
      endif
      let l:node = b:snacks_search_nodes[l:path]
      if !l:node.isOpen
        call l:node.open()
      endif
    endfor
  endif
  call b:NERDTree.render()
  " NERDTree.render() restores a numeric line, not the selected path. Filtered
  " lines move; keep a matching node or select the first visible match.
  let l:focus = b:NERDTree.root
  if l:selected !=# {} && !l:selected.isRoot()
        \ && (empty(l:terms) || has_key(l:matches, l:selected.path.str()))
        \ && b:NERDTree.ui.getLineNum(l:selected) != -1
    let l:focus = l:selected
  elseif !empty(l:terms)
    for l:line in range(1, line('$'))
      call cursor(l:line, 1)
      let l:node = g:NERDTreeFileNode.GetSelected()
      if l:node !=# {} && !l:node.isRoot() && has_key(l:matches, l:node.path.str())
        let l:focus = l:node
        break
      endif
    endfor
  endif
  call l:focus.putCursorHere(0, 0)
  let b:snacks_search_dirty = 0
  call s:HighlightMatches()
  call s:ShowSearchBar()
endfunction

function! s:SearchRootChanged() abort
  if &filetype ==# 'nerdtree' && !empty(get(b:, 'snacks_search_query', '')) && s:SearchPaths()
    call s:FilterTree()
  endif
endfunction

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
  call win_execute(a:tree, 'call portable_vim#nerdtree#search#update()')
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
    call win_execute(a:tree, 'call portable_vim#nerdtree#search#update()')
  endif
endfunction

" Rebuild search inputs after a filesystem or visibility change.
" Return failure to callers that must roll back a visibility toggle.
function! portable_vim#nerdtree#search#refresh() abort
  if !empty(get(b:, 'snacks_search_query', ''))
    if !s:SearchPaths()
      return 0
    endif
    call s:FilterTree()
  endif
  return 1
endfunction

function! portable_vim#nerdtree#search#update() abort
  call s:FilterTree()
endfunction

function! s:PromptQuery() abort
  return strpart(getline(1), strlen(prompt_getprompt(bufnr('%'))))
endfunction

function! portable_vim#nerdtree#search#changed() abort
  let l:tree = b:snacks_tree_win
  if !win_id2win(l:tree)
    return
  endif
  let l:buffer = winbufnr(l:tree)
  call setbufvar(l:buffer, 'snacks_search_query', s:PromptQuery())
  call setbufvar(l:buffer, 'snacks_search_dirty', 1)
  call s:ScheduleSearch(l:tree)
endfunction

function! portable_vim#nerdtree#search#pause() abort
  let l:tree = b:snacks_tree_win
  if !win_id2win(l:tree)
    return
  endif
  let l:buffer = winbufnr(l:tree)
  call setbufvar(l:buffer, 'snacks_search_query', s:PromptQuery())
  let l:pending = getbufvar(l:buffer, 'snacks_search_timer', 0)
  if l:pending
    call timer_stop(l:pending)
    call setbufvar(l:buffer, 'snacks_search_timer', 0)
  endif
  call win_execute(l:tree, 'call portable_vim#nerdtree#search#update()')
endfunction

function! portable_vim#nerdtree#search#finish(...) abort
  let l:tree = b:snacks_tree_win
  unlet b:snacks_tree_win
  if win_id2win(l:tree)
    let l:buffer = winbufnr(l:tree)
    call setbufvar(l:buffer, 'snacks_search_query', s:PromptQuery())
    let l:pending = getbufvar(l:buffer, 'snacks_search_timer', 0)
    if l:pending
      call timer_stop(l:pending)
      call setbufvar(l:buffer, 'snacks_search_timer', 0)
    endif
    call setbufvar(l:buffer, 'snacks_search_active', 0)
    call win_execute(l:tree, 'call portable_vim#nerdtree#search#update()')
  endif
  close!
  if win_id2win(l:tree)
    call win_gotoid(l:tree)
    call s:ShowSearchBar()
  endif
endfunction

function! portable_vim#nerdtree#search#open() abort
  if !executable('fd')
    echoerr 'Explorer filtering requires fd'
    return
  endif
  let b:snacks_search_paths_ready = 0
  if !exists('*popup_create') || !exists('*prompt_setprompt')
    let b:snacks_search_query = input('Explorer / ', get(b:, 'snacks_search_query', ''))
    call s:FilterTree()
    return
  endif
  let l:tree = win_getid()
  let l:query = get(b:, 'snacks_search_query', '')
  let b:snacks_search_active = 1
  call s:CloseSearchBar()
  aboveleft 1new
  setlocal buftype=prompt bufhidden=wipe nobuflisted noswapfile nowrap
  setlocal nonumber norelativenumber signcolumn=no foldcolumn=0 winfixheight
  let b:snacks_tree_win = l:tree
  call prompt_setprompt(bufnr('%'), ' Explorer   ')
  call prompt_setcallback(bufnr('%'), function('portable_vim#nerdtree#search#finish'))
  call setline(1, prompt_getprompt(bufnr('%')) . l:query)
  inoremap <buffer> <C-c> <Esc>
  nnoremap <buffer> <silent> <Esc> :call portable_vim#nerdtree#search#finish()<CR>
  nnoremap <buffer> <silent> / :call portable_vim#nerdtree#search#finish()<CR>
  startinsert!
endfunction

function! portable_vim#nerdtree#search#setup() abort
  highlight default link NERDTreeSnacksMatch Special
  if has('textprop') && empty(prop_type_get('NERDTreeSnacksPrompt'))
    call prop_type_add('NERDTreeSnacksPrompt', {'highlight': 'Directory'})
  endif
  augroup portable_vim_explorer_colors
    autocmd!
    autocmd ColorScheme * highlight default link NERDTreeSnacksMatch Special
  augroup END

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
    autocmd TextChangedI * if &buftype ==# 'prompt' && exists('b:snacks_tree_win') | call portable_vim#nerdtree#search#changed() | endif
    autocmd InsertLeave * if &buftype ==# 'prompt' && exists('b:snacks_tree_win') | call portable_vim#nerdtree#search#pause() | endif
  augroup END
endfunction

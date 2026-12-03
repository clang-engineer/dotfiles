scriptencoding utf-8

" NERDTree's mapping/filter APIs need its plugin script first.
if !exists('*NERDTreeAddKeyMap')
  runtime plugin/NERD_tree.vim
endif
if !exists('*NERDTreeAddKeyMap')
  finish
endif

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
call s:GitColorLinks()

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

" Extend the existing renderer once, including asynchronous Git refreshes.
if !exists('s:nerdtree_render')
  let s:nerdtree_render = g:NERDTreeUI.render
  function! g:NERDTreeUI.render() dict abort
    call call(s:nerdtree_render, [], self)
    call s:RenderGit()
  endfunction
endif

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

call NERDTreeAddKeyMap({ 'key': 'l', 'scope': 'all', 'callback': 'NERDTreeSnacksOpen', 'quickhelpText': 'open file / toggle directory' })
call NERDTreeAddKeyMap({ 'key': 'h', 'scope': 'Node', 'callback': 'NERDTreeSnacksClose', 'quickhelpText': 'close directory' })
call NERDTreeAddKeyMap({ 'key': '<BS>', 'scope': 'all', 'callback': 'NERDTreeSnacksUp', 'quickhelpText': 'move tree root up a directory' })
call NERDTreeAddKeyMap({ 'key': '.', 'scope': 'Node', 'callback': 'NERDTreeSnacksFocus', 'quickhelpText': 'focus selected directory' })
call NERDTreeAddKeyMap({ 'key': 'I', 'scope': 'all', 'callback': 'NERDTreeSnacksToggleIgnored', 'quickhelpText': 'toggle Git-ignored files', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'H', 'scope': 'all', 'callback': 'NERDTreeSnacksToggleHidden', 'quickhelpText': 'toggle hidden paths', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': '/', 'scope': 'all', 'callback': 'NERDTreeSnacksSearch', 'quickhelpText': 'filter files by name' })
call NERDTreeAddKeyMap({ 'key': 'y', 'scope': 'Node', 'callback': 'NERDTreeSnacksYankAbsolute', 'quickhelpText': 'copy absolute path', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'Y', 'scope': 'Node', 'callback': 'NERDTreeSnacksChoosePath', 'quickhelpText': 'choose path to copy', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'a', 'scope': 'all', 'callback': 'NERDTreeSnacksAdd', 'quickhelpText': 'add file or directory' })
call NERDTreeAddKeyMap({ 'key': 'r', 'scope': 'Node', 'callback': 'NERDTreeSnacksRename', 'quickhelpText': 'rename path', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'm', 'scope': 'Node', 'callback': 'NERDTreeSnacksRename', 'quickhelpText': 'move path (rename destination)', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'c', 'scope': 'Node', 'callback': 'NERDTreeSnacksCopy', 'quickhelpText': 'copy path to destination', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'u', 'scope': 'all', 'callback': 'NERDTreeSnacksRefresh', 'quickhelpText': 'refresh explorer', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'd', 'scope': 'FileNode', 'callback': 'NERDTreeSnacksDeleteFile', 'quickhelpText': 'delete file (confirm)', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'd', 'scope': 'DirNode', 'callback': 'NERDTreeSnacksDeleteDir', 'quickhelpText': 'delete directory (confirm)', 'override': 1 })
" Vim's operator/multikey mappings otherwise delay a lone y or d until timeoutlen.
augroup portable_vim_explorer_actions
  autocmd!
  autocmd FileType nerdtree nnoremap <buffer> <silent> <nowait> y :call nerdtree#ui_glue#invokeKeyMap('y')<CR>
  autocmd FileType nerdtree nnoremap <buffer> <silent> <nowait> d :call nerdtree#ui_glue#invokeKeyMap('d')<CR>
augroup END
call NERDTreeAddPathFilter('NERDTreeSnacksSearchFilter')
call NERDTreeAddPathFilter('NERDTreeSnacksGitIgnored')
for s:key in [g:NERDTreeMapActivateNode, g:NERDTreeMapCustomOpen, '<2-LeftMouse>']
  call NERDTreeAddKeyMap({
        \ 'key': s:key, 'scope': 'FileNode', 'callback': 'NERDTreeSnacksOpenFile',
        \ 'quickhelpText': 'open file in editor', 'override': 1 })
endfor

let s:git_roots = {}
let s:ignored_by_repo = {}
let s:copy_toasts = []

function! s:ShowCopyToast(message) abort
  call add(s:copy_toasts, popup_notification(a:message, {'pos': 'topright', 'line': 1,
        \ 'col': &columns - 1, 'time': 2000, 'highlight': 'MoreMsg'}))
  let s:copy_toasts = filter(s:copy_toasts, {_, id -> !empty(popup_getpos(id))})
  let l:height = 0
  for l:id in s:copy_toasts
    let l:height += popup_getpos(l:id).height
  endfor
  while l:height > &lines - &cmdheight && len(s:copy_toasts) > 1
    let l:id = remove(s:copy_toasts, 0)
    let l:height -= popup_getpos(l:id).height
    call popup_close(l:id)
  endwhile
  let l:line = 1
  for l:id in s:copy_toasts
    call popup_move(l:id, {'pos': 'topright', 'line': l:line, 'col': &columns - 1})
    let l:line += popup_getpos(l:id).height
  endfor
endfunction


highlight default link NERDTreeSnacksMatch Special
if has('textprop') && empty(prop_type_get('NERDTreeSnacksPrompt'))
  call prop_type_add('NERDTreeSnacksPrompt', {'highlight': 'Directory'})
endif
augroup portable_vim_explorer_colors
  autocmd!
  autocmd ColorScheme * highlight default link NERDTreeSnacksMatch Special
augroup END

function! s:CopyPathChoice(path, root, register, popup, choice) abort
  if a:choice < 1 || a:choice > 3
    return
  endif
  let l:path = a:path
  if a:choice == 2
    let l:prefix = substitute(a:root, '/$', '', '') . '/'
    let l:path = l:path ==# a:root ? '.' : strpart(l:path, strlen(l:prefix))
  elseif a:choice == 3
    let l:path = fnamemodify(l:path, ':t')
  endif
  call setreg(a:register, l:path, 'V')
  if a:register ==# '"' && &clipboard =~# 'unnamedplus'
    call setreg('+', l:path, 'V')
  endif
  let l:kind = ['absolute path', 'tree-relative path', 'filename'][a:choice - 1]
  let l:target = a:register ==# '+' || (a:register ==# '"' && &clipboard =~# 'unnamedplus')
        \ ? 'clipboard' : 'register ' . a:register
  let l:message = 'Copied ' . l:kind . ' to ' . l:target
  if exists('*popup_notification') && exists('*timer_start')
    call s:ShowCopyToast(l:message)
  else
    call nerdtree#echo(l:message)
  endif
endfunction

function! NERDTreeSnacksYankAbsolute(node) abort
  call s:CopyPathChoice(a:node.path.str(), '', v:register, 0, 1)
endfunction

function! NERDTreeSnacksChoosePath(node) abort
  let l:choices = ['Absolute path', 'Relative to tree root', 'Filename']
  let l:Callback = function('s:CopyPathChoice',
        \ [a:node.path.str(), b:NERDTree.root.path.str(), v:register])
  if exists('*popup_menu')
    call popup_menu(l:choices, {'callback': l:Callback, 'title': 'Copy path'})
  else
    call l:Callback(0, inputlist(['Copy path:'] + map(copy(l:choices),
          \ {i, label -> (i + 1) . '. ' . label})))
  endif
endfunction
function! s:DeleteNodeConfirmed(node, tree, popup, choice) abort
  if a:choice != 1 || !win_id2win(a:tree) || !win_gotoid(a:tree)
    return
  endif
  let l:path = a:node.path.str()
  if a:node.isRoot() || getftype(l:path) ==# ''
    return
  endif
  let l:parent = a:node.parent
  try
    call a:node.delete()
  catch /^NERDTree/
    call nerdtree#echoWarning('Could not delete path')
    return
  endtry
  call b:NERDTree.render()
  call l:parent.putCursorHere(0, 0)
  if !empty(get(b:, 'snacks_search_query', '')) && s:SearchPaths()
    call s:FilterTree()
  endif
endfunction

function! NERDTreeSnacksAdd() abort
  call NERDTreeAddNode()
  if !empty(get(b:, 'snacks_search_query', '')) && s:SearchPaths()
    call s:FilterTree()
  endif
endfunction

function! NERDTreeSnacksRename(node) abort
  if a:node.isRoot()
    call nerdtree#echoWarning('Cannot move the explorer root')
    return
  endif
  call NERDTreeMoveNode()
  if !empty(get(b:, 'snacks_search_query', '')) && s:SearchPaths()
    call s:FilterTree()
  endif
endfunction

function! NERDTreeSnacksCopy(node) abort
  if a:node.isRoot()
    call nerdtree#echoWarning('Cannot copy the explorer root')
    return
  endif
  call NERDTreeCopyNode()
  if !empty(get(b:, 'snacks_search_query', '')) && s:SearchPaths()
    call s:FilterTree()
  endif
endfunction

function! NERDTreeSnacksRefresh() abort
  call b:NERDTree.root.refresh()
  let b:snacks_search_paths_ready = 0
  let b:snacks_search_nodes_root = ''
  if !empty(get(b:, 'snacks_search_query', ''))
    call s:FilterTree()
  else
    call b:NERDTree.render()
  endif
endfunction

function! NERDTreeSnacksDeleteFile(node) abort
  let l:message = ['Delete file?', a:node.path.str(), 'y: delete   n/Esc: cancel']
  let l:Callback = function('s:DeleteNodeConfirmed', [a:node, win_getid()])
  if exists('*popup_dialog')
    call popup_dialog(l:message, {'title': 'Confirm delete', 'filter': 'popup_filter_yesno',
          \ 'callback': l:Callback})
  else
    call l:Callback(0, confirm(join(l:message, "\n"), "&Cancel\n&Delete", 1) == 2)
  endif
endfunction

function! NERDTreeSnacksDeleteDir(node) abort
  if a:node.isRoot()
    call nerdtree#echoWarning('Cannot delete the explorer root')
    return
  endif
  let l:message = ['Delete directory and all contents?', a:node.path.str(),
        \ 'y: delete   n/Esc: cancel']
  let l:Callback = function('s:DeleteNodeConfirmed', [a:node, win_getid()])
  if exists('*popup_dialog')
    call popup_dialog(l:message, {'title': 'Confirm delete', 'filter': 'popup_filter_yesno',
          \ 'callback': l:Callback})
  else
    call l:Callback(0, confirm(join(l:message, "\n"), "&Cancel\n&Delete", 1) == 2)
  endif
endfunction


function! NERDTreeSnacksOpen() abort
  call nerdtree#ui_glue#invokeKeyMap(g:NERDTreeMapActivateNode)
endfunction

function! NERDTreeSnacksOpenFile(node) abort
  let l:tree = win_getid()
  let l:target = 0
  for l:window in [winnr('#')] + range(1, winnr('$'))
    if l:window > 0 && l:window != winnr()
          \ && !getwinvar(l:window, '&previewwindow')
          \ && !getwinvar(l:window, '&winfixwidth')
          \ && !getwinvar(l:window, '&winfixheight')
          \ && (getbufvar(winbufnr(l:window), '&buftype') ==# ''
          \   || (getbufvar(winbufnr(l:window), '&buftype') ==# 'nofile'
          \     && filereadable(bufname(winbufnr(l:window)))))
      let l:target = l:window
      break
    endif
  endfor
  if get(b:, 'NERDTreeZoomed', 0)
    call b:NERDTree.ui.toggleZoom()
  endif
  if l:target
    execute l:target . 'wincmd w'
  else
    rightbelow vnew
    call win_execute(l:tree, 'vertical resize ' . g:NERDTreeWinSize)
  endif
  call a:node.path.edit()
  if nerdtree#closeTreeOnOpen()
    call win_execute(l:tree, 'NERDTreeClose')
  endif
endfunction

function! NERDTreeSnacksUp() abort
  call nerdtree#ui_glue#upDir(0)
endfunction
function! NERDTreeSnacksFocus(node) abort
  call b:NERDTree.changeRoot(a:node)
endfunction

function! NERDTreeSnacksToggleHidden() abort
  call b:NERDTree.ui.toggleShowHidden()
  if !empty(get(b:, 'snacks_search_query', '')) && s:SearchPaths()
    call s:FilterTree()
  endif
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
  autocmd TextChangedI * if &buftype ==# 'prompt' && exists('b:snacks_tree_win') | call NERDTreeSnacksSearchChanged() | endif
  autocmd InsertLeave * if &buftype ==# 'prompt' && exists('b:snacks_tree_win') | call NERDTreeSnacksSearchPause() | endif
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

function! s:PromptQuery() abort
  return strpart(getline(1), strlen(prompt_getprompt(bufnr('%'))))
endfunction

function! NERDTreeSnacksSearchChanged() abort
  let l:tree = b:snacks_tree_win
  if !win_id2win(l:tree)
    return
  endif
  let l:buffer = winbufnr(l:tree)
  call setbufvar(l:buffer, 'snacks_search_query', s:PromptQuery())
  call setbufvar(l:buffer, 'snacks_search_dirty', 1)
  call s:ScheduleSearch(l:tree)
endfunction

function! NERDTreeSnacksSearchPause() abort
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
  call win_execute(l:tree, 'call NERDTreeSnacksSearchUpdate()')
endfunction

function! NERDTreeSnacksSearchFinish(...) abort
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
    call win_execute(l:tree, 'call NERDTreeSnacksSearchUpdate()')
  endif
  close!
  if win_id2win(l:tree)
    call win_gotoid(l:tree)
    call s:ShowSearchBar()
  endif
endfunction

function! NERDTreeSnacksSearch() abort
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
  call prompt_setcallback(bufnr('%'), function('NERDTreeSnacksSearchFinish'))
  call setline(1, prompt_getprompt(bufnr('%')) . l:query)
  inoremap <buffer> <C-c> <Esc>
  nnoremap <buffer> <silent> <Esc> :call NERDTreeSnacksSearchFinish()<CR>
  nnoremap <buffer> <silent> / :call NERDTreeSnacksSearchFinish()<CR>
  startinsert!
endfunction

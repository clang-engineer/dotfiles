scriptencoding utf-8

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

function! portable_vim#nerdtree#clipboard#yank_absolute(node) abort
  call s:CopyPathChoice(a:node.path.str(), '', v:register, 0, 1)
endfunction

function! portable_vim#nerdtree#clipboard#choose_path(node) abort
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

scriptencoding utf-8

function! portable_vim#nerdtree#navigation#open() abort
  call nerdtree#ui_glue#invokeKeyMap(g:NERDTreeMapActivateNode)
endfunction

function! portable_vim#nerdtree#navigation#open_file(node) abort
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

function! portable_vim#nerdtree#navigation#up() abort
  call nerdtree#ui_glue#upDir(0)
endfunction
function! portable_vim#nerdtree#navigation#focus(node) abort
  call b:NERDTree.changeRoot(a:node)
endfunction

function! portable_vim#nerdtree#navigation#toggle_hidden() abort
  call b:NERDTree.ui.toggleShowHidden()
  call portable_vim#nerdtree#search#refresh()
endfunction


function! portable_vim#nerdtree#navigation#close(node) abort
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

scriptencoding utf-8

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
  call portable_vim#nerdtree#search#refresh()
endfunction

function! portable_vim#nerdtree#actions#add() abort
  call NERDTreeAddNode()
  call portable_vim#nerdtree#search#refresh()
endfunction

function! portable_vim#nerdtree#actions#rename(node) abort
  if a:node.isRoot()
    call nerdtree#echoWarning('Cannot move the explorer root')
    return
  endif
  call NERDTreeMoveNode()
  call portable_vim#nerdtree#search#refresh()
endfunction

function! portable_vim#nerdtree#actions#copy(node) abort
  if a:node.isRoot()
    call nerdtree#echoWarning('Cannot copy the explorer root')
    return
  endif
  call NERDTreeCopyNode()
  call portable_vim#nerdtree#search#refresh()
endfunction

function! portable_vim#nerdtree#actions#refresh() abort
  call b:NERDTree.root.refresh()
  let b:snacks_search_paths_ready = 0
  let b:snacks_search_nodes_root = ''
  if !empty(get(b:, 'snacks_search_query', ''))
    call portable_vim#nerdtree#search#update()
  else
    call b:NERDTree.render()
  endif
endfunction

function! portable_vim#nerdtree#actions#delete_file(node) abort
  let l:message = ['Delete file?', a:node.path.str(), 'y: delete   n/Esc: cancel']
  let l:Callback = function('s:DeleteNodeConfirmed', [a:node, win_getid()])
  if exists('*popup_dialog')
    call popup_dialog(l:message, {'title': 'Confirm delete', 'filter': 'popup_filter_yesno',
          \ 'callback': l:Callback})
  else
    call l:Callback(0, confirm(join(l:message, "\n"), "&Cancel\n&Delete", 1) == 2)
  endif
endfunction

function! portable_vim#nerdtree#actions#delete_dir(node) abort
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

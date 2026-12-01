" Preserve Snacks Explorer's h/l and Backspace navigation in Vim's NERDTree.
call NERDTreeAddKeyMap({ 'key': 'l', 'scope': 'all', 'callback': 'NERDTreeSnacksOpen', 'quickhelpText': 'open file / toggle directory' })
call NERDTreeAddKeyMap({ 'key': 'h', 'scope': 'Node', 'callback': 'NERDTreeSnacksClose', 'quickhelpText': 'close directory' })
call NERDTreeAddKeyMap({ 'key': '<BS>', 'scope': 'all', 'callback': 'NERDTreeSnacksUp', 'quickhelpText': 'move tree root up a directory' })

function! NERDTreeSnacksOpen() abort
  call nerdtree#ui_glue#invokeKeyMap(g:NERDTreeMapActivateNode)
endfunction

function! NERDTreeSnacksUp() abort
  call nerdtree#ui_glue#upDir(0)
endfunction

function! NERDTreeSnacksClose(node) abort
  if a:node.path.isDirectory && a:node.isOpen
    let l:dir = a:node
  elseif a:node.isRoot()
    return
  else
    let l:dir = a:node.parent
  endif
  if l:dir.isRoot()
    return
  endif
  call l:dir.close()
  call b:NERDTree.render()
  call l:dir.putCursorHere(0, 0)
endfunction

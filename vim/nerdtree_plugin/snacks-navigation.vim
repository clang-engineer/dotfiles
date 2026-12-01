" Preserve Snacks Explorer's h/l behavior in the remote Vim tree.
call NERDTreeAddKeyMap({ 'key': 'l', 'scope': 'all', 'callback': 'NERDTreeSnacksOpen', 'quickhelpText': 'open file / toggle directory' })
call NERDTreeAddKeyMap({ 'key': 'h', 'scope': 'Node', 'callback': 'NERDTreeSnacksClose', 'quickhelpText': 'close directory' })

function! NERDTreeSnacksOpen() abort
  call nerdtree#ui_glue#invokeKeyMap(g:NERDTreeMapActivateNode)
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

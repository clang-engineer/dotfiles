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
call NERDTreeAddKeyMap({ 'key': 'I', 'scope': 'all', 'callback': 'NERDTreeSnacksToggleIgnored', 'quickhelpText': 'toggle Git-ignored files' })
call NERDTreeAddPathFilter('NERDTreeSnacksGitIgnored')
for s:key in [g:NERDTreeMapActivateNode, g:NERDTreeMapCustomOpen, '<2-LeftMouse>']
  call NERDTreeAddKeyMap({
        \ 'key': s:key, 'scope': 'FileNode', 'callback': 'NERDTreeSnacksOpenFile',
        \ 'quickhelpText': 'open file in editor', 'override': 1 })
endfor

let s:git_roots = {}
let s:ignored_by_repo = {}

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
  let s:ignored_by_repo = {}
  call b:NERDTree.ui.toggleIgnoreFilter()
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
  if !executable('git')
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
  call l:dir.close()
  call b:NERDTree.render()
  call l:dir.putCursorHere(0, 0)
endfunction

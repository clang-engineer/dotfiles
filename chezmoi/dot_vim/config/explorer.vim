scriptencoding utf-8

" NERDTree's mapping/filter APIs need its plugin script first.
if !exists('*NERDTreeAddKeyMap')
  runtime plugin/NERD_tree.vim
endif
if !exists('*NERDTreeAddKeyMap')
  finish
endif

" Keep NERDTree-specific implementation together. The parent config is loaded
" after plug#end(); individual modules own their script-local state.
let s:directory = expand('<sfile>:p:h') . '/nerdtree'
for s:module in ['render', 'search', 'clipboard', 'actions', 'navigation', 'ignored']
  execute 'source ' . fnameescape(s:directory . '/' . s:module . '.vim')
endfor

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

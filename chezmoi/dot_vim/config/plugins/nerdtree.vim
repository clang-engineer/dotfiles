scriptencoding utf-8

nnoremap <silent> <leader>e :NERDTreeToggle<CR>
nnoremap <silent> <leader>fe :NERDTreeToggle<CR>

" NERDTree's mapping/filter APIs need its plugin script first.
if !exists('*NERDTreeAddKeyMap')
  runtime plugin/NERD_tree.vim
endif
if !exists('*NERDTreeAddKeyMap')
  finish
endif

" Render and search install startup events. Other callbacks autoload on demand.
call nerdtree_ext#render#setup()
call nerdtree_ext#search#setup()

call NERDTreeAddKeyMap({ 'key': 'l', 'scope': 'all', 'callback': 'nerdtree_ext#navigation#open', 'quickhelpText': 'open file / toggle directory' })
call NERDTreeAddKeyMap({ 'key': 'h', 'scope': 'Node', 'callback': 'nerdtree_ext#navigation#close', 'quickhelpText': 'close directory' })
call NERDTreeAddKeyMap({ 'key': '<BS>', 'scope': 'all', 'callback': 'nerdtree_ext#navigation#up', 'quickhelpText': 'move tree root up a directory' })
call NERDTreeAddKeyMap({ 'key': '.', 'scope': 'Node', 'callback': 'nerdtree_ext#navigation#focus', 'quickhelpText': 'focus selected directory' })
call NERDTreeAddKeyMap({ 'key': 'I', 'scope': 'all', 'callback': 'nerdtree_ext#ignored#toggle', 'quickhelpText': 'toggle Git-ignored files', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'H', 'scope': 'all', 'callback': 'nerdtree_ext#navigation#toggle_hidden', 'quickhelpText': 'toggle hidden paths', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': '/', 'scope': 'all', 'callback': 'nerdtree_ext#search#open', 'quickhelpText': 'filter files by name' })
call NERDTreeAddKeyMap({ 'key': 'y', 'scope': 'Node', 'callback': 'nerdtree_ext#clipboard#yank_absolute', 'quickhelpText': 'copy absolute path', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'Y', 'scope': 'Node', 'callback': 'nerdtree_ext#clipboard#choose_path', 'quickhelpText': 'choose path to copy', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'a', 'scope': 'all', 'callback': 'nerdtree_ext#actions#add', 'quickhelpText': 'add file or directory' })
call NERDTreeAddKeyMap({ 'key': 'r', 'scope': 'Node', 'callback': 'nerdtree_ext#actions#rename', 'quickhelpText': 'rename path', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'm', 'scope': 'Node', 'callback': 'nerdtree_ext#actions#rename', 'quickhelpText': 'move path (rename destination)', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'c', 'scope': 'Node', 'callback': 'nerdtree_ext#actions#copy', 'quickhelpText': 'copy path to destination', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'u', 'scope': 'all', 'callback': 'nerdtree_ext#actions#refresh', 'quickhelpText': 'refresh explorer', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'd', 'scope': 'FileNode', 'callback': 'nerdtree_ext#actions#delete_file', 'quickhelpText': 'delete file (confirm)', 'override': 1 })
call NERDTreeAddKeyMap({ 'key': 'd', 'scope': 'DirNode', 'callback': 'nerdtree_ext#actions#delete_dir', 'quickhelpText': 'delete directory (confirm)', 'override': 1 })
" Vim's operator/multikey mappings otherwise delay a lone y or d until timeoutlen.
augroup portable_vim_explorer_actions
  autocmd!
  autocmd FileType nerdtree nnoremap <buffer> <silent> <nowait> y :call nerdtree#ui_glue#invokeKeyMap('y')<CR>
  autocmd FileType nerdtree nnoremap <buffer> <silent> <nowait> d :call nerdtree#ui_glue#invokeKeyMap('d')<CR>
augroup END
call NERDTreeAddPathFilter('nerdtree_ext#search#filter')
call NERDTreeAddPathFilter('nerdtree_ext#ignored#filter')
for s:key in [g:NERDTreeMapActivateNode, g:NERDTreeMapCustomOpen, '<2-LeftMouse>']
  call NERDTreeAddKeyMap({
        \ 'key': s:key, 'scope': 'FileNode', 'callback': 'nerdtree_ext#navigation#open_file',
        \ 'quickhelpText': 'open file in editor', 'override': 1 })
endfor

" Native Vim bindings.
set timeoutlen=500
nnoremap <silent> <leader>xq :execute getqflist({'winid': 0}).winid ? 'cclose' : 'copen'<CR>
nnoremap <silent> <leader>xl :execute getloclist(0, {'winid': 0}).winid ? 'lclose' : 'lopen'<CR>
nnoremap <silent> <leader>ur :nohlsearch<Bar>diffupdate<Bar>redraw!<CR>
nnoremap <silent> <leader>qq :qa<CR>

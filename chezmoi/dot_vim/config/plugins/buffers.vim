" Keymaps for buffers; implementations load on first use.
nmap <silent> <S-h> [b
nmap <silent> <S-l> ]b
nnoremap <silent> <leader>bb :buffer #<CR>
nnoremap <silent> <leader>` :buffer #<CR>
nnoremap <silent> <leader>bd :call buffers#delete_buffer()<CR>
nnoremap <silent> <leader>bo :call buffers#delete_other_buffers(0)<CR>
nnoremap <silent> <leader>bi :call buffers#delete_other_buffers(1)<CR>
nnoremap <silent> <leader>bD :bdelete<CR>

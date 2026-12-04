" Keymaps for windows; implementations load on first use.
nnoremap <silent> <C-Left> :call windows#resize_split('left')<CR>
nnoremap <silent> <C-Right> :call windows#resize_split('right')<CR>
nnoremap <silent> <C-Up> :call windows#resize_split('up')<CR>
nnoremap <silent> <C-Down> :call windows#resize_split('down')<CR>

nnoremap <silent> <leader>- <C-w>s
nnoremap <silent> <leader><Bar> <C-w>v
nnoremap <silent> <leader>wd <C-w>c
nnoremap <silent> <leader><Tab>f :tabfirst<CR>
nnoremap <silent> <leader><Tab>l :tablast<CR>
nnoremap <silent> <leader><Tab>[ :tabprevious<CR>
nnoremap <silent> <leader><Tab>] :tabnext<CR>
nnoremap <silent> <leader><Tab>d :tabclose<CR>
nnoremap <silent> <leader><Tab>o :tabonly<CR>
nnoremap <silent> <leader><Tab><Tab> :tabnew<CR>

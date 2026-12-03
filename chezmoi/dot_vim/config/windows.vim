" Move the nearest split boundary in the arrow's direction.
function! s:resize_split(direction) abort
  if a:direction ==# 'left' || a:direction ==# 'right'
    if winnr('l') == winnr() && winnr('h') == winnr()
      return
    endif
    let l:step = winnr('l') == winnr() ? -2 : 2
    execute 'vertical resize ' . printf('%+d', a:direction ==# 'right' ? l:step : -l:step)
  else
    if winnr('j') == winnr() && winnr('k') == winnr()
      return
    endif
    let l:step = winnr('j') == winnr() ? -2 : 2
    execute 'resize ' . printf('%+d', a:direction ==# 'down' ? l:step : -l:step)
  endif
endfunction
nnoremap <silent> <C-Left> :call <SID>resize_split('left')<CR>
nnoremap <silent> <C-Right> :call <SID>resize_split('right')<CR>
nnoremap <silent> <C-Up> :call <SID>resize_split('up')<CR>
nnoremap <silent> <C-Down> :call <SID>resize_split('down')<CR>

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

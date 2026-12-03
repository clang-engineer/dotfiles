nnoremap <silent> <C-s> :w<CR>
inoremap <silent> <C-s> <Esc>:w<CR>
xnoremap <silent> <C-s> <Esc>:w<CR>
nnoremap <silent> <A-j> :<C-u>execute 'move .+' . v:count1<CR>==
nnoremap <silent> <A-k> :<C-u>execute 'move .-' . (v:count1 + 1)<CR>==
inoremap <silent> <A-j> <Esc>:m .+1<CR>==gi
inoremap <silent> <A-k> <Esc>:m .-2<CR>==gi
xnoremap <silent> <A-j> :<C-u>execute "'<,'>move '>+" . v:count1<CR>gv=gv
xnoremap <silent> <A-k> :<C-u>execute "'<,'>move '<-" . (v:count1 + 1)<CR>gv=gv
nnoremap <expr> j v:count == 0 ? 'gj' : 'j'
nnoremap <expr> k v:count == 0 ? 'gk' : 'k'
nnoremap <expr> <Down> v:count == 0 ? 'gj' : 'j'
nnoremap <expr> <Up> v:count == 0 ? 'gk' : 'k'
xnoremap <expr> <Down> v:count == 0 ? 'gj' : 'j'
xnoremap <expr> <Up> v:count == 0 ? 'gk' : 'k'
xnoremap <expr> j v:count == 0 ? 'gj' : 'j'
xnoremap <expr> k v:count == 0 ? 'gk' : 'k'
xnoremap < <gv
xnoremap > >gv

" Default deletes leave the last yank alone; explicit registers still receive
" deleted text. Using nonrecursive RHS keeps counts, motions, and dd native.
" v:register is '"' for implicit deletes even with clipboard=unnamedplus;
" Vim cannot distinguish an explicitly requested '"' from the implicit one.
function! s:delete_without_cut(command) abort
  return (v:register ==# '"' ? '"_' : '') . a:command
endfunction
nnoremap <expr> d <SID>delete_without_cut('d')
nnoremap <expr> x <SID>delete_without_cut('x')
nnoremap <expr> c <SID>delete_without_cut('c')
nnoremap <expr> s <SID>delete_without_cut('s')
nnoremap <expr> C <SID>delete_without_cut('C')
nnoremap <expr> S <SID>delete_without_cut('S')
nnoremap <expr> D <SID>delete_without_cut('D')
nnoremap <expr> X <SID>delete_without_cut('X')
xnoremap <expr> d <SID>delete_without_cut('d')
xnoremap <expr> x <SID>delete_without_cut('x')
xnoremap <expr> c <SID>delete_without_cut('c')
xnoremap <expr> s <SID>delete_without_cut('s')
xnoremap <expr> X <SID>delete_without_cut('X')
" Visual replacement deletes to black hole before putting the selected register.
function! s:paste_without_cut(command) abort
  return '"_d' . (v:register ==# '"' ? '' : '"' . v:register) . a:command
endfunction
xnoremap <expr> p <SID>paste_without_cut('P')
xnoremap <expr> P <SID>paste_without_cut('P')

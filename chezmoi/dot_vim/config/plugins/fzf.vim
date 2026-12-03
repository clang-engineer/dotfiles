" Keymaps for fzf_ext; implementations load on first use.
nnoremap <silent> <leader><Space> :call fzf_ext#pick('Files')<CR>
nnoremap <silent> <leader>ff :call fzf_ext#pick('Files')<CR>
nnoremap <silent> <leader>fn :enew<CR>
nnoremap <silent> <leader>fg :call fzf_ext#pick('GFiles')<CR>
nnoremap <silent> <leader>, :call fzf_ext#pick('Buffers')<CR>
nnoremap <silent> <leader>fb :call fzf_ext#pick('Buffers')<CR>
nnoremap <silent> <leader>fr :call fzf_ext#pick('History')<CR>
nnoremap <silent> <leader>fR :call fzf_ext#recent_files_cwd()<CR>
nnoremap <silent> <leader>/ :call fzf_ext#pick('Rg')<CR>
nnoremap <silent> <leader>sg :call fzf_ext#pick('Rg')<CR>
nnoremap <silent> <leader>sw :call fzf_ext#pick('Rg ' . escape(expand('<cword>'), '\.^$*+?()[]{}<Bar>'))<CR>
nnoremap <silent> <leader>sb :call fzf_ext#pick('BLines')<CR>
nnoremap <silent> <leader>sk :call fzf_ext#pick('Maps')<CR>
nnoremap <silent> <leader>sm :call fzf_ext#marks_picker()<CR>
nnoremap <silent> <leader>sh :call fzf_ext#pick('Helptags')<CR>
nnoremap <silent> <leader>bj :call fzf_ext#pick('Buffers')<CR>

if has('patch-8.2.3591')
  nnoremap <silent> <leader>fp :call fzf_ext#project_picker()<CR>
endif

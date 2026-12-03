" LazyGit opens in a Vim popup; never silently replace it with a split.
function! s:open_lazygit() abort
  if !executable('lazygit')
    echoerr 'Lazygit is not installed on this host'
    return
  endif
  if !has('terminal') || !exists('*popup_create') || !exists(':FloatermNew')
    echoerr 'Floating Lazygit requires Vim with +terminal and +popupwin'
    return
  endif
  FloatermNew --name=lazygit --wintype=float --width=0.9 --height=0.85 --autoclose=always lazygit
endfunction
command! LazyGit call s:open_lazygit()

nnoremap <silent> <leader>gs :Git<CR>
nnoremap <silent> <leader>gb :Git blame<CR>
nnoremap <silent> <leader>gg :LazyGit<CR>
nmap <silent> [h <Plug>(GitGutterPrevHunk)
nmap <silent> ]h <Plug>(GitGutterNextHunk)
nmap <silent> <leader>ghs <Plug>(GitGutterStageHunk)
xmap <silent> <leader>ghs <Plug>(GitGutterStageHunk)
nmap <silent> <leader>ghr <Plug>(GitGutterUndoHunk)
nmap <silent> <leader>ghp <Plug>(GitGutterPreviewHunk)

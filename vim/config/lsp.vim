if has('job') && has('channel')
  " vim-lsp has no per-severity presentation filters. Prefer errors in the
  " sign column and, within each server, virtual text on a shared line.
  let g:lsp_diagnostics_signs_priority_map = {
        \ 'LspError': 13, 'LspWarning': 12,
        \ 'LspInformation': 11, 'LspHint': 10,
        \ }
  let g:lsp_diagnostics_virtual_text_tidy = 1
  nnoremap <silent> [d :LspPreviousDiagnostic<CR>
  nnoremap <silent> ]d :LspNextDiagnostic<CR>
  nnoremap <silent> [e :LspPreviousError<CR>
  nnoremap <silent> ]e :LspNextError<CR>
  nnoremap <silent> [w :LspPreviousWarning<CR>
  nnoremap <silent> ]w :LspNextWarning<CR>
  augroup portable_vim_lsp
    autocmd!
    autocmd User lsp_buffer_enabled call s:map_lsp_buffer()
    " Keep Markdown diagnostics disabled per buffer without affecting others.
    autocmd FileType markdown if exists(':LspDefinition') | call lsp#disable_diagnostics_for_buffer() | endif
  augroup END
endif
function! s:map_lsp_buffer() abort
  setlocal omnifunc=lsp#complete
  if &filetype ==# 'markdown'
    call lsp#disable_diagnostics_for_buffer()
  endif
  if !empty(filter(lsp#get_allowed_servers(), 'lsp#capabilities#has_folding_range_provider(v:val)'))
    setlocal foldmethod=expr foldexpr=lsp#ui#vim#folding#foldexpr()
  endif
  nnoremap <silent> <buffer> gd :LspDefinition<CR>
  nnoremap <silent> <buffer> gr :LspReferences<CR>
  nnoremap <silent> <buffer> K :LspHover<CR>
  nnoremap <silent> <buffer> <leader>cr :LspRename<CR>
  nnoremap <silent> <buffer> <leader>ca :LspCodeAction<CR>
  nnoremap <silent> <buffer> <leader>cf :LspDocumentFormat<CR>
endfunction

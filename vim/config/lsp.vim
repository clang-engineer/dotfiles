if has('job') && has('channel')
  nnoremap <silent> [d :LspPreviousDiagnostic<CR>
  nnoremap <silent> ]d :LspNextDiagnostic<CR>
  nnoremap <silent> [e :LspPreviousError<CR>
  nnoremap <silent> ]e :LspNextError<CR>
  nnoremap <silent> [w :LspPreviousWarning<CR>
  nnoremap <silent> ]w :LspNextWarning<CR>
  augroup portable_vim_lsp
    autocmd!
    autocmd User lsp_buffer_enabled call s:map_lsp_buffer()
  augroup END
endif
function! s:map_lsp_buffer() abort
  setlocal omnifunc=lsp#complete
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

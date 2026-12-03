" Register after filetype detection; vim-plug may load the preview on that same event.
function! s:TogglePreview() abort
  if !exists(':MarkdownPreviewToggle')
    echoerr 'Markdown preview unavailable: run :PlugInstall on a supported Vim host'
    return
  endif
  MarkdownPreviewToggle
endfunction

augroup portable_vim_markdown_preview
  autocmd!
  autocmd FileType markdown nnoremap <buffer> <silent> <leader>mp :call <SID>TogglePreview()<CR>
augroup END

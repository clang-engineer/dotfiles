" Keep buffer tabs theme-derived, with a bold editor-colored active tab.
function! s:tabline_theme(palette) abort
  let inactive = airline#highlighter#get_highlight2(['Comment', 'fg'], ['TabLineFill', 'bg'])
  let active = airline#highlighter#get_highlight('Normal', 'bold')
  let a:palette.tabline = {
        \ 'airline_tab': inactive,
        \ 'airline_tabhid': inactive,
        \ 'airline_tabsel': active,
        \ 'airline_tabmod': active,
        \ 'airline_tabmod_unsel': inactive,
        \ 'airline_tabfill': airline#highlighter#get_highlight('TabLineFill'),
        \ 'airline_tablabel': airline#highlighter#get_highlight2(['Directory', 'fg'], ['TabLineFill', 'bg']),
        \ }
endfunction
let g:airline_theme_patch_func = expand('<SID>') . 'tabline_theme'

" Use Airline's label as a sidebar offset so overflow still fits the editor.
function! s:tabline() abort
  let width = getbufvar(winbufnr(1), '&filetype') ==# 'nerdtree' && winwidth(1) < &columns
        \ ? winwidth(1) : 0
  " Airline adds one space on each side; include the vertical split column.
  let label = width ? printf('%-*.*s', width - 1, width - 1, 'Explorer') : ''
  if label !=# g:airline#extensions#tabline#buffers_label
    let g:airline#extensions#tabline#buffers_label = label
    let g:airline#extensions#tabline#show_tab_type = width > 0
    call airline#extensions#tabline#buffers#invalidate()
  endif
  return airline#extensions#tabline#get()
endfunction

function! s:setup_tabline() abort
  let &tabline = '%!' . expand('<SID>') . 'tabline()'
  " Register after Airline's own toggle handler, which restores its tabline.
  autocmd portable_vim_layout User AirlineToggledOn let &tabline = '%!' . expand('<SID>') . 'tabline()'
endfunction

augroup portable_vim_layout
  autocmd!
  autocmd User AirlineAfterInit call s:setup_tabline()
  " Use a continuous divider beside the explorer, like Neovim's split glyph.
  autocmd FileType nerdtree setlocal fillchars=vert:│
augroup END

" Reuse the ASCII art from the Neovim dashboard in an empty Vim launch.
execute 'source' fnameescape(s:vim_root . '/startify-header.vim')
let g:startify_custom_header = 'startify#center(VimDashboardHeader())'
let g:startify_enable_special = 0
let g:startify_change_to_dir = 0
let g:startify_commands = [
      \ {'f': ['Find files', 'Files']},
      \ {'g': ['Find text', 'Rg']},
      \ {'t': ['File explorer', 'NERDTreeToggle']},
      \ {'n': ['New file', 'enew']},
      \ {'x': ['Quit', 'qa']},
      \ ]
let g:startify_lists = [
      \ {'type': 'commands', 'header': ['   Actions']},
      \ {'type': 'files', 'header': ['   Recent files']},
      \ ]
augroup portable_vim_startify
  autocmd!
  autocmd FileType startify setlocal nowrap
augroup END

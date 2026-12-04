" Prefer packaged artwork; local profiles use the shared data directory.
let s:art_root = fnamemodify(expand('<sfile>:p'), ':h:h:h') . '/dashboard'
function! s:art_files(root) abort
  return glob(escape(a:root, '*?[]{}$`\') . '/*.txt', 0, 1)
endfunction
let s:paths = s:art_files(s:art_root)
if getftype(s:art_root) !=# 'dir' || empty(s:paths)
  let s:shared = []
  if !empty($XDG_DATA_HOME)
    let s:shared = s:art_files($XDG_DATA_HOME . '/dotfiles/assets/dashboard')
  endif
  if empty(s:shared)
    let s:shared = s:art_files(expand('~/.local/share') . '/dotfiles/assets/dashboard')
  endif
  if !empty(s:shared)
    let s:paths = s:shared
  endif
endif
let s:landscape = []
let s:portrait = []
for s:path in s:paths
  if filereadable(s:path)
    let s:art = readfile(s:path)
    while !empty(s:art) && empty(s:art[-1])
      call remove(s:art, -1)
    endwhile
    if !empty(s:art)
      if fnamemodify(s:path, ':t:r') ==# 'longcat'
        call add(s:portrait, s:art)
      else
        call add(s:landscape, s:art)
      endif
    endif
  endif
endfor

function! VimDashboardHeader() abort
  let l:headers = &columns < &lines * 2 ? s:portrait + s:landscape : s:landscape + s:portrait
  let l:fits = []
  for l:art in l:headers
    if max(map(copy(l:art), 'strdisplaywidth(v:val)')) <= winwidth(0) - 2
      call add(l:fits, l:art)
    endif
  endfor
  return empty(l:fits) ? ['Vim'] : l:fits[localtime() % len(l:fits)]
endfunction

" Show the shared dashboard artwork in an empty Vim launch.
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

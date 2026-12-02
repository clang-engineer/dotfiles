" Shared plain-text artwork; rendering stays independent from Neovim.
let s:asset_root = fnamemodify(resolve(expand('<sfile>:p')), ':h:h') . '/dashboard'
if !isdirectory(s:asset_root)
  let s:asset_root = expand('~/.local/share/dotfiles/dashboard')
endif
let s:landscape = []
let s:portrait = []
for s:name in ['duo-cats', 'magic-cat', 'oh-bugger', 'mozz', 'longcat']
  let s:path = s:asset_root . '/' . s:name . '.txt'
  if filereadable(s:path)
    let s:art = filter(readfile(s:path), '!empty(v:val)')
    if !empty(s:art)
      if s:name ==# 'longcat'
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

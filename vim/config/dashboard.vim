" Plain-text artwork; xxh has its own remote-only collection.
let s:is_xxh = exists('$XXH_VIMRC') && !empty($XXH_VIMRC)
if s:is_xxh
  let s:asset_root = fnamemodify($XXH_VIMRC, ':p:h') . '/dashboard'
  let s:names = ['terminal-cat', 'space-cat']
else
  let s:asset_root = expand('~/.local/share/dotfiles/dashboard')
  let s:names = ['duo-cats', 'magic-cat', 'oh-bugger', 'mozz', 'longcat']
endif
let s:landscape = []
let s:portrait = []
for s:name in s:names
  let s:path = s:asset_root . '/' . s:name . '.txt'
  if filereadable(s:path)
    let s:art = readfile(s:path)
    if !s:is_xxh
      call filter(s:art, '!empty(v:val)')
    endif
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
  return empty(l:fits) ? [s:is_xxh ? 'Remote Vim' : 'Vim'] : l:fits[localtime() % len(l:fits)]
endfunction

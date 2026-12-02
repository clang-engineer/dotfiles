" Load plain-text artwork from the active Vim runtime.
let s:landscape = []
let s:portrait = []
for s:path in globpath(&runtimepath, 'dashboard/*.txt', 0, 1)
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

" Move the nearest split boundary in the arrow's direction.
function! windows#resize_split(direction) abort
  if a:direction ==# 'left' || a:direction ==# 'right'
    if winnr('l') == winnr() && winnr('h') == winnr()
      return
    endif
    let l:step = winnr('l') == winnr() ? -2 : 2
    execute 'vertical resize ' . printf('%+d', a:direction ==# 'right' ? l:step : -l:step)
  else
    if winnr('j') == winnr() && winnr('k') == winnr()
      return
    endif
    let l:step = winnr('j') == winnr() ? -2 : 2
    execute 'resize ' . printf('%+d', a:direction ==# 'down' ? l:step : -l:step)
  endif
endfunction

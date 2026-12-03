function! buffers#delete_buffer() abort
  if &modified
    echoerr 'Buffer has unsaved changes; save it before closing'
    return
  endif
  let target = bufnr('%')
  " Bbye preserves windows in this tab; move other-tab views out of its way.
  let other_windows = filter(win_findbuf(target), {_, id -> win_id2tabwin(id)[0] != tabpagenr()})
  if !empty(other_windows)
    let replacement = bufnr('#')
    if replacement == target || !buflisted(replacement)
      let candidates = filter(getbufinfo({'buflisted': 1}), {_, buffer -> buffer.bufnr != target})
      let replacement = empty(candidates) ? bufadd('') : candidates[0].bufnr
      if empty(candidates)
        call setbufvar(replacement, '&buflisted', 1)
        call setbufvar(replacement, '&bufhidden', 'wipe')
      endif
    endif
    for window in other_windows
      call win_execute(window, 'buffer ' . replacement)
    endfor
  endif
  execute 'Bdelete ' . target
endfunction

function! buffers#delete_other_buffers(hidden_only) abort
  let keep = bufnr('%')
  let replacement = keep
  for buffer in getbufinfo({'buflisted': 1})
    if buffer.bufnr == keep || buffer.changed || getbufvar(buffer.bufnr, '&buftype') !=# ''
          \ || (a:hidden_only && !empty(buffer.windows))
      continue
    endif
    " An unlisted sidebar must not become the replacement in file windows.
    if !empty(buffer.windows) && !buflisted(replacement)
      let replacement = bufadd('')
      call setbufvar(replacement, '&buflisted', 1)
      call setbufvar(replacement, '&bufhidden', 'wipe')
    endif
    " Keep every split, including other tabs, displaying a retained buffer.
    for window in buffer.windows
      call win_execute(window, 'buffer ' . replacement)
    endfor
    if buflisted(buffer.bufnr)
      execute 'Bdelete ' . buffer.bufnr
    endif
  endfor
endfunction

" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-scrolling.vim
set nomore
new
setlocal buftype=nofile bufhidden=wipe noswapfile foldmethod=manual nowrap
call setline(1, map(range(1, 1000), {_, n -> printf('line %04d scrolling fixture', n)}))

function! s:check_scroll(start, command) abort
  call cursor(a:start, 7)
  normal! zz
  let initial = winsaveview()
  let scroll = &l:scroll
  execute 'normal! ' . a:command
  let expected = winsaveview()
  call winrestview(initial)
  let &l:scroll = scroll
  execute 'normal ' . a:command
  " Wait for the destination, not an exact timer deadline on a busy machine.
  let attempts = 0
  while winsaveview() !=# expected && attempts < 200
    sleep 10m
    let attempts += 1
  endwhile
  " Let Smoothie's final timer tick release its previous target.
  sleep 20m
  call assert_equal(expected, winsaveview(), 'Native destination: ' . string(a:command))
  let &l:scroll = scroll
endfunction

try
  for command in ["\<C-D>", "\<C-U>", "\<C-F>", "\<C-B>",
        \ "3\<C-D>", "3\<C-U>", "2\<C-F>", "2\<C-B>", 'zt', 'zb', 'zz']
    call s:check_scroll(200, command)
  endfor
  call s:check_scroll(1, "\<C-U>")
  call s:check_scroll(995, "\<C-D>")

  if exists('+smoothscroll')
    call setline(1, repeat('wrapped text ', &columns))
    setlocal wrap scrolloff=0
    normal! gg0zt
    execute "normal! \<C-E>"
    call assert_equal(1, line('w0'), 'Scrolling a wrapped row keeps the first file line visible')
    call assert_true(winsaveview().skipcol > 0, 'Wrapped rows scroll without jumping a whole file line')
  endif
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
endtry

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim scrolling tests passed'], '/dev/stdout')
qa!

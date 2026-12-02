" Run in a terminal after chezmoi apply and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -S tests/vim-explorer-git.vim
set nomore
let s:directory = tempname()
let s:root = s:directory . '/git project'
let s:long = repeat('긴이름-', 8) . '.txt'
let s:modified = ['modified.txt', s:long] + map(range(1, 9), 'repeat("overflow-", 8) . v:val . ".txt"')
call mkdir(s:root . '/nested', 'p')
for s:name in s:modified + ['staged.txt', 'clean.txt', 'nested/changed.txt']
  call writefile(['original'], s:root . '/' . s:name)
endfor
for s:command in ['init -q', 'add .', '-c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false commit -qm fixture']
  call system('git -C ' . shellescape(s:root) . ' ' . s:command)
  call assert_equal(0, v:shell_error, 'Prepare isolated Git fixture')
endfor
for s:name in s:modified + ['staged.txt', 'nested/changed.txt']
  call writefile(['changed'], s:root . '/' . s:name)
endfor
call system('git -C ' . shellescape(s:root) . ' add staged.txt')
call assert_equal(0, v:shell_error)
call writefile(['new'], s:root . '/untracked.txt')

function! s:file_line(name) abort
  return get(filter(range(1, line('$')), 'stridx(getline(v:val), a:name) >= 0'), 0, 0)
endfunction

function! s:assert_status(name, glyph, color) abort
  let l:line = s:file_line(a:name)
  call assert_true(l:line > 0, 'The changed file remains visible: ' . a:name)
  if !l:line
    return
  endif
  call cursor(l:line, 1)
  call assert_equal(resolve(s:root . '/' . a:name), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'Moving or concealing decorations preserves the full path')
  normal! gg0zt
  redraw!
  let l:position = win_screenpos(0)
  let l:row = l:position[0] + l:line - line('w0')
  let l:column = l:position[1] + winwidth(0) - 2
  call assert_equal(a:glyph, nr2char(screenchar(l:row, l:column)), 'The status is fixed to the right edge: ' . a:name)
  call assert_equal(' ', nr2char(screenchar(l:row, l:column + 1)), 'The right edge has Snacks padding')
  let l:byte = stridx(getline(l:line), a:name) + 1
  let l:color = synIDattr(synIDtrans(synID(l:line, l:byte, 1)), 'fg', 'gui')
  call assert_equal(a:color, l:color, 'The filename has its Git-status color: ' . a:name)
  let l:status_byte = strlen(getline(l:line)) - strlen(a:glyph)
  call assert_equal(a:color, synIDattr(synIDtrans(synID(l:line, l:status_byte, 1)), 'fg', 'gui'),
        \ 'The filename and status use the same semantic color')
endfunction

try
  if !empty(v:errors)
    throw 'Git fixture setup failed'
  endif
  " Exercise Vim-native fallback colors, not Neovim-only diagnostic groups.
  highlight clear DiagnosticWarn
  highlight clear DiagnosticHint
  highlight WarningMsg guifg=#e0af68 ctermfg=179
  highlight Directory guifg=#7dcfff ctermfg=117
  doautocmd ColorScheme
  execute 'NERDTreeToggle ' . fnameescape(s:root)
  let s:tree = win_getid()
  let s:attempt = 0
  while !search('○ $', 'nw') && s:attempt < 100
    sleep 20m
    let s:attempt += 1
  endwhile
  for s:name in s:modified
    call s:assert_status(s:name, '○', '#e0af68')
  endfor
  call s:assert_status('staged.txt', '●', '#7dcfff')
  call s:assert_status('untracked.txt', '?', synIDattr(synIDtrans(hlID('NonText')), 'fg', 'gui'))
  call s:assert_status('nested/', '○', '#e0af68')

  vertical resize 22
  wincmd p
  wincmd p
  call s:assert_status(s:long, '○', '#e0af68')
  vertical resize 42
  wincmd p
  wincmd p
  call s:assert_status('modified.txt', '○', '#e0af68')

  highlight DiagnosticWarn guifg=#ff9e64 ctermfg=215
  highlight DiagnosticHint guifg=#73daca ctermfg=115
  doautocmd ColorScheme
  call s:assert_status('modified.txt', '○', '#ff9e64')
  call s:assert_status('staged.txt', '●', '#73daca')

  " A concealed long name must still open its real file, not a display label.
  call cursor(s:file_line(s:long), 1)
  normal l
  call assert_equal(resolve(s:root . '/' . s:long), expand('%:p'))
  call assert_equal(['changed'], getline(1, '$'))
  call assert_equal('', v:errmsg, 'Rendering, resizing, and opening remain error-free')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  silent! NERDTreeClose
  call delete(s:directory, 'rf')
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim explorer Git appearance tests passed'], '/dev/stdout')
qa!

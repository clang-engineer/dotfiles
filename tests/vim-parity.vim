" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-parity.vim
set nomore
let s:directory = tempname()
call mkdir(s:directory . '/_posts', 'p')
try
  for [s:name, s:type] in [
        \ ['dot_zshrc', 'zsh'], ['dot_bashrc', 'bash'], ['dot_bash_profile', 'bash'],
        \ ['dot_gitconfig', 'gitconfig'], ['dot_tmux.conf', 'tmux'],
        \ ['dot_tmux.conf.local.tmpl', 'tmux'],
        \ ]
    execute 'edit ' . fnameescape(s:directory . '/' . s:name)
    call assert_equal(s:type, &filetype, s:name . ' filetype')
  endfor
  let s:post = s:directory . '/_posts/new.md'
  execute 'edit ' . fnameescape(s:post)
  call assert_equal('---', getline(1))
  call assert_equal('---', getline(10))
  call assert_match('^date        : \d\{4}-\d\d-\d\d .* +0900$', getline(4))
  call assert_equal(matchstr(getline(4), '\d\{4}-.*'), matchstr(getline(5), '\d\{4}-.*'))
  call setline(5, 'updated     : 2000-01-01 00:00:00 +0900')
  write
  call assert_match('^updated     : \d\{4}-\d\d-\d\d .* +0900$', readfile(s:post)[4])
  call assert_notequal('updated     : 2000-01-01 00:00:00 +0900', readfile(s:post)[4])
  call writefile(['already written'], s:directory . '/_posts/existing.md')
  execute 'edit ' . fnameescape(s:directory . '/_posts/existing.md')
  call assert_equal(['already written'], getline(1, '$'), 'populated post stays untouched')
  execute 'edit ' . fnameescape(s:directory . '/plain.md')
  call assert_equal([''], getline(1, '$'), 'non-post stays empty')
  if has('iconv')
    let s:korean = s:directory . '/korean.txt'
    call writefile([iconv('한글', 'utf-8', 'cp949')], s:korean, 'b')
    execute 'edit ' . fnameescape(s:korean)
    call assert_equal('cp949', &fileencoding, 'legacy Korean text detected as CP949')
    call assert_equal('한글', getline(1), 'legacy Korean text decoded')
  endif
  if has('job') && has('channel')
    enew!
    setfiletype markdown
    call assert_equal(0, get(b:, 'lsp_diagnostics_enabled', 1), 'Markdown diagnostics disabled')
    enew!
    setfiletype text
    call assert_equal(1, get(b:, 'lsp_diagnostics_enabled', 1), 'other buffers retain diagnostics')
  endif
  set clipboard=
  enew!
  call setline(1, ['first word', 'second word', 'third word'])
  let @" = 'last yank'
  normal gg0dw
  call assert_equal('last yank', @", 'normal delete preserves last yank')
  call assert_equal('word', getline(1), 'delete still removes text')
  normal 2dd
  call assert_equal(['third word'], getline(1, '$'), 'counted dd remains linewise')
  call assert_equal('last yank', @", 'counted delete preserves last yank')
  normal gg0"adw
  call assert_equal('third ', @a, 'explicit register still receives deleted text')
  let @" = 'last yank'
  call setline(1, ['visual', 'second'])
  normal ggVd
  call assert_equal(['second'], getline(1, '$'), 'visual delete remains operative')
  call assert_equal('last yank', @", 'visual delete preserves last yank')
  call setline(1, 'first word')
  execute "normal gg0cwchanged\<Esc>"
  call assert_equal('changed word', getline(1), 'change still inserts replacement')
  call assert_equal('last yank', @", 'change preserves last yank')
  call setline(1, 'first word')
  execute "normal gg0sX\<Esc>"
  call assert_equal('Xirst word', getline(1), 'substitute still inserts replacement')
  call assert_equal('last yank', @", 'substitute preserves last yank')
  call setline(1, 'old text')
  normal gg0vllp
  call assert_equal('last yank text', getline(1), 'visual paste replaces selection')
  call assert_equal('last yank', @", 'visual paste preserves last yank')
  call setline(1, 'old text')
  let @a = 'named'
  normal gg0vll"ap
  call assert_equal('named text', getline(1), 'visual paste honors explicit register')
  call assert_equal('last yank', @", 'explicit visual paste preserves last yank')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  call delete(s:directory, 'rf')
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim parity behavior tests passed'], '/dev/stdout')
qa!

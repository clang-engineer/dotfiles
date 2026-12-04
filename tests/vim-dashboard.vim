" Run with vim -Nu NONE -i NONE -n -es -S tests/vim-dashboard.vim.
set nomore
let s:loader = expand('<sfile>:p:h:h') . '/chezmoi/dot_vim/config/plugins/startify.vim'
let s:tmp = tempname()
let s:home = $HOME
let s:xdg = $XDG_DATA_HOME
try
  let $HOME = s:tmp . '/home'
  let $XDG_DATA_HOME = s:tmp . '/xdg'
  let s:profile = $HOME . '/.vim'
  let s:shared = $HOME . '/.local/share/dotfiles/assets/dashboard'
  let s:custom = $XDG_DATA_HOME . '/dotfiles/assets/dashboard'
  let s:package = s:tmp . '/package'
  for s:dir in [s:profile . '/config/plugins', s:shared, s:custom, s:package . '/config/plugins', s:package . '/dashboard']
    call mkdir(s:dir, 'p')
  endfor
  for s:dir in [s:profile, s:package]
    call writefile(readfile(s:loader, 'b'), s:dir . '/config/plugins/startify.vim', 'b')
  endfor
  call writefile(['shared'], s:shared . '/art.txt')
  call writefile(['custom'], s:custom . '/art.txt')
  call writefile(['remote'], s:package . '/dashboard/art.txt')
  execute 'source ' . fnameescape(s:profile . '/config/plugins/startify.vim')
  call assert_equal(['custom'], VimDashboardHeader(), 'XDG data takes precedence locally')
  call delete(s:custom . '/art.txt')
  execute 'source ' . fnameescape(s:profile . '/config/plugins/startify.vim')
  call assert_equal(['shared'], VimDashboardHeader(), 'Default data path fallback without a dashboard link')
  execute 'source ' . fnameescape(s:package . '/config/plugins/startify.vim')
  call assert_equal(['remote'], VimDashboardHeader(), 'Packaged artwork wins over shared artwork')
  call delete(s:shared . '/art.txt')
  execute 'source ' . fnameescape(s:profile . '/config/plugins/startify.vim')
  call assert_equal(['Vim'], VimDashboardHeader(), 'No assets uses plain header')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  let $HOME = s:home
  let $XDG_DATA_HOME = s:xdg
  call delete(s:tmp, 'rf')
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim dashboard asset selection passed'], '/dev/stdout')
qa!

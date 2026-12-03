" Use the real vim-plug downloaded by chezmoi, not a stub:
" VIM_PLUG="$HOME/.vim/autoload/plug.vim" vim -N -u NONE -i NONE -n -es -S tests/vim-bootstrap.vim
" Set VIM_PROFILE to a staged vim/ directory to exercise the xxh payload.
set nomore
let s:source = empty($VIM_PROFILE) ? expand('<sfile>:p:h:h') . '/chezmoi/dot_vim' : $VIM_PROFILE
let s:manager = empty($VIM_PLUG) ? expand('~/.vim/autoload/plug.vim') : $VIM_PLUG
let s:directory = tempname()
let s:profile = s:directory . '/home/.vim'
let s:home = $HOME
try
  call assert_true(filereadable(s:manager), 'A real vim-plug installation is required')
  if !empty(v:errors)
    throw 'Missing vim-plug'
  endif
  call mkdir(s:profile . '/autoload', 'p')
  call mkdir(s:profile . '/config', 'p')
  call writefile(readfile(s:manager, 'b'), s:profile . '/autoload/plug.vim', 'b')
  call writefile(readfile(s:source . '/vimrc', 'b'), s:profile . '/vimrc', 'b')
  for s:file in glob(s:source . '/config/**/*.vim', 0, 1)
        \ + glob(s:source . '/autoload/**/*.vim', 0, 1)
    let s:target = s:profile . strpart(s:file, strlen(s:source))
    call mkdir(fnamemodify(s:target, ':h'), 'p')
    call writefile(readfile(s:file, 'b'), s:target, 'b')
  endfor
  let $HOME = s:directory . '/home'
  let v:errmsg = ''
  execute 'source ' . fnameescape(s:profile . '/vimrc')
  call assert_equal('', v:errmsg, 'A fresh profile must start without missing-plugin errors')
  call assert_match('getqflist', maparg('<leader>xq', 'n'), 'Native config is loaded')
  call assert_match('fzf_ext#pick', maparg('<leader>ff', 'n'), 'Plugin config is loaded')
  call assert_match('NERDTreeToggle', maparg('<leader>e', 'n'), 'Explorer mapping survives missing dependencies')
  call assert_true(exists('g:which_key_map'), 'WhichKey descriptions are loaded')
  call assert_equal('H', g:NERDTreeMapToggleHidden, 'Pre-load options are configured')
  call assert_equal(1, nerdtree_ext#search#refresh(), 'Native autoload resolves the extension')
  call assert_true(exists('*VimDashboardHeader'), 'Startify header is registered')
  setfiletype markdown
  call assert_equal('', v:errmsg, 'Markdown opens before LSP plugins are installed')

  " Exercise :PlugInstall against a local Git repository, without network access.
  let s:origin = s:directory . '/bootstrap-fixture'
  call mkdir(s:origin, 'p')
  call writefile(['A plugin installed into an initially empty profile.'], s:origin . '/README')
  for s:command in [
        \ 'git init -q ' . shellescape(s:origin),
        \ 'git -C ' . shellescape(s:origin) . ' add README',
        \ 'git -C ' . shellescape(s:origin) . ' -c user.name=Fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false commit -qm fixture',
        \ ]
    call system(s:command)
    call assert_equal(0, v:shell_error, 'Prepare isolated Git fixture: ' . s:command)
  endfor
  if !empty(v:errors)
    throw 'Bootstrap setup failed'
  endif
  execute 'Plug ' . string('file://' . s:origin)
  PlugInstall --sync bootstrap-fixture
  let s:installed = s:profile . '/plugged/bootstrap-fixture'
  call assert_true(isdirectory(s:installed . '/.git'), 'PlugInstall clones into the fresh profile')
  call assert_equal(readfile(s:origin . '/README'), readfile(s:installed . '/README'))
  call system('git -C ' . shellescape(s:installed) . ' diff --exit-code HEAD -- README')
  call assert_equal(0, v:shell_error, 'The installed plugin contains the committed checkout')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  let $HOME = s:home
  call delete(s:directory, 'rf')
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Fresh Vim profile and PlugInstall passed'], '/dev/stdout')
qa!

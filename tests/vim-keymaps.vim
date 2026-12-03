" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es README.md -S tests/vim-keymaps.vim
set nomore
let s:directory = tempname()
call mkdir(s:directory, 'p')
call writefile(['one', 'two', 'three', 'four'], s:directory . '/sample.txt')
try
  execute 'edit ' . fnameescape(s:directory . '/sample.txt')
  call cursor(1, 1)
  execute "normal 2\<A-j>"
  call assert_equal(['two', 'three', 'one', 'four'], getline(1, '$'), 'Counted Alt+j moves one line past two others')
  execute "normal 2\<A-k>"
  call assert_equal(['one', 'two', 'three', 'four'], getline(1, '$'), 'Counted Alt+k moves the line back')
  execute "normal Vj\<A-j>"
  call assert_equal(['three', 'one', 'two', 'four'], getline(1, '$'), 'Visual Alt+j moves both selected lines')
  execute "normal \<Esc>"
  call setloclist(0, [{'bufnr': bufnr('%'), 'lnum': 1, 'text': 'sample'}])
  call feedkeys("\<Space>xl", 'xt')
  call assert_notequal(0, getloclist(0, {'winid': 0}).winid, 'Space xl opens the location list')
  call feedkeys("\<Space>xl", 'xt')
  call assert_equal(0, getloclist(0, {'winid': 0}).winid, 'Space xl closes the location list')
  " The tree keys have distinct actions: hidden paths, ignored paths, and filters.
  execute 'NERDTreeToggle ' . fnameescape(s:directory)
  call assert_equal('nerdtree', &filetype)
  normal I
  call assert_equal(1, get(b:, 'snacks_show_ignored', 0), 'I toggles ignored paths')
  normal f
  call assert_equal(0, b:NERDTree.ui.isIgnoreFilterEnabled(), 'f toggles NERDTree filters')
  normal F
  call assert_equal(0, b:NERDTree.ui.getShowFiles(), 'F toggles files')
  normal H
  call assert_equal(1, b:NERDTree.ui.getShowHidden(), 'H toggles hidden paths')
  normal F
  call assert_equal(1, b:NERDTree.ui.getShowFiles(), 'files are visible for open test')
  call writefile(['new'], s:directory . '/new.txt')
  normal u
  call assert_match('new.txt', join(getline(1, '$'), "\n"), 'u refreshes newly created files')
  call search('sample.txt', 'w')
  let s:tree = win_getid()
  normal o
  call assert_equal('sample.txt', expand('%:t'), 'o opens a file in the editor')
  call assert_notequal(s:tree, win_getid(), 'o never replaces the explorer window')
  call assert_equal('nerdtree', getbufvar(winbufnr(s:tree), '&filetype'), 'the explorer stays open')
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
call writefile(['Vim mapping behavior tests passed'], '/dev/stdout')
qa!

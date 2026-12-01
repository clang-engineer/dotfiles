" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-folding.vim
set nomore
let s:file = tempname() . '.txt'
call writefile(['root', '  child', '    leaf one', '    leaf two', '  sibling', 'end'], s:file)

try
  execute 'edit ' . fnameescape(s:file)
  setlocal shiftwidth=2
  call assert_equal(-1, foldclosed(3), 'Files start with folds open')
  call cursor(3, 1)
  normal! zc
  call assert_equal(3, foldclosed(3), 'zc closes the inner indentation fold')
  call assert_equal(4, foldclosedend(3), 'The inner fold includes both leaf lines')
  normal! zo
  call assert_equal(-1, foldclosed(3), 'zo opens the current fold')
  normal! za
  call assert_equal(3, foldclosed(3), 'za closes an open fold')
  normal! za
  call assert_equal(-1, foldclosed(3), 'za opens a closed fold')
  normal! zM
  call assert_equal(2, foldclosed(3), 'zM closes the outer fold as well')
  call assert_equal(5, foldclosedend(3), 'The outer fold includes its sibling')
  normal! zR
  call assert_equal(-1, foldclosed(2), 'zR opens the outer fold')
  call assert_equal(-1, foldclosed(3), 'zR opens the inner fold')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  call delete(s:file)
endtry

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim folding tests passed'], '/dev/stdout')
qa!

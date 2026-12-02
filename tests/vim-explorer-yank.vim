" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-explorer-yank.vim
set nomore
let s:directory = tempname()
let s:root = s:directory . '/project with spaces'
call mkdir(s:root . '/nested', 'p')
call writefile(['content'], s:root . '/nested/한글 file.txt')
let s:old_clipboard = &clipboard
let s:old_plus = has('clipboard') ? getreg('+') : ''
try
  execute 'NERDTreeToggle ' . fnameescape(s:root)
  let s:tree = win_getid()
  call b:NERDTree.root.openRecursively()
  call b:NERDTree.render()
  call search('한글 file.txt', 'w')
  call assert_match('한글 file.txt', join(getline(1, '$'), "\n"), 'The nested file is visible')
  call writefile(['copy cursor: ' . string([line('.'), getline('.'), maparg('y', 'n'), &filetype])], '/dev/stdout')
  call assert_equal(resolve(s:root . '/nested/한글 file.txt'), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'The cursor selects the file before copying')
  let s:file = resolve(s:root . '/nested/한글 file.txt')
  set clipboard=
  normal y
  call assert_equal(s:file, getreg('"'), 'y copies the absolute file path')
  call assert_equal('V', getregtype('"'), 'The copied path pastes as its own line')
  call assert_equal(s:tree, win_getid(), 'Copying a path does not leave the explorer')
  normal Y
  call assert_equal('nested/한글 file.txt', getreg('"'), 'Y uses the tree root, not the process cwd')
  normal gy
  call assert_equal('한글 file.txt', getreg('"'), 'gy copies only the filename')
  execute 'normal "ay'
  call assert_equal(s:file, getreg('a'), 'An explicit register receives the path')
  call search('nested/', 'w')
  normal Y
  call assert_equal('nested', getreg('"'), 'Directory paths can be copied')
  call b:NERDTree.root.putCursorHere(0, 0)
  normal Y
  call assert_equal('.', getreg('"'), 'The tree root has a meaningful relative path')
  if has('clipboard')
    set clipboard=unnamedplus
    call search('한글 file.txt', 'w')
    normal y
    call assert_equal(s:file, getreg('+'), 'The local default register copies to the system clipboard')
  endif
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  silent! NERDTreeClose
  let &clipboard = s:old_clipboard
  if has('clipboard')
    call setreg('+', s:old_plus)
  endif
  call delete(s:directory, 'rf')
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim explorer path-copy tests passed'], '/dev/stdout')
qa!

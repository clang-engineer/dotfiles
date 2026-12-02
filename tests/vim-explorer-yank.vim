" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-explorer-yank.vim
set nomore
let s:directory = tempname()
let s:root = s:directory . '/project with spaces'
call mkdir(s:root . '/nested', 'p')
call writefile(['content'], s:root . '/nested/한글 file.txt')
let s:old_clipboard = &clipboard
let s:old_plus = has('clipboard') ? getreg('+') : ''
let s:old_plus_type = has('clipboard') ? getregtype('+') : ''

function! s:copy(choice, ...) abort
  execute 'normal "' . (a:0 ? a:1 : '"') . 'Y'
  let l:menus = filter(map(popup_list(), {_, id -> getbufline(winbufnr(id), 1, '$')}),
        \ {_, lines -> !empty(lines) && lines[0] ==# 'Absolute path'})
  call assert_equal(1, len(l:menus), 'Y opens a menu of path formats')
  call feedkeys(repeat('j', a:choice - 1) . "\<CR>", 'xt')
endfunction
function! s:notice_visible(text) abort
  return !empty(filter(popup_list(),
        \ {_, id -> join(getbufline(winbufnr(id), 1, '$'), ' ') =~# a:text}))
endfunction

try
  execute 'NERDTreeToggle ' . fnameescape(s:root)
  let s:tree = win_getid()
  call b:NERDTree.root.openRecursively()
  call b:NERDTree.render()
  call assert_match('한글 file.txt', join(getline(1, '$'), "\n"), 'The nested file is visible')
  call cursor(3, 1)
  call assert_equal(resolve(s:root . '/nested/한글 file.txt'), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'The cursor selects the file before copying')
  let s:file = resolve(s:root . '/nested/한글 file.txt')
  set clipboard=
  execute 'normal ""y'
  call assert_equal([s:file], getreg('"', 1, 1), 'y copies the absolute file path immediately')
  call assert_true(s:notice_visible('Copied absolute path to register'),
        \ 'y shows a temporary copy notification')
  call s:copy('1')
  call assert_equal([s:file], getreg('"', 1, 1), 'Choice 1 copies the absolute file path')
  call assert_equal('V', getregtype('"'), 'The copied path pastes as its own line')
  call assert_equal(s:tree, win_getid(), 'Copying a path does not leave the explorer')
  call s:copy('2')
  call assert_equal(['nested/한글 file.txt'], getreg('"', 1, 1), 'Choice 2 uses the tree root, not process cwd')
  call s:copy('3')
  call assert_equal(['한글 file.txt'], getreg('"', 1, 1), 'Choice 3 copies only the filename')
  call assert_true(s:notice_visible('Copied filename to register'),
        \ 'Menu selections also show a copy notification')
  execute 'normal ""Y'
  call feedkeys("\<Esc>", 'xt')
  call assert_equal(['한글 file.txt'], getreg('"', 1, 1), 'Cancelling the menu keeps the previous register')
  call s:copy('1', 'a')
  call assert_equal([s:file], getreg('a', 1, 1), 'An explicit register receives the path')
  call cursor(2, 1)
  call s:copy('2')
  call assert_equal(['nested'], getreg('"', 1, 1), 'Directory paths can be copied')
  call b:NERDTree.root.putCursorHere(0, 0)
  call s:copy('2')
  call assert_equal(['.'], getreg('"', 1, 1), 'The tree root has a meaningful relative path')
  if has('clipboard')
    set clipboard=unnamedplus
    call cursor(3, 1)
    execute 'normal ""y'
    call assert_equal([s:file], getreg('+', 1, 1), 'The local default register copies to the system clipboard')
  endif
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  silent! NERDTreeClose
  let &clipboard = s:old_clipboard
  if has('clipboard')
    call setreg('+', s:old_plus, s:old_plus_type)
  endif
  call delete(s:directory, 'rf')
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim explorer path-copy tests passed'], '/dev/stdout')
qa!

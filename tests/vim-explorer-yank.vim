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
function! s:notice_id(text) abort
  let l:popups = filter(popup_list(),
        \ {_, id -> join(getbufline(winbufnr(id), 1, '$'), ' ') =~# a:text})
  return empty(l:popups) ? 0 : l:popups[-1]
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
  let s:toast = s:notice_id('Copied absolute path to register')
  call assert_notequal(0, s:toast, 'y shows a temporary copy notification')
  if s:toast
    let s:position = popup_getpos(s:toast)
    call assert_equal(&columns - 1, s:position.col + s:position.width - 1,
          \ 'The copy notification is aligned to the top-right edge')
    call assert_equal(1, s:position.line, 'The notification appears at the top')
  endif
  execute 'normal ""y'
  let s:next_toast = s:notice_id('Copied absolute path to register')
  call assert_notequal(s:toast, s:next_toast, 'A second copy creates a new notification')
  if s:toast && s:next_toast
    let s:next_position = popup_getpos(s:next_toast)
    call assert_equal(s:position.line + s:position.height, s:next_position.line,
          \ 'Successive notifications stack downward without overlapping')
  endif
  call s:copy('1')
  call assert_equal([s:file], getreg('"', 1, 1), 'Choice 1 copies the absolute file path')
  call assert_equal('V', getregtype('"'), 'The copied path pastes as its own line')
  call assert_equal(s:tree, win_getid(), 'Copying a path does not leave the explorer')
  call s:copy('2')
  call assert_equal(['nested/한글 file.txt'], getreg('"', 1, 1), 'Choice 2 uses the tree root, not process cwd')
  call s:copy('3')
  call assert_equal(['한글 file.txt'], getreg('"', 1, 1), 'Choice 3 copies only the filename')
  call assert_notequal(0, s:notice_id('Copied filename to register'),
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

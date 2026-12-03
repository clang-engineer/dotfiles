" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-explorer-delete.vim
set nomore
let s:root = tempname()
call mkdir(s:root . '/nested', 'p')
call writefile(['keep'], s:root . '/nested/keep.txt')
call writefile(['untouched'], s:root . '/untouched.txt')

function! s:dialog_visible() abort
  return !empty(filter(map(popup_list(), {_, id -> getbufline(winbufnr(id), 1, '$')}),
        \ {_, lines -> !empty(lines) && lines[0] =~# '^Delete \(directory and all contents\|file\)?'}))
endfunction

try
  execute 'NERDTreeToggle ' . fnameescape(s:root)
  let s:tree = win_getid()
  call b:NERDTree.root.openRecursively()
  call b:NERDTree.render()
  call cursor(2, 1)
  call nerdtree#ui_glue#invokeKeyMap('d')
  call assert_true(s:dialog_visible(), 'd opens a visible deletion confirmation')
  call assert_true(isdirectory(s:root . '/nested'), 'Opening the dialog does not delete anything')
  call feedkeys('n', 'xt')
  call assert_true(isdirectory(s:root . '/nested'), 'Cancelling preserves the folder and its contents')
  call nerdtree#ui_glue#invokeKeyMap('d')
  call feedkeys("\<Esc>", 'xt')
  call assert_true(isdirectory(s:root . '/nested'), 'Escape also cancels deletion')
  call cursor(3, 1)
  call nerdtree#ui_glue#invokeKeyMap('d')
  call assert_true(s:dialog_visible(), 'd also confirms deletion of a selected file')
  call feedkeys('n', 'xt')
  call assert_true(filereadable(s:root . '/nested/keep.txt'), 'Cancelling preserves the file')
  call b:NERDTree.root.putCursorHere(0, 0)
  call nerdtree#ui_glue#invokeKeyMap('d')
  call assert_false(s:dialog_visible(), 'd cannot delete the explorer root')
  call assert_true(isdirectory(s:root), 'The explorer root is preserved')
  call cursor(2, 1)
  call nerdtree#ui_glue#invokeKeyMap('d')
  call feedkeys('y', 'xt')
  call assert_false(isdirectory(s:root . '/nested'), 'Confirming deletes a nonempty folder recursively')
  call assert_true(filereadable(s:root . '/untouched.txt'), 'Other files remain')
  call assert_equal(resolve(s:root), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'The cursor returns to the deleted directory parent')
  call assert_equal(s:tree, win_getid(), 'The explorer stays focused after deletion')
  call search('untouched.txt', 'w')
  call nerdtree#ui_glue#invokeKeyMap('d')
  call assert_true(s:dialog_visible(), 'd confirms a file before deletion')
  call feedkeys('y', 'xt')
  call assert_false(filereadable(s:root . '/untouched.txt'), 'Confirming deletes only the selected file')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  silent! NERDTreeClose
  call delete(s:root, 'rf')
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim explorer directory deletion tests passed'], '/dev/stdout')
qa!

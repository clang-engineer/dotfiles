" Run in a terminal after chezmoi apply and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -S tests/vim-explorer-heading.vim
set nomore
let s:directory = tempname()
let s:root = s:directory . '/' . repeat('parent-', 8) . '/project 한글'
call mkdir(s:root . '/nested project', 'p')
let s:root = resolve(s:root)
call writefile(['selected file'], s:root . '/selected.txt')

function! s:assert_heading(name) abort
  normal! gg0zt
  redraw!
  let position = win_screenpos(0)
  let text = ''
  let column = 0
  while column < winwidth(0)
    let character = screenstring(position[0], position[1] + column)
    let text .= character
    let column += max([1, strdisplaywidth(character)])
  endwhile
  call assert_equal(a:name, trim(text), 'The visible heading is the root folder name')
endfunction

try
  execute 'NERDTreeToggle ' . fnameescape(s:root)
  call s:assert_heading('project 한글')
  normal H
  call s:assert_heading('project 한글')

  call search('\Vnested project/', 'w')
  normal .
  call s:assert_heading('nested project')
  execute "normal \<BS>"
  call s:assert_heading('project 한글')
  call assert_equal(s:root, b:NERDTree.root.path.str(), 'Root navigation retains the full path')

  call search('\Vselected.txt', 'w')
  normal l
  call assert_equal(s:root . '/selected.txt', expand('%:p'), 'Opening a file uses the full path')
  call assert_equal(['selected file'], getline(1, '$'))

  NERDTreeClose
  NERDTreeToggle
  call s:assert_heading('project 한글')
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
call writefile(['Vim explorer heading tests passed'], '/dev/stdout')
qa!

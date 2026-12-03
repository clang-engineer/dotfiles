" Run in a terminal after chezmoi apply and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -S tests/vim-explorer-focus.vim
set nomore
let s:root = tempname()
call mkdir(s:root . '/nested', 'p')
call writefile(['selected'], s:root . '/nested/selected.txt')
call writefile(['other'], s:root . '/other.txt')
execute 'NERDTreeToggle ' . fnameescape(s:root)
let s:tree = win_getid()

function! s:finish() abort
  silent! NERDTreeClose
  call delete(s:root, 'rf')
  if !empty(v:errors)
    call writefile(v:errors, '/dev/stderr')
    cquit
  endif
  call writefile(['Vim explorer focus tests passed'], '/dev/stdout')
  qa!
endfunction

function! s:check_escape_return(timer) abort
  call assert_equal(s:tree, win_getid(), 'Second Escape returns the cursor to the explorer')
  call assert_equal('other', get(b:, 'snacks_search_query', ''), 'Escape applies the edited query')
  call assert_equal(resolve(s:root . '/other.txt'), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'Changing the query moves the cursor to the matching file')
  call s:finish()
endfunction

function! s:check_escape(timer) abort
  call assert_equal('prompt', &buftype, 'First Escape stays in the search input')
  call assert_equal('n', mode(), 'First Escape leaves insert mode')
  call feedkeys("\<Esc>", 't')
  call timer_start(100, function('s:check_escape_return'))
endfunction

function! s:check_tree(timer) abort
  call assert_equal(s:tree, win_getid(), 'Enter returns the cursor to the explorer')
  call assert_equal(resolve(s:root . '/nested/selected.txt'), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'The matching node is selected after a live filter')
  call feedkeys("/\<C-u>other\<Esc>", 't')
  call timer_start(250, function('s:check_escape'))
endfunction

function! s:check_input(timer) abort
  call assert_equal('prompt', &buftype, '/ places the real cursor in the search input')
  call assert_notequal(s:tree, win_getid(), 'Input has its own focused window')
  call assert_equal(' Explorer   sele', getline(1), 'The prompt shows the typed query')
  call assert_equal('sele', getbufvar(winbufnr(s:tree), 'snacks_search_query'),
        \ 'Typing filters the tree before Enter')
  call feedkeys("cted\<CR>", 't')
  call timer_start(250, function('s:check_tree'))
endfunction

call feedkeys('/sele', 't')
call timer_start(250, function('s:check_input'))

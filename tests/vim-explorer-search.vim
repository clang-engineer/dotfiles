" Run in a terminal after chezmoi apply and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -S tests/vim-explorer-search.vim
set nomore
let s:directory = tempname()
let s:root = s:directory . '/search project'
call mkdir(s:root . '/nested', 'p')
call writefile(['selected'], s:root . '/nested/selected.txt')
call writefile(['second'], s:root . '/nested/selectedz.txt')
call writefile(['other'], s:root . '/other.txt')
call writefile(['unicode'], s:root . '/한글.txt')
call writefile(['secret'], s:root . '/.secret.txt')
call writefile(['ignored.txt'], s:root . '/.gitignore')
call writefile(['ignored'], s:root . '/ignored.txt')
call system('git -C ' . shellescape(s:root) . ' init -q')

function! s:tree_text() abort
  return join(getline(1, '$'), "\n")
endfunction

try
  execute 'NERDTreeToggle ' . fnameescape(s:root)
  let s:tree = win_getid()
  call assert_equal('nerdtree', &filetype, 'The explorer starts with the cursor in its file list')
  if exists('*popup_list')
    let s:bar = popup_list()[-1]
    call assert_match('Explorer  ', join(getbufline(winbufnr(s:bar), 1, '$'), ''),
          \ 'The search field is visible before pressing /')
    call assert_equal(win_screenpos(0)[0] - 1, popup_getpos(s:bar).line,
          \ 'The search field sits above the root instead of covering it')
  endif
  call feedkeys("/selected\<CR>", 'xt')
  call assert_equal('selected', b:snacks_search_query, '/ types into the explorer search field')
  call assert_match('nested/', s:tree_text(), 'The matching parent is expanded')
  call assert_match('selected.txt', s:tree_text(), 'A nested match is visible')
  call assert_notmatch('other.txt', s:tree_text(), 'Unmatched files are filtered')
  if exists('*screenpos')
    redraw!
    let s:match_line = search('\Vselected.txt', 'nw')
    let s:match_pos = screenpos(s:tree, s:match_line, match(getline(s:match_line), 'selected') + 1)
    let s:match_attr = screenattr(s:match_pos.row, s:match_pos.col)
    let s:suffix_attr = screenattr(s:match_pos.row, s:match_pos.col + strlen('selected'))
    call assert_notequal(s:suffix_attr, s:match_attr, 'Matching filename text has a distinct visible highlight')
  endif
  if exists('*popup_list')
    let s:bar = popup_list()[-1]
    call assert_match(' selected', join(getbufline(winbufnr(s:bar), 1, '$'), ''),
          \ 'The saved query remains visible above the explorer')
  endif
  call assert_equal(s:tree, win_getid(), 'Filtering keeps the explorer focused')
  call assert_equal(resolve(s:root . '/nested/selected.txt'), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'Filtering selects the matching file, not its old numeric line')
  call feedkeys("/\<C-u>nested selected\<CR>", 'xt')
  call assert_match('selected.txt', s:tree_text(), 'Separate terms match the root-relative path')
  call assert_notmatch('other.txt', s:tree_text(), 'Every search term must match')
  call feedkeys("/\<C-u>Nested selected\<CR>", 'xt')
  call assert_notmatch('selected.txt', s:tree_text(), 'Uppercase search terms are case-sensitive')
  call feedkeys("/\<C-u>selected\<CR>", 'xt')
  call search('\Vselectedz.txt', 'w')
  call feedkeys("/z\<CR>", 'xt')
  call assert_equal(resolve(s:root . '/nested/selectedz.txt'), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'Refining the filter keeps the currently selected matching file')

  call feedkeys("/\<C-u>\<CR>", 'xt')
  call assert_equal('', b:snacks_search_query, 'Ctrl+U clears the filter')
  call assert_match('other.txt', s:tree_text(), 'Clearing restores other files')
  if exists('*screenpos')
    redraw!
    call assert_equal(screenattr(s:match_pos.row, s:match_pos.col + strlen('selected')),
          \ screenattr(s:match_pos.row, s:match_pos.col), 'Clearing removes the filename highlight')
  endif

  call feedkeys("/ignored\<CR>", 'xt')
  call assert_equal('ignored', b:snacks_search_query, '/ updates the existing search field')
  call assert_equal(s:tree, win_getid(), 'The explorer stays focused after a second query')
  call assert_equal(0, get(b:, 'snacks_search_active', 0), 'Enter leaves the search input')
  call assert_notmatch('ignored.txt', s:tree_text(), 'Git-ignored matches remain hidden')
  normal I
  call assert_equal(s:tree, win_getid(), 'I operates in the explorer window')
  call assert_equal(1, get(b:, 'snacks_show_ignored', 0), 'I toggles ignored files while filtered')
  call assert_match('ignored.txt', s:tree_text(), 'I reveals Git-ignored matches even while filtering')
  call assert_equal(resolve(s:root . '/ignored.txt'), g:NERDTreeFileNode.GetSelected().path.str(),
        \ 'Revealing ignored results selects the matching file')
  normal I
  call assert_notmatch('ignored.txt', s:tree_text(), 'I hides ignored matches again')

  call feedkeys("/\<C-u>secret\<CR>", 'xt')
  call assert_equal('secret', b:snacks_search_query, 'Replacing a query updates the field')
  call assert_notmatch('secret.txt', s:tree_text(), 'Dotfiles remain hidden until H')
  normal H
  call assert_match('secret.txt', s:tree_text(), 'H reveals matching dotfiles')
  call feedkeys("/\<C-u>\<CR>", 'xt')
  call assert_match('other.txt', s:tree_text(), 'Clearing after visibility toggles restores the tree')

  call feedkeys("/한글\<BS>\<CR>", 'xt')
  call assert_equal('한', b:snacks_search_query, 'Backspace deletes a Unicode character')
  call assert_match('한글.txt', s:tree_text(), 'Unicode filenames match the query')
  call feedkeys("/\<C-u>selected\<CR>", 'xt')
  call search('\Vnested/', 'w')
  normal .
  call assert_equal(resolve(s:root . '/nested'), b:NERDTree.root.path.str(), 'The matching directory becomes the root')
  call assert_match('selected.txt', s:tree_text(), 'The filter follows root navigation')
  call assert_notmatch('other.txt', s:tree_text(), 'Unmatched files remain hidden after root navigation')
  call feedkeys("/\<C-u>missing\<Esc>", 'xt')
  call assert_equal('prompt', &buftype, 'First Escape keeps the search input focused')
  call assert_equal('n', mode(), 'First Escape leaves insert mode')
  call assert_equal('missing', getbufvar(winbufnr(s:tree), 'snacks_search_query'),
        \ 'First Escape applies the latest query')
  call feedkeys('/', 'xt')
  call assert_equal(s:tree, win_getid(), 'Slash in Normal-mode input focuses the file list')
  call assert_equal('missing', b:snacks_search_query, 'Slash preserves the applied filter')
  call assert_notmatch('selected.txt', s:tree_text(), 'The filtered result remains applied')
  call feedkeys("/\<C-u>\<Esc>", 'xt')
  call assert_equal('prompt', &buftype, 'Clearing leaves the search input in Normal mode')
  call feedkeys("\<Esc>", 'xt')
  call assert_match('selected.txt', s:tree_text(), 'Clearing and leaving the query restores the tree')
  call assert_equal(s:tree, win_getid(), 'Second Escape returns the real cursor to the explorer')
  if exists('*popup_list')
    let s:bar = b:snacks_search_popup
    NERDTreeClose
    call assert_equal({}, popup_getpos(s:bar), 'Closing the sidebar also removes its search field')
    execute 'NERDTreeToggle ' . fnameescape(s:root)
    call assert_match('Explorer  ', join(getbufline(winbufnr(b:snacks_search_popup), 1, '$'), ''),
          \ 'Reopening the sidebar restores its search field')
  endif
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
call writefile(['Vim explorer search tests passed'], '/dev/stdout')
qa!

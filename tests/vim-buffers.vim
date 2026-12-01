" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-buffers.vim
set nomore
let s:directory = tempname()
call mkdir(s:directory, 'p')
execute 'cd ' . fnameescape(s:directory)
for s:name in ['alpha.txt', 'beta.txt', 'gamma.txt']
  call writefile([s:name], s:name)
endfor

function! s:reset() abort
  silent! NERDTreeClose
  tabonly!
  only!
  %bwipeout!
  enew
endfunction

function! s:open_files() abort
  edit alpha.txt
  let first = win_getid()
  vsplit beta.txt
  let second = win_getid()
  tabnew gamma.txt
  let third = win_getid()
  tabprevious
  call win_gotoid(first)
  return [first, second, third]
endfunction

function! s:cleanup(keys) abort
  let mapping = maparg('<leader>' . a:keys, 'n', 0, 1)
  let command = substitute(mapping.rhs, '<SID>', '<SNR>' . mapping.sid . '_', 'g')
  execute substitute(command, '^:\|<CR>$', '', 'g')
endfunction

try
  call s:reset()
  let s:windows = s:open_files()
  let s:keep = bufnr('%')
  call s:cleanup('bo')
  call assert_equal(s:windows[0], win_getid(), 'File cleanup preserves focus')
  call assert_equal(2, tabpagenr('$'), 'File cleanup preserves tabs')
  call assert_equal(0, buflisted('beta.txt'))
  call assert_equal(0, buflisted('gamma.txt'))
  for s:window in s:windows
    call assert_equal(s:keep, getwininfo(s:window)[0].bufnr,
          \ 'File cleanup preserves each split with the current file')
  endfor

  call s:reset()
  let s:windows = s:open_files()
  let s:dirty = bufadd('dirty.txt')
  call bufload(s:dirty)
  call setbufvar(s:dirty, '&buflisted', 1)
  call setbufline(s:dirty, 1, 'unsaved changes')
  let s:special = bufadd('special')
  call setbufvar(s:special, '&buflisted', 1)
  call setbufvar(s:special, '&buftype', 'nofile')
  NERDTree
  let s:tree_window = win_getid()
  let s:tree = bufnr('%')
  call s:cleanup('bo')
  call assert_equal(s:tree_window, win_getid(), 'Explorer cleanup preserves focus')
  call assert_equal(s:tree, bufnr('%'), 'Explorer remains in its original window')
  call assert_equal([s:tree_window], win_findbuf(s:tree), 'Explorer is never duplicated')
  call assert_equal(2, tabpagenr('$'), 'Explorer cleanup preserves tabs')
  call assert_equal(4, len(getwininfo()), 'Explorer cleanup preserves every split')
  for s:name in ['alpha.txt', 'beta.txt', 'gamma.txt']
    call assert_equal(0, buflisted(s:name), 'Explorer cleanup closes ' . s:name)
  endfor
  for s:window in s:windows
    let s:buffer = getwininfo(s:window)[0].bufnr
    call assert_equal('', bufname(s:buffer), 'File windows display an unnamed buffer')
    call assert_equal('', getbufvar(s:buffer, '&buftype'), 'File windows remain editable')
    call assert_equal(1, buflisted(s:buffer), 'The empty editor remains in the buffer list')
    call assert_equal([''], getbufline(s:buffer, 1, '$'), 'The replacement is empty')
  endfor
  call assert_equal(1, buflisted(s:dirty), 'Unsaved buffers survive cleanup')
  call assert_equal(['unsaved changes'], getbufline(s:dirty, 1, '$'))
  call assert_equal(1, buflisted(s:special), 'Special buffers survive cleanup')

  call s:reset()
  edit alpha.txt
  let s:editor = win_getid()
  let s:visible = bufnr('%')
  badd beta.txt
  NERDTree
  let s:tree_window = win_getid()
  let s:tree = bufnr('%')
  call s:cleanup('bi')
  call assert_equal(0, buflisted('beta.txt'), 'Hidden cleanup removes hidden files')
  call assert_equal(s:visible, getwininfo(s:editor)[0].bufnr, 'Hidden cleanup keeps visible files')
  call assert_equal(s:tree_window, win_getid(), 'Hidden cleanup preserves Explorer focus')
  call assert_equal([s:tree_window], win_findbuf(s:tree), 'Hidden cleanup does not duplicate Explorer')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  call delete(s:directory, 'rf')
endtry

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim buffer cleanup tests passed'], '/dev/stdout')
qa!

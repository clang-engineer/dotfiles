" Run after chezmoi apply --recursive ~/.vim and :PlugInstall (requires unzip):
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-buffers.vim
set nomore
let s:directory = tempname()
call mkdir(s:directory, 'p')
execute 'cd ' . fnameescape(s:directory)
for s:name in ['alpha.txt', 'beta.txt', 'gamma.txt']
  call writefile([s:name], s:name)
endfor
" A real stored ZIP containing inside.txt; no external archive writer is needed.
call writefile(0z504b030414000000000000002150e5e2dc850e0000000e0000000a000000696e736964652e7478746172636869766520656e7472790a504b0102140314000000000000002150e5e2dc850e0000000e0000000a0000000000000000000000800100000000696e736964652e747874504b0506000000000100010038000000360000000000, 'archive.jar')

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
  for s:key in ["\<CR>", 'l', 'o']
    call s:reset()
    edit archive.jar
    call assert_equal('nofile', &buftype, 'The archive opens in Vim ZIP browser')
    let s:editor = win_getid()
    let s:archive = bufnr('%')
    tabnew gamma.txt
    tabprevious
    NERDTree
    let s:tree_window = win_getid()
    call assert_true(search('\Vbeta.txt\m$', 'w') > 0, 'The file is present in Explorer')
    execute 'normal ' . s:key
    call assert_equal(s:editor, win_getid(), 'Opening from an archive reuses the editor')
    call assert_equal(2, winnr('$'), 'Opening from an archive never adds a horizontal split')
    call assert_equal(2, tabpagenr('$'), 'Opening from an archive preserves other tabs')
    call assert_equal('beta.txt', expand('%:t'))
    call assert_equal(['beta.txt'], getline(1, '$'))
    call assert_equal('nofile', getbufvar(s:archive, '&buftype'), 'The hidden archive stays a browser')
    call win_gotoid(s:tree_window)
    call search('\Valpha.txt\m$', 'w')
    normal l
    call assert_equal(s:editor, win_getid(), 'Subsequent files reuse the same editor')
    call assert_equal('alpha.txt', expand('%:t'))
    call assert_equal(2, winnr('$'), 'Subsequent files do not accumulate splits')
  endfor
  call win_gotoid(s:tree_window)
  call search('\Vbeta.txt\m$', 'w')
  normal i
  call assert_equal(3, winnr('$'), 'Explicit horizontal splitting is still available')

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
call writefile(['Vim buffer tests passed'], '/dev/stdout')
qa!

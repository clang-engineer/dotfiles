" Run after chezmoi apply ~/.vim/vimrc and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -es -S tests/vim-pickers.vim
set nomore
let s:directory = tempname()
call mkdir(s:directory, 'p')
execute 'cd ' . fnameescape(s:directory)
for s:name in ['alpha.txt', 'beta.txt', 'gamma.txt']
  call writefile([s:name], s:name)
endfor
let $FZF_DEFAULT_OPTS = '--query=beta.txt --select-1 --exit-0 --sync --no-sort'
let $FZF_DEFAULT_OPTS_FILE = ''
let $FZF_DEFAULT_COMMAND = 'printf "%s\n" alpha.txt beta.txt gamma.txt'
let g:fzf_layout = {'down': '40%'}
let g:fzf_prefer_tmux = 0
let g:fzf_vim = {'preview_window': []}

function! s:reset() abort
  silent! NERDTreeClose
  tabonly!
  only!
  %bwipeout!
  edit alpha.txt
  badd beta.txt
  let v:oldfiles = [fnamemodify('beta.txt', ':p')]
endfunction

function! s:pick(keys) abort
  let mapping = maparg('<leader>' . a:keys, 'n', 0, 1)
  let command = substitute(mapping.rhs, '<SID>', '<SNR>' . mapping.sid . '_', 'g')
  execute substitute(command, '^:\|<CR>$', '', 'g')
  let started = reltime()
  while &filetype ==# 'fzf' && reltimefloat(reltime(started)) < 5
    sleep 10m
  endwhile
endfunction

function! s:assert_tree(window, buffer) abort
  call assert_equal([a:window], win_findbuf(a:buffer), 'Explorer stays in its original window')
  call assert_equal('nerdtree', getbufvar(a:buffer, '&filetype'))
endfunction

try
  for s:keys in ['fr', 'fR', 'ff', ',', 'fb', 'bj', 'sg']
    call s:reset()
    " Buffers supplies its own empty query; auto-accept its sole listed file.
    if index([',', 'fb', 'bj'], s:keys) >= 0
      setlocal nobuflisted
    endif
    let s:editor = win_getid()
    NERDTree
    let s:tree_window = win_getid()
    let s:tree = bufnr('%')
    let s:width = winwidth(0)
    call s:pick(s:keys)
    call assert_equal(s:editor, win_getid(), s:keys . ' opens in the editor')
    call assert_equal(['beta.txt'], getline(1, '$'), s:keys . ' opens the selected file')
    call assert_equal(2, winnr('$'), s:keys . ' reuses the existing editor')
    call assert_equal(s:width, getwininfo(s:tree_window)[0].width, 'Explorer width is preserved')
    call s:assert_tree(s:tree_window, s:tree)
  endfor

  call s:reset()
  let s:first = win_getid()
  vsplit gamma.txt
  let s:previous = win_getid()
  NERDTree
  let s:tree_window = win_getid()
  let s:tree = bufnr('%')
  call s:pick('fr')
  call assert_equal(s:previous, win_getid(), 'Prefer the previously used editor')
  call assert_equal(['beta.txt'], getline(1, '$'))
  call assert_equal(['alpha.txt'], getbufline(winbufnr(s:first), 1, '$'), 'Other editor is untouched')
  call s:assert_tree(s:tree_window, s:tree)

  call s:reset()
  let s:editor = win_getid()
  NERDTree
  let s:tree_window = win_getid()
  let s:tree = bufnr('%')
  call setqflist([{'filename': 'gamma.txt', 'lnum': 1, 'text': 'result'}])
  copen
  let s:quickfix = bufnr('%')
  call win_gotoid(s:tree_window)
  call s:pick('fr')
  call assert_equal(s:editor, win_getid(), 'Skip a previously focused quickfix window')
  call assert_equal(['beta.txt'], getline(1, '$'))
  call assert_equal('quickfix', getbufvar(s:quickfix, '&buftype'))
  call s:assert_tree(s:tree_window, s:tree)

  call s:reset()
  NERDTree
  only
  let s:tree_window = win_getid()
  let s:tree = bufnr('%')
  call s:pick('fr')
  call assert_notequal(s:tree_window, win_getid(), 'Create an editor when only the tree remains')
  call assert_equal(['beta.txt'], getline(1, '$'))
  call assert_equal(2, winnr('$'))
  call assert_equal(g:NERDTreeWinSize, getwininfo(s:tree_window)[0].width)
  call s:assert_tree(s:tree_window, s:tree)

  call s:reset()
  let g:vim_project_config.config_home = s:directory . '/project-registry'
  call project#Begin()
  let s:project_root = s:directory . '/beta project'
  call mkdir(s:project_root . '/.git', 'p')
  call writefile(['selected project file'], s:project_root . '/selected.txt')
  execute 'edit ' . fnameescape(s:project_root . '/selected.txt')
  execute 'edit ' . fnameescape(s:directory . '/alpha.txt')
  call setline(1, 'unsaved alpha')
  let s:unsaved = bufnr('%')
  let s:editor = win_getid()
  NERDTree
  let s:tree_window = win_getid()
  let $FZF_DEFAULT_COMMAND = ''
  let $FZF_DEFAULT_OPTS = '--select-1 --exit-0 --sync --no-sort'
  call s:pick('fp')
  call assert_equal(s:editor, win_getid(), 'The project dashboard opens in the existing editor')
  call assert_equal(resolve(s:project_root), resolve(getcwd()), 'Project selection changes the working directory')
  call assert_equal('startify', &filetype, 'Project selection lands on the dashboard')
  let s:tree_buffer = getwininfo(s:tree_window)[0].bufnr
  call assert_equal([getbufvar(s:tree_buffer, 'snacks_search_popup')], popup_list(),
        \ 'Project selection leaves only the Explorer search field, not a file chooser')
  call assert_equal([], win_findbuf(bufnr(s:project_root . '/selected.txt')),
        \ 'The project file remains unopened in any window')
  call assert_equal(2, winnr('$'), 'Project switching retains the editor and left Explorer')
  call assert_equal('nerdtree', getbufvar(s:tree_buffer, '&filetype'))
  let s:tree_root = getbufvar(s:tree_buffer, 'NERDTree').root.path.str()
  call assert_equal(resolve(s:project_root), resolve(s:tree_root), 'Explorer follows the selected project')
  call assert_true(getwininfo(s:tree_window)[0].wincol < getwininfo(s:editor)[0].wincol,
        \ 'Explorer stays to the left of the editor')
  call assert_equal(1, getbufvar(s:unsaved, '&modified'), 'Project switching preserves unsaved changes')
  call assert_equal(['unsaved alpha'], getbufline(s:unsaved, 1, '$'))
  for s:window in getwininfo()
    call assert_notequal('netrw', getbufvar(s:window.bufnr, '&filetype'),
          \ 'Project switching never opens a directory listing in the editor')
  endfor
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  call delete(s:directory, 'rf')
endtry

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim picker routing tests passed'], '/dev/stdout')
qa!

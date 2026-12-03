" Match LazyVim's common picker groups; fzf.vim searches the current directory.
set timeoutlen=500
let g:which_key_display_names = { ' ': '<space>', '<C-H>': 'BS', '<TAB>': 'TAB' }
" Move the nearest split boundary in the arrow's direction.
function! s:resize_split(direction) abort
  if a:direction ==# 'left' || a:direction ==# 'right'
    if winnr('l') == winnr() && winnr('h') == winnr()
      return
    endif
    let l:step = winnr('l') == winnr() ? -2 : 2
    execute 'vertical resize ' . printf('%+d', a:direction ==# 'right' ? l:step : -l:step)
  else
    if winnr('j') == winnr() && winnr('k') == winnr()
      return
    endif
    let l:step = winnr('j') == winnr() ? -2 : 2
    execute 'resize ' . printf('%+d', a:direction ==# 'down' ? l:step : -l:step)
  endif
endfunction
nnoremap <silent> <C-Left> :call <SID>resize_split('left')<CR>
nnoremap <silent> <C-Right> :call <SID>resize_split('right')<CR>
nnoremap <silent> <C-Up> :call <SID>resize_split('up')<CR>
nnoremap <silent> <C-Down> :call <SID>resize_split('down')<CR>
nnoremap <silent> <leader> :<C-u>WhichKey '<Space>'<CR>
let g:which_key_map = {
      \ 'name': '+leader',
      \ ' ': 'find files',
      \ ',': 'buffers',
      \ '/': 'search text',
      \ '-': 'split below',
      \ '|': 'split right',
      \ '`': 'previous buffer',
      \ 'b': {
      \   'name': '+buffer',
      \   'b': 'previous buffer',
      \   'd': 'delete buffer',
      \   'D': 'delete buffer and window',
      \   'i': 'delete invisible buffers',
      \   'j': 'pick buffer',
      \   'o': 'delete other buffers',
      \ },
      \ 'c': {-> empty(maparg('<leader>cr', 'n'))
      \   ? { 'name': '+code' }
      \   : { 'name': '+code', 'r': 'rename', 'a': 'code action', 'f': 'format' }},
      \ 'e': 'explorer',
      \ 'f': {
      \   'name': '+find',
      \   'e': 'explorer',
      \   'n': 'new file',
      \   'f': 'find files',
      \   'g': 'git files',
      \   'b': 'buffers',
      \   'r': 'recent files',
      \   'R': 'recent files (cwd)',
      \ },
      \ 's': {
      \   'name': '+search',
      \   'b': 'buffer lines',
      \   'g': 'search text',
      \   'h': 'help',
      \   'k': 'keymaps',
      \   'm': 'marks',
      \   'u': 'undo history',
      \   'w': 'word search',
      \ },
      \ 'g': {
      \   'name': '+git',
      \   's': 'git status',
      \   'b': 'file blame',
      \   'g': 'lazygit',
      \   'h': { 'name': '+hunks', 's': 'stage hunk', 'r': 'revert hunk', 'p': 'preview hunk' },
      \ },
      \ 'h': { 'name': '+hunks (GitGutter)', 's': 'stage hunk', 'u': 'revert hunk', 'p': 'preview hunk' },
      \ 'q': { 'name': '+quit', 'q': 'quit all' },
      \ 'u': { 'name': '+ui', 'r': 'redraw and clear search' },
      \ 'w': { 'name': '+window', 'd': 'close window' },
      \ 'x': { 'name': '+lists', 'l': 'location list', 'q': 'quickfix' },
      \ '<TAB>': { 'name': '+tabs', 'f': 'first', 'l': 'last', '[': 'previous', ']': 'next',
      \   'd': 'close', 'o': 'close others', '<TAB>': 'new' },
      \ }
if has('patch-8.2.3591')
  let g:which_key_map.f.p = 'projects'
  nnoremap <silent> <leader>fp :call <SID>pick('call s:project_picker()')<CR>
endif
" Fresh profiles must reach :PlugInstall before which-key is available.
if !empty(globpath(&runtimepath, 'autoload/which_key.vim'))
  call which_key#register('<Space>', 'g:which_key_map')
endif

function! s:delete_buffer() abort
  if &modified
    echoerr 'Buffer has unsaved changes; save it before closing'
    return
  endif
  let target = bufnr('%')
  " Bbye preserves windows in this tab; move other-tab views out of its way.
  let other_windows = filter(win_findbuf(target), {_, id -> win_id2tabwin(id)[0] != tabpagenr()})
  if !empty(other_windows)
    let replacement = bufnr('#')
    if replacement == target || !buflisted(replacement)
      let candidates = filter(getbufinfo({'buflisted': 1}), {_, buffer -> buffer.bufnr != target})
      let replacement = empty(candidates) ? bufadd('') : candidates[0].bufnr
      if empty(candidates)
        call setbufvar(replacement, '&buflisted', 1)
        call setbufvar(replacement, '&bufhidden', 'wipe')
      endif
    endif
    for window in other_windows
      call win_execute(window, 'buffer ' . replacement)
    endfor
  endif
  execute 'Bdelete ' . target
endfunction

function! s:delete_other_buffers(hidden_only) abort
  let keep = bufnr('%')
  let replacement = keep
  for buffer in getbufinfo({'buflisted': 1})
    if buffer.bufnr == keep || buffer.changed || getbufvar(buffer.bufnr, '&buftype') !=# ''
          \ || (a:hidden_only && !empty(buffer.windows))
      continue
    endif
    " An unlisted sidebar must not become the replacement in file windows.
    if !empty(buffer.windows) && !buflisted(replacement)
      let replacement = bufadd('')
      call setbufvar(replacement, '&buflisted', 1)
      call setbufvar(replacement, '&bufhidden', 'wipe')
    endif
    " Keep every split, including other tabs, displaying a retained buffer.
    for window in buffer.windows
      call win_execute(window, 'buffer ' . replacement)
    endfor
    if buflisted(buffer.bufnr)
      execute 'Bdelete ' . buffer.bufnr
    endif
  endfor
endfunction

" LazyGit opens in a Vim popup; never silently replace it with a split.
function! s:open_lazygit() abort
  if !executable('lazygit')
    echoerr 'Lazygit is not installed on this host'
    return
  endif
  if !has('terminal') || !exists('*popup_create') || !exists(':FloatermNew')
    echoerr 'Floating Lazygit requires Vim with +terminal and +popupwin'
    return
  endif
  FloatermNew --name=lazygit --wintype=float --width=0.9 --height=0.85 --autoclose=always lazygit
endfunction
command! LazyGit call s:open_lazygit()

" Start pickers in an editor so their sinks never replace the explorer.
function! s:pick(command) abort
  if &filetype ==# 'nerdtree'
    let tree = win_getid()
    for window in [winnr('#')] + range(1, winnr('$'))
      if window > 0 && getbufvar(winbufnr(window), '&buftype') ==# ''
            \ && !getwinvar(window, '&previewwindow')
        execute window . 'wincmd w'
        break
      endif
    endfor
    if win_getid() == tree
      rightbelow vnew
      call win_execute(tree, 'vertical resize ' . g:NERDTreeWinSize)
    endif
  endif
  execute a:command
endfunction

function! s:recent_files_cwd() abort
  let cwd = fnamemodify(getcwd(), ':p')
  let files = filter(fzf#vim#_recent_files(), {_, file -> stridx(fnamemodify(file, ':p'), cwd) == 0})
  let header = !empty(files) && files[0] ==# expand('%:~:.')
  call fzf#vim#history({
        \ 'source': files,
        \ 'options': ['--header-lines', header, '--prompt', 'Hist (cwd)> '],
        \ })
endfunction

function! s:marks_sink(lines) abort
  if len(a:lines) < 3
    return
  endif
  if a:lines[1] ==# 'ctrl-x'
    for line in a:lines[2:]
      execute 'delmarks ' . matchstr(line, '\S')
    endfor
    SignatureRefresh
    call s:marks_picker(a:lines[0])
  else
    execute 'normal! `' . matchstr(a:lines[2], '\S') . 'zz'
  endif
endfunction

function! s:marks_picker(...) abort
  call fzf#vim#marks('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ', {
        \ 'sink*': function('s:marks_sink'),
        \ 'options': ['--multi', '--bind', 'ctrl-a:select-all', '--expect=ctrl-x',
        \   '--print-query', '--query', get(a:, 1, ''),
        \   '--footer', 'Enter: jump | Ctrl+A: select all | Ctrl+X: delete'],
        \ })
endfunction

function! s:open_project(path) abort
  execute 'cd' fnameescape(a:path)
  if exists('g:NERDTree') && g:NERDTree.IsOpen()
    let editor = win_getid()
    NERDTreeCWD
    call win_gotoid(editor)
  endif
  Startify
endfunction

function! s:project_picker() abort
  if !has('terminal') || !exists('*popup_create')
    echoerr 'Floating project picker requires Vim with +terminal and +popupwin'
    return
  endif
  let projects = copy(project#GetProjects())
  let choices = map(copy(projects),
        \ {_, project -> project.name . '  ' . fnamemodify(project.fullpath, ':~')})
  call fzf#run(fzf#wrap('projects', {
        \ 'source': choices,
        \ 'sink': {choice -> s:open_project(projects[index(choices, choice)].fullpath)},
        \ 'window': {'width': 0.8, 'height': 0.6},
        \ 'options': ['--no-multi', '--layout=reverse', '--prompt', 'Projects> ',
        \   '--header', 'Enter: open | Esc: cancel | Add: :Project /path/to/repo'],
        \ }))
endfunction

nnoremap <silent> <leader>e :NERDTreeToggle<CR>
nnoremap <silent> <leader>fe :NERDTreeToggle<CR>
nnoremap <silent> <leader><Space> :call <SID>pick('Files')<CR>
nnoremap <silent> <leader>ff :call <SID>pick('Files')<CR>
nnoremap <silent> <leader>fn :enew<CR>
nnoremap <silent> <leader>fg :call <SID>pick('GFiles')<CR>
nnoremap <silent> <leader>, :call <SID>pick('Buffers')<CR>
nnoremap <silent> <leader>fb :call <SID>pick('Buffers')<CR>
nnoremap <silent> <leader>fr :call <SID>pick('History')<CR>
nnoremap <silent> <leader>fR :call <SID>pick('call s:recent_files_cwd()')<CR>
nnoremap <silent> <leader>/ :call <SID>pick('Rg')<CR>
nnoremap <silent> <leader>sg :call <SID>pick('Rg')<CR>
nnoremap <silent> <leader>sw :call <SID>pick('Rg ' . escape(expand('<cword>'), '\.^$*+?()[]{}<Bar>'))<CR>
nnoremap <silent> <leader>sb :call <SID>pick('BLines')<CR>
nnoremap <silent> <leader>sk :call <SID>pick('Maps')<CR>
nnoremap <silent> <leader>sm :call <SID>pick('call s:marks_picker()')<CR>
nnoremap <silent> <leader>sh :call <SID>pick('Helptags')<CR>
nnoremap <silent> <leader>su :UndotreeToggle<CR>
nnoremap <silent> <leader>gs :Git<CR>
nnoremap <silent> <leader>gb :Git blame<CR>
nnoremap <silent> <leader>gg :LazyGit<CR>
nmap <silent> [h <Plug>(GitGutterPrevHunk)
nmap <silent> ]h <Plug>(GitGutterNextHunk)
nmap <silent> <leader>ghs <Plug>(GitGutterStageHunk)
xmap <silent> <leader>ghs <Plug>(GitGutterStageHunk)
nmap <silent> <leader>ghr <Plug>(GitGutterUndoHunk)
nmap <silent> <leader>ghp <Plug>(GitGutterPreviewHunk)
nmap <silent> <S-h> [b
nmap <silent> <S-l> ]b
nnoremap <silent> <leader>bb :buffer #<CR>
nnoremap <silent> <leader>` :buffer #<CR>
nnoremap <silent> <leader>bd :call <SID>delete_buffer()<CR>
nnoremap <silent> <leader>bo :call <SID>delete_other_buffers(0)<CR>
nnoremap <silent> <leader>bi :call <SID>delete_other_buffers(1)<CR>
nnoremap <silent> <leader>bD :bdelete<CR>
nnoremap <silent> <leader>bj :call <SID>pick('Buffers')<CR>
nnoremap <silent> <leader>- <C-w>s
nnoremap <silent> <leader><Bar> <C-w>v
nnoremap <silent> <leader>wd <C-w>c
nnoremap <silent> <leader>xq :execute getqflist({'winid': 0}).winid ? 'cclose' : 'copen'<CR>
nnoremap <silent> <leader>xl :execute getloclist(0, {'winid': 0}).winid ? 'lclose' : 'lopen'<CR>
nnoremap <silent> <leader>ur :nohlsearch<Bar>diffupdate<Bar>redraw!<CR>
nnoremap <silent> <leader><Tab>f :tabfirst<CR>
nnoremap <silent> <leader><Tab>l :tablast<CR>
nnoremap <silent> <leader><Tab>[ :tabprevious<CR>
nnoremap <silent> <leader><Tab>] :tabnext<CR>
nnoremap <silent> <leader><Tab>d :tabclose<CR>
nnoremap <silent> <leader><Tab>o :tabonly<CR>
nnoremap <silent> <leader><Tab><Tab> :tabnew<CR>
nnoremap <silent> <C-s> :w<CR>
inoremap <silent> <C-s> <Esc>:w<CR>
xnoremap <silent> <C-s> <Esc>:w<CR>
nnoremap <silent> <A-j> :<C-u>execute 'move .+' . v:count1<CR>==
nnoremap <silent> <A-k> :<C-u>execute 'move .-' . (v:count1 + 1)<CR>==
inoremap <silent> <A-j> <Esc>:m .+1<CR>==gi
inoremap <silent> <A-k> <Esc>:m .-2<CR>==gi
xnoremap <silent> <A-j> :<C-u>execute "'<,'>move '>+" . v:count1<CR>gv=gv
xnoremap <silent> <A-k> :<C-u>execute "'<,'>move '<-" . (v:count1 + 1)<CR>gv=gv
nnoremap <expr> j v:count == 0 ? 'gj' : 'j'
nnoremap <expr> k v:count == 0 ? 'gk' : 'k'
nnoremap <expr> <Down> v:count == 0 ? 'gj' : 'j'
nnoremap <expr> <Up> v:count == 0 ? 'gk' : 'k'
xnoremap <expr> <Down> v:count == 0 ? 'gj' : 'j'
xnoremap <expr> <Up> v:count == 0 ? 'gk' : 'k'
xnoremap <expr> j v:count == 0 ? 'gj' : 'j'
xnoremap <expr> k v:count == 0 ? 'gk' : 'k'
xnoremap < <gv
xnoremap > >gv
nnoremap <silent> <leader>qq :qa<CR>

" Default deletes leave the last yank alone; explicit registers still receive
" deleted text. Using nonrecursive RHS keeps counts, motions, and dd native.
" v:register is '"' for implicit deletes even with clipboard=unnamedplus;
" Vim cannot distinguish an explicitly requested '"' from the implicit one.
function! s:delete_without_cut(command) abort
  return (v:register ==# '"' ? '"_' : '') . a:command
endfunction
nnoremap <expr> d <SID>delete_without_cut('d')
nnoremap <expr> x <SID>delete_without_cut('x')
nnoremap <expr> c <SID>delete_without_cut('c')
nnoremap <expr> s <SID>delete_without_cut('s')
nnoremap <expr> C <SID>delete_without_cut('C')
nnoremap <expr> S <SID>delete_without_cut('S')
nnoremap <expr> D <SID>delete_without_cut('D')
nnoremap <expr> X <SID>delete_without_cut('X')
xnoremap <expr> d <SID>delete_without_cut('d')
xnoremap <expr> x <SID>delete_without_cut('x')
xnoremap <expr> c <SID>delete_without_cut('c')
xnoremap <expr> s <SID>delete_without_cut('s')
xnoremap <expr> X <SID>delete_without_cut('X')
" Visual replacement deletes to black hole before putting the selected register.
function! s:paste_without_cut(command) abort
  return '"_d' . (v:register ==# '"' ? '' : '"' . v:register) . a:command
endfunction
xnoremap <expr> p <SID>paste_without_cut('P')
xnoremap <expr> P <SID>paste_without_cut('P')

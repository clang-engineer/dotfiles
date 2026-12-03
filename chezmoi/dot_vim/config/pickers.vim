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
nnoremap <silent> <leader>bj :call <SID>pick('Buffers')<CR>

if has('patch-8.2.3591')
  nnoremap <silent> <leader>fp :call <SID>pick('call s:project_picker()')<CR>
endif

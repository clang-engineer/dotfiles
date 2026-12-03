" Start pickers in an editor so their sinks never replace the explorer.
function! s:focus_editor() abort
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
endfunction

function! fzf_ext#pick(command) abort
  call s:focus_editor()
  execute a:command
endfunction

function! fzf_ext#recent_files_cwd() abort
  call s:focus_editor()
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

function! fzf_ext#marks_picker() abort
  call s:focus_editor()
  call s:marks_picker()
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

function! fzf_ext#project_picker() abort
  call s:focus_editor()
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

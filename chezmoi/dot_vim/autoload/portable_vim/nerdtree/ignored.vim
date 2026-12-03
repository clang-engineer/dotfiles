scriptencoding utf-8

let s:git_roots = {}
let s:ignored_by_repo = {}

function! portable_vim#nerdtree#ignored#toggle() abort
  let b:snacks_show_ignored = !get(b:, 'snacks_show_ignored', 0)
  let s:ignored_by_repo = {}
  if !empty(get(b:, 'snacks_search_query', ''))
    if !portable_vim#nerdtree#search#refresh()
      let b:snacks_show_ignored = !b:snacks_show_ignored
      return
    endif
  else
    call b:NERDTree.render()
  endif
endfunction

function! s:GitRoot(dir) abort
  if !has_key(s:git_roots, a:dir)
    if isdirectory(a:dir . '/.git') || filereadable(a:dir . '/.git')
      let s:git_roots[a:dir] = a:dir
    else
      let l:parent = fnamemodify(a:dir, ':h')
      let s:git_roots[a:dir] = l:parent ==# a:dir ? '' : s:GitRoot(l:parent)
    endif
  endif
  return s:git_roots[a:dir]
endfunction

function! portable_vim#nerdtree#ignored#filter(params) abort
  if !executable('git') || get(b:, 'snacks_show_ignored', 0)
    return 0
  endif
  let l:path = a:params.path.str()
  let l:repo = s:GitRoot(fnamemodify(l:path, ':h'))
  if empty(l:repo)
    return 0
  endif
  if !has_key(s:ignored_by_repo, l:repo)
    let l:ignored = {}
    let l:output = system('git -C ' . shellescape(l:repo)
          \ . ' ls-files --others --ignored --exclude-standard --directory -z -- .')
    if v:shell_error == 0
      for l:relative in split(l:output, nr2char(1))
        let l:ignored[l:repo . '/' . substitute(l:relative, '/$', '', '')] = 1
      endfor
    endif
    let s:ignored_by_repo[l:repo] = l:ignored
  endif
  return has_key(s:ignored_by_repo[l:repo], l:path)
endfunction

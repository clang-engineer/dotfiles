" Match the Neovim post template and updated-on-save behavior.
function! s:PostStamp() abort
  return strftime('%Y-%m-%d %H:%M:%S +0900')
endfunction

function! s:NewPost() abort
  if line('$') != 1 || getline(1) !=# ''
    return
  endif
  let l:stamp = s:PostStamp()
  call setline(1, [
        \ '---',
        \ 'title       : ',
        \ 'description : ',
        \ 'date        : ' . l:stamp,
        \ 'updated     : ' . l:stamp,
        \ 'categories  : []',
        \ 'tags        : []',
        \ 'pin         : false',
        \ 'hidden      : false',
        \ '---',
        \ ])
  normal! G$
endfunction

function! s:UpdatePost() abort
  if !&modified
    return
  endif
  for l:line in range(1, min([10, line('$')]))
    if getline(l:line) =~# '^\s*updated\s*:'
      call setline(l:line, matchstr(getline(l:line), '^\s*') . 'updated     : ' . s:PostStamp())
      return
    endif
  endfor
endfunction

augroup portable_vim_blog_frontmatter
  autocmd!
  autocmd BufReadPost,BufNewFile *posts/*.md call s:NewPost()
  autocmd BufWritePre *posts/*.md call s:UpdatePost()
augroup END

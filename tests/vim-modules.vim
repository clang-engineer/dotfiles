" Run: vim -Nu NONE -i NONE -n -es -S tests/vim-modules.vim
set nomore hidden
let mapleader = ' '
let s:root = expand('<sfile>:p:h:h') . '/chezmoi/dot_vim'
execute 'set runtimepath^=' . fnameescape(s:root)
try
  for s:module in ['editing', 'mappings', 'windows', 'plugins/buffers', 'plugins/git', 'plugins/fzf', 'plugins/nerdtree', 'plugins/which-key']
    execute 'source ' . fnameescape(s:root . '/config/' . s:module . '.vim')
  endfor
  for [s:key, s:fragment] in [
        \ ['<leader>bd', 'delete_buffer'],
        \ ['<leader>bo', 'delete_other_buffers'],
        \ ['<leader>ff', "pick('Files')"],
        \ ['<leader>sm', 'marks_picker'],
        \ ['<leader>gg', 'LazyGit'],
        \ ['<C-Right>', 'resize_split'],
        \ ['<leader>e', 'NERDTreeToggle'],
        \ ['<leader>xq', 'getqflist'],
        \ ['d', 'delete_without_cut'],
        \ ]
    call assert_match(s:fragment, maparg(s:key, 'n'), s:key)
  endfor
  call assert_true(exists(':LazyGit') == 2)
  call assert_false(exists('*buffers#delete_buffer'), 'Buffer implementation starts unloaded')
  call assert_false(exists('*windows#resize_split'), 'Window implementation starts unloaded')
  call assert_false(exists('*fzf_ext#pick'), 'Picker implementation starts unloaded')
  call windows#resize_split('left')
  call assert_true(exists('*windows#resize_split'), 'Window function autoloads')
  call fzf_ext#pick('let g:picker_autoload_test = 1')
  call assert_equal(1, g:picker_autoload_test, 'Picker command executes in the editor')
  call assert_true(exists('*fzf_ext#pick'))
  if has('patch-8.2.3591')
    call assert_match('project_picker', maparg('<leader>fp', 'n'))
    call assert_equal('projects', g:which_key_map.f.p)
  endif
  " The local register module preserves the last yank while deleting.
  call setline(1, ['keep', 'remove', 'last'])
  normal! gg yy
  normal! j
  normal dd
  call assert_equal(['keep', 'last'], getline(1, '$'))
  call assert_equal("keep\n", getreg('"'))
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Local Vim feature modules and register policy passed'], '/dev/stdout')
qa!

" Validate local NERDTree module wiring without installing plugins.
" Existing terminal regressions still exercise real NERDTree and its UI.
set nomore
let s:root = expand('<sfile>:p:h:h') . '/chezmoi/dot_vim'
execute 'set runtimepath^=' . fnameescape(s:root)
let g:registered_maps = []
let g:registered_filters = []
function! NERDTreeAddKeyMap(options) abort
  call add(g:registered_maps, a:options)
endfunction
function! NERDTreeAddPathFilter(callback) abort
  call add(g:registered_filters, a:callback)
endfunction
let g:NERDTreeUI = {}
function! g:NERDTreeUI.render() dict abort
endfunction
let g:NERDTreeMapActivateNode = 'o'
let g:NERDTreeMapCustomOpen = '<CR>'
try
  call portable_vim#nerdtree#settings#setup()
  execute 'source ' . fnameescape(s:root . '/config/explorer.vim')
  call assert_equal(19, len(g:registered_maps), 'All original NERDTree mappings registered')
  call assert_equal(['portable_vim#nerdtree#search#filter', 'portable_vim#nerdtree#ignored#filter'], g:registered_filters)
  " NERDTree resolves its string callbacks with function(), then invokes them.
  call assert_false(exists('*portable_vim#nerdtree#ignored#filter'), 'Ignored module starts unloaded')
  let b:snacks_show_ignored = 1
  let s:Callback = function(g:registered_filters[1])
  call assert_equal(0, s:Callback({}), 'Callback autoloads without manual source')
  call assert_true(exists('*portable_vim#nerdtree#ignored#filter'))
  unlet b:snacks_show_ignored
  " Check all remaining definitions without triggering file actions.
  for s:module in ['clipboard', 'actions', 'navigation']
    execute 'runtime autoload/portable_vim/nerdtree/' . s:module . '.vim'
  endfor
  for s:map in g:registered_maps
    call assert_true(exists('*' . s:map.callback), s:map.callback)
  endfor
  for s:filter in g:registered_filters
    call assert_true(exists('*' . s:filter), s:filter)
  endfor
  call assert_equal(1, portable_vim#nerdtree#search#refresh(), 'No query requires no search refresh')
  call assert_equal('H', g:NERDTreeMapToggleHidden)
  call assert_equal('○', g:NERDTreeGitStatusIndicatorMapCustom.Modified)
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
endtry
if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Local NERDTree module wiring passed'], '/dev/stdout')
qa!

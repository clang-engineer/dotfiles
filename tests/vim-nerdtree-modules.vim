" Validate local NERDTree module wiring without installing plugins.
" Existing terminal regressions still exercise real NERDTree and its UI.
set nomore
let s:root = expand('<sfile>:p:h:h') . '/chezmoi/dot_vim/config'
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
  execute 'source ' . fnameescape(s:root . '/nerdtree/settings.vim')
  execute 'source ' . fnameescape(s:root . '/explorer.vim')
  call assert_equal(19, len(g:registered_maps), 'All original NERDTree mappings registered')
  call assert_equal(['NERDTreeSnacksSearchFilter', 'NERDTreeSnacksGitIgnored'], g:registered_filters)
  for s:map in g:registered_maps
    call assert_true(exists('*' . s:map.callback), s:map.callback)
  endfor
  for s:filter in g:registered_filters
    call assert_true(exists('*' . s:filter), s:filter)
  endfor
  call assert_equal(1, NERDTreeSnacksRefreshSearch(), 'No query requires no search refresh')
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

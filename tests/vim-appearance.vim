" Run after chezmoi apply and :PlugInstall:
" vim -N -u ~/.vim/vimrc -i NONE -n -S tests/vim-appearance.vim
set nomore
let s:startup_error = v:errmsg

function! s:assert_tabs() abort
  redraw!
  let rendered = join(map(range(1, &columns), 'nr2char(screenchar(1, v:val))'), '')
  call assert_match('airline-first\.txt', rendered, 'The current buffer appears in the tabline')
  call assert_match('airline-second\.txt', rendered, 'The other buffer appears in the tabline')
  let selected = hlID('airline_tabsel')
  call assert_equal(synIDattr(hlID('Normal'), 'fg#'), synIDattr(selected, 'fg#'), 'The active tab uses the editor foreground')
  call assert_equal(synIDattr(hlID('Normal'), 'bg#'), synIDattr(selected, 'bg#'), 'The active tab uses the editor background')
  call assert_equal('1', synIDattr(selected, 'bold'), 'The active tab is bold')
endfunction

try
  call assert_equal('', s:startup_error, 'Installed plugins must initialize without startup errors')
  " Use explicit editor colors even when the profile has no copied theme yet.
  highlight Normal guifg=#cdd6f4 guibg=#1e1e2e
  doautocmd ColorScheme
  enew
  setlocal noswapfile
  file airline-first.txt
  badd airline-second.txt
  call s:assert_tabs()

  " Changing colors must reapply the palette patch through Airline's callback.
  highlight Normal guifg=#ddeeff guibg=#112233
  doautocmd ColorScheme
  call s:assert_tabs()

  " Airline replaces the tabline on enable; restore the sidebar-aware renderer.
  AirlineToggle
  AirlineToggle
  call s:assert_tabs()
  call assert_equal('', v:errmsg, 'Theme reload and Airline toggles remain error-free')
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
endtry

if !empty(v:errors)
  call writefile(v:errors, '/dev/stderr')
  cquit
endif
call writefile(['Vim appearance tests passed'], '/dev/stdout')
qa!

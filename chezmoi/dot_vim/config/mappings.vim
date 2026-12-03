" Match LazyVim's common picker groups; fzf.vim searches the current directory.
set timeoutlen=500
let g:which_key_display_names = { ' ': '<space>', '<C-H>': 'BS', '<TAB>': 'TAB' }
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
endif
" Fresh profiles must reach :PlugInstall before which-key is available.
if !empty(globpath(&runtimepath, 'autoload/which_key.vim'))
  call which_key#register('<Space>', 'g:which_key_map')
endif

nnoremap <silent> <leader>xq :execute getqflist({'winid': 0}).winid ? 'cclose' : 'copen'<CR>
nnoremap <silent> <leader>xl :execute getloclist(0, {'winid': 0}).winid ? 'lclose' : 'lopen'<CR>
nnoremap <silent> <leader>ur :nohlsearch<Bar>diffupdate<Bar>redraw!<CR>
nnoremap <silent> <leader>qq :qa<CR>

nnoremap <silent> <leader>e :NERDTreeToggle<CR>
nnoremap <silent> <leader>fe :NERDTreeToggle<CR>
nnoremap <silent> <leader>su :UndotreeToggle<CR>

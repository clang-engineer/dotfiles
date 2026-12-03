scriptencoding utf-8

" Search and navigation (fzf, rg, fd and bat must be available on PATH).
Plug 'junegunn/fzf'
Plug 'junegunn/fzf.vim'
if has('patch-8.2.3591')
  Plug 'leafOfTree/vim-project'
  let g:vim_project_config = {'auto_detect': 'always'}
endif
" Animate page scrolling on supported Vim builds; keep older servers usable.
if has('patch-8.2.1978') && has('timers') && has('float')
  Plug 'psliwka/vim-smoothie'
  " Approximate Snacks' short animation; Smoothie has no duration/easing API.
  " These upstream tuning options are internal, not a fixed 100ms duration.
  let g:smoothie_update_interval = 10
  let g:smoothie_speed_constant_factor = 40
  let g:smoothie_speed_linear_factor = 40
  let g:smoothie_speed_exponentiation_factor = 1.0
endif
Plug 'preservim/nerdtree'
Plug 'Xuyuanp/nerdtree-git-plugin'
" Match Snacks' glyphs; explorer.vim moves Git flags to the right edge.
let g:NERDTreeGitStatusIndicatorMapCustom = {
      \ 'Modified': '○',
      \ 'Staged': '●',
      \ 'Untracked': '?',
      \ 'Renamed': '',
      \ 'Unmerged': '',
      \ 'Deleted': '',
      \ 'Dirty': '○',
      \ 'Ignored': '',
      \ }
let g:NERDTreeGitStatusConcealBrackets = 1
let g:NERDTreeGitStatusAlignIfConceal = 0
let g:NERDTreeWinPos = 'left'
let g:NERDTreeWinSize = 30
let g:NERDTreeMinimalUI = 1
let g:NERDTreeStatusline = 'Explorer'
" Folder icons already distinguish open and closed directories.
let g:NERDTreeDirArrowExpandable = ''
let g:NERDTreeDirArrowCollapsible = ''
let g:NERDTreeMapToggleHidden = 'H'
let g:NERDTreeMapMenu = 'M'
let g:NERDTreeIgnore = []
" Leave Ctrl+j/k to vim-tmux-navigator, including inside the tree.
let g:NERDTreeMapJumpNextSibling = ']s'
let g:NERDTreeMapJumpPrevSibling = '[s'
Plug 'christoomey/vim-tmux-navigator'
Plug 'kshenoy/vim-signature'
Plug 'liuchengxu/vim-which-key'
Plug 'mhinz/vim-startify'
" Editing and Git, carried over from the old Vim profile where applicable.
Plug 'tpope/vim-sensible'
Plug 'tpope/vim-unimpaired'
Plug 'moll/vim-bbye'
Plug 'tpope/vim-surround'
Plug 'tpope/vim-repeat'
Plug 'tpope/vim-commentary'
Plug 'tpope/vim-sleuth'
Plug 'cohama/lexima.vim'
let g:lexima_enable_endwise_rules = 0
" Vim/Neovim multi-cursor parity: <C-n> selects the word or visual selection.
Plug 'mg979/vim-visual-multi', { 'branch': 'master' }
Plug 'mbbill/undotree', { 'on': 'UndotreeToggle' }
Plug 'tpope/vim-fugitive'
Plug 'airblade/vim-gitgutter'
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
let g:airline_theme = 'base16'
let g:airline#extensions#tabline#enabled = 1
let g:airline#extensions#tabline#show_tabs = 0
let g:airline#extensions#tabline#show_tab_count = 0
let g:airline#extensions#tabline#show_tab_type = 0
let g:airline#extensions#tabline#buf_label_first = 1
let g:airline#extensions#tabline#buffers_label = ''
let g:airline#extensions#tabline#formatter = 'unique_tail'
let g:airline_symbols = { 'modified': ' ●' }
let g:airline_left_sep = ''
let g:airline_left_alt_sep = ''
let g:airline_right_sep = ''
let g:airline_right_alt_sep = ''
let g:airline#extensions#tabline#left_sep = ' '
let g:airline#extensions#tabline#left_alt_sep = ' '
" Show filetype icons in both the buffer tabs and the explorer.
let g:webdevicons_enable_startify = 0
let g:WebDevIconsUnicodeDecorateFolderNodes = 1
let g:DevIconsEnableFoldersOpenClose = 1
let g:WebDevIconsNerdTreeBeforeGlyphPadding = ''
let g:WebDevIconsNerdTreeGitPluginForceVAlign = 0
if has('terminal') && exists('*popup_create')
  Plug 'voldikss/vim-floaterm'
  nnoremap <silent> <C-_> :FloatermToggle shell<CR>
  tnoremap <silent> <C-_> <C-\><C-n>:FloatermToggle shell<CR>
endif
" Prefer Java's dedicated grammar; use Polyglot for the other languages.
Plug 'uiiaoo/java-syntax.vim'
let g:polyglot_disabled = ['autoindent', 'sensible']
Plug 'sheerun/vim-polyglot'
" Prebuilt preview avoids a Node dependency on hosts that only run Vim.
if v:version >= 801 && has('job') && has('channel')
  Plug 'iamcco/markdown-preview.nvim', { 'do': { -> mkdp#util#install_sync() }, 'for': ['markdown', 'vim-plug'] }
  let g:mkdp_auto_close = 0
  let g:mkdp_preview_options = {
        \ 'mkit': {}, 'katex': {}, 'uml': {}, 'maid': {'theme': 'neutral'},
        \ 'disable_sync_scroll': 0, 'sync_scroll_type': 'middle',
        \ 'hide_yaml_meta': 1, 'sequence_diagrams': {}, 'flowchart_diagrams': {},
        \ 'content_editable': v:false, 'disable_filename': 0, 'toc': {},
        \ }
endif
" LSP and completion need Vim 8 with +job/+channel and a language server.
if has('job') && has('channel')
  " Add semantic token colors when both Vim and the language server support them.
  let g:lsp_semantic_enabled = has('textprop')
  Plug 'prabirshrestha/vim-lsp'
  Plug 'mattn/vim-lsp-settings'
  Plug 'prabirshrestha/asyncomplete.vim'
  Plug 'prabirshrestha/asyncomplete-lsp.vim'
endif
Plug 'ryanoasis/vim-devicons'

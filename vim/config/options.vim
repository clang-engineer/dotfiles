let mapleader = ' '
" Decode Korean legacy files before falling back to Latin-1, as in Neovim.
set fileencodings=ucs-bom,utf-8,cp949,euc-kr,latin1
set number norelativenumber
set hidden
set splitbelow splitright
" Let Airline own the bottom status line as well as the buffer tabs.
set laststatus=2 showtabline=2 noshowmode noruler
set ignorecase smartcase
" Match LazyVim's mouse and viewport behavior.
set mouse=a scrolloff=4 sidescrolloff=8
" Match LazyVim's cursor shapes and current-line highlight.
set cursorline
set guicursor=n-v-c-sm:block,i-ci-ve:ver25,r-cr-o:hor20
" Terminal Vim uses termcap sequences, not 'guicursor', for mode changes.
if has('cursorshape') && &term =~# '^\%(xterm\|tmux\|screen\)'
  let &t_SI = "\e[6 q"
  let &t_SR = "\e[4 q"
  let &t_EI = "\e[2 q"
endif
if exists('+smoothscroll')
  set smoothscroll
endif
" Match LazyVim's indent fallback, with folds initially open.
set foldmethod=indent foldlevel=99
set signcolumn=yes
set updatetime=300
if has('termguicolors')
  " Older Vim/terminfo combinations can omit RGB output codes (notably tmux).
  if empty(&t_8f)
    let &t_8f = "\<Esc>[38;2;%lu;%lu;%lum"
  endif
  if empty(&t_8b)
    let &t_8b = "\<Esc>[48;2;%lu;%lu;%lum"
  endif
  set termguicolors
endif
" Like LazyVim, use the local OS clipboard; keep SSH yanks in Vim registers.
if has('clipboard') && !exists('$SSH_CONNECTION')
  set clipboard=unnamedplus
endif

" Keep undo history across restarts, inside the current HOME.
if has('persistent_undo')
  let s:undo_dir = expand('~/.vim/undo')
  if !isdirectory(s:undo_dir)
    call mkdir(s:undo_dir, 'p', 0700)
  endif
  let &undodir = s:undo_dir
  set undofile
endif

" Keep gutters and split separators on the editor background.
highlight SignColumn ctermbg=NONE guibg=NONE
highlight VertSplit term=NONE cterm=NONE gui=NONE ctermbg=NONE guibg=NONE
augroup portable_vim_colors
  autocmd!
  autocmd ColorScheme * highlight SignColumn ctermbg=NONE guibg=NONE
  autocmd ColorScheme * highlight VertSplit term=NONE cterm=NONE gui=NONE ctermbg=NONE guibg=NONE
augroup END

" Chezmoi source filenames conceal the target's leading dot and filetype.
augroup portable_vim_chezmoi_filetypes
  autocmd!
  autocmd BufRead,BufNewFile dot_zshrc setlocal filetype=zsh
  autocmd BufRead,BufNewFile dot_bashrc,dot_bash_profile setlocal filetype=bash
  autocmd BufRead,BufNewFile dot_gitconfig setlocal filetype=gitconfig
  autocmd BufRead,BufNewFile dot_tmux.conf,dot_tmux.conf.local.tmpl setlocal filetype=tmux
augroup END

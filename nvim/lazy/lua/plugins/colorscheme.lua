return {
  {
    "tinted-theming/tinted-nvim",
    priority = 1000,
    lazy = false,
    opts = { apply_scheme_on_startup = false },
  },
  {
    "LazyVim/LazyVim",
    opts = { colorscheme = "tinted-theming" },
  },
}

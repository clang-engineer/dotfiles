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
  {
    "akinsho/bufferline.nvim",
    opts = function(_, opts)
      -- LazyVim's Catppuccin name match also catches Tinted scheme IDs.
      -- Let bufferline derive its colors from the active theme instead.
      opts.highlights = {}
    end,
  },
}

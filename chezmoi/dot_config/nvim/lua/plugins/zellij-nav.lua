return {
  "swaits/zellij-nav.nvim",
  cond = function()
    return vim.env.ZELLIJ ~= nil and vim.env.TMUX == nil
  end,
  main = "zellij-nav",
  opts = {},
  cmd = { "ZellijNavigateLeft", "ZellijNavigateDown", "ZellijNavigateUp", "ZellijNavigateRight" },
}

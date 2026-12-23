-- Loaded after the Herdr navigation shim, which also maps Ctrl-h/j/k/l.
if vim.env.ZELLIJ and not vim.env.TMUX then
  for key, direction in pairs({ h = "Left", j = "Down", k = "Up", l = "Right" }) do
    vim.keymap.set("n", "<C-" .. key .. ">", "<cmd>ZellijNavigate" .. direction .. "<cr>")
  end
end

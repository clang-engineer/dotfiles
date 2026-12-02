-- Shared artwork is data, not a dependency on the Vim configuration.
return function(name)
  local path = vim.fn.expand("~/.local/share/dotfiles/dashboard") .. "/" .. name .. ".txt"
  if vim.fn.filereadable(path) == 0 then
    return ""
  end
  return table.concat(vim.fn.readfile(path), "\n")
end

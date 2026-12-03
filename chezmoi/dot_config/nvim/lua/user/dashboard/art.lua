-- Shared artwork is data, not a dependency on the Vim configuration.
return function(name)
  local relative = "/dotfiles/assets/dashboard/" .. name .. ".txt"
  local path = vim.fn.expand("~/.local/share") .. relative
  local data_home = vim.env.XDG_DATA_HOME
  if data_home and data_home ~= "" then
    local candidate = data_home .. relative
    if vim.fn.filereadable(candidate) == 1 then
      path = candidate
    end
  end
  if vim.fn.filereadable(path) == 0 then
    return ""
  end
  return table.concat(vim.fn.readfile(path), "\n")
end

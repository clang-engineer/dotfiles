local M = {}

M.hl = {
  purple = "DashboardArtPurple",
  yellow = "DashboardArtYellow",
  cyan = "DashboardArtCyan",
  grey = "DashboardArtGrey",
  signature = "DashboardArtSignature",
}

-- Copy theme colors rather than linking so the art keeps its bold/italic accents.
local function set_palette()
  local sources = {
    purple = "Keyword",
    yellow = "Type",
    cyan = "Function",
    grey = "Comment",
    signature = "Special",
  }
  for role, source in pairs(sources) do
    local color = vim.api.nvim_get_hl(0, { name = source, link = false })
    vim.api.nvim_set_hl(0, M.hl[role], {
      fg = color.fg,
      ctermfg = color.ctermfg,
      bold = role == "yellow",
      italic = role == "signature",
    })
  end
end

local palette_group = vim.api.nvim_create_augroup("dashboard_ascii_palette", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = palette_group, callback = set_palette })
set_palette()

function M.render(lines, highlight_at)
  local header = {}
  for line_number, line in ipairs(lines) do
    local run = ""
    local run_hl

    local function flush()
      if run ~= "" then
        header[#header + 1] = { run, hl = run_hl }
        run = ""
      end
    end

    local col = 0
    for char in line:gmatch(".") do
      col = col + 1
      local hl = highlight_at(line_number, col, char, line)
      if hl ~= run_hl then
        flush()
        run_hl = hl
      end
      run = run .. char
    end
    flush()

    if line_number < #lines then
      header[#header + 1] = { "\n" }
    end
  end
  return header
end

return M

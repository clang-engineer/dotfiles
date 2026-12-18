-- Run with Hammerspoon: hs -c 'dofile("/absolute/path/to/dotfiles/tests/tailscale-status.lua")'
local root = debug.getinfo(1, "S").source:sub(2):match("^(.*)/tests/")
local callback, items, currentIcon, currentTemplate, visible
local menu = {}
function menu:returnToMenuBar()
  visible = true
  return self
end
function menu:removeFromMenuBar()
  visible = false
  return self
end
function menu:setIcon(icon, template)
  currentIcon, currentTemplate = icon, template
  return self
end
function menu:setTitle()
  return self
end
menu.setTooltip = menu.setTitle
function menu:setMenu(value)
  items = value
  return self
end

local mock = setmetatable({
  configdir = root .. "/chezmoi/dot_hammerspoon",
  fs = {
    attributes = function()
      return true
    end,
  },
  menubar = {
    new = function(inMenuBar)
      assert(inMenuBar == false)
      visible = inMenuBar
      return menu
    end,
  },
  task = {
    new = function(_, complete, args)
      assert(table.concat(args, " ") == "status --json")
      callback = complete
      return {
        start = function()
          return true
        end,
      }
    end,
  },
  timer = {
    doEvery = function(_, refresh)
      return refresh
    end,
  },
}, { __index = hs })
local path = root .. "/chezmoi/dot_hammerspoon/modules/tailscale/status.lua"
local refresh = assert(loadfile(path, "t", setmetatable({ hs = mock }, { __index = _G })))()

local function check(code, response, expectedVisible)
  refresh()
  callback(code, hs.json.encode(response))
  assert(visible == expectedVisible)
end

assert(not visible)
local running = { BackendState = "Running", TailscaleIPs = { "100.64.0.1" } }
check(0, running, true)
assert(currentIcon and currentTemplate)
assert(items[1].title == "Tailscale · 연결됨" and items[2].title == "내 Tailscale IP: 100.64.0.1")
check(0, { BackendState = "Stopped", TailscaleIPs = running.TailscaleIPs }, false)
check(0, running, true)
check(1, { BackendState = "NeedsLogin" }, false)
check(0, running, true)
check(1, {}, false)

-- Run with Hammerspoon: hs -c 'dofile("/absolute/path/to/dotfiles/tests/menubar-status.lua")'
local root = debug.getinfo(1, "S").source:sub(2):match("^(.*)/tests/")

local function test(module, command, args, activeOutput, activeTitle, inactiveTitle)
  local callback, items, tooltip, image
  local menu = {}
  function menu:returnToMenuBar()
    error("status item must not be reinserted")
  end
  function menu:removeFromMenuBar()
    error("status item must remain visible")
  end
  function menu:setTooltip(value)
    tooltip = value
    return self
  end
  function menu:setMenu(value)
    items = value
    return self
  end
  function menu:setIcon(value)
    image = value
    return self
  end
  local mock = setmetatable({
    configdir = root .. "/chezmoi/dot_hammerspoon",
    menubar = {
      new = function(inMenuBar)
        assert(inMenuBar == nil)
        return menu
      end,
    },
    fs = {
      attributes = function()
        return true
      end,
      symlinkAttributes = function()
        return { mode = "socket", dev = 1, ino = 2, modification = 3 }
      end,
    },
    task = {
      new = function(cmd, complete, argv)
        assert(cmd == command and table.concat(argv, " ") == args)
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
    pathwatcher = {
      new = function(_, refresh)
        return {
          start = function()
            return function()
              refresh({ "/private/var/run/wireguard/utun5.sock" })
            end
          end,
        }
      end,
    },
  }, { __index = hs })
  local refresh = assert(
    loadfile(
      root .. "/chezmoi/dot_hammerspoon/modules/" .. module .. "/status.lua",
      "t",
      setmetatable({ hs = mock }, { __index = _G })
    )
  )()
  assert(tooltip == inactiveTitle and items[1].title == tooltip and image)
  local inactiveImage = image
  refresh()
  callback(0, activeOutput)
  assert(tooltip == activeTitle and image ~= inactiveImage)
  refresh()
  callback(1, "")
  assert(tooltip == inactiveTitle and items[1].title == tooltip and image == inactiveImage)
end

test(
  "localsend",
  "/usr/sbin/lsof",
  "-nP +c 0 -a -c localsend-cli -iTCP -sTCP:LISTEN -Fc",
  "p123\nclocalsend-cli\n",
  "LocalSend CLI · 수신 대기 중",
  "LocalSend CLI · 수신 대기 안 함"
)
test(
  "wireguard",
  "/opt/homebrew/bin/wg",
  "show interfaces",
  "utun5\n",
  "WireGuard 터널 활성",
  "WireGuard 터널 없음"
)

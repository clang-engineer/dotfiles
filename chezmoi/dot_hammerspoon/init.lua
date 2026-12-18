hs.ipc.cliInstall() -- enable `hs` CLI for remote reload/eval

hs.loadSpoon("WindowHalfsAndThirds"):bindHotkeys({
  left_half = { { "ctrl", "alt" }, "left" },
  right_half = { { "ctrl", "alt" }, "right" },
  top_half = { { "ctrl", "alt" }, "up" },
  bottom_half = { { "ctrl", "alt" }, "down" },
  top_left = { { "ctrl", "alt" }, "u" },
  top_right = { { "ctrl", "alt" }, "i" },
  bottom_left = { { "ctrl", "alt" }, "j" },
  bottom_right = { { "ctrl", "alt" }, "k" },
  left_third = { { "ctrl", "alt" }, "d" },
  middle_third_h = { { "ctrl", "alt" }, "f" },
  right_third = { { "ctrl", "alt" }, "g" },
  left_two_third = { { "ctrl", "alt" }, "e" },
  right_two_third = { { "ctrl", "alt" }, "t" },
})

local previousFrames = {}
hs.hotkey.bind({ "ctrl", "alt" }, "return", function()
  local win = hs.window.focusedWindow()
  if not win then
    return
  end
  local id = win:id()
  local frame = win:frame()
  local screen = win:screen():frame()
  local max = hs.geometry.rect(screen.x, screen.y, screen.w, screen.h)
  if frame:equals(max) and previousFrames[id] then
    win:setFrame(previousFrames[id])
    previousFrames[id] = nil
  else
    previousFrames[id] = frame:copy()
    win:setFrame(max)
  end
end)

require("modules.aerospace-windows")
require("modules.keymap-help")
require("modules.wireguard.status")
require("modules.localsend.status")
require("modules.tailscale.status")

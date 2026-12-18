-- Run with: lua tests/window-layout.lua
local hotkeys, toggle = {}
local function rect(x, y, w, h)
  return {
    x = x,
    y = y,
    w = w,
    h = h,
    equals = function(self, other)
      return self.x == other.x and self.y == other.y and self.w == other.w and self.h == other.h
    end,
    copy = function(self)
      return rect(self.x, self.y, self.w, self.h)
    end,
  }
end
local frame = rect(100, 100, 400, 300)
local win = {
  id = function()
    return 1
  end,
  frame = function()
    return frame
  end,
  screen = function()
    return {
      frame = function()
        return rect(0, 0, 1000, 800)
      end,
    }
  end,
  setFrame = function(_, value)
    frame = value
  end,
}
local hs = {
  ipc = { cliInstall = function() end },
  loadSpoon = function(name)
    assert(name == "WindowHalfsAndThirds")
    return {
      bindHotkeys = function(_, mapping)
        hotkeys = mapping
      end,
    }
  end,
  hotkey = {
    bind = function(mods, key, callback)
      assert(mods[1] == "ctrl" and mods[2] == "alt" and key == "return")
      toggle = callback
    end,
  },
  window = {
    focusedWindow = function()
      return win
    end,
  },
  geometry = { rect = rect },
}
assert(loadfile("chezmoi/dot_hammerspoon/init.lua", "t", { hs = hs, require = function() end }))()
assert(hotkeys.left_half[2] == "left" and hotkeys.right_two_third[2] == "t")
assert(hotkeys.max_toggle == nil and hotkeys.center == nil)
toggle()
assert(frame:equals(rect(0, 0, 1000, 800)))
toggle()
assert(frame:equals(rect(100, 100, 400, 300)))
frame = rect(150, 150, 500, 400)
toggle()
toggle()
assert(frame:equals(rect(150, 150, 500, 400)))

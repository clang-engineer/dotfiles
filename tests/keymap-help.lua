-- Run with: lua tests/keymap-help.lua
local onClick, callback, shown, stopped, frame
local canvas = {
  show = function()
    shown = true
  end,
  delete = function()
    shown = false
  end,
  frame = function()
    return frame
  end,
}
local tap = {
  start = function(self)
    stopped = false
    return self
  end,
  stop = function()
    stopped = true
  end,
}
local hs = {
  menubar = {
    new = function()
      return {
        setIcon = function()
          return true
        end,
        setTooltip = function() end,
        setClickCallback = function(_, fn)
          onClick = fn
        end,
        frame = function()
          return { x = 10, y = 0, w = 20, h = 24 }
        end,
      }
    end,
  },
  image = {
    imageFromAppBundle = function()
      return {
        size = function()
          return true
        end,
      }
    end,
  },
  screen = {
    mainScreen = function()
      return {
        frame = function()
          return { x = 0, y = 0, w = 1000, h = 800 }
        end,
      }
    end,
  },
  canvas = {
    new = function(value)
      frame = value
      return canvas
    end,
  },
  eventtap = {
    event = { types = { leftMouseDown = 1, rightMouseDown = 2 } },
    new = function(types, fn)
      assert(types[1] == 1 and types[2] == 2)
      callback = fn
      return tap
    end,
  },
}
assert(loadfile("chezmoi/dot_hammerspoon/modules/keymap-help.lua", "t", { hs = hs })())
assert(onClick)
onClick()
assert(shown and not stopped)
local function click(x, y)
  return callback({
    location = function()
      return { x = x, y = y }
    end,
  })
end
assert(click(frame.x + 10, frame.y + 10) == false and shown and not stopped)
assert(click(15, 10) == false and shown and not stopped)
onClick()
assert(not shown and stopped)
onClick()
assert(shown and not stopped)
assert(click(0, 0) == false and not shown and stopped)
onClick()
assert(shown and not stopped)
onClick()
assert(not shown and stopped)

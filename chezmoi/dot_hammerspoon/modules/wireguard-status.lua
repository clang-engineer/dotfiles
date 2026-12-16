local wg = hs.fs.attributes("/opt/homebrew/bin/wg") and "/opt/homebrew/bin/wg" or "/usr/local/bin/wg"
if not hs.fs.attributes(wg) then
  return
end

local menu = hs.menubar.new(false)
if not menu then
  return
end
local task, pending
local function refresh()
  if task then
    pending = true
    return
  end
  task = hs.task.new(wg, function(code, stdout)
    task = nil
    if code == 0 and stdout:match("%S") then
      menu:returnToMenuBar():setTitle("WG"):setTooltip("WireGuard tunnel active")
    else
      menu:removeFromMenuBar()
    end
    if pending then
      pending = false
      refresh()
    end
  end, { "show", "interfaces" })
  if not (task and task:start()) then
    task = nil
    menu:removeFromMenuBar()
  end
end

-- The WireGuard runtime directory may not exist until the first tunnel starts.
local watcher = hs.pathwatcher
  .new("/private/var/run", function(paths)
    for _, path in ipairs(paths) do
      path = path:gsub("^/private", ""):gsub("/$", "")
      if path == "/var/run/wireguard" or path:match("^/var/run/wireguard/[^/]+%.sock$") then
        refresh()
        break
      end
    end
  end)
  :start()
refresh()
return watcher

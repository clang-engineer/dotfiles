local wg = hs.fs.attributes("/opt/homebrew/bin/wg") and "/opt/homebrew/bin/wg" or "/usr/local/bin/wg"
if not hs.fs.attributes(wg) then
  return
end

local menu = hs.menubar.new(false)
if not menu then
  return
end
local moduleDir = hs.configdir .. "/modules/wireguard"
local icon = hs.image.imageFromPath(moduleDir .. "/wireguard-icon.png")
if icon then
  icon:size({ w = 22, h = 22 })
end
local authorization = [[
on run argv
  set commandText to "/bin/sh -c " & quoted form of (item 1 of argv) & " sh " & quoted form of (item 2 of argv) & " " & quoted form of (item 3 of argv) & " " & quoted form of (item 4 of argv)
  try
    do shell script commandText with administrator privileges
  on error messageText number errorCode
    if errorCode is not -128 then error "WireGuard disconnect failed" number errorCode
  end try
end run
]]

local task, pending, disconnectTask
local refresh
local function disconnect(interface, identity)
  if disconnectTask then
    return
  end
  local helper = io.open(moduleDir .. "/wireguard-disconnect.sh", "r")
  local script
  if helper then
    script = helper:read("*a")
    helper:close()
  end
  if not script or script == "" then
    hs.alert.show("WireGuard 연결 해제를 시작하지 못했어요")
    return
  end
  disconnectTask = hs.task.new("/usr/bin/osascript", function(code)
    disconnectTask = nil
    if code ~= 0 then
      hs.alert.show("선택한 WireGuard 터널을 해제하지 못했어요")
    end
    refresh()
  end, { "-e", authorization, "--", script, interface, identity, wg:match("^(.+)/wg$") })
  if not (disconnectTask and disconnectTask:start()) then
    disconnectTask = nil
    hs.alert.show("WireGuard 연결 해제를 시작하지 못했어요")
  end
end

refresh = function()
  if task then
    pending = true
    return
  end
  task = hs.task.new(wg, function(code, stdout)
    task = nil
    local items = { { title = "활성 WireGuard", disabled = true } }
    if code == 0 then
      for interface in stdout:gmatch("%S+") do
        local socket = interface:match("^utun%d+$")
          and hs.fs.symlinkAttributes("/private/var/run/wireguard/" .. interface .. ".sock")
        if socket and socket.mode == "socket" then
          local identity = ("%d:%d:%d"):format(socket.dev, socket.ino, socket.modification)
          items[#items + 1] = {
            title = interface .. " 연결 해제…",
            fn = function()
              disconnect(interface, identity)
            end,
          }
        else
          items[#items + 1] = { title = interface, disabled = true }
        end
      end
    end
    if #items > 1 then
      menu:returnToMenuBar():setTooltip("WireGuard 터널 활성"):setMenu(items)
      if not (icon and menu:setIcon(icon, true)) then
        menu:setTitle("WG")
      end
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

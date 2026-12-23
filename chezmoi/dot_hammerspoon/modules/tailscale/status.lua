local cli = hs.fs.attributes("/opt/homebrew/bin/tailscale") and "/opt/homebrew/bin/tailscale"
  or "/usr/local/bin/tailscale"
local menu = hs.menubar.new()
if not menu then
  return
end

local icon = hs.image.imageFromPath(hs.configdir .. "/modules/tailscale/connected.png")
local inactiveIcon = hs.image.imageFromPath(hs.configdir .. "/modules/tailscale/inactive.png")
if icon then
  icon:size({ w = 22, h = 22 })
end
if inactiveIcon then
  inactiveIcon:size({ w = 22, h = 22 })
end
local visible, previousIP
local function update(connected, ip)
  if visible == connected and previousIP == ip then
    return
  end
  visible, previousIP = connected, ip
  local title = connected and "Tailscale · 연결됨" or "Tailscale · 연결 안 됨"
  local items = { { title = title, disabled = true } }
  if ip then
    items[#items + 1] = { title = "내 Tailscale IP: " .. ip, disabled = true }
  end
  menu:setTooltip(title):setMenu(items)
  local image = connected and icon or inactiveIcon
  if not (image and menu:setIcon(image, true)) then
    menu:setTitle("TS")
  end
end

local probe
local function refresh()
  if probe then
    return
  end
  if not hs.fs.attributes(cli) then
    update(false)
    return
  end
  probe = hs.task.new(cli, function(code, stdout)
    probe = nil
    local ok, status = pcall(hs.json.decode, stdout)
    local connected = code == 0 and ok and type(status) == "table" and status.BackendState == "Running"
    local ips = connected and status.TailscaleIPs
    local ip = type(ips) == "table" and ips[1]
    update(connected, type(ip) == "string" and ip or nil)
  end, { "status", "--json" })
  if not (probe and probe:start()) then
    probe = nil
    update(false)
  end
end
update(false)
refresh()
return hs.timer.doEvery(5, refresh)

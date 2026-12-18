local cli = hs.fs.attributes("/opt/homebrew/bin/tailscale") and "/opt/homebrew/bin/tailscale"
  or "/usr/local/bin/tailscale"
if not hs.fs.attributes(cli) then
  return
end

local menu = hs.menubar.new(false)
if not menu then
  return
end

local title = "Tailscale · 연결됨"
local icon = hs.image.imageFromPath(hs.configdir .. "/modules/tailscale/connected.png")
local visible, previousIP = false, nil
local function update(connected, ip)
  if visible == connected and previousIP == ip then
    return
  end
  visible, previousIP = connected, ip
  if not connected then
    menu:removeFromMenuBar()
    return
  end

  local items = { { title = title, disabled = true } }
  if ip then
    items[#items + 1] = { title = "내 Tailscale IP: " .. ip, disabled = true }
  end
  menu:returnToMenuBar():setTooltip(title):setMenu(items)
  if not (icon and menu:setIcon(icon:size({ w = 22, h = 22 }), true)) then
    menu:setTitle("TS")
  end
end

local probe
local function refresh()
  if probe then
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
refresh()
return hs.timer.doEvery(5, refresh)

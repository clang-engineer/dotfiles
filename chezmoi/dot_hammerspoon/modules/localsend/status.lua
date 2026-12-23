local menu = hs.menubar.new()
if not menu then
  return
end

local icon = hs.image.imageFromPath(hs.configdir .. "/modules/localsend/localsend-icon.png")
local inactiveIcon = hs.image.imageFromPath(hs.configdir .. "/modules/localsend/inactive.png")
if icon then
  icon:size({ w = 16, h = 16 })
end
if inactiveIcon then
  inactiveIcon:size({ w = 16, h = 16 })
end

local probe, visible
local function update(listening)
  if visible == listening then
    return
  end
  visible = listening
  local title = listening and "LocalSend CLI · 수신 대기 중" or "LocalSend CLI · 수신 대기 안 함"
  menu:setTooltip(title):setMenu({ { title = title, disabled = true } })
  local image = listening and icon or inactiveIcon
  if not (image and menu:setIcon(image, true)) then
    menu:setTitle("LS")
  end
end

local function refresh()
  if probe then
    return
  end
  probe = hs.task.new("/usr/sbin/lsof", function(code, stdout)
    probe = nil
    update(code == 0 and stdout:match("\nclocalsend%-cli\n") ~= nil)
  end, { "-nP", "+c", "0", "-a", "-c", "localsend-cli", "-iTCP", "-sTCP:LISTEN", "-Fc" })
  if not (probe and probe:start()) then
    probe = nil
    update(false)
  end
end

update(false)
refresh()
return hs.timer.doEvery(5, refresh)

local menu = hs.menubar.new(false)
if not menu then
  return
end

local title = "LocalSend CLI · 수신 대기 중"
local icon = hs.image.imageFromPath(hs.configdir .. "/modules/localsend/localsend-icon.png")
if icon then
  icon:size({ w = 16, h = 16 })
end

local probe, visible
local function update(listening)
  if visible == listening then
    return
  end
  visible = listening
  if listening then
    menu:returnToMenuBar():setTooltip(title):setMenu({ { title = title, disabled = true } })
    if not (icon and menu:setIcon(icon, true)) then
      menu:setTitle("LS")
    end
  else
    menu:removeFromMenuBar()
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

refresh()
return hs.timer.doEvery(5, refresh)

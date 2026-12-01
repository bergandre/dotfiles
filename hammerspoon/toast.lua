-- toasts for media / volume keys: the mac stand-in for mako (see mako/config for the look)
-- a toast with the same id replaces the previous one instead of stacking
-- toast{ id = "media", head = "Playing", body = "title\nartist", image = "/path.jpg", value = 40 }

local M = {}

-- colors come from matugen (random-wallpaper.sh), these are the fallback
-- read again for every toast: a new wallpaper needs no hammerspoon reload
local colors = { background = "#1e1e2e", text = "#cdd6f4", border = "#89b4fa", progress = "#313244" }
local function load_colors()
  local ok, generated = pcall(dofile, os.getenv("HOME") .. "/.hammerspoon/matugen-colors.lua")
  if ok and type(generated) == "table" then
    for k, v in pairs(generated) do colors[k] = v end
  end
end

local font = "JetBrainsMono Nerd Font"
local width, pad_x, pad_y, icon, gap = 360, 14, 12, 48, 6
-- sketchybar: y_offset 10 + height 39, then the same 6px gap mako keeps
local top, right = 55, 12
local timeout = 2

local shown = {} -- id -> { canvas, timer }
local order = {} -- ids, oldest first: stacked top to bottom

local function restack()
  local frame = hs.screen.mainScreen():fullFrame()
  local y = frame.y + top
  for _, id in ipairs(order) do
    local c = shown[id].canvas
    local f = c:frame()
    c:topLeft({ x = frame.x + frame.w - width - right, y = y })
    y = y + f.h + gap
  end
end

local function close(id)
  local t = shown[id]
  if not t then return end
  t.timer:stop()
  t.canvas:delete()
  shown[id] = nil
  for i, v in ipairs(order) do
    if v == id then table.remove(order, i) break end
  end
  restack()
end

function M.show(t)
  local id = t.id or "default"
  load_colors()
  local image = t.image and t.image ~= "" and hs.image.imageFromPath(t.image) or nil
  local text_x = pad_x + (image and icon + 10 or 0)
  local body = t.body or ""
  local _, lines = body:gsub("[^\n]+", "")
  local height = math.max(pad_y * 2 + 20 + lines * 18, image and icon + pad_y * 2 or 0)

  if shown[id] then
    shown[id].timer:stop()
    shown[id].canvas:delete()
  else
    table.insert(order, id)
  end

  local c = hs.canvas.new({ x = 0, y = 0, w = width, h = height })
  c:level(hs.canvas.windowLevels.overlay)
  c:behavior({ "canJoinAllSpaces", "stationary" })
  local box = { xRadius = 10, yRadius = 10 }
  c:appendElements({ type = "rectangle", action = "fill", fillColor = { hex = colors.background }, roundedRectRadii = box })
  -- value: the toast itself is the progress bar, like mako's progress-color
  if t.value then
    local v = math.max(0, math.min(100, t.value))
    c:appendElements(
      { type = "rectangle", action = "clip", roundedRectRadii = box },
      { type = "rectangle", action = "fill", fillColor = { hex = colors.progress },
        frame = { x = 0, y = 0, w = width * v / 100, h = height } },
      { type = "resetClip" }
    )
  end
  c:appendElements({ type = "rectangle", action = "stroke", strokeColor = { hex = colors.border }, strokeWidth = 2,
    roundedRectRadii = box, frame = { x = 1, y = 1, w = width - 2, h = height - 2 } })
  if image then
    c:appendElements({ type = "image", image = image, imageScaling = "scaleProportionally",
      frame = { x = pad_x, y = (height - icon) / 2, w = icon, h = icon } })
  end
  c:appendElements(
    { type = "text", text = t.head or "", textFont = font, textSize = 14, textColor = { hex = colors.text },
      textLineBreak = "truncateTail", frame = { x = text_x, y = pad_y - 2, w = width - text_x - pad_x, h = 20 } },
    { type = "text", text = body, textFont = font, textSize = 13, textColor = { hex = colors.text, alpha = 0.8 },
      textLineBreak = "truncateTail", frame = { x = text_x, y = pad_y + 20, w = width - text_x - pad_x, h = lines * 18 + 4 } }
  )
  c:show()

  shown[id] = { canvas = c, timer = hs.timer.doAfter(t.timeout or timeout, function() close(id) end) }
  restack()
end

-- media-toast.sh writes the toast as json and calls this through the hs cli: no shell quoting to get wrong
function M.file(path)
  local t = hs.json.read(path)
  if t then M.show(t) end
end

-- volume keys: the native osd is switched off by sketchybarrc, so show the level here
local device
local function watch_volume()
  if device then device:watcherStop() end
  device = hs.audiodevice.defaultOutputDevice()
  if not device then return end
  device:watcherCallback(function(_, event)
    if event ~= "vmvc" and event ~= "mute" then return end
    local vol = device:outputVolume()
    if not vol then return end
    vol = math.floor(vol + 0.5)
    local head = device:outputMuted() and "󰖁  Muted" or ("󰕾  Volume " .. vol .. "%")
    M.show({ id = "volume", head = head, body = device:name(), value = vol })
  end)
  device:watcherStart()
end

function M.start()
  watch_volume()
  hs.audiodevice.watcher.setCallback(function(event)
    if event == "dOut" then watch_volume() end
  end)
  hs.audiodevice.watcher.start()
end

return M

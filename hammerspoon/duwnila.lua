-- duwnila mode (hyper + d in .skhdrc): black over the wallpaper on every screen and every space, for
-- meetings; windows and desktop icons stay on top. Drawn here instead of swapping the wallpaper:
-- macOS redraws a new wallpaper space by space, which takes seconds, a canvas shows at once

local M = {}

local covers = {} -- one canvas per screen while it is on
local watcher -- screens that come or go while it is on get covered too

local function cover()
  for _, c in ipairs(covers) do c:delete() end
  covers = {}
  for _, screen in ipairs(hs.screen.allScreens()) do
    local c = hs.canvas.new(screen:fullFrame())
    c:appendElements({ type = "rectangle", action = "fill", fillColor = { hex = "#000000" } })
    -- right above the wallpaper, under the desktop icons and every window
    c:level(hs.canvas.windowLevels.desktop + 1)
    c:behavior({ "canJoinAllSpaces", "stationary" })
    c:show()
    table.insert(covers, c)
  end
end

function M.toggle()
  local on = #covers == 0
  if on then
    cover()
    watcher = watcher or hs.screen.watcher.new(cover)
    watcher:start()
  else
    watcher:stop()
    for _, c in ipairs(covers) do c:delete() end
    covers = {}
  end
  toast.show({ id = "duwnila", head = "󰈉  Duwnila mode", body = on and "wallpapers hidden" or "wallpapers are back" })
end

return M

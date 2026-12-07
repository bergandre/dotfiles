-- hammerspoon only draws here, toasts and duwnila mode: no hotkeys, no window management (that is skhd + yabai)

hs.autoLaunch(true)
hs.dockIcon(false)

-- lets the hs cli talk to this instance (media-toast.sh, audio-out.sh, hyper + d)
require("hs.ipc")

toast = require("toast")
toast.start()

-- black over the wallpapers for meetings, hyper + d in .skhdrc
duwnila = require("duwnila")

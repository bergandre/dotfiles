-- hammerspoon only draws toasts here: no hotkeys, no window management (that is skhd + yabai)

hs.autoLaunch(true)
hs.dockIcon(false)

-- lets the hs cli talk to this instance (media-toast.sh, audio-out.sh)
require("hs.ipc")

toast = require("toast")
toast.start()

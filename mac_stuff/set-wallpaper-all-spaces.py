#!/usr/bin/env python3
"""Set wallpaper on ALL spaces on macOS using private APIs.

Usage:
    set-wallpaper-all-spaces.py <wallpaper>                  same image everywhere
    set-wallpaper-all-spaces.py <display_uuid>=<wallpaper>.. per display; repeat a display to give
                                                             its spaces one image each, in order
    set-wallpaper-all-spaces.py --displays                   list "<uuid> <width> <height> <spaces>
                                                             <current space index>", main first

Based on: https://gist.github.com/RhetTbull/86394ac9c2cc1096e510775dee14ae08
"""

import sys
import objc
from CoreFoundation import CFUUIDCreateFromString
from Foundation import NSBundle

# Load private functions from HIServices framework
bndl = NSBundle.bundleWithPath_(
    objc.pathForFramework(
        "/System/Library/Frameworks/ApplicationServices.framework/"
        "Versions/A/Frameworks/HIServices.framework/"
        "Versions/A/HIServices"
    )
)
objc.loadBundleFunctions(
    bndl,
    globals(),
    [
        ("DesktopPictureCopyDisplayForSpace", b"^{__CFDictionary=}Ii^{__CFString=}"),
        ("DesktopPictureSetDisplayForSpace", b"vI^{__CFDictionary=}ii^{__CFString=}"),
    ],
)

# Load private functions from CoreGraphics framework
bndl = NSBundle.bundleWithPath_(
    objc.pathForFramework(
        "/System/Library/Frameworks/CoreGraphics.framework/Versions/A/CoreGraphics"
    )
)
objc.loadBundleFunctions(
    bndl,
    globals(),
    [
        ("_CGSDefaultConnection", b"i"),
        (
            "CGSCopyManagedDisplaySpaces",
            b"^{__CFArray=}i",
            "",
            {"retval": {"already_retained": True}},
        ),
        ("CGMainDisplayID", b"I"),
        ("CGSGetDisplayForUUID", b"I^{__CFUUID=}"),
        ("CGDisplayPixelsWide", b"QI"),
        ("CGDisplayPixelsHigh", b"QI"),
    ],
)


def display_id_for(display_uuid):
    # with "Displays have separate Spaces" off there is one display called "Main"
    if display_uuid == "Main":
        return CGMainDisplayID()
    return CGSGetDisplayForUUID(CFUUIDCreateFromString(None, display_uuid))


def list_displays():
    """Print uuid, size, space count and current space index per display, main first."""
    main_id = CGMainDisplayID()
    displays = []
    for display_space_info in CGSCopyManagedDisplaySpaces(_CGSDefaultConnection()):
        display_uuid = display_space_info["Display Identifier"]
        display_id = display_id_for(display_uuid)
        spaces = [space_info["uuid"] for space_info in display_space_info["Spaces"]]
        current = display_space_info.get("Current Space", {}).get("uuid")
        current_index = spaces.index(current) if current in spaces else 0
        displays.append((display_id != main_id, display_uuid, display_id, len(spaces), current_index))
    for _, display_uuid, display_id, space_count, current_index in sorted(displays):
        print(
            display_uuid,
            CGDisplayPixelsWide(display_id),
            CGDisplayPixelsHigh(display_id),
            space_count,
            current_index,
        )


def set_wallpaper(wallpapers, default=None):
    """Set wallpaper on all spaces; wallpapers maps display uuid to a list of image
    paths, handed out to that display's spaces in order (wrapping around)."""
    count = 0
    for display_space_info in CGSCopyManagedDisplaySpaces(_CGSDefaultConnection()):
        display_uuid = display_space_info["Display Identifier"]
        paths = wallpapers.get(display_uuid) or ([default] if default else [])
        if not paths:
            continue
        display_id = display_id_for(display_uuid)
        for i, space_info in enumerate(display_space_info["Spaces"]):
            DesktopPictureSetDisplayForSpace(
                display_id, {"ImageFilePath": paths[i % len(paths)]}, 0, 0, space_info["uuid"]
            )
            count += 1

    print(f"Set wallpaper on {count} space(s)")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    if sys.argv[1] == "--displays":
        list_displays()
        sys.exit(0)
    wallpapers, default = {}, None
    for arg in sys.argv[1:]:
        display_uuid, sep, path = arg.partition("=")
        if sep and not arg.startswith("/"):
            wallpapers.setdefault(display_uuid, []).append(path)
        else:
            default = arg
    set_wallpaper(wallpapers, default)

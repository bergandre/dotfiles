#!/usr/bin/env python3
"""Set wallpaper on ALL spaces on macOS using private APIs.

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
    ],
)


class OSXSpace:
    def __init__(self, uuid, display_uuid, managed_space_id, id64, type_, wsid):
        self.uuid = uuid
        self.display_uuid = display_uuid
        self.managed_space_id = managed_space_id
        self.id64 = id64
        self.type = type_
        self.wsid = wsid

    def __repr__(self):
        return f"<OSXSpace uuid:'{self.uuid}' managedSpaceID:{self.managed_space_id}>"


def set_wallpaper(wallpaper_path):
    """Set wallpaper on all spaces across all displays."""
    spaces_per_display_info = CGSCopyManagedDisplaySpaces(_CGSDefaultConnection())
    all_spaces = []

    for display_space_info in spaces_per_display_info:
        display_uuid = display_space_info["Display Identifier"]
        for space_info in display_space_info["Spaces"]:
            space = OSXSpace(
                space_info["uuid"],
                display_uuid,
                space_info["ManagedSpaceID"],
                space_info.get("id64", 0),
                space_info.get("type", 0),
                space_info.get("wsid", 0),
            )
            all_spaces.append(space)

    for space in all_spaces:
        display_uuid = CFUUIDCreateFromString(None, space.display_uuid)
        display_id = CGSGetDisplayForUUID(display_uuid)
        DesktopPictureSetDisplayForSpace(
            display_id, {"ImageFilePath": wallpaper_path}, 0, 0, space.uuid
        )
    
    print(f"Set wallpaper on {len(all_spaces)} space(s)")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(f"Usage: {sys.argv[0]} <wallpaper_path>")
        sys.exit(1)
    set_wallpaper(sys.argv[1])

import ctypes

# A point is one pixel on a plain display, so the 15 that suits the laptop's
# panel comes out a third smaller on a desk monitor than 16 does under Hyprland.
graphics = ctypes.CDLL("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics")
if not graphics.CGDisplayIsBuiltin(graphics.CGMainDisplayID()):
    print("font_size 21.0")

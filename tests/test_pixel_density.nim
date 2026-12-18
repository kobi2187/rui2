## pixel_density.nim's arithmetic and the text cache's font scaling, without a window.

import std/[unittest, math]
import rui_core
import rui_drawing

suite "pixel density":
  teardown: pixelScale = 1

  test "1x changes nothing":
    pixelScale = 1
    check snapLogical(10.4) == 10
    check physicalExtent(10.4) == 10
    check toPhysical(3) == 3 and toLogical(3) == 3

  test "fractional scales land on physical pixels":
    pixelScale = 2.625                     # a 420 dpi phone
    check physicalExtent(360) == 945
    check abs(snapLogical(10.1) * 2.625 - round(10.1 * 2.625)) < 1e-4
    check physicalExtent(0.1) == 1         # never empty
    check toPhysical(16) == 42 and toLogical(42) == 16

  test "fonts scale by their size":
    check scaledFont("Roboto Bold 14", 2) == "Roboto Bold 28.000"
    check scaledFont("Sans 10.5", 3) == "Sans 31.500"
    check scaledFont("Roboto", 2) == "Roboto 20.000"
    check scaledFont("Roboto 14", 1) == "Roboto 14"

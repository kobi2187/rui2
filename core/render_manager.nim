## Render manager - centralized helpers for RenderTexture lifecycle.
## Provides consistent creation, resizing, begin/end render and cleanup helpers
## to avoid duplication and ensure isRenderTextureValid/unloadRenderTexture
## checks are used consistently.

import raylib
import std/options
import core/gpu_utils
import types

when defined(useGraphics):

  proc ensureRenderTexture*(optRT: var Option[RenderTexture2D], width, height: int32): Option[RenderTexture2D] =
    ## Ensure optRT is a render texture with given size. If existing texture
    ## has mismatched size it will be freed and replaced. Returns the held
    ## RenderTexture2D inside an Option when successful.
    if width <= 0 or height <= 0:
      return none(RenderTexture2D)

    if optRT.isSome:
      let rt = optRT.get()
      # The attachment texture stores width/height in its Texture field.
      if rt.texture.width == width and rt.texture.height == height:
        return some(rt)
      # Size mismatch -> free existing one first
      freeOptRenderTexture(optRT)

    # Create a new render target and store it
    let created = loadRenderTexture(width, height)
    optRT = some(created)
    return some(created)

  proc beginRenderTo*(optRT: Option[RenderTexture2D]) =
    ## Begin rendering to the given Option-run render target. Call only when
    ## the option is Some(). This checks validity before calling beginTextureMode.
    if optRT.isNone:
      return
    let rt = optRT.get()
    if isRenderTextureValid(rt):
      beginTextureMode(rt)

  proc endRender*() =
    ## End current texture mode.
    endTextureMode()

  proc freeRenderTexture*(optRT: var Option[RenderTexture2D]) =
    ## Free the optional render texture using gpu_utils helper
    freeOptRenderTexture(optRT)

  proc drawCachedRenderTexture*(optRT: Option[RenderTexture2D], x, y: float32) =
    ## Draw the cached render texture's color attachment if present.
    if optRT.isSome:
      let rt = optRT.get()
      if isRenderTextureValid(rt):
        drawTexture(rt.texture, x.int32, y.int32, White)

else:
  proc ensureRenderTexture*(optRT: var Option[RenderTexture2D], width, height: int32): Option[RenderTexture2D] =
    # Headless stub
    none(RenderTexture2D)
  proc beginRenderTo*(optRT: Option[RenderTexture2D]) = discard
  proc endRender*() = discard
  proc freeRenderTexture*(optRT: var Option[RenderTexture2D]) = optRT = none(RenderTexture2D)
  proc drawCachedRenderTexture*(optRT: Option[RenderTexture2D], x, y: float32) = discard

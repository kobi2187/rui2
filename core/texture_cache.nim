## Simple Texture Cache for file-backed textures
## Centralized load/unload, memory accounting, and LRU eviction.

import raylib
import std/[tables, times, options]

## NOTE:
## - This module provides a small, centralized texture cache for file-backed textures.
## - Textures are GPU resources (VRAM). We explicitly load/unload textures and track
##   memory usage so the app can evict least-recently-used textures when needed.

when defined(useGraphics):
  ## Only meaningful when graphics enabled
  ## TextureHolder: owning heap wrapper for a Texture2D. Using a ref object gives us
  ## a stable address (pointer) to the underlying Texture2D even if the cache table
  ## rehashes or mutates. The holder also stores metadata used for eviction.
  type
    TextureHolder* = ref object
      texture*: Texture2D
      lastUsed*: Time
      memoryBytes*: int

  type TextureCache* = object
    textures*: Table[string, TextureHolder]
    maxTextureMemoryMB*: int
    maxEntries*: int
    currentMemoryBytes*: int

  var globalTextureCache*: TextureCache = TextureCache(
    textures: initTable[string, TextureHolder](),
    maxTextureMemoryMB: 100,
    maxEntries: 1000,
    currentMemoryBytes: 0
  )

  proc estimateTextureBytes*(t: Texture2D): int =
    ## Rough RGBA size
    int(t.width) * int(t.height) * 4

  proc findOldestEntry*(cache: TextureCache): tuple[key: string, found: bool] =
    if cache.textures.len == 0:
      return ("", false)
    var oldest: string = ""
    var oldestTime = now()
    var found = false
    for k, v in cache.textures.pairs:
      if not found or v.lastUsed < oldestTime:
        oldest = k
        oldestTime = v.lastUsed
        found = true
    (oldest, found)

  proc unloadEntry*(cache: var TextureCache, key: string) =
    if key in cache.textures:
      let h = cache.textures[key]
      if isTextureValid(h.texture):
        {.emit: "UnloadTexture(`h.texture`);".}
      cache.currentMemoryBytes -= h.memoryBytes
      cache.textures.del(key)

  proc evictLRU*(cache: var TextureCache) =
    let (k, found) = cache.findOldestEntry()
    if found:
      cache.unloadEntry(k)

  proc maxCacheBytes*(cache: TextureCache): int =
    cache.maxTextureMemoryMB * 1024 * 1024

  proc wouldExceedMemory*(cache: TextureCache, newBytes: int): bool =
    cache.currentMemoryBytes + newBytes > cache.maxCacheBytes()

  proc evictUntilSpace*(cache: var TextureCache, newBytes: int) =
    while cache.wouldExceedMemory(newBytes) and cache.textures.len > 0:
      cache.evictLRU()

  proc evictUntilBelowMax*(cache: var TextureCache) =
    while cache.textures.len >= cache.maxEntries and cache.textures.len > 0:
      cache.evictLRU()

  proc evictIfNeeded*(cache: var TextureCache, newBytes: int) =
    cache.evictUntilSpace(newBytes)
    cache.evictUntilBelowMax()

  proc getTexturePtr*(path: string): Option[ptr Texture2D] =
    ## Try to return a stable pointer to a cached texture. If the texture does not
    ## exist or failed to load, return `none(ptr Texture2D)`.
    ##
    ## Notes:
    ## - Returned pointer is stable as long as the corresponding TextureHolder
    ##   remains in the cache. If you plan to keep a pointer across cache mutation
    ##   (e.g., manual deletion), consider copying the texture or re-acquiring it later.
    ## - Use `isSome`/`isNone` and `get()` when using the result.

    if path.len == 0:
      return none(ptr Texture2D)

    # Already cached -> update LRU timestamp and return pointer
    if path in globalTextureCache.textures:
      let h = globalTextureCache.textures[path]
      h.lastUsed = now()
      return some(addr h.texture)

    # Not cached -> try loading from file
    let tex = loadTexture(path)
    if tex.id == 0:
      # Load failed
      return none(ptr Texture2D)

    # Estimate memory usage and evict if necessary before insertion
    let bytes = estimateTextureBytes(tex)
    evictIfNeeded(globalTextureCache, bytes)

    # Insert holder and update accounting
    let holder = TextureHolder(texture: tex, lastUsed: now(), memoryBytes: bytes)
    globalTextureCache.textures[path] = holder
    globalTextureCache.currentMemoryBytes += bytes
    return some(addr holder.texture)

  proc unloadAllTextures*(cache: var TextureCache) =
    for k in cache.textures.keys:
      cache.unloadEntry(k)

  proc clearCache*(cache: var TextureCache) =
    cache.unloadAllTextures()
    cache.textures.clear()
    cache.currentMemoryBytes = 0

else:
  ## Non-graphics stubs: return `none` to indicate no texture available
  proc getTexturePtr*(path: string): Option[ptr Texture2D] =
    return none(ptr Texture2D)

  proc clearCache*(cache: var TextureCache) =
    discard

## v1.0.5.1

## Added:
- Mini player styles in Theme: Floating card or Docked bar, with a preview for each
- Docked bar: drag up to widen, then rise into the full player (nav slides away, dim backdrop, title / play / close); drag down to close
- Mini player and full player share one card and one video frame; open and close use a spring scale
- Free drag anywhere on screen, including behind the bottom navigation bar and the side rail
- Pinch to resize with a bouncy spring-back; fling and drop on one physics engine
- Videos opened from other apps play in a standalone viewer; Back returns to the other app
- Import AI model: copy your own model files or list.json into the app's private data
- Real file name for opened and imported videos
- Version row shows GitHub or F-Droid build

## Improvement:
- Navigation bar slides down while the player opens and back up when it minimizes
- A new video slides up from the bottom when no mini player is showing
- Faster open and close: the video is not rebuilt or duplicated when you expand or minimize
- Videos from other apps are read in place, with no copy to cache
- Deleting from the player removes only the library entry; playback keeps going and a "Deleted" message appears
- F-Droid build opens its package page and never asks for installer permission
- APKs are named Video_Player_[Version]_[Architecture]_b-[Channel]
- Navigation rail width is measured from layout instead of a fixed pixel value

## Fixed:
- Videos opened from another app showed 0 B for the size
- Opening a video from another app a second time
- Wrong info for videos opened from other apps (content URI)
- Player crash when the playlist does not contain the opened video
- Crash in the narrow YouTube layout
- Empty open-source licenses page
- Docked mini bar painting over the bottom navigation bar

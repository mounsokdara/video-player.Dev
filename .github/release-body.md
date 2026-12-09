## v1.0.5.1

## Added:
- Mini player styles in Theme: Floating card or Docked bar (drag up: the bar widens, then rises into the player with the navigation bar sliding away, a dim backdrop, title, play and close sliding out; drag down to close), with a preview for each
- Mini player rewrite: the mini player and the full player are now one card with one video frame. Opening grows the card with a spring scale animation, closing shrinks it back. The player controls (both Player styles) fade in and out smoothly and stay hidden in the mini player
- Videos opened from other apps play in a standalone viewer; Back returns you to the other app
- Import AI model: copy your own model files or list.json into the app's private data
- Mini player: free resize that springs back with a bounce, plus a bouncy fling and drop, all on one spring physics engine
- The real file name shows for opened and imported videos
- The Version row shows whether this is the GitHub or F-Droid build

## Improvement:
- The navigation bar slides down while the player opens and back up when it minimizes; the mini player uses its real height as a safe zone
- A new video slides up from the bottom when no mini player is showing; the mini player keeps clear of the navigation bar
- Faster open and close: the video is never rebuilt or duplicated when you expand or minimize
- Videos from other apps are read in place, with no copy to cache
- Deleting from the player removes only the library entry; playback keeps going and a "Deleted" message appears
- F-Droid build opens its package page and never asks for installer permission
- APKs are named Video_Player_[Version]_[Architecture]_b-[Channel]

## Fixed:
- Videos opened from another app showed 0 B for the size
- Opening a video from another app a second time
- Wrong info for videos opened from other apps (content URI)
- Player crash when the playlist does not contain the opened video
- Crash in the narrow YouTube layout
- Empty open-source licenses page

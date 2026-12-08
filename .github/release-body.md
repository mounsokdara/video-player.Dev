## v1.0.5.1

## Added:
- Videos opened from other apps play in a standalone viewer; Back returns you to the other app
- Import AI model: copy your own model files or list.json into the app's private data
- Mini player: free resize that springs back with a bounce, plus a bouncy fling and drop, all on one spring physics engine
- The real file name shows for opened and imported videos
- The Version row shows whether this is the GitHub or F-Droid build

## Improvement:
- Videos from other apps are read in place, with no copy to cache
- Deleting from the player removes only the library entry; playback keeps going and a "Deleted" message appears
- F-Droid build opens its package page and never asks for installer permission
- APKs are named Video_Player_[Version]_[Architecture]_b-[Channel]

## Fixed:
- Opening a video from another app a second time
- Wrong info for videos opened from other apps (content URI)
- Player crash when the playlist does not contain the opened video
- Crash in the narrow YouTube layout
- Empty open-source licenses page

## v1.0.5.1

## Added:
- Mini player styles in Theme: Floating card, Docked bar, with a preview for each
- Boncy effect
- Import AI model (untested)
- Tell you exctaly what build type youre using eg: Guthib or fdroid
- Delete Message
## Improvement:
- Navigation bar slides down while the player opens and back up when it minimizes and new close/open animation
- Player rewrite code based stack them in 1 group instead use duplicate UI
- Re-Wrote hard coded mini player safe zone and hard code scale
- Videos from other apps are read in place, with no copy to cache
- F-Droid build No longer ask for app installer permission when we try to do an update (due to thier advice "MR")
- APKs are named Video_Player_[Version]_[Architecture]_b-[Channel]
## Fixed:
- When open from another app the video player dosent exit but it's instead go to the home screen
- Player crash when the playlist does not contain the opened video
- App crashes when you resize to the smallest horizontal

## v1.0.5.1

## Added
- Seven mini player styles in Theme: Classic card, Title card, Bottom dock, Pill dock, Tap overlay, Control card and Corner card, each with a live preview of the real controls
- Pill dock, a floating rounded pill that stays still while you slide, then opens or closes when you let go, and a tap opens the player
- Tap overlay card with expand, close, rewind, play and forward over the video
- Force always play: keep playback going when another app uses media (optional, in Video settings)
- Copy / move progress UI with file size, timer, speed, item count (1/9), cancel, keep screen on, and a Background button that hides the dialog without battery permission
- Transfer progress notification with the same progress text; tap the notification to show the dialog again, Cancel on the notification stops the job
- Bouncy effect
- Import AI model (untested)
- Shows exactly which build type you are using, for example GitHub or F-Droid
- Delete message

## Improvement
- Navigation bar slides down while the player opens and back up when it minimizes, with a new close and open animation
- Player rewrite, the code is stacked in one group instead of duplicating the UI
- Rewrote the hardcoded mini player safe zone and scale
- Mini player stays under the bottom navigation bar (clip group / lower paint order than the stack bar) while minimized
- Mini player card follows the shape of the video, from 9 by 19 up to 18 by 9
- Bottom dock keeps a locked thumbnail size and the video is zoomed to fill it
- Round mini player buttons shrink while pressed
- Playback progress line on the mini player uses the theme color
- Equalizer rewritten as one shared effect for the whole app, so it stays connected while paused and when you open or close the equalizer page
- Videos from other apps are read in place, with no copy to cache
- F-Droid build no longer asks for the app installer permission when you update, following their advice "MR"
- APKs are named Video_Player_[Version]_[Architecture]_b-[Channel]
- CI installs the Flutter NDK before the release APK build

## Fixed
- When you rotate your phone to horizontal reverse, the navigation bar had too much empty space. The rail now starts at the screen edge, only the right side still uses the right padding, and the mini player left inset is the measured rail width only
- Sticky mini arrow could sit under the rail clip; park left peeks the arrow past the rail and keeps arrow Y in the safe zone
- Equalizer disconnected when you paused and opened the equalizer page, until you turned it on again or resumed the video
- Buttons on mini player cards maximized the player instead of doing their action
- Pill dock left a dark band under the video while it settled
- When opened from another app, the video player doesn't exit but goes to the home screen instead
- Player crash when the playlist does not contain the opened video
- App crashes when you resize to the smallest horizontal
- Auto Resume in background bug: When you play a video then switch to another app after you paused a video from another app, this cause my app to play in the background even though you have background turn on

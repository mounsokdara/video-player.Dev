# Changelog

Compared with the public v1.0.6 build. The app version is still 1.0.7+16 and is not changed here.

## 1.0.7 (unreleased)

## New
- Live Caption asks before it downloads anything: the speech engine is native code from github.com that F-Droid does not build or review, and the Whisper models come from huggingface.co
- Downloading a model without the speech engine offers to get it now, or Later, with its size shown
- The AI model needed tile in Live Caption opens the Download screen
- Live Caption model list (name, download link, description) is kept in app data
- A confirmation is shown before an AI model downloads
- Open source licenses shows the app license and everything it uses, all readable in the app
- Picture-in-picture shows only the video and captions, with previous, play/pause and next buttons, even when the equalizer or playlist is open
- Videos opened from another app share one app window instead of opening a second one
- The mini player can be opened or closed while its animation is still running
- Paste, move and rename show a "File already exists" dialog: Copy and replace, Skip this file, Rename to keep both file, and Apply to subsequent conflicts
- Rename keeps the file name under 256 bytes (UTF-8). Typing or pasting past 255 bytes is blocked and shows "Your file name is too long. It must be lower than 256 bytes long."

## AI models
- Import a whole folder, every model inside it is found
- Importing or pasting a model that already exists asks to replace or rename it, with Apply to subsequent conflicts
- My models and Imported models lists: tap one to set it as default, rename, see details, export or delete

## Improvement
- Network description lists every host the app can contact (api.github.com, github.com, release-assets.githubusercontent.com, huggingface.co, us.aws.cdn.hf.co)
- Links are clickable in the changelog, update dialog, console and every open source license
- Changelog and open source licenses show formatted Markdown
- Conflict dialog and progress dialog appear one at a time, not stacked
- Duplicate copies are named "name (1).ext" instead of "name_copy.ext"

## Fixed
- Tap ripples and seek arcs no longer replay after resuming, or after YouTube minimize / maximize
- Tap ripples are drawn under the player controls, not on top of them
- Mini player: a tap only opens while its animation runs, it no longer minimizes
- Later button in the model download dialog uses the right argument order
- Model download dialog uses "No" instead of "Cancel", and the requested wording
- Activities open once (singleTop), so the same screen is not opened twice
- Default model showed Whisper Base for imported models
- Importing large files no longer freezes the screen

## Build (not user-facing)
- F-Droid CI retries when the Gradle plugin portal fails to serve a plugin
- The asset list is kept out of the repo and generated during builds
- version.txt uses the new version format

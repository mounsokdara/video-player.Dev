## v1.0.7

## Improvement
- Live Caption asks before it downloads anything: the speech engine is native code from github.com that F-Droid does not build or review, and the Whisper models come from huggingface.co
- The Network description lists every host the app can contact (api.github.com, github.com, release-assets.githubusercontent.com, huggingface.co, us.aws.cdn.hf.co)
- The version tag points at the commit that was released
- Links are clickable in the changelog, update dialog, console and every open source license
- Changelog and open source licenses show formatted Markdown
- Picture-in-picture shows only the video and captions, with previous, play/pause and next buttons, even when the equalizer or playlist is open
- Videos opened from another app share the app window instead of opening a second one
- Conflict dialog and progress dialog appear one at a time, not stacked
- Duplicate copies are named "name (1).ext" instead of "name_copy.ext"

## New
- The mini player can be opened or closed while its animation is still running
- Live Caption model list (name, download link, description) is kept in app data
- A confirmation is shown before an AI model downloads
- Open source licenses shows the app license and everything it uses, all readable in the app
- Downloading a model without the speech engine offers to get it now, or Later, with its size shown
- The AI model needed tile in Live Caption opens the Download screen
- Paste, move and rename show a "File already exists" dialog: Copy and replace, Skip this file, Rename to keep both file, and Apply to subsequent conflicts
- Rename keeps the file name under 256 bytes (UTF-8). Typing or pasting past 255 bytes is blocked and shows "Your file name is too long. It must be lower than 256 bytes long."

## AI models
- Import a whole folder, every model inside it is found
- Importing a model that already exists asks to replace or rename it, with Apply to subsequent conflicts
- My models and Imported models lists, tap one to set as default, rename, see details, export or delete
- Importing or pasting a model that already exists asks to replace or rename it, with Apply to subsequent conflicts

## Removed
- Importing a list.json model list

## Fixed
- Default model showed Whisper Base for imported models
- Importing large files no longer freezes the screen
- AVI and FLV files showed a crash report, now a short unsupported format message and the file is not marked deleted
- Opening a second video from another app kept playing the first one, now it replaces it
- Status bar icons were white on white in light mode on About and Equalizer
- The same screen no longer opens twice
- A narrow mini title bar keeps the title, folder and buttons
- Tap ripples, seek arcs and the play/pause burst no longer play again after the app is minimized and reopened, or when the YouTube player is minimized or maximized, and they are drawn under the controls instead of on top of them
- Mini player: a tap only opens while its animation runs, it no longer minimizes
- Later button in the model download dialog uses the right argument order
- Model download dialog uses "No" instead of "Cancel", and the requested wording

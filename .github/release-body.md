## v1.0.7

## Improvement
- The mini player and the Changelog page show a skeleton placeholder while loading, instead of a spinner
- Live Caption asks before it downloads anything: the speech engine is native code from github.com that F-Droid does not build or review, and the Whisper models come from huggingface.co
- The Network description lists every host the app can contact (api.github.com, github.com, release-assets.githubusercontent.com, huggingface.co, us.aws.cdn.hf.co)
- The version tag points at the commit that was released
- Links are clickable in the changelog, update dialog, console and every open source license
- Changelog and open source licenses show formatted Markdown
- Picture-in-picture has previous, play/pause and next buttons
- Videos opened from another app share the app window instead of opening a second one
- Duplicate copies are named "name (1).ext" instead of "name_copy.ext"

## New
- Cancelling a copy or move asks for confirmation first, in the same dialog
- The mini player can be opened or closed while its animation is still running
- The mini player can be dragged while it is still opening or closing
- Live Caption model list (name, download link, description) is kept in app data
- A confirmation is shown before an AI model downloads
- Open source licenses shows the app license and everything it uses, all readable in the app
- Downloading a model without the speech engine offers to get it now, or Later, with its size shown
- The AI model needed tile in Live Caption opens the Download screen
- Paste, move and rename show a "File already exists" dialog: Copy and replace, Skip this file, Rename to keep both file, and Apply to subsequent conflicts. The dialog has a maximum size and scrolls on short screens. Keep both saves as "name (1).ext" without asking for a name; if that name would be over 255 bytes, the rename choice is disabled, Skip is preselected, and files skipped for this are reported in a snackbar
- Rename keeps the file name under 256 bytes (UTF-8). The rename box shows a byte counter, and typing or pasting past 255 bytes is blocked with "Your file name is too long. It must be lower than 256 bytes long." shown under the box

## AI models
- Import a whole folder, every model inside it is found
- Importing a model that already exists asks to replace or rename it, with Apply to subsequent conflicts
- My models and Imported models lists, tap one to set as default, rename, see details, export or delete

## Removed
- Importing a list.json model list

## Fixed
- Picture-in-picture showed the whole app screen (controls, equalizer, playlist), now only the video and captions
- A video no longer starts playing while the mini player is hidden on the side
- Default model showed Whisper Base for imported models
- Importing large files no longer freezes the screen
- AVI and FLV files showed a crash report, now a short unsupported format message and the file is not marked deleted
- Opening a second video from another app kept playing the first one, now it replaces it
- Status bar icons were white on white in light mode on About and Equalizer
- The same screen no longer opens twice
- Tap ripples, seek arcs and the play/pause burst no longer play again after the app is minimized and reopened, or when the YouTube player is minimized or maximized, and they are drawn under the controls instead of on top of them

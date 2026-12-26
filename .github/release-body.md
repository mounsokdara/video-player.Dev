## v1.0.7

## Improvement
- Live Caption asks before it downloads anything: the speech engine is native code from github.com that F-Droid does not build or review, and the Whisper models come from huggingface.co
- The Network description lists every host the app can contact (api.github.com, github.com, release-assets.githubusercontent.com, huggingface.co, us.aws.cdn.hf.co)
- The version tag points at the commit that was released
- Links are clickable in the changelog, update dialog, console and every open source license
- Changelog and open source licenses show formatted Markdown
- Picture-in-picture shows only the video and captions, with previous, play/pause and next buttons
- Videos opened from another app share the app window instead of opening a second one

## New since the last build
- The mini player can be opened or closed while its animation is still running
- Live Caption model list (name, download link, description) is kept in app data, list.json import is removed
- Simpler model download confirmation
- Open source licenses shows the app license and everything it uses, all readable in the app
- Downloading a model without the speech engine offers to get it now, or Later, with its size shown
- AI models can be downloaded while the speech engine is still downloading
- The AI model needed tile in Live Caption opens the Download screen

## AI models
- Import a whole folder, every model inside it is found
- Importing a model that already exists asks to replace or rename it, with Apply to subsequent conflicts
- My models and Imported models lists, tap one to set as default, rename, see details, export or delete

## Fixed
- Deleting an imported model now removes its files
- Default model showed Whisper Base for imported models
- Importing large files no longer freezes the screen
- AVI and FLV files showed a crash report, now a short unsupported format message and the file is not marked deleted
- Opening a second video from another app kept playing the first one, now it replaces it
- Status bar icons were white on white in light mode on About and Equalizer
- The same screen no longer opens twice
- A narrow mini title bar keeps the title, folder and buttons

## v1.0.7

## Improvement
- Live Caption asks before it downloads anything: the speech engine is native code from github.com that F-Droid does not build or review, and the Whisper models come from huggingface.co
- The Network description lists every host the app can contact (api.github.com, github.com, release-assets.githubusercontent.com, huggingface.co, us.aws.cdn.hf.co)
- The version tag points at the commit that was released

## New since the last build
- The mini player can be opened or closed while its animation is still running
- Live Caption model list (name, download link, description) is kept in app data, list.json import is removed
- Simpler model download confirmation
- Open source licenses shows the app license and everything it uses, all readable in the app

## Fixed
- AVI and FLV files showed a crash report, now a short unsupported format message and the file is not marked deleted
- Opening a second video from another app kept playing the first one, now it replaces it
- Status bar icons were white on white in light mode on About and Equalizer

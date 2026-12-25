## v1.0.7

## Improvement
- Live Caption asks before it downloads anything: the speech engine is native code from github.com that F-Droid does not build or review, and the Whisper models come from huggingface.co
- The Network description lists every host the app can contact (api.github.com, github.com, release-assets.githubusercontent.com, huggingface.co, us.aws.cdn.hf.co)
- The version tag points at the commit that was released

## Fixed
- AVI and FLV files showed a crash report, now a short unsupported format message and the file is not marked deleted
- Opening a second video from another app kept playing the first one, now it replaces it
- Status bar icons were white on white in light mode on About and Equalizer

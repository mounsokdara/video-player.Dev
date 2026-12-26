# Changelog

## Unreleased

## New
- Paste and move use a "File already exists" dialog: Copy and replace, Skip this file, Rename to keep both file, and Apply to subsequent conflicts
- Renaming onto an existing name asks the same question instead of failing

## Changed
- Rename keeps the file name under 256 bytes (UTF-8). Typing or pasting past 255 bytes is blocked and shows "Your file name is too long. It must be lower than 256 bytes long."

## Fixed
- Duplicate copies are named "name (1).ext" instead of "name_copy.ext"

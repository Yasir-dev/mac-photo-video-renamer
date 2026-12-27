# AGENTS.md

A macOS tool that renames phone photos and videos to `YYYYMMDD-HHMMSS.ext`, from Finder (Automator Quick Action) or Terminal.

## Files

| File | Purpose |
|---|---|
| `rename-media.zsh` | The tool: preview (default), `--apply`, `--undo` |
| `README.md` | User guide. **It also contains the only copy of the Quick Action code** (the zsh block with `NSAlert`) |
| `tests/run.zsh` | All tests, including the Quick Action code, which it extracts from the README |
| `tests/fixtures/` | Small real photos and videos, with and without a capture date |

## Test

```zsh
zsh tests/run.zsh
```

- Run this after every change, also after a change to the README. It must end with `failed: 0`.
- CI runs the same command on `macos-15` and `macos-latest`.
- The tests simulate `osascript` for the Quick Action. They check that the AppleScript compiles, but do not open a window. After a change to the window, open it and check it on a Mac.

## Rules that must stay true

- **Never lose a file.** Never overwrite a file. Use `mv -n`, and add `-2`, `-3` if a name is taken. Names that differ only in upper and lower case count as the same name.
- **Preview by default.** Only `--apply` and `--undo` change files.
- **Log before each rename.** If the undo log cannot be written, stop and rename nothing more.
- **Do not guess dates.** Without a reliable date and time, skip the file. Do not use the file system date.
- **Folders are not searched recursively.**
- **No dependencies.** Use only programs that are part of macOS, with their BSD options (`date -j`, `stat -f`, `sed -E`). Do not use exiftool, ffmpeg, Homebrew or Python.

Date rules:

- A date and time in the name wins over the date in the file.
- Exception: Google Pixel names (`PXL_`) are in UTC. The date in the file wins, then the name changed to local time.
- WhatsApp names (`-WA0001`) have no time and are always skipped, unless the name contains a full date and time.

## Quick Action code

- It reads the English output of `rename-media.zsh`. If you change a message there (`Would rename:`, `SKIPPED`, `NOT FOUND`, `FAILED`, `NOT RESTORED`, `  ->  `), also change `totals`, `list`, `translate` and the result handling in the README.
- Terminal output stays in English. Only the windows are translated.
- Text for the windows is in the `words` table. Every language needs the same number of entries in the same order, because the code uses the position. Do not use `/`, `&` or `\` in translations: they go into `sed` commands.
- To add a language, add a `case` entry, a test, and its name in the README section "Language".
- Automator runs the code with a minimal environment. Do not depend on the user's `PATH`, locale or shell settings.
- A commit does not update an installed copy. The user must copy `rename-media.zsh` to `~/Library/Scripts/` and paste the Quick Action code into Automator again.

## Style

- Write zsh, not bash or POSIX sh. Quote all paths, and use `--` before file names. Names can contain spaces, quotes, emoji and line breaks.
- Keep code short. Comments explain why, not what.
- Add a test for each change in behavior. Use the helpers at the top of `tests/run.zsh` (`begin`, `make`, `apply`, `equal`, `has`, `name`, `meta`).
- Write the README in simple English: short sentences, one instruction per step.

## Safety

- Test only on copies or in a temporary folder, never on the user's own photos.
- `--apply` replaces the undo log of the last run in `~/Library/Application Support/mac-file-rename/`. For manual tests, set `HOME` to a temporary folder.

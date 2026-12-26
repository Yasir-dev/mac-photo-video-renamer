# Mac File Rename

Rename photos and videos from different phones to one format: `YYYYMMDD-HHMMSS`.

Select the files in Finder, right-click, and rename them all at the same time.

| Before | After |
|---|---|
| `VID20261224123455.mp4` | `20261224-123455.mp4` |
| `IMG_20261224_123455.jpg` | `20261224-123455.jpg` |

## The problem

Each phone gives different names to photos and videos. If you put files from many phones in one folder, the names do not agree. Finder cannot sort these files correctly by name.

Finder can rename many files at the same time. It can add text, or replace text that you specify. But it cannot find a date in a name and put a hyphen between the date and the time. Thus, you must rename each file manually.

This tool finds the date and the time, removes the other text, and adds the hyphen. It does this for all the files that you select.

## Requirements

- A Mac. The tool was tested on macOS 15.
- No other software. The tool uses only programs that are part of macOS.

## Installation

### Step 1: Download the tool

1. On the GitHub page, click **Code**.
2. Click **Download ZIP**.
3. Open the ZIP file, if macOS does not open it automatically.

### Step 2: Install the script

1. Open **Terminal**.
2. Type `cd` and a space.
3. Drag the downloaded folder into the Terminal window.
4. Press Enter.
5. Copy this command into Terminal and press Enter:

```zsh
mkdir -p ~/Library/Scripts && cp rename-media.zsh ~/Library/Scripts/
```

### Step 3: Make the Quick Action

1. Open **Automator**.
2. Press `Cmd + N`.
3. Select **Quick Action**.
4. Click **Choose**.
5. Set **Workflow receives current** to **files or folders**.
6. Set **in** to **Finder**.
7. Type `shell` in the search field.
8. Drag **Run Shell Script** into the large area on the right.
9. Set **Shell** to `/bin/zsh`.
10. Set **Pass input** to **as arguments**.

> **Important:** The Quick Action does not work if you do not set **Pass input** to **as arguments**.

11. Delete the sample code in the box.
12. Copy this code into the box:

```zsh
script="$HOME/Library/Scripts/rename-media.zsh"

ask() {
  osascript - "$1" "$2" <<'END'
on run {msg, btn}
  if btn is "OK" then
    display dialog msg with title "Rename to date-time" buttons {"OK"} default button "OK"
  else if btn is "Undo" then
    display dialog msg with title "Rename to date-time" buttons {"Undo", "OK"} default button "OK"
  else
    display dialog msg with title "Rename to date-time" buttons {"Cancel", btn} default button btn cancel button "Cancel"
  end if
end run
END
}

shorten() { print -r -- "$1" | grep -vE '^(Preview only|Would rename:|$)' | head -n 15; print; print -r -- "$1" | grep -E '^(Would rename|Renamed):' }

preview=$(zsh "$script" "$@" 2>&1)
if [[ $preview != *"Would rename: "[1-9]* ]]; then
  ask "Nothing to rename.

$(shorten "$preview")" "OK" >/dev/null
  exit 0
fi

ask "$(shorten "$preview")" "Rename" >/dev/null 2>&1 || exit 0
result=$(zsh "$script" --apply "$@" 2>&1)
summary=$(print -r -- "$result" | grep -E '^(FAILED|NOT FOUND|Renamed:)' | tail -n 15)
if [[ $summary != *"Renamed: "[1-9]* ]]; then
  ask "$summary" "OK" >/dev/null
elif [[ $(ask "$summary" "Undo") == *"returned:Undo"* ]]; then
  ask "$(zsh "$script" --undo 2>&1 | grep -vE '^$|  ->  ' | tail -n 15)" "OK" >/dev/null
fi
```

13. Press `Cmd + S`.
14. Type the name `Rename to date-time`.
15. Click **Save**.

### Automator labels in German

| English | German |
|---|---|
| Quick Action | Schnellaktion |
| Choose | Auswählen |
| Workflow receives current | Arbeitsablauf empfängt aktuelle(n) |
| files or folders | Dateien oder Ordner |
| Run Shell Script | Shell-Skript ausführen |
| Pass input: as arguments | Eingabe übergeben: Als Argumente |
| Save | Sichern |

## Use in Finder

> **Caution:** Make a copy of your files before you use the tool for the first time. You can undo only the last run.

1. Select the files or the folder in Finder.
2. Right-click the selection.
3. Click **Quick Actions**, then click **Rename to date-time**.
4. If macOS asks for access to the folder, allow it.
5. Read the preview. It shows a maximum of 15 lines and the total number of files.
6. Click **Rename** to rename the files. Click **Cancel** to stop.
7. Read the result. Click **OK** to keep the new names. Click **Undo** to restore the old names.

## Use in Terminal

To see a preview, use this command. It does not change your files.

```zsh
zsh ~/Library/Scripts/rename-media.zsh ~/Desktop/MyPhotos
```

To rename the files, add `--apply`:

```zsh
zsh ~/Library/Scripts/rename-media.zsh --apply ~/Desktop/MyPhotos
```

## Undo

To restore the old names from the last run, use this command:

```zsh
zsh ~/Library/Scripts/rename-media.zsh --undo
```

- You can undo only the last run.
- The tool does not replace files that are already there.
- If you moved, deleted or renamed a file after the last run, the tool does not restore it. It shows `NOT RESTORED`.
- The tool keeps the list of old and new names in `~/Library/Application Support/mac-file-rename`. The list stays on your Mac.

## Rules

| File | Result |
|---|---|
| The name contains a date and a time | The tool uses this date and time. |
| The name does not contain a date and a time, for example `IMG_1234.HEIC` | The tool uses the capture date in the file. |
| Google Pixel files (`PXL_...`) | The tool uses the capture date in the file. If there is no capture date, it changes the UTC time in the name to the time zone of your Mac. |
| WhatsApp files, for example `IMG-20261224-WA0001.jpg` | The tool does not rename the file, because the name does not contain a time. |
| No reliable date and time | The tool does not rename the file. It shows `SKIPPED`. |
| The name is already correct | The tool does not change the file. |
| Two files get the same name | The tool adds a number, for example `20261224-123455-2.jpg`. |

- The tool does not replace files that are already there.
- The tool removes all other text from the name, for example `(1)` or `_HDR`.
- The tool does not rename files in subfolders.

**Image types:** JPG, JPEG, HEIC, HEIF, PNG, DNG, GIF, WEBP, TIF, TIFF

**Video types:** MP4, MOV, M4V, 3GP, AVI, MKV

## Troubleshooting

**The Quick Action is not in the menu**

1. Right-click a file.
2. Click **Quick Actions**, then click **Customize**.
3. Select **Rename to date-time**.

If you do not find it there, look in the **Services** menu.

**The message "Nothing to rename" shows, but the names are not correct**

1. Open the Quick Action in Automator.
2. Make sure that **Pass input** is set to **as arguments**.
3. Do Step 2 of the installation again.

**A file shows `SKIPPED`**

The tool did not find a reliable date and time. Rename this file manually.

## Tests

The tests use only programs that are part of macOS. They work in a temporary folder and do not change your files.

```zsh
zsh tests/run.zsh
```

Run the tests before you send a change. GitHub also runs them automatically for each push and each pull request.

## Remove the tool

1. In Finder, press `Cmd + Shift + G`.
2. Type `~/Library/Services` and press Enter.
3. Move `Rename to date-time.workflow` to the Trash.
4. Press `Cmd + Shift + G` again.
5. Type `~/Library/Scripts` and press Enter.
6. Move `rename-media.zsh` to the Trash.
7. Press `Cmd + Shift + G` again.
8. Type `~/Library/Application Support` and press Enter.
9. Move the `mac-file-rename` folder to the Trash.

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

# The window uses the first language in the macOS settings that is in this table.
words=()
for lang in ${(f)"$(defaults read -g AppleLanguages 2>/dev/null | sed -nE 's/^ *"?([a-z]+).*/\1/p')"} en; do
  case $lang in
    en) words=("Rename to date-time" "Rename" "Cancel" "Undo"
      "Would rename" "Renamed" "already correct" "skipped" "errors" "Restored" "not restored"
      "Nothing to undo." "Nothing to rename."
      "Skipped" "Not found" "Failed" "Not restored"
      "no reliable date and time" "file not found" "already exists" "cannot rename"
      "Cannot write the undo log. No more files were renamed.") ;;
    de) words=("In Datum-Uhrzeit umbenennen" "Umbenennen" "Abbrechen" "Rückgängig"
      "Werden umbenannt" "Umbenannt" "bereits korrekt" "übersprungen" "Fehler" "Wiederhergestellt" "nicht wiederhergestellt"
      "Nichts rückgängig zu machen." "Nichts umzubenennen."
      "Übersprungen" "Nicht gefunden" "Fehlgeschlagen" "Nicht wiederhergestellt"
      "kein verlässliches Datum mit Uhrzeit" "Datei nicht gefunden" "existiert bereits" "Umbenennen nicht möglich"
      "Das Rückgängig-Protokoll kann nicht geschrieben werden. Es wurden keine weiteren Dateien umbenannt.") ;;
    fr) words=("Renommer en date-heure" "Renommer" "Annuler" "Rétablir les noms"
      "À renommer" "Renommés" "déjà corrects" "ignorés" "erreurs" "Rétablis" "non rétablis"
      "Rien à rétablir." "Rien à renommer."
      "Ignorés" "Introuvable" "Échec" "Non rétabli"
      "pas de date et heure fiables" "fichier introuvable" "existe déjà" "impossible de renommer"
      "Impossible d’écrire le journal d’annulation. Aucun autre fichier n’a été renommé.") ;;
    es) words=("Renombrar a fecha y hora" "Renombrar" "Cancelar" "Deshacer"
      "Se renombrarán" "Renombrados" "ya correctos" "omitidos" "errores" "Restaurados" "no restaurados"
      "Nada que deshacer." "Nada que renombrar."
      "Omitidos" "No encontrado" "Error" "No restaurado"
      "sin fecha y hora fiables" "archivo no encontrado" "ya existe" "no se puede renombrar"
      "No se puede escribir el registro para deshacer. No se renombraron más archivos.") ;;
    it) words=("Rinomina in data e ora" "Rinomina" "Annulla" "Ripristina nomi"
      "Da rinominare" "Rinominati" "già corretti" "ignorati" "errori" "Ripristinati" "non ripristinati"
      "Niente da ripristinare." "Niente da rinominare."
      "Ignorati" "Non trovato" "Errore" "Non ripristinato"
      "data e ora non affidabili" "file non trovato" "esiste già" "impossibile rinominare"
      "Impossibile scrivere il registro di ripristino. Nessun altro file è stato rinominato.") ;;
  esac
  (( $#words )) && break
done

# Translates the messages of the script. File names do not change.
translate() {
  print -r -- "$1" | LC_ALL=C sed -E \
    -e "s/^Would rename: ([0-9]+), already correct: ([0-9]+), skipped: ([0-9]+), errors: ([0-9]+)\$/${words[5]}: \\1, ${words[7]}: \\2, ${words[8]}: \\3, ${words[9]}: \\4/" \
    -e "s/^Renamed: ([0-9]+), already correct: ([0-9]+), skipped: ([0-9]+), errors: ([0-9]+)\$/${words[6]}: \\1, ${words[7]}: \\2, ${words[8]}: \\3, ${words[9]}: \\4/" \
    -e "s/^Restored: ([0-9]+), not restored: ([0-9]+)\$/${words[10]}: \\1, ${words[11]}: \\2/" \
    -e "s/^Nothing to undo\.\$/${words[12]}/" \
    -e "s/^Nothing to rename\.\$/${words[13]}/" \
    -e "s/^NOT FOUND  /${words[15]}  /" \
    -e "s/^(FAILED     )Cannot write the undo log\..*/\\1${words[22]}/" \
    -e "s/^FAILED     /${words[16]}     /" \
    -e "s/^(NOT RESTORED  .*  \()file not found\)\$/\\1${words[19]})/" \
    -e "s/^(NOT RESTORED  .*) already exists\)\$/\\1 ${words[20]})/" \
    -e "s/^(NOT RESTORED  .*  \()cannot rename\)\$/\\1${words[21]})/" \
    -e "s/^NOT RESTORED  /${words[17]}  /"
}

# ask TEXT BUTTON [LIST]: shows a window. LIST can have any length, because it scrolls.
ask() {
  local label=OK
  case $2 in Rename) label=${words[2]} ;; Undo) label=${words[4]} ;; esac
  osascript - "$(translate "$1")" "$2" "$(translate "$3")" "${words[1]}" "$label" "${words[3]}" <<'END'
use framework "AppKit"
use scripting additions
on run {msg, btn, details, windowTitle, btnLabel, cancelLabel}
  set ca to current application
  set theApp to ca's NSApplication's sharedApplication()
  theApp's setActivationPolicy:1
  set theAlert to ca's NSAlert's alloc()'s init()
  theAlert's setMessageText:windowTitle
  theAlert's setInformativeText:msg
  if btn is "Undo" then
    set btns to {"OK", btnLabel}
  else if btn is "OK" then
    set btns to {"OK"}
  else
    set btns to {btnLabel, cancelLabel}
  end if
  repeat with b in btns
    theAlert's addButtonWithTitle:(contents of b)
  end repeat
  if btn is "Rename" then (item 2 of (theAlert's buttons() as list))'s setKeyEquivalent:(character id 27) -- Esc
  if details is not "" then
    set h to 20 + 17 * (count paragraphs of details)
    if h > 400 then set h to 400
    set scroller to ca's NSTextView's scrollableTextView()
    scroller's setFrame:(ca's NSMakeRect(0, 0, 560, h))
    scroller's setBorderType:1
    scroller's setAutohidesScrollers:false
    scroller's setScrollerStyle:0 -- always show the scroll bar
    set listView to scroller's documentView()
    listView's setString:details
    listView's setFont:(ca's NSFont's systemFontOfSize:13)
    listView's setTextColor:(ca's NSColor's labelColor())
    listView's setEditable:false
    -- Headings are bold: lines without indentation that end with a number in parentheses
    set regex to ca's NSRegularExpression's regularExpressionWithPattern:"(?m)^\\S.* \\(\\d+\\)$" options:0 |error|:(missing value)
    repeat with found in (regex's matchesInString:details options:0 range:{0, (listView's |string|()'s |length|()) as integer}) as list
      listView's setFont:(ca's NSFont's boldSystemFontOfSize:13) range:(found's range())
    end repeat
    theAlert's setAccessoryView:scroller
  end if
  theApp's activateIgnoringOtherApps:true
  set answer to (theAlert's runModal()) as integer
  if answer is 1000 then return "button returned:first"
  if btn is "Undo" then return "button returned:Undo"
  error number -128
end run
END
}

totals='^(Would rename: [0-9]|Renamed: [0-9]|Restored: [0-9]|Nothing to undo)'
total() { print -r -- "$1" | grep -E "$totals" }

# Sorts the preview into groups. Each group has a heading with the number of files.
list() {
  print -r -- "$1" | grep -vE "$totals|^Preview only|^\$" | LC_ALL=C awk \
    -v r="${words[5]}" -v s="${words[14]}: ${words[18]}" -v n="${words[15]}" '
    type == "" { type = /^SKIPPED    / && !/  ->  / ? "s" : /^NOT FOUND  / ? "n" : "r" }
    {
      done = type == "n" || (type == "s" ? /  \(no reliable date and time\)$/ : /  ->  /)
      if (type == "s") { sub(/^SKIPPED    /, ""); sub(/  \(no reliable date and time\)$/, "") }
      if (type == "n") sub(/^NOT FOUND  /, "")
      text[type] = text[type] "    " $0 "\n"
      if (done) { count[type]++; type = "" }
    }
    function group(type, heading) {
      if (count[type]) { printf "%s%s (%d)\n%s", gap, heading, count[type], text[type]; gap = "\n" }
    }
    END { group("r", r); group("s", s); group("n", n) }'
}

preview=$(zsh "$script" "$@" 2>&1)
if [[ $preview != *"Would rename: "[1-9]* ]]; then
  ask "Nothing to rename.
$(total "$preview")" "OK" "$(list "$preview")" >/dev/null
  exit 0
fi

ask "$(total "$preview")" "Rename" "$(list "$preview")" >/dev/null 2>&1 || exit 0
result=$(zsh "$script" --apply "$@" 2>&1)
errors=$(print -r -- "$result" | grep -E '^(FAILED|NOT FOUND) ')
if [[ $result != *"Renamed: "[1-9]* ]]; then
  ask "$(total "$result")" "OK" "$errors" >/dev/null
elif [[ $(ask "$(total "$result")" "Undo" "$errors") == *"returned:Undo"* ]]; then
  result=$(zsh "$script" --undo 2>&1)
  ask "$(total "$result")" "OK" "$(print -r -- "$result" | grep '^NOT RESTORED ')" >/dev/null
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
5. Read the preview. It shows the total number of files and a list of the files. The list has groups: files to rename, skipped files, and files that were not found. Scroll to see the full list.
6. Click **Rename** to rename the files. Click **Cancel** to stop.
7. Read the result. Click **OK** to keep the new names. Click **Undo** to restore the old names.

### Language

The windows use the language of your Mac. These languages are available: English, German, French, Spanish and Italian. If your language is not available, the tool uses the next language in your macOS settings that is available, or English.

The name in the Quick Actions menu is the name that you typed in Automator. The messages in Terminal are in English.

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

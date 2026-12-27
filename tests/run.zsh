#!/bin/zsh
# Tests for rename-media.zsh. Needs only macOS.   Usage: zsh tests/run.zsh
# Every test works in its own temporary folder. Your own files are never touched.

emulate -R zsh
setopt null_glob extended_glob

ROOT=${0:a:h:h}
SCRIPT=${SCRIPT:-$ROOT/rename-media.zsh}
FIX=$ROOT/tests/fixtures
export TZ=Europe/Berlin
TMP=$(mktemp -d) || exit 1
export HOME=$TMP/home; mkdir "$HOME"   # keeps your own undo log safe
LOG_FILE="$HOME/Library/Application Support/mac-file-rename/last-run"
trap 'chmod -R u+w "$TMP"; rm -rf "$TMP"' EXIT
passed=0 failed=0

begin()  { current=$1; D="$TMP/$(( ++count ))"; mkdir "$D"; cd "$D" }
ok()     { (( ++passed )) }
bad()    { (( ++failed )); print -r -- "FAIL  $current: $1" }
equal()  { [[ $1 == "$2" ]] && ok || bad "expected <$2>, got <$1>" }
has()    { [[ $1 == *"$2"* ]] && ok || bad "missing <$2> in <$1>" }
make()   { local f; for f in "$@"; do print -rn -- "$f" > "./$f"; done }  # content = original name
apply()  { out=$(zsh "$SCRIPT" --apply "$@" 2>&1); code=$? }
preview(){ out=$(zsh "$SCRIPT" "$@" 2>&1); code=$? }
undo()   { out=$(zsh "$SCRIPT" --undo 2>&1); code=$? }
listing(){ local f; for f in *(DN); do print -r -- "$f=$(<"./$f")"; done }

# name BEFORE AFTER: one file with this name must get that name and keep its content
name() {
  begin "name $1"; make "$1"; apply .
  equal "$(listing)" "$2=$1"
}
# meta FIXTURE BEFORE AFTER: same, but with a real photo or video
meta() {
  begin "metadata $1 as $2"; cp "$FIX/$1" "./$2"; apply .
  equal "$(print -r -- *)" "$3"
  cmp -s "$FIX/$1" "./$3" && ok || bad "content changed"
}

# --- Date and time in the name
name VID20261224123455.mp4                 20261224-123455.mp4
name IMG_20261224_123455.jpg               20261224-123455.jpg
name 20261224_123455.JPG                   20261224-123455.JPG
name IMG_20261224_123455_HDR.jpg           20261224-123455.jpg
name IMG20261224123455678.jpg              20261224-123455.jpg
name Screenshot_2026-12-24-12-34-56.png    20261224-123456.png
name '2026-12-24 12.34.56.jpg'             20261224-123456.jpg
name -VID20261224123455.mp4                20261224-123455.mp4
name 'Müller 😀 20261224_123455.jpg'        20261224-123455.jpg
name $'new\nline 20261224_123455.jpg'      20261224-123455.jpg
name VID20261224000000.mp4                 20261224-000000.mp4
name VID20261224235959.mp4                 20261224-235959.mp4
name IMG_20280229_120000.jpg               20280229-120000.jpg     # leap year
name IMG_20260329_023000.jpg               20260329-023000.jpg     # hour skipped by summer time

# --- Names that must not change
for f in 20261224-123455.jpg 20261224-123455-2.jpg VID20261324123455.mp4 VID20261232123455.mp4 \
         VID20261224243455.mp4 VID20261224126055.mp4 IMG_20260231_120000.jpg IMG_20270229_120000.jpg \
         IMG-20261224-WA0001.jpg IMG_1234.jpg 9920261224123455.jpg 202612241234559.jpg \
         notes20261224123455.txt VID20261224123455 .VID20261224123455.mp4; do
  name $f $f
done

# --- Date inside the file
meta exif.jpg        IMG_1234.JPG                 20261224-123455.JPG
meta exif.heic       IMG_1234.HEIC                20261224-123455.HEIC
meta offset-0900.mov IMG_1234.MOV                 20261220-181112.MOV   # local time where it was recorded
meta utc-only.mov    IMG_1234.MOV                 20260701-120000.MOV
meta zero-date.mov   IMG_1234.MOV                 IMG_1234.MOV
meta no-date.jpg     IMG_1234.JPG                 IMG_1234.JPG
meta exif.jpg        IMG-20261224-WA0001.jpg      IMG-20261224-WA0001.jpg
meta exif.jpg        IMG_20250101_080000.jpg      20250101-080000.jpg   # the name wins
meta exif.jpg        IMG_20260231_120000.jpg      20261224-123455.jpg   # impossible date in the name
meta exif.jpg        PXL_20250101_080000123.jpg   20261224-123455.jpg   # Pixel: the file wins

for wrong in '1970:01:01 00:00:00' '0000:00:00 00:00:00'; do   # camera clock not set
  begin "file date $wrong"
  LC_ALL=C sed "s/2026:12:24 12:34:55/$wrong/g" "$FIX/exif.jpg" > IMG_1234.JPG
  cmp -s "$FIX/exif.jpg" IMG_1234.JPG && bad 'date in the photo was not replaced'
  apply .; equal "$(print -r -- *)" IMG_1234.JPG
done

# --- Pixel names are UTC
name PXL_20260701_100000000.mp4            20260701-120000.mp4     # summer
name PXL_20261224_113455123.jpg            20261224-123455.jpg     # winter
name PXL_20261231_233000000.jpg            20270101-003000.jpg     # next year
name PXL_20260231_100000000.jpg            PXL_20260231_100000000.jpg

# --- Nothing is overwritten or lost
begin 'same time'; make VID20261224123455.mp4 VID_20261224_123455.mp4 IMG_20261224_123455.jpg; apply .
equal "$(print -r -- *)" '20261224-123455-2.mp4 20261224-123455.jpg 20261224-123455.mp4'
equal "$(cat -- *.mp4 | wc -c | tr -d ' ')" 44

begin 'target exists'; make 20261224-123455.jpg 20261224-123455-2.jpg IMG_20261224_123455.jpg; apply .
equal "$(<20261224-123455.jpg)" 20261224-123455.jpg
equal "$(<20261224-123455-2.jpg)" 20261224-123455-2.jpg
equal "$(<20261224-123455-3.jpg)" IMG_20261224_123455.jpg

begin 'target differs only in upper case'; make 20261224-123455.JPG IMG_20261224_123455.jpg; apply .
equal "$(<20261224-123455.JPG)" 20261224-123455.JPG
equal "$(<20261224-123455-2.jpg)" IMG_20261224_123455.jpg

begin 'target is a broken link'; ln -s missing 20261224-123455.jpg; make IMG_20261224_123455.jpg; apply .
equal "$(readlink 20261224-123455.jpg)" missing
equal "$(<20261224-123455-2.jpg)" IMG_20261224_123455.jpg

begin '300 files'
for i in {1..300}; do make "IMG_2026122$(( i % 5 ))_12345$(( i % 7 ))_$i.jpg"; done
before=$(cat -- * | fold -w 1 | sort | uniq -c)
preview .; planned=$(print -r -- "$out" | grep -F -- '->')
apply .;   done_=$(print -r -- "$out" | grep -F -- '->')
equal "$done_" "$planned"
files=(*); equal $#files 300
equal "$(cat -- * | fold -w 1 | sort | uniq -c)" "$before"
state=$(listing); apply .
equal "$(listing)" "$state"
has "$out" 'Renamed: 0, already correct: 300'

# --- Preview, folders and errors
begin 'preview changes nothing'; make VID20261224123455.mp4 VID_20261224_123455.mp4; state=$(listing); preview .
equal "$(listing)" "$state"; equal $code 0
has "$out" 'VID_20261224_123455.mp4  ->  20261224-123455.mp4'
has "$out" 'VID20261224123455.mp4  ->  20261224-123455-2.mp4'
has "$out" 'Would rename: 2'

begin 'special characters in the folder name'; sub='a [b] $HOME `id` "q" '"'s'"' (x) * ü'
mkdir "$sub"; cd "$sub"; make IMG_20261224_123455.jpg IMG20261224123455.jpg; cd ..; apply "$sub"
cd "$sub"; equal "$(print -r -- *)" '20261224-123455-2.jpg 20261224-123455.jpg'

begin 'subfolders are not changed'; mkdir sub; make VID20261224123455.mp4; mv VID*.mp4 sub/; apply .
equal "$(print -r -- sub/*)" sub/VID20261224123455.mp4

begin 'only selected files'; make IMG_20261224_123455.jpg IMG_20261224_123456.jpg
apply IMG_20261224_123455.jpg ./IMG_20261224_123455.jpg
equal "$(print -r -- *)" '20261224-123455.jpg IMG_20261224_123456.jpg'
has "$out" 'Renamed: 1,'; equal $code 0   # the same file twice is one file

begin 'missing file'; make VID20261224123455.mp4; apply nothing.jpg VID20261224123455.mp4
equal $code 1; has "$out" 'NOT FOUND  nothing.jpg'; equal "$(print -r -- *)" 20261224-123455.mp4

begin 'read-only folder'; mkdir ro; make VID20261224123455.mp4; mv VID*.mp4 ro/; chmod a-w ro; apply ro
if (( EUID )); then equal $code 1; has "$out" FAILED; equal "$(print -r -- ro/*)" ro/VID20261224123455.mp4; fi

begin 'wrong use'; preview; equal $code 2; preview --aply .; equal $code 2; preview --help; equal $code 0
begin 'empty folder'; apply .; equal $code 0; has "$out" 'Renamed: 0'

begin 'other tools first in PATH'   # for example GNU date from Homebrew
mkdir bin; for tool in date mv osascript; do print '#!/bin/sh\nexit 1' > bin/$tool; chmod +x bin/$tool; done
make PXL_20261224_113455123.jpg; out=$(PATH="$D/bin:$PATH" /bin/zsh "$SCRIPT" --apply . 2>&1)
equal "$(print -r -- *.jpg)" 20261224-123455.jpg

# --- Undo
begin 'undo: nothing to undo'; rm -f "$LOG_FILE"; undo; equal $code 0; has "$out" 'Nothing to undo.'

begin 'undo restores every name'; sub='a [b] "q" * ü'; mkdir "$sub"
make VID20261224123455.mp4 VID_20261224_123455.mp4 'IMG_20261224_123455 (1).jpg' $'new\nline 20261224_123455.jpg' 20261224-111111.jpg
cp *.mp4 "$sub"; state=$(listing 2>/dev/null; print -r -- "$sub"/*)
apply . "$sub"; has "$out" 'Renamed: 6,'; equal "$(print -r -- VID*)" ''
equal "$(stat -f %Lp "$LOG_FILE")" 600
undo; equal $code 0; has "$out" 'Restored: 6, not restored: 0'
[[ ! -e $LOG_FILE ]] && ok || bad 'used undo log was not removed'
equal "$(listing 2>/dev/null; print -r -- "$sub"/*)" "$state"
undo; has "$out" 'Nothing to undo.'

begin 'undo: only the last run'; make VID20261224123455.mp4; apply .; make VID20261225123455.mp4; apply .; undo
equal "$(print -r -- *)" '20261224-123455.mp4 VID20261225123455.mp4'

begin 'undo: a preview or an empty run keeps the list'; make VID20261224123455.mp4; apply .
make VID20261225123455.mp4; preview .; rm VID20261225123455.mp4; apply .; undo
equal "$(print -r -- *)" VID20261224123455.mp4

begin 'undo never overwrites'; make VID20261224123455.mp4 VID20261225123455.mp4; apply .
print -rn other > VID20261224123455.mp4; undo
equal $code 1; has "$out" 'NOT RESTORED  20261224-123455.mp4  (VID20261224123455.mp4 already exists)'; has "$out" 'Restored: 1, not restored: 1'
equal "$(<VID20261224123455.mp4)" other; equal "$(<20261224-123455.mp4)" VID20261224123455.mp4
rm VID20261224123455.mp4; undo   # the second try works
equal $code 0; equal "$(listing)" $'VID20261224123455.mp4=VID20261224123455.mp4\nVID20261225123455.mp4=VID20261225123455.mp4'

begin 'undo: file was moved'; make VID20261224123455.mp4; apply .; mv 20261224-123455.mp4 mine.mp4; undo
equal $code 1; has "$out" 'file not found'; equal "$(print -r -- *)" mine.mp4

if (( EUID )); then
  begin 'no undo log, no renaming'; make VID20261224123455.mp4 VID20261225123455.mp4
  rm -f "$LOG_FILE"; chmod a-w "${LOG_FILE:h}"; apply .; chmod u+w "${LOG_FILE:h}"
  equal $code 1; has "$out" 'Cannot write the undo log'
  equal "$(print -r -- *)" 'VID20261224123455.mp4 VID20261225123455.mp4'

  begin 'undo after a failed rename'; mkdir ro; make VID20261224123455.mp4; mv VID*.mp4 ro/; chmod a-w ro
  apply ro; undo; equal $code 0; equal "$(print -r -- ro/*)" ro/VID20261224123455.mp4
fi
begin 'undo: wrong use'; preview --undo .; equal $code 2; preview --undo --apply; equal $code 2

# --- Quick Action code from the README, with simulated windows
begin 'Quick Action'
awk '/^```zsh$/ {b=1; t=""; next} /^```$/ {if (b && t ~ /NSAlert/) printf "%s", t; b=0} b {t = t $0 "\n"}' "$ROOT/README.md" > action
[[ -s action ]] && ok || bad 'code not found in README'
mkdir -p home/Library/Scripts bin files; cp "$SCRIPT" home/Library/Scripts/rename-media.zsh
cat > bin/osascript <<'STUB'
#!/bin/zsh
cat > "$LOG.applescript"
print -r -- "[$3] $2
$4
<$5|$6|$7>" >> "$LOG"
[[ $3 == Undo ]] && print "button returned:$RESULT"
[[ $3 != Rename || $ANSWER == Rename ]]
STUB
print -r -- '#!/bin/sh
printf "%s\n" "(" "$LANGS" ")"' > bin/defaults
export LANGS='    "en-US"'
chmod +x bin/*; cd files; make VID20261224123455.mp4
click() { rm -f ../log; RESULT=${2:-OK} HOME="$D/home" PATH="$D/bin:$PATH" LOG="$D/log" ANSWER=$1 /bin/zsh -c "$(<../action)" zsh "$PWD"/*; log=$(<../log) }
click Cancel; equal "$(print -r -- *)" VID20261224123455.mp4; has "$log" '[Rename] Would rename: 1,'; has "$log" 'VID20261224123455.mp4  ->  20261224-123455.mp4'
click Rename Undo; equal "$(print -r -- *)" VID20261224123455.mp4; has "$log" '[OK] Restored: 1, not restored: 0'
click Rename OK; equal "$(print -r -- *)" 20261224-123455.mp4; has "$log" '[Undo] Renamed: 1'
click Rename; has "$log" '[OK] Nothing to rename.'
rm -f *; for i in {10..59}; do make VID202612241234$i.mp4; done   # the window lists every file
click Cancel; equal "$(grep -c -- '  ->  ' ../log)" 50
rm -f *; make VID20261224123455.mp4 'Müller SKIPPED.jpg'   # language of macOS
LANGS=$'    "de-DE",\n    "en-US"'; click Rename Undo
has "$log" '[Rename] Werden umbenannt: 1, bereits korrekt: 0, übersprungen: 1, Fehler: 0'
has "$log" $'Werden umbenannt (1)\n    VID20261224123455.mp4  ->  20261224-123455.mp4\n\nÜbersprungen: kein verlässliches Datum mit Uhrzeit (1)\n    Müller SKIPPED.jpg'
has "$log" '<In Datum-Uhrzeit umbenennen|Umbenennen|Abbrechen>'
has "$log" '<In Datum-Uhrzeit umbenennen|Rückgängig|Abbrechen>'
has "$log" '[OK] Wiederhergestellt: 1, nicht wiederhergestellt: 0'
equal "$(print -r -- VID*)" VID20261224123455.mp4
for pair in 'fr-CA|Renommer' 'es-419|Renombrar' 'it|Rinomina' 'ja-JP|Rename' 'frr|Rename'; do
  LANGS="    \"${pair%|*}\""; click Cancel; has "$log" "|${pair#*|}|"
done
LANGS=$'    "ja-JP",\n    "fr-FR"'; click Cancel; has "$log" '|Renommer|Annuler>'   # next language in the list
LANGS=''; click Cancel; has "$log" '|Rename|Cancel>'
LANGS='    "en-US"'; rm -f *   # mixed files are sorted into groups
make a.jpg IMG_20261224_123455.jpg $'b\nc.jpg' VID20261225123455.mp4 IMG-20261224-WA0001.jpg; click Cancel
has "$log" $'Would rename (2)\n    IMG_20261224_123455.jpg  ->  20261224-123455.jpg\n    VID20261225123455.mp4  ->  20261225-123455.mp4\n\nSkipped: no reliable date and time (3)\n'
has "$log" $'    b\n    c.jpg\n'
osacompile -o ../dialog.scpt ../log.applescript && ok || bad 'AppleScript does not compile'

cd "$ROOT"
print "Checks passed: $passed, failed: $failed"
(( failed == 0 && passed > 0 ))

#!/bin/zsh
# Rename phone photos and videos to YYYYMMDD-HHMMSS.ext
#
#   ./rename-media.zsh FILE_OR_FOLDER...           preview only, changes nothing
#   ./rename-media.zsh --apply FILE_OR_FOLDER...   rename the files
#   ./rename-media.zsh --undo                      restore the names from the last --apply
#
# Folders are not searched recursively. Existing files are never overwritten.

emulate -R zsh
setopt null_glob
PATH=/usr/bin:/bin:/usr/sbin:/sbin   # always use the tools from macOS

readonly IMAGES=' jpg jpeg heic heif png dng gif webp tif tiff '
readonly VIDEOS=' mp4 mov m4v 3gp avi mkv '
readonly STAMP='(^|[^0-9])((19|20)[0-9]{2})[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12][0-9]|3[01])[-_. ]?([01][0-9]|2[0-3])[-_.]?([0-5][0-9])[-_.]?([0-5][0-9])([0-9]{3})?([^0-9]|$)'

# Old and new path of every file in the last run, each ended by a NUL character.
readonly UNDO_LOG="$HOME/Library/Application Support/mac-file-rename/last-run"

usage() {
  print -r -- "Usage: ${ZSH_ARGZERO:t} [--apply] FILE_OR_FOLDER..."
  print -r -- "       ${ZSH_ARGZERO:t} --undo"
}

# Starts a new undo log with the first call of a run, then adds to it.
log_rename() {
  if (( ! log_started )); then
    mkdir -p "${UNDO_LOG:h}" && (umask 077; : > "$UNDO_LOG") || return 1
    log_started=1
  fi
  print -rn -- "$1"$'\0'"$2"$'\0' >> "$UNDO_LOG"
}

undo() {
  local -a entries left
  local old new reason i restored=0
  [[ -s $UNDO_LOG ]] && entries=("${(@0)$(<"$UNDO_LOG")}")
  for (( i = $#entries / 2 * 2; i > 0; i -= 2 )); do   # last rename first
    old=$entries[i-1] new=$entries[i] reason=''
    if [[ ! -e $new && ! -L $new ]]; then
      [[ -e $old ]] && continue   # was never renamed, or is already restored
      reason='file not found'
    elif [[ -e $old || -L $old ]]; then
      reason="${old:t} already exists"
    else
      mv -n -- "$new" "$old"
      [[ -e $new || ! -e $old ]] && reason='cannot rename'
    fi
    if [[ -n $reason ]]; then
      print -r -- "NOT RESTORED  ${new:t}  ($reason)"
      left=("$old" "$new" "${left[@]}")
    else
      print -r -- "${new:t}  ->  ${old:t}"
      (( restored++ ))
    fi
  done
  if (( ! restored && ! $#left )); then print "Nothing to undo."; return 0; fi
  # Keep what could not be restored, so that --undo can be used again.
  if (( $#left )); then print -rn -- "${(pj:\0:)left}"$'\0' > "$UNDO_LOG"; else rm -f -- "$UNDO_LOG"; fi
  print "\nRestored: $restored, not restored: $(( $#left / 2 ))"
  (( $#left == 0 ))
}

# Rejects dates that do not exist, such as 31 February. Input: "YYYYMMDDHHMMSS"
is_real_date() {
  [[ $(date -j -u -f '%Y%m%d%H%M%S' "$1" '+%Y%m%d%H%M%S' 2>/dev/null) == "$1" ]]
}

# UTC "YYYYMMDDHHMMSS" -> local "YYYYMMDD-HHMMSS"
utc_to_local() {
  local epoch
  epoch=$(date -j -u -f '%Y%m%d%H%M%S' "$1" +%s 2>/dev/null) || return 1
  date -r "$epoch" '+%Y%m%d-%H%M%S'
}

# Capture date stored inside the file (EXIF or video metadata). Fails if there is none.
date_from_metadata() {
  local raw kind=video
  [[ $IMAGES == *" ${1:e:l} "* ]] && kind=image
  raw=$(osascript -l JavaScript - "$kind" "$1" 2>/dev/null <<'JXA'
ObjC.import('Foundation'); ObjC.import('ImageIO'); ObjC.import('AVFoundation');
function run([kind, path]) {
  const url = $.NSURL.fileURLWithPath(path);
  if (kind === 'image') {
    const src = $.CGImageSourceCreateWithURL(url, $());
    const props = ObjC.deepUnwrap(ObjC.castRefToObject($.CGImageSourceCopyPropertiesAtIndex(src, 0, $())));
    const exif = props['{Exif}'] || {};
    return exif.DateTimeOriginal || exif.DateTimeDigitized || '';
  }
  const asset = $.NSClassFromString('AVURLAsset').assetWithURL(url);
  // Prefer the original text: with a UTC offset it holds the local time at the place of capture.
  for (let i = 0; i < asset.metadata.count; i++) {
    const entry = asset.metadata.objectAtIndex(i);
    if (ObjC.unwrap(entry.valueForKey('identifier')) !== 'mdta/com.apple.quicktime.creationdate') continue;
    const text = ObjC.unwrap(entry.valueForKey('stringValue')) || '';
    if (/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(\.\d+)?[+-]\d\d:?\d\d$/.test(text)) return text;
  }
  const item = asset.creationDate;
  return 'epoch ' + Math.floor(item.dateValue.timeIntervalSince1970);
}
JXA
  ) || return 1
  [[ $raw =~ '^epoch ([0-9]+)$' ]] && raw=$(date -r "$match[1]" '+%Y-%m-%d %H:%M:%S')
  [[ $raw =~ '^([0-9]{4})[:-]([0-9]{2})[:-]([0-9]{2})[ T]([0-9]{2}):([0-9]{2}):([0-9]{2})' ]] || return 1
  (( match[1] >= 1980 )) || return 1   # cameras with an unset clock
  print -r -- "$match[1]$match[2]$match[3]-$match[4]$match[5]$match[6]"
}

# Prints the new base name, or fails if no trustworthy date exists.
new_stem() {
  local file=$1 stem=${1:t:r} digits
  if [[ $stem =~ $STAMP ]]; then
    digits="$match[2]$match[4]$match[5]$match[6]$match[7]$match[8]"
    is_real_date "$digits" || digits=''
  fi
  if [[ -n $digits ]]; then
    if [[ $stem == PXL_* ]]; then   # Google Pixel names are in UTC
      date_from_metadata "$file" || utc_to_local "$digits"
    else
      print -r -- "${digits[1,8]}-${digits[9,14]}"
    fi
  elif [[ $stem =~ '-WA[0-9]+' ]]; then   # WhatsApp: no reliable capture time
    return 1
  else
    date_from_metadata "$file"
  fi
}

apply=0 undo=0 log_started=0
typeset -a inputs files
while (( $# )); do
  case $1 in
    --apply) apply=1 ;;
    --undo) undo=1 ;;
    -h|--help) usage; exit 0 ;;
    --) shift; inputs+=("$@"); break ;;
    -*) print -u2 -r -- "Unknown option: $1"; usage >&2; exit 2 ;;
    *) inputs+=("$1") ;;
  esac
  shift
done
if (( undo )); then
  (( apply || $#inputs )) && { usage >&2; exit 2 }
  undo
  exit
fi
(( $#inputs )) || { usage >&2; exit 2 }

errors=0
for item in "${inputs[@]}"; do
  if [[ -d $item ]]; then files+=("${item:a}"/*(.))
  elif [[ -f $item ]]; then files+=("${item:a}")
  else print -u2 -r -- "NOT FOUND  $item"; (( errors++ ))
  fi
done
files=("${(@u)files}")

typeset -A reserved
renamed=0 correct=0 skipped=0
for file in "${files[@]}"; do
  name=${file:t} dir=${file:h} ext=${file:e}
  [[ -n $ext && "$IMAGES$VIDEOS" == *" ${ext:l} "* ]] || continue
  if [[ ${name:r} =~ '^[0-9]{8}-[0-9]{6}(-[0-9]+)?$' ]]; then
    (( correct++ )); continue
  fi
  if ! stem=$(new_stem "$file") || [[ -z $stem ]]; then
    print -r -- "SKIPPED    $name  (no reliable date and time)"
    (( skipped++ )); continue
  fi

  target="$dir/$stem.$ext" n=2
  while [[ -e $target || -L $target || -n ${reserved[${target:l}]} ]]; do
    target="$dir/$stem-$n.$ext"
    (( n++ ))
  done
  reserved[${target:l}]=1

  if (( apply )); then
    if ! log_rename "$file" "$target"; then
      print -u2 -r -- "FAILED     Cannot write the undo log. No more files were renamed."
      (( errors++ )); break
    fi
    mv -n -- "$file" "$target"
    if [[ -e $file || ! -e $target ]]; then
      print -u2 -r -- "FAILED     $name"; (( errors++ )); continue
    fi
  fi
  print -r -- "$name  ->  ${target:t}"
  (( renamed++ ))
done

print
if (( apply )); then print -n "Renamed: $renamed"; else print -n "Would rename: $renamed"; fi
print ", already correct: $correct, skipped: $skipped, errors: $errors"
(( apply || ! renamed )) || print "Preview only. Add --apply to rename."
(( errors == 0 ))

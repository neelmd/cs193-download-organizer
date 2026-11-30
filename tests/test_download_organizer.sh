#!/usr/bin/env bash

set -euo pipefail

tests_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
organizer=$tests_dir/../download-organizer.sh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

assert_contains() {
    local file=$1
    local text=$2

    if ! grep -Fq -- "$text" "$file"; then
        printf 'Test failed: expected output to contain: %s\n' "$text" >&2
        cat "$file" >&2
        exit 1
    fi
}

input="$tmp/sample folder"
output="$tmp/output"
mkdir -p "$input/Documents" "$input/subfolder"
printf 'source report\n' > "$input/annual report.PDF"
printf 'existing report\n' > "$input/Documents/annual report.PDF"
printf 'image\n' > "$input/Screen Shot.PNG"
printf 'archive\n' > "$input/archive backup.ZIP"
printf 'no extension\n' > "$input/no extension"
printf 'unknown extension\n' > "$input/notes.xyz"
printf 'hidden\n' > "$input/.hidden.txt"
printf 'nested\n' > "$input/subfolder/keep.txt"
ln -s "annual report.PDF" "$input/link.pdf"

before=$(find "$input" -mindepth 1 -print | sort)
"$organizer" "$input" > "$output"
after=$(find "$input" -mindepth 1 -print | sort)

[[ "$before" == "$after" ]] || {
    printf 'Test failed: preview changed the folder contents\n' >&2
    exit 1
}
assert_contains "$output" 'Preview: Screen Shot.PNG -> Images/Screen Shot.PNG'
assert_contains "$output" 'Preview: archive backup.ZIP -> Archives/archive backup.ZIP'
assert_contains "$output" 'Preview: no extension -> Other/no extension'
assert_contains "$output" 'Preview: notes.xyz -> Other/notes.xyz'
assert_contains "$output" 'Skipped (destination exists): annual report.PDF'
assert_contains "$output" 'Summary: planned=4 skipped=1'
[[ ! -e "$input/Images" && ! -e "$input/Archives" && ! -e "$input/Other" ]] || {
    printf 'Test failed: preview created category folders\n' >&2
    exit 1
}

"$organizer" --apply "$input" > "$output"
assert_contains "$output" 'Summary: moved=4 skipped=1 failed=0'
[[ -f "$input/Images/Screen Shot.PNG" ]]
[[ -f "$input/Archives/archive backup.ZIP" ]]
[[ -f "$input/Other/no extension" && -f "$input/Other/notes.xyz" ]]
[[ -f "$input/annual report.PDF" ]]
[[ "$(cat "$input/Documents/annual report.PDF")" == 'existing report' ]]
[[ "$(cat "$input/annual report.PDF")" == 'source report' ]]
[[ -f "$input/.hidden.txt" && -f "$input/subfolder/keep.txt" ]]
[[ -L "$input/link.pdf" ]]

"$organizer" --apply "$input" > "$output"
assert_contains "$output" 'Summary: moved=0 skipped=1 failed=0'

empty="$tmp/empty"
mkdir "$empty"
"$organizer" --apply "$empty" > "$output"
assert_contains "$output" 'Summary: moved=0 skipped=0 failed=0'
for category in Documents Images Archives Other; do
    [[ -d "$empty/$category" ]]
done

custom="$tmp/custom"
mkdir "$custom"
printf 'markdown\n' > "$custom/notes.MD"
script -q /dev/null "$organizer" "$custom" > "$output"
if grep -Fq 'extensions [' "$output"; then
    printf 'Test failed: a plain run prompted on a terminal\n' >&2
    exit 1
fi
printf 'md\n\n\nMarkdown\nmarkdown\n\n' | "$organizer" --interactive "$custom" > "$output" 2>&1
assert_contains "$output" 'Documents extensions'
assert_contains "$output" 'Preview: notes.MD -> Documents/notes.MD'
printf 'md\n\n\nMarkdown\nmarkdown\n\n' | "$organizer" --interactive --apply "$custom" > "$output" 2>&1
assert_contains "$output" 'Summary: moved=1 skipped=0 failed=0'
[[ -f "$custom/Documents/notes.MD" ]]
[[ -s "$custom/.download-organizer.log" ]]
grep -Fq $'M\t' "$custom/.download-organizer.log"
printf 'guide\n' > "$custom/guide.markdown"
printf 'md\n\n\nMarkdown\nmarkdown\n\n' | "$organizer" --interactive --apply "$custom" > "$output" 2>&1
[[ -f "$custom/Markdown/guide.markdown" ]]
[[ $(grep -Fc $'M\t' "$custom/.download-organizer.log") -eq 2 ]]
"$organizer" --undo "$custom" > "$output"
[[ -f "$custom/guide.markdown" && -f "$custom/Documents/notes.MD" ]]
"$organizer" --undo "$custom" > "$output"
[[ -f "$custom/notes.MD" ]]
"$organizer" --undo "$custom" > "$output"
assert_contains "$output" 'All recorded runs have already been undone.'

undo="$tmp/undo"
mkdir "$undo"
printf 'text\n' > "$undo/restore me.txt"
printf 'image\n' > "$undo/restore image.png"
odd_name=$'line\nbreak%.txt'
printf 'odd path\n' > "$undo/$odd_name"
"$organizer" --apply "$undo" > "$output"
[[ -s "$undo/.download-organizer.log" ]]
printf 'collision\n' > "$undo/restore me.txt"
if "$organizer" --undo "$undo" > "$output" 2>&1; then
    printf 'Test failed: undo overwrote an existing original path\n' >&2
    exit 1
fi
[[ "$(cat "$undo/restore me.txt")" == 'collision' ]]
[[ -f "$undo/restore image.png" && -f "$undo/$odd_name" ]]
rm "$undo/restore me.txt"
"$organizer" --undo "$undo" > "$output"
assert_contains "$output" 'Summary: undone=1 skipped=2 failed=0'
[[ -f "$undo/restore me.txt" && -f "$undo/restore image.png" && -f "$undo/$odd_name" ]]
"$organizer" --undo "$undo" > "$output"
assert_contains "$output" 'All recorded runs have already been undone.'

printf 'All download organizer checks passed.\n'

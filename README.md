# Download Organizer

A Bash utility that sorts files from a chosen folder by extension. It previews
changes first, avoids overwriting existing files, and can undo the latest
recorded move run.

# Video Explaining Final Project
https://youtu.be/w4KDBrMpTSk


## The Problem

Files in a downloads folder can pile up and become difficult to find. Sorting
them by hand takes time, and moving files without checking destinations can
overwrite work. Download Organizer groups common file types while preserving
existing files and giving the user control before anything moves.

## How It Works

The script examines regular files directly inside the selected folder and
routes them by case-insensitive extension:

| Category | Extensions |
| --- | --- |
| Documents | `pdf`, `txt`, `doc`, `docx`, `ppt`, `pptx` |
| Images | `png`, `jpg`, `jpeg`, `gif` |
| Archives | `zip`, `tar`, `gz` |
| Other | Unknown or missing extensions |

Hidden files, subfolders, and symbolic links are left alone. Existing
destination names are skipped rather than overwritten. Preview mode is the
default; `--apply` performs the moves. Each apply run is recorded in
`.download-organizer.log` inside the chosen folder. The `--undo` option
restores the most recent run that has not already been undone. Undo will not
overwrite a file at its original path.

![Download Organizer flowchart](docs/system-diagram.png)

## Setup

Clone the repository and make the scripts executable:

```bash
git clone https://github.com/neelmd/cs193-download-organizer.git
cd cs193-download-organizer
chmod +x download-organizer.sh tests/test_download_organizer.sh
```

Run the automated checks with:

```bash
./tests/test_download_organizer.sh
```

The project and automated test script require macOS. The tests use macOS
`script` command syntax to verify that a plain terminal run does not prompt.

## Tech Stack

- Bash, tested on macOS.
- macOS command-line tools: `find`, `mkdir`, `mv`, `printf`, and `tr`.
- Shell-based automated checks with temporary sample files.
- A local append-only text file for move history; no network service or
  external package dependencies.

## Usage

```bash
./download-organizer.sh [--apply] [--interactive] <folder>
./download-organizer.sh --undo <folder>
./download-organizer.sh --help
```

Category prompts appear only when `--interactive` is passed. The prompts start
with the default mappings; leave an extension list blank to keep it, enter `-`
to clear it, or add a category with its own comma-separated extensions.
Without `--interactive`, the default mappings are used without prompting.

## Example Output

Captured from a real run in `/private/tmp/download-organizer-readme.JuVWoE/Downloads`
with these sample files:

```text
invoice.PDF
photo.JPG
archive.zip
notes
```

### Preview

```text
$ ./download-organizer.sh /private/tmp/download-organizer-readme.JuVWoE/Downloads
Folder: /private/tmp/download-organizer-readme.JuVWoE/Downloads
Mode: preview
Preview: invoice.PDF -> Documents/invoice.PDF
Preview: photo.JPG -> Images/photo.JPG
Preview: notes -> Other/notes
Preview: archive.zip -> Archives/archive.zip
Summary: planned=4 skipped=0
```

### Apply

```text
$ ./download-organizer.sh --apply /private/tmp/download-organizer-readme.JuVWoE/Downloads
Folder: /private/tmp/download-organizer-readme.JuVWoE/Downloads
Mode: apply
Moved: invoice.PDF -> /private/tmp/download-organizer-readme.JuVWoE/Downloads/Documents/invoice.PDF
Moved: photo.JPG -> /private/tmp/download-organizer-readme.JuVWoE/Downloads/Images/photo.JPG
Moved: notes -> /private/tmp/download-organizer-readme.JuVWoE/Downloads/Other/notes
Moved: archive.zip -> /private/tmp/download-organizer-readme.JuVWoE/Downloads/Archives/archive.zip
Summary: moved=4 skipped=0 failed=0
```

### Undo

```text
$ ./download-organizer.sh --undo /private/tmp/download-organizer-readme.JuVWoE/Downloads
Undoing run 1796001837.43195.6915 in /private/tmp/download-organizer-readme.JuVWoE/Downloads
Restored: /private/tmp/download-organizer-readme.JuVWoE/Downloads/archive.zip
Restored: /private/tmp/download-organizer-readme.JuVWoE/Downloads/notes
Restored: /private/tmp/download-organizer-readme.JuVWoE/Downloads/photo.JPG
Restored: /private/tmp/download-organizer-readme.JuVWoE/Downloads/invoice.PDF
Summary: undone=4 skipped=0 failed=0
```

This sample output was captured from the script; the temporary folder was
removed afterward. On your computer, use the path to your own folder instead.
Run-specific IDs and paths vary. If an original path is occupied during undo,
the script reports the conflict instead of replacing that file; remove or move
the conflicting file and retry undo.

## Roadmap

- [x] Classify files into Documents, Images, Archives, and Other.
- [x] Preview planned moves without changing files or folders.
- [x] Apply moves, skip existing destinations, and report operation totals.
- [x] (Schedule) Customize extension mappings and categories with `--interactive`.
- [x] (Schedule) Record moves in a text log and undo the latest eligible run.
- [x] Test spaces, uppercase and missing extensions, duplicates, and repeat
  runs.
- [ ] Record and publish a 3–4 minute project demo.
- [ ] Let users choose a custom location for the move log.
- [ ] Add common audio and video extensions to the default mappings.

## Demo

The 3–4 minute demo video has not been recorded yet.

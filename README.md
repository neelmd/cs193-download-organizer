# Download Organizer

A Bash utility that sorts files from a chosen folder by extension. It previews
changes first, avoids overwriting existing files, and can undo the latest
recorded move run.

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
`.download-organizer.log` inside the chosen folder, and `--undo` restores the
most recent run that has not already been undone. Undo will not overwrite a
file at its original path.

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

For these sample files in `/Users/alex/Downloads`:

```text
invoice.PDF
photo.JPG
archive.zip
notes
```

### Preview

```text
$ ./download-organizer.sh ~/Downloads
Folder: /Users/alex/Downloads
Mode: preview
Preview: invoice.PDF -> Documents/invoice.PDF
Preview: photo.JPG -> Images/photo.JPG
Preview: notes -> Other/notes
Preview: archive.zip -> Archives/archive.zip
Summary: planned=4 skipped=0
```

### Apply

```text
$ ./download-organizer.sh --apply ~/Downloads
Folder: /Users/alex/Downloads
Mode: apply
Moved: invoice.PDF -> /Users/alex/Downloads/Documents/invoice.PDF
Moved: photo.JPG -> /Users/alex/Downloads/Images/photo.JPG
Moved: notes -> /Users/alex/Downloads/Other/notes
Moved: archive.zip -> /Users/alex/Downloads/Archives/archive.zip
Summary: moved=4 skipped=0 failed=0
```

### Undo

```text
$ ./download-organizer.sh --undo ~/Downloads
Undoing run 1796000237.99768.28666 in /Users/alex/Downloads
Restored: /Users/alex/Downloads/Archives/archive.zip
Restored: /Users/alex/Downloads/Other/notes
Restored: /Users/alex/Downloads/Images/photo.JPG
Restored: /Users/alex/Downloads/invoice.PDF
Summary: undone=4 skipped=0 failed=0
```

Run-specific IDs and paths vary. If an original path is occupied during undo,
the script reports the conflict instead of replacing that file; remove or move
the conflicting file and retry undo.

## Roadmap

- [x] Classify files into Documents, Images, Archives, and Other.
- [x] Preview planned moves without changing files or folders.
- [x] Apply moves, skip existing destinations, and report operation totals.
- [x] Customize extension mappings and categories with `--interactive`.
- [x] Record moves in a text log and undo the latest eligible run.
- [x] Test spaces, uppercase and missing extensions, duplicates, and repeat
  runs.
- [ ] Record and publish a 3–4 minute project demo.

## Demo

The 3–4 minute demo video has not been recorded yet.

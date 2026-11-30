# Download Organizer

Downloads can pile up in one folder. This Bash script sorts files into categories based on their extensions. It previews planned moves by default and only changes files when run with `--apply`.

## Usage

```bash
./download-organizer.sh [--apply] <folder>
./download-organizer.sh --help
```

By default, the script prints planned moves without creating folders or moving files. Pass `--apply` to create the category folders and move the files.

On an interactive terminal, the script prompts to edit the default extension mappings and add categories. Leave a mapping blank to keep its defaults; enter `-` to clear it. Use `--interactive` to show these prompts when piping input. Without an interactive terminal or that option, the script uses the defaults and reports this on stderr.

| Category | Extensions |
| --- | --- |
| Documents | `pdf`, `txt`, `doc`, `docx`, `ppt`, `pptx` |
| Images | `png`, `jpg`, `jpeg`, `gif` |
| Archives | `zip`, `tar`, `gz` |
| Other | Unknown or missing extensions |

Extension matching is case-insensitive. Unknown or missing extensions always go to `Other`. Existing destination names are skipped, not overwritten. Hidden files, subfolders, and symbolic links are left alone. The script prints a summary of planned, moved, skipped, or failed operations; failures produce a nonzero exit status.

Moved files are recorded in the append-only `.download-organizer.log` text file in the selected folder. Use `--undo <folder>` to reverse the most recent run not already undone. Undo refuses to overwrite a file at its original path; if a conflict prevents undoing a run, resolve it and run undo again.

## Tests

Run the automated checks from the repository root:

```bash
./tests/test_download_organizer.sh
```

The test uses temporary sample files and removes them when finished.

## Tech stack

Bash on macOS: `mkdir -p`, `mv -n`, `tr`, and `printf`. Files and the move log stay in local folders.

## Diagram

![Download Organizer flowchart](docs/system-diagram.png)

## Files

- [DESIGN.md](DESIGN.md): the full project plan.
- [docs/design.pdf](docs/design.pdf): a PDF copy of the plan.
- [Matrix](docs/eisenhower-matrix.md): which features to build, postpone, or leave out.
- [Build plan](docs/build-plan.md): eight milestones and their dates.
- [Diagram](docs/system-diagram.png): the steps the script will follow.
- [Diagram source](docs/system-diagram.excalidraw): the editable Excalidraw file.
- [Project notes](docs/project-explained.md): an example and definitions of the commands.
- `tests/`: test instructions and sample files.

# Download Organizer

Downloads can pile up in one folder. This Bash script sorts files into categories based on their extensions. It previews planned moves by default and only changes files when run with `--apply`.

## Usage

```bash
./download-organizer.sh [--apply] <folder>
./download-organizer.sh --help
```

By default, the script prints planned moves without creating folders or moving files. Pass `--apply` to create the category folders and move the files.

| Category | Extensions |
| --- | --- |
| Documents | `pdf`, `txt`, `doc`, `docx`, `ppt`, `pptx` |
| Images | `png`, `jpg`, `jpeg`, `gif` |
| Archives | `zip`, `tar`, `gz` |
| Other | Unknown or missing extensions |

Extension matching is case-insensitive. Existing destination names are skipped, not overwritten. Hidden files, subfolders, and symbolic links are left alone. The script prints a summary of planned, moved, skipped, or failed operations; failures produce a nonzero exit status.

## Tests

Run the automated checks from the repository root:

```bash
./tests/test_download_organizer.sh
```

The test uses temporary sample files and removes them when finished.

## Tech stack

Bash on macOS: `mkdir -p`, `mv -n`, `tr`, and `printf`. Files stay in local folders.

## Future plans

Custom categories, a move log, and an undo command.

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

# CS 193 Homework 9 - Download Organizer

Planning due: November 1, 2026. Final project due: November 29, 2026.

## 1.1 Problem

Class documents, screenshots, and ZIP files can get mixed together in a downloads folder. I want to find what I need without sorting every file by hand.

## 1.2 Solution

The Bash script sorts regular files from a chosen folder into extension-based categories. It previews planned moves by default. With `--apply`, it creates category folders and moves files without replacing existing destination names. Interactive prompts let users edit the default category mappings and add categories. Moved files are recorded in an append-only text log in the chosen folder, and `--undo` reverses the most recent run not already undone without overwriting original paths.

## 2.1 Eisenhower Matrix

### Do - Minimum Viable Product (MVP)

- Sort regular files from one folder into four categories by extension.
- Preview planned moves by default without changing files or folders.
- Move files with `--apply`, keep their names, and skip existing destination names.
- Let users edit default extension mappings and add categories interactively.
- Append each move to a text log and support undoing the latest recorded run.
- Never overwrite an original path during undo.
- Ignore hidden files, subfolders, and symbolic links.
- Report planned, moved, skipped, and failed counts. Print a clear message for skipped files and failures, and return a nonzero exit status when an apply operation fails.

### Delegate - use existing commands

- Use mkdir -p to create folders.
- Use mv -n to move files without replacing existing files.
- Use tr for lowercase extensions.

### Delete - leave out

- A graphical app with buttons and windows.
- Cloud storage and syncing between devices.
- Automatic file deletion.

Documents: `pdf`, `txt`, `doc`, `docx`, `ppt`, `pptx`. Images: `png`, `jpg`, `jpeg`, `gif`. Archives: `zip`, `tar`, `gz`. Other: unrecognized types or files with no extension. Extension matching is case-insensitive; for example, `.PDF` and `.pdf` are the same type.

## 2.2 Tech stack

- **Language:** Bash on macOS.
- **Commands:** `mkdir -p` for category folders, `mv -n` for moves that do not replace existing files, `tr` for lowercase extensions, and `printf` for messages and the append-only move log.
- **Storage:** Files in local category folders and an append-only text move log in the selected folder. Summary counts reset each run.
- **Data source:** Files in the folder I choose.
- **Tools:** Terminal, a text editor, Git, GitHub, and Excalidraw.
- **Checks:** Run `./tests/test_download_organizer.sh`. It checks filenames with spaces, uppercase, missing and unknown extensions, custom mappings, existing destinations, preview immutability, apply mode, move logging, undo and undo conflicts, empty folders, hidden files, subfolders, symbolic links, and repeat runs.

## 2.3 Build plan

Each milestone ends with a Git commit.

1. **Nov 1:** Set up the repository, README, matrix, design document, and diagram.
2. **Nov 5:** Read the folder path and options. Add --help and reject invalid input.
3. **Nov 8:** Choose a category from the file extension. Use Other for unknown or missing extensions.
4. **Nov 12:** Add preview mode. Check that it leaves files and folders unchanged.
5. **Nov 16:** Add --apply. Create the category folders, move files, and skip existing destination names.
6. **Nov 20:** Print the totals and report skipped files or errors.
7. **Nov 23:** Test spaces, uppercase and missing extensions, duplicate names, empty folders, and repeat runs. Automated checks are in `tests/test_download_organizer.sh`.
8. **Nov 28:** Update the README and help text. Record the 3-4 minute walkthrough.

## 2.4 System diagram

![Download Organizer system diagram](docs/system-diagram.png)

[Diagram source](docs/system-diagram.excalidraw).

## 3.1 Public repository

https://github.com/neelmd/cs193-download-organizer

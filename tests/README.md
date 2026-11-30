# Tests

Run the automated checks from the repository root:

```bash
./tests/test_download_organizer.sh
```

The test creates temporary sample files and checks preview immutability,
spaces, uppercase, missing and unknown extensions, custom categories, existing
destinations, move logging, undo and undo conflicts, hidden files, subfolders,
symbolic links, empty folders, and repeat runs. It removes the temporary test
data when finished.

# ROM Cleanup Tools

Windows batch utilities for reviewing and removing duplicate ROM archive files.

## Included scripts

- `rom-cleanup-smart-deduper.bat` — preview-first region and variant deduplication
- `rom-cleanup-fast-batch.bat` — faster indexed cleanup for large ZIP collections
- `cleanup-rom-us-gooddump.bat` — prefers US and verified good-dump variants
- `delete-matching-trailing-2-duplicates-fixed.bat` — safely removes matching ` 2` copies, including names with special characters
- `delete-matching-trailing-2-duplicates.bat` — original trailing-duplicate implementation retained for reference

## Safety

These tools can permanently delete files. Back up your collection first, review every preview carefully, and test on a copy. Prefer the scripts that require typing `YES` before deletion.

Place the selected script in the ROM directory and run it from there.

Executable packages, if created later, belong in [GitHub Releases](https://github.com/jsmart31/rom-cleanup-tools/releases), not in source control.

## License

MIT


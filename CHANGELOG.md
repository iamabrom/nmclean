# Changelog

All notable changes to nmClean are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/), and versions follow
[Semantic Versioning](https://semver.org/).

## [1.0.2] - 2026-12-23

### Changed
- `--delete` now moves folders to the Trash instead of deleting them, so they
  can be put back. It uses `trash` (built into macOS 14+), `gio trash` or
  `trash-put`, and stops before deleting anything if none is installed.

### Added
- `--permanent`, used with `--delete`, deletes permanently as before.

## [1.0.1] - 2026-12-17

### Fixed
- `--include-hidden` crashed on the bash that ships with macOS (3.2).
- When the home folder is reached through a symlink, the review file showed
  full paths instead of `~/...`, so lines edited by hand could fail to match.
  This also made the macOS CI job fail.

### Added
- Tests for `--include-hidden` and for `~` paths in the review file.

## [1.0.0] - 2026-12-17

### Added
- Scan for `node_modules` folders with a sorted report: size, days untouched and lockfile.
- Review file (`nmclean-review.txt`) you can edit, with `#` to keep a project.
- `--edit` to open the review file in your editor.
- `--delete` deletes exactly what's left in the review file, and keeps a dated record.
- `--older-than`, `--min-size`, `--top`, `--file`, `--include-hidden`, `--yes`, `--version`.
- Safety checks: matching settings, every line readable, folder still there and not a symlink.
- Skips hidden folders, `.app` bundles and system locations by default.

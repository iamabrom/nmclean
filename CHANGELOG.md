# Changelog

All notable changes to nmClean are listed here. The format follows
[Keep a Changelog](https://keepachangelog.com/), and versions follow
[Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-17

### Added
- Scan for `node_modules` folders with a sorted report: size, days untouched and lockfile.
- Review file (`nmclean-review.txt`) you can edit, with `#` to keep a project.
- `--edit` to open the review file in your editor.
- `--delete` deletes exactly what's left in the review file, and keeps a dated record.
- `--older-than`, `--min-size`, `--top`, `--file`, `--include-hidden`, `--yes`, `--version`.
- Safety checks: matching settings, every line readable, folder still there and not a symlink.
- Skips hidden folders, `.app` bundles and system locations by default.

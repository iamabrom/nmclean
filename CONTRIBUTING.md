# Contributing to nmClean

Thanks for helping out! nmClean is a single bash script, and we'd like to keep it that way.

## Ground rules

- **Stay compatible with bash 3.2**, the version that ships with macOS. That means no
  associative arrays, `mapfile`/`readarray`, `${var,,}` or other bash 4+ features.
- **Keep it dependency-free.** Only use tools that ship with macOS and common Linux
  distributions (`find`, `du`, `awk`, `sed`, `stat`, `perl` for tests).
- **Safety first.** Any change to what gets deleted needs a test in `tests/run.sh`,
  including a test that the failure case deletes nothing.

## Before opening a pull request

```bash
shellcheck bin/nmclean install.sh tests/run.sh
./tests/run.sh
```

CI runs both on macOS and Ubuntu.

If you change the version, update `VERSION` in `bin/nmclean` and add an entry to `CHANGELOG.md`.

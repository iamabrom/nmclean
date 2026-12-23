# nmClean

**Find every `node_modules` folder on your machine, review the list in a plain text file, then delete exactly what you approved.**

If you've written JavaScript for a few years, old `node_modules` folders are probably taking up tens of gigabytes. nmClean finds them, shows you which projects you haven't touched in a while, and lets you decide project by project before anything is deleted.

```
$ nmclean ~/code --older-than 90

     SIZE  UNTOUCHED  LOCK   PROJECT
     ----  ---------  ----   -------
   1.8 GB       812d  yarn   ~/code/old-dashboard
   940 MB       401d  npm    ~/code/client-site-2023
   612 MB       155d  pnpm   ~/code/experiments/monorepo
   ...

SUMMARY
  Total                           38 folders    14.2 GB
  Untouched 1 year or more        21 folders     9.6 GB
  Untouched 90 to 364 days        17 folders     4.6 GB
  Touched in the last 90 days      0 folders       0 KB

Review file: ~/code/nmclean-review.txt
```

## Why nmClean?

Tools like [npkill](https://github.com/voidcosmos/npkill) are great for quick, interactive cleanups. nmClean works differently, and that suits a big cleanup across years of projects:

- **Review, then delete.** The scan writes a review file. You go through it in your own editor at your own pace and put `#` in front of anything you want to keep.
- **It deletes exactly what you reviewed.** `--delete` doesn't scan again. It works from the file, so nothing new sneaks in between review and delete.
- **You can check it's the right file.** Before deleting, nmClean shows when the review file was made and which options the scan used, and asks you to type `yes`.
- **It stops if something looks wrong.** If any line in the file can't be read, nmClean stops before deleting anything.
- **It uses the Trash.** Folders go to the Trash, so you can put any of them back. Empty the Trash to free the space, or use `--permanent` to skip it.
- **It keeps a record.** After deleting, the review file becomes `nmclean-deleted-<date>.txt`, a list of what was removed.
- **No dependencies.** It's a single bash script. It runs on the bash that ships with macOS (3.2) and on Linux.

## Install

With [Homebrew](https://brew.sh):

```bash
brew install iamabrom/tap/nmclean
```

Or with the install script:

```bash
curl -fsSL https://raw.githubusercontent.com/iamabrom/nmclean/main/install.sh | bash
```

Or clone the repo and run `./install.sh`. The script and the clone both install to `~/.local/bin/nmclean`. To install somewhere else, pass the folder: `./install.sh /usr/local/bin`.

To uninstall: `brew uninstall nmclean`, or `./install.sh --uninstall` if you used the script.

## Usage

```bash
nmclean ~/code --older-than 90           # 1. scan and report (nothing is deleted)
nmclean ~/code --edit                    # 2. open the review file, # out projects to keep
nmclean ~/code --delete                  # 3. move what's still listed to the Trash
```

Only the scan needs the options. `--edit` and `--delete` just need the same folder, so they find the review file. If you leave out the folder, nmClean uses your home folder.

### Options

| Option | What it does |
| --- | --- |
| `-o, --older-than DAYS` | Only projects untouched for at least DAYS days |
| `-m, --min-size MB` | Only `node_modules` of at least MB megabytes |
| `-n, --top N` | Rows to print in the terminal report (default 25, `0` for all) |
| `-e, --edit` | Open the review file in your editor (scans first if needed) |
| `-d, --delete` | Move what the review file lists to the Trash |
| `--permanent` | With `--delete`: delete permanently instead (no undo, frees space right away) |
| `-y, --yes` | Skip the "type yes" confirmation |
| `-f, --file PATH` | Where to save the review file (default: `ROOT/nmclean-review.txt`) |
| `--include-hidden` | Also scan hidden folders (see below) |
| `-v, --version` | Print the version |
| `-h, --help` | Show help |

`--edit` opens the file with `$VISUAL` or `$EDITOR` if you've set one. Otherwise it uses VS Code (`code`), then TextEdit on macOS or `xdg-open` on Linux.

### The review file

```
# nmClean review file
# Created 2026-12-17 16:00: 38 folders, 14.2 GB
#
# Every project listed below will have its node_modules folder DELETED
# when you run:
#     nmclean ~/code --delete
#
# To KEEP a project, put # at the start of its line (or delete the line).
# ...
# PROJECT                      |     SIZE |  UNTOUCHED | LOCK
~/code/old-dashboard           |   1.8 GB |   812 days | yarn
# ~/code/client-site-2023      |   940 MB |   401 days | npm     <- kept
~/code/experiments/monorepo    |   612 MB |   155 days | pnpm
```

**UNTOUCHED** is the number of days since the project's `package.json` or lockfile last changed. If the project has neither, nmClean uses the folder's own date.

**LOCK** shows which lockfile the project has: `npm`, `yarn`, `pnpm`, `bun` or `none`. Watch out for `none`. Without a lockfile, `npm install` may install newer versions than you had before.

## What nmClean never touches

nmClean stops at the first `node_modules` it finds in each project and never looks inside it. It also skips:

- **Hidden folders** such as `~/.nvm`, `~/.npm`, `~/.vscode/extensions` and `~/.cursor`. These hold global packages and editor extensions. Use `--include-hidden` to scan them anyway.
- **App bundles** (`*.app`). Electron apps ship their own `node_modules`, and deleting them breaks the app.
- **System and library folders:** `~/Library`, `~/.Trash`, `/System`, `/Library`, `/Applications`, `/usr`, `/opt` and `/Volumes`.

Before deleting each folder, nmClean also checks that it's still there and isn't a symlink.

## Before you delete

- **The Trash needs a `trash` command.** macOS 14 and later have one built in. On older macOS, run `brew install trash`. On Linux, nmClean uses `gio trash` (most desktops) or `trash-put` from trash-cli. If none is found, nmClean stops before deleting anything; use `--permanent` instead.
- **Empty the Trash to get the space back.** Until you do, the folders still take up disk space.
- **Run `npm install` to get dependencies back.** The same goes for `yarn`, `pnpm install` and `bun install`.
- **Very old projects may need an older Node.** Native modules (`node-gyp`, old `node-sass`) can fail to build on a newer version. Keep those projects' `node_modules`, or note which Node version they use.
- **Commit your `patch-package` patches.** If you use patch-package, make sure the `patches/` folder is committed, so your edits come back after `npm install`.
- **Package caches can be big too.** Check them with `du -sh ~/.npm ~/Library/Caches/Yarn ~/Library/pnpm`. Clear them with `npm cache clean --force`, `yarn cache clean` or `pnpm store prune`.

## Development

```bash
./tests/run.sh             # run the test suite
shellcheck bin/nmclean install.sh tests/run.sh
```

CI runs ShellCheck and the tests on macOS and Ubuntu for every push. See [CONTRIBUTING.md](CONTRIBUTING.md).

### Releasing

1. Bump `VERSION` in `bin/nmclean` and add an entry to `CHANGELOG.md`. Commit and push.
2. Tag the release: `git tag v1.2.3 && git push --tags`

The release workflow checks that the tag matches `VERSION`, creates the GitHub Release and updates the Homebrew formula.

## License

[MIT](LICENSE)

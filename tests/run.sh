#!/usr/bin/env bash
#
# nmClean test suite. Builds a fake home folder with projects of different
# ages, then checks the report, --edit, commenting out, --delete and the
# safety checks. Runs on macOS (bash 3.2) and Linux.
#
#   ./tests/run.sh

set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
NMCLEAN="$HERE/../bin/nmclean"
PASS=0
FAIL=0
ORIG_PATH="$PATH"

ok()   { PASS=$((PASS + 1)); printf '  \033[32mok\033[0m   %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  \033[31mFAIL\033[0m %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/       /'; }

check() {  # check "description" command...
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then ok "$desc"; else fail "$desc"; fi
}

# Set a file's modification time to N days ago (portable: uses perl).
age_days() { perl -e 'my $t = time - $ARGV[0]*86400; utime $t, $t, $ARGV[1] or die' "$2" "$1"; }

# Make a fake project with a node_modules of roughly SIZE bytes.
make_project() {  # dir size_bytes age_days [lockfile]
  mkdir -p "$1/node_modules/dep/node_modules/nested"
  head -c "$2" /dev/urandom > "$1/node_modules/blob"
  echo '{}' > "$1/package.json"
  age_days "$1/package.json" "$3"
  if [ -n "${4:-}" ]; then touch "$1/$4"; age_days "$1/$4" "$3"; fi
}

setup() {
  T="$(mktemp -d)"
  export HOME="$T"
  unset NMCLEAN_FILE VISUAL
  export EDITOR=cat
  # Fake `trash` command, first on PATH, so tests never touch the real Trash
  # and behave the same everywhere. It moves its argument into $T/.Trash, or
  # does nothing and fails when FAKE_TRASH_FAIL=1.
  mkdir -p "$T/fakebin"
  cat > "$T/fakebin/trash" <<'SH'
#!/bin/sh
[ "${FAKE_TRASH_FAIL:-0}" = 1 ] && exit 1
mkdir -p "$HOME/.Trash" && mv "$1" "$(mktemp -d "$HOME/.Trash/item.XXXXXX")/"
SH
  chmod +x "$T/fakebin/trash"
  export PATH="$T/fakebin:$ORIG_PATH"
  unset FAKE_TRASH_FAIL
  make_project "$T/code/old app"  3000000 400 yarn.lock
  make_project "$T/code/mid"      2000000 120 package-lock.json
  make_project "$T/code/a | odd"  1500000 200
  make_project "$T/code/fresh"    1000000 1   pnpm-lock.yaml
  mkdir -p "$T/code/.hidden/node_modules" "$T/code/Some.app/node_modules" \
           "$T/.nvm/versions/node/v20/lib/node_modules/npm"
}

teardown() { rm -rf "$T"; }

has_nm() { [ -d "$T/code/$1/node_modules" ]; }

# Replace a line's start in the review file (portable sed -i).
comment_out() {
  local f="$T/code/nmclean-review.txt"
  sed "s|^~/code/$1 |# ~/code/$1 |" "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}

echo "nmClean tests"

# --- report ---
setup
out="$("$NMCLEAN" ~/code 2>/dev/null)"
check "--version prints a version" "$NMCLEAN" --version
check "report lists old project"   grep -q "old app" <<<"$out"
check "report lists project with | in name" grep -q "a | odd" <<<"$out"
check "report writes review file"  test -f "$T/code/nmclean-review.txt"
check "skips hidden folders"       bash -c "! grep -q '\.hidden' '$T/code/nmclean-review.txt'"
check "skips .app bundles"         bash -c "! grep -q Some.app '$T/code/nmclean-review.txt'"
check "does not list nested node_modules" bash -c "! grep -q nested '$T/code/nmclean-review.txt'"
check "report deletes nothing"     has_nm "old app"
teardown

# --- filters ---
setup
"$NMCLEAN" ~/code --older-than 90 >/dev/null 2>&1
check "--older-than excludes fresh project" bash -c "! grep -q fresh '$T/code/nmclean-review.txt'"
check "--older-than keeps old project"      grep -q "old app" "$T/code/nmclean-review.txt"
"$NMCLEAN" ~/code --min-size 2 >/dev/null 2>&1
check "--min-size excludes small project"   bash -c "! grep -q fresh '$T/code/nmclean-review.txt'"
teardown

# --- --include-hidden ---
setup
"$NMCLEAN" ~/code --include-hidden >/dev/null 2>&1
check "--include-hidden runs and finds hidden folders" grep -q '\.hidden' "$T/code/nmclean-review.txt"
check "--include-hidden still skips .app bundles" bash -c "! grep -q Some.app '$T/code/nmclean-review.txt'"
teardown

# --- review file uses ~ paths ---
setup
"$NMCLEAN" ~/code >/dev/null 2>&1
check "review file shows paths as ~/..." grep -q '^~/code/mid ' "$T/code/nmclean-review.txt"
teardown

# --- edit ---
setup
out="$("$NMCLEAN" ~/code --edit 2>/dev/null)"
check "--edit scans first when no file exists" grep -q "No review file yet" <<<"$out"
check "--edit opens the file in \$EDITOR"      grep -q "nmClean review file" <<<"$out"
teardown

# --- delete, with one project kept ---
setup
"$NMCLEAN" ~/code --older-than 90 >/dev/null 2>&1
comment_out mid
out="$("$NMCLEAN" ~/code --delete --yes 2>&1)"
check "delete removes listed project"         bash -c "[ ! -d '$T/code/old app/node_modules' ]"
check "delete removes project with | in name" bash -c "[ ! -d '$T/code/a | odd/node_modules' ]"
check "commented-out project is kept"         has_nm mid
check "project outside filter is kept"        has_nm fresh
check "package.json left alone"               test -f "$T/code/old app/package.json"
check "reports kept count"                    grep -q "1 commented-out" <<<"$out"
check "shows when the review file was made"   grep -q "Created: " <<<"$out"
check "shows the options of the scan"         grep -q "untouched 90+ days" <<<"$out"
check "review file replaced by a record"      bash -c "[ ! -f '$T/code/nmclean-review.txt' ] && ls '$T/code'/nmclean-deleted-*.txt"
check "deleted folders are in the Trash"      bash -c "[ \$(ls '$T/.Trash' | wc -l) -eq 2 ]"
check "says to empty the Trash"               grep -q "Empty the Trash" <<<"$out"
teardown

# --- delete --permanent ---
setup
"$NMCLEAN" ~/code --older-than 90 >/dev/null 2>&1
out="$("$NMCLEAN" ~/code --delete --permanent --yes 2>&1)"
check "--permanent removes listed project"    bash -c "[ ! -d '$T/code/old app/node_modules' ]"
check "--permanent skips the Trash"           bash -c "[ ! -d '$T/.Trash' ]"
check "--permanent reports space freed"       grep -q "freed about" <<<"$out"
check "--permanent without --delete refuses"  bash -c "! '$NMCLEAN' ~/code --permanent"
teardown

# --- safety: Trash command fails ---
setup
"$NMCLEAN" ~/code --older-than 90 >/dev/null 2>&1
out="$(FAKE_TRASH_FAIL=1 "$NMCLEAN" ~/code --delete --yes 2>&1)"
check "reports a failed move to the Trash"    grep -q "FAILED" <<<"$out"
check "...and leaves the folder in place"     has_nm "old app"
teardown

# --- --delete with scan options ---
setup
"$NMCLEAN" ~/code --older-than 90 >/dev/null 2>&1
out="$("$NMCLEAN" ~/code --older-than 1 --delete --yes 2>&1)"
check "--delete notes that scan options don't apply" grep -q "don't apply to --delete" <<<"$out"
check "...and still uses the review file's list"     has_nm fresh
teardown

# --- --edit keeps the reviewed file ---
setup
"$NMCLEAN" ~/code --older-than 90 >/dev/null 2>&1
comment_out mid
out="$(EDITOR=true "$NMCLEAN" ~/code --edit 2>&1)"
check "--edit without options doesn't scan again" bash -c "! grep -q 'scanning again' <<<'$out'"
check "...and keeps the # marks"                  grep -q '^# ~/code/mid ' "$T/code/nmclean-review.txt"
"$NMCLEAN" ~/code --older-than 1 >/dev/null 2>&1
out="$(EDITOR=true "$NMCLEAN" ~/code --older-than 90 --edit 2>&1)"
check "--edit with different options scans again"  grep -q "scanning again" <<<"$out"
teardown

# --- safety: unreadable line ---
setup
"$NMCLEAN" ~/code >/dev/null 2>&1
echo "this line is garbage" >> "$T/code/nmclean-review.txt"
check "refuses when a line is unreadable" bash -c "! '$NMCLEAN' ~/code --delete --yes"
check "...and deletes nothing"            has_nm "old app"
teardown

# --- safety: no confirmation ---
setup
"$NMCLEAN" ~/code >/dev/null 2>&1
"$NMCLEAN" ~/code --delete </dev/null >/dev/null 2>&1 || true
check "nothing deleted without 'yes'" has_nm "old app"
teardown

# --- safety: folder vanished since the report ---
setup
"$NMCLEAN" ~/code >/dev/null 2>&1
rm -rf "$T/code/mid/node_modules"
out="$("$NMCLEAN" ~/code --delete --yes 2>&1)"
check "skips folders that are gone" grep -q "no longer there" <<<"$out"
teardown

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]

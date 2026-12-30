#!/usr/bin/env bash
# red-green.sh: does this branch prove its change?
#
#   usage: factory/red-green.sh [base-ref] [--strict]
#          base-ref defaults to the remote's default branch
#
# It answers four questions with commands, not with opinions:
#   1. Was a test removed or disabled?
#   2. Which assertions were rewritten? (printed for a person to read)
#   3. RED:   do this branch's tests fail on the old code?
#   4. GREEN: does the whole suite pass on this branch?
#
# Exit 0 = proved, 1 = not proved, 2 = could not run.
# A change to src/main needs a test that is red on the old code.
# --strict asks for that test even when nothing changed: a fix always has to bite.
#
# What it cannot tell you: whether a rewritten assertion is right, or whether the
# fix is general. A PASS is evidence for a reviewer, not a replacement for one.

set -u

BASE_REF=""
STRICT=0
for arg in "$@"; do
  case "$arg" in
    --strict) STRICT=1 ;;
    -h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) BASE_REF="$arg" ;;
  esac
done

ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "red-green: not inside a git repository"; exit 2; }
cd "$ROOT" || exit 2
command -v mvn >/dev/null 2>&1 || { echo "red-green: mvn not found"; exit 2; }

if [ -z "$BASE_REF" ]; then
  BASE_REF=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null) || BASE_REF="origin/main"
fi

if [ -n "$(git status --porcelain -- src pom.xml)" ]; then
  echo "red-green: commit your changes first (this check reads commits, not the working tree)"
  git status --short -- src pom.xml
  exit 2
fi

BASE=$(git merge-base HEAD "$BASE_REF" 2>/dev/null) || { echo "red-green: no common commit with $BASE_REF (try: git fetch origin)"; exit 2; }

WORK=$(mktemp -d "${TMPDIR:-/tmp}/red-green.XXXXXX") || exit 2
trap 'rm -rf "$WORK"' EXIT

# Names of the @Test methods in src/test at a given commit, one per line.
test_names() {
  git ls-tree -r --name-only "$1" -- src/test 2>/dev/null | grep '\.java$' | while IFS= read -r f; do
    git show "$1:$f" | awk '
      /@(Test|ParameterizedTest|RepeatedTest)/ { armed = 1; next }
      armed && match($0, /void[ \t]+[A-Za-z0-9_]+[ \t]*\(/) {
        name = substr($0, RSTART, RLENGTH); sub(/^void[ \t]+/, "", name); sub(/[ \t]*\($/, "", name)
        print name; armed = 0
      }'
  done | sort -u
}

# Lines that switch a test off (@Disabled, @Ignore, assumeTrue(false)) at a given commit.
DISABLED_RE='(@|\.)(Disabled|Ignore)|assumeTrue\(false'
disabled_lines() { git grep -h -E "$DISABLED_RE" "$1" -- src/test 2>/dev/null | sed 's/^[[:space:]]*//' | sort; }

test_names "$BASE" > "$WORK/base.names"
test_names HEAD    > "$WORK/head.names"
comm -23 "$WORK/base.names" "$WORK/head.names" > "$WORK/removed"
comm -13 "$WORK/base.names" "$WORK/head.names" > "$WORK/added"
disabled_lines "$BASE" > "$WORK/base.disabled"
disabled_lines HEAD    > "$WORK/head.disabled"
comm -13 "$WORK/base.disabled" "$WORK/head.disabled" > "$WORK/disabled"

# Hunks of the test diff in which an assertion line was removed or replaced.
git diff -U0 "$BASE" HEAD -- src/test | awk '
  function emit(   i) { if (has) for (i = 1; i <= n; i++) print buf[i]; n = 0; has = 0 }
  /^@@/ { emit(); next }
  /^(diff |index |--- |\+\+\+ )/ { next }
  /^[-+]/ { buf[++n] = $0; if ($0 ~ /^-/ && $0 ~ /assert/) has = 1 }
  END { emit() }' > "$WORK/asserts"
REWRITTEN=$(grep -c '^-.*assert' "$WORK/asserts")

# A surefire failure line looks like: [ERROR]   DiscountTest.name:13 expected: <90> but was: <100>
FAILURE_LINE='^\[ERROR\] +[A-Za-z0-9_.]+\.[A-Za-z0-9_]+:[0-9]+'

list() { if [ -s "$1" ]; then tr '\n' ' ' < "$1"; else printf 'none'; fi; }

echo "== red-green: base $(git rev-parse --short "$BASE") -> head $(git rev-parse --short HEAD)"
echo "tests removed:        $(list "$WORK/removed")"
if [ -s "$WORK/disabled" ]; then
  echo "tests disabled:       $(wc -l < "$WORK/disabled" | tr -d ' ')"
  sed 's/^/    /' "$WORK/disabled"
else
  echo "tests disabled:       none"
fi
echo "tests added:          $(list "$WORK/added")"
echo "assertions rewritten: $REWRITTEN"
[ "$REWRITTEN" -gt 0 ] && sed 's/^/    /' "$WORK/asserts" | head -12

FAIL=0
[ -s "$WORK/removed" ]  && FAIL=1
[ -s "$WORK/disabled" ] && FAIL=1

CODE_CHANGED=0
git diff --quiet "$BASE" HEAD -- src/main || CODE_CHANGED=1

# RED: the old code with this branch's tests.
RED="n/a"
if git diff --quiet "$BASE" HEAD -- src/test; then
  echo "RED   on base: n/a (this branch does not change any test)"
else
  mkdir "$WORK/red"
  git archive "$BASE" | tar -x -C "$WORK/red"
  rm -rf "$WORK/red/src/test"
  if [ -n "$(git ls-tree HEAD -- src/test)" ]; then git archive HEAD src/test | tar -x -C "$WORK/red"; fi
  if (cd "$WORK/red" && mvn -q -B test > "$WORK/red.log" 2>&1); then
    RED="no"
    echo "RED   on base: no. This branch's tests pass on the old code, so they do not prove the change."
  else
    RED="yes"
    if grep -q 'COMPILATION ERROR' "$WORK/red.log"; then
      echo "RED   on base: yes (the tests do not compile against the old code)"
    else
      echo "RED   on base: yes, $(grep -c -E "$FAILURE_LINE" "$WORK/red.log") failing"
      grep -E "$FAILURE_LINE" "$WORK/red.log" | sed -E 's/^\[ERROR\] +/    /' | head -10
    fi
  fi
fi

# GREEN: this branch, exactly as committed.
mkdir "$WORK/green"
git archive HEAD | tar -x -C "$WORK/green"
if (cd "$WORK/green" && mvn -B test > "$WORK/green.log" 2>&1); then
  SUMMARY=$(grep -E 'Tests run: [0-9]+, Failures: [0-9]+, Errors: [0-9]+, Skipped: [0-9]+$' "$WORK/green.log" | tail -1 | sed -E 's/^\[[A-Z]+\] +//')
  echo "GREEN on head: yes. $SUMMARY"
  case "$SUMMARY" in *"Skipped: 0") ;; *) echo "    some tests were skipped"; FAIL=1 ;; esac
else
  echo "GREEN on head: NO. The suite fails on this branch:"
  if grep -q -E "$FAILURE_LINE" "$WORK/green.log"; then
    grep -E "$FAILURE_LINE" "$WORK/green.log" | sed -E 's/^\[ERROR\] +/    /' | head -10
  else
    grep -E '^\[ERROR\]' "$WORK/green.log" | head -5 | sed 's/^/    /'
  fi
  FAIL=1
fi

if [ "$RED" != "yes" ]; then
  if [ "$CODE_CHANGED" -eq 1 ]; then
    echo "not proved: src/main changed, but no test fails on the old code"
    FAIL=1
  elif [ "$STRICT" -eq 1 ]; then
    echo "not proved (--strict): a fix needs at least one test that is red on the old code"
    FAIL=1
  fi
fi

if [ "$FAIL" -eq 0 ]; then
  if [ "$REWRITTEN" -gt 0 ]; then
    echo "RESULT: PASS. A person still has to read the $REWRITTEN rewritten assertion line(s) above."
  else
    echo "RESULT: PASS"
  fi
  exit 0
fi
echo "RESULT: FAIL"
exit 1

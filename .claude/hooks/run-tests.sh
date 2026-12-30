#!/usr/bin/env bash
# PostToolUse hook for Edit and Write: after a change to Java code or the build
# file, run the suite. A rule the agent could forget becomes a step it cannot skip.
#
# exit 0 = quiet, nothing is shown to the agent
# exit 2 = the text on stderr goes back to the agent (the edit itself already happened)

input=$(cat)
case "$input" in
  *'.java"'*|*'pom.xml"'*) ;;
  *) exit 0 ;;
esac

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
if ! command -v mvn >/dev/null 2>&1; then
  echo "run-tests hook: mvn not found, the tests were NOT run" >&2
  exit 1
fi

if out=$(mvn -q -B test 2>&1); then
  exit 0
fi

{
  echo "Tests are red after this edit:"
  printf '%s\n' "$out" | grep -E '^\[ERROR\] +[A-Za-z0-9_.]+\.[A-Za-z0-9_]+:[0-9]+|COMPILATION ERROR|\.java:\[[0-9]+' | head -8
  echo "If you just added a test that reproduces a bug, red is the expected state: fix the code, not the test."
} >&2
exit 2

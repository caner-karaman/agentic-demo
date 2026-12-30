# AGENTS.md

Only what the code cannot tell you.

## Tests

- Never change or delete an existing assertion just to get a green build. It happened here: an expected value went from `90` to `100` to match what the code returned. The only warning was in the body of that commit, and the build stayed green.
- A test can be wrong. `README.md` says what the code must do. If a test disagrees with it, correct the test and write one line of why, in the commit and in the pull request.
- For a bug, add a test that fails because of the bug before you touch the code. "All tests pass" was already true in this repository while a bug was live.
- `src/test/` is owned by a person. A change there waits for that person's review.

## Boundaries

- Do not edit `.github/`, `.claude/`, `factory/`, `AGENTS.md` or `CLAUDE.md`. If one of them looks wrong, say so in the pull request.
- Change only what the issue asks for. A second problem you notice goes into the pull request text, not into the diff.
- One issue, one branch, one draft pull request. Never merge. Never push to the default branch.

## Commits

- Say why, not only what.
- If you knowingly leave something wrong, do not bury it in a commit body. Say it in the pull request and open an issue.

## Checks

- `mvn -B test` runs the suite. A hook runs it after every edit to a Java file.
- `factory/red-green.sh` decides whether a change is proved. Its output goes into the pull request, unedited.

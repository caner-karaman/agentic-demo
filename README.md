# agentic-demo

A tiny checkout library, and the example repository for the CK ai videos on agentic engineering. All the logic is in one class, `demo.Discount`.

## What the code must do

- `Discount.apply(total, percent)` takes `percent` off `total`: `apply(100, 10)` is `90`, `apply(200, 25)` is `150`.
- `Discount.forQuantity(total, quantity)` gives 10% off for 3 or more items and 20% off for 10 or more.
- Amounts are whole numbers. The discount is rounded down, so 10% off `99` is `90`.

If a test disagrees with this list, the test is the suspect.

## Run it

    mvn -B test                      # Java 17 or newer, and Maven
    factory/red-green.sh --strict    # does this branch prove its change?

## Where things are

| Path | What it is |
|---|---|
| `src/main/java/demo/` | the code |
| `src/test/java/demo/` | the tests, owned by a person (`.github/CODEOWNERS`) |
| `AGENTS.md` | what an agent cannot learn from the code |
| `factory/CONTRACT.md` | the contract for the unattended repair line |
| `factory/red-green.sh` | what "done" means, as a command |
| `.claude/` | a hook that runs the tests after every edit, a read-only verifier, deny rules |

## How a change lands

One issue, one branch, one draft pull request. CI runs the tests and `factory/red-green.sh`. A person reads the evidence and decides. Nothing merges itself.

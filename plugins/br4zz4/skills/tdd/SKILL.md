---
name: tdd
description: Test-driven development (red-green-refactor). Use when implementing any feature or bugfix test-first, before writing implementation code, when the user mentions "red-green-refactor", or asks for integration tests.
version: 3.3.0
---

# br4zz4:tdd

> **TLDR**: Write the test first, watch it fail, write minimal code to pass, refactor, commit. Repeat — one slice at a time, tested through public seams.

When exploring the codebase, read `GLOSSARY.md` (or `CONTEXT.md` in older repos), if it exists, so test names and interface vocabulary match the project's domain language, and respect ADRs in the area you are touching.

In projects with the commons, run every test, lint and audit command through `make <module>.<target>` (for example `make core.test ARGS="spec/x_spec.rb"`) or, when there is no target, `docker compose --profile tools run --rm <service> <command>`; never on the host. See `br4zz4:make`.

Prefer the make targets that wrap `run/*` (`make <module>.test.diff`, `make <module>.lint`). In a repo without make targets but with a `run/` directory, call `run/test.diff` and `run/lint` directly; without `run/`, use the project's own test command. Locally always `test.diff` plus lint, never the whole suite.

---

## The Iron Law

```
NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST
```

Write code before the test? Delete it. Start over.

No exceptions:
- Don't keep it "as reference"
- Don't "adapt" it while writing tests
- Delete means delete

---

## The cycle

```
RED → verify RED → GREEN → verify GREEN → REFACTOR → commit → repeat
```

### RED — Write the failing test

Write one minimal test showing what should happen. One behavior, one clear name. A unit test stubs the unit's external collaborators (see "The test pyramid"); it never stubs the unit itself.

```
test('rejects empty email', async () => {
  const result = await submitForm({ email: '' })
  expect(result.error).toBe('Email required')
})
```

### Verify RED — Watch it fail (MANDATORY, never skip)

```bash
<test command> <path>
```

Confirm:
- Test fails (not errors)
- Failure message is the expected one
- It fails because the feature is missing (not a typo)

If the test passes immediately, it covers existing behavior. Fix the test.

### GREEN — Write minimal implementation

Write the simplest code that makes the test pass. Duplicated logic, hardcoded values, naive loops — all acceptable. Correctness first.

Do not add features, refactor other code, or optimize beyond the test.

### Verify GREEN — Watch it pass (MANDATORY)

```bash
<test command> <path>
```

Confirm:
- Test passes
- Other tests still pass
- Output pristine (no errors, no warnings)

If another test breaks, fix it now, before moving on.

### REFACTOR — Clean up

After GREEN only:
- Remove duplication
- Improve names
- Extract helpers where intent is obscured
- Apply SOLID, DRY, KISS

Tests must stay green. Do not add behavior.

### Commit

```bash
git add <files>
git commit -m "<type>: <description>"
```

Commit at phase boundaries:

| When | Prefix |
|------|--------|
| Tests written, all RED | `test:` |
| Tests passing, GREEN | `feat:` or `fix:` |
| Refactor done | `refactor:` |
| Measured bottleneck fixed | `perf:` |

---

## What a good test is

Tests verify behavior through public interfaces, never implementation details. Code can change entirely; tests should not. A good test reads like a specification: "customer can check out with a valid cart" names a capability and survives refactors because it ignores internal structure.

Fixtures and factories carry only the bulk of a record. Every piece of data the result depends on is explicit in the test's arrange, never hidden in a fixture, a factory default or a `setup`/`let`.

Examples of good and bad tests: [tests.md](tests.md). When and how to mock: [mocking.md](mocking.md).

## Seams: where tests go

A **seam** is the public boundary a test exercises — the place where behavior is observable without reaching inside. Tests live at seams, never against internals.

**Agree on seams before writing any test.** Write down the seams under test and confirm them with the user; no test is written at an unconfirmed seam. Coverage of every possible edge is impossible, so settling the seams up front aims the effort at critical paths and complex logic.

Ask: "What is the public interface, and which seams should we test?"

If the shape of the interface itself is uncertain (module depth, seam placement, what to expose), load `codebase-design` for the vocabulary. It is a reference to consult, not a session to run.

## The test pyramid

Every test belongs to one layer; classify it when you write or review it.

| Layer | Tests | Covers | Speed |
|-------|-------|--------|-------|
| **Unit** | One unit (function, class, module, script section) with mocks and stubs of everything external | **Every path**: success, each error, each edge, each branch | Milliseconds. Budget: <= 50 ms per test, <= 2 s per file |
| **Integration** | That the units work together and the real boundary works | Main paths only (happy path plus 1-2 relevant failures), never each scenario | Few tests, may be slower |
| **End-to-end / regression** | The critical journey, and bugs already seen | The essentials only; it never repeats a scenario the unit layer owns | Very few |

Many fast unit tests, few integration tests, very few e2e: a pyramid. The unit layer is where each branch is proven, so it must stay fast; a slow suite is not run, and a suite nobody runs has no value.

- **Mock everything the project does not own or is not testing**: other systems and tools (cluster APIs, cloud providers, CLIs such as `kubectl`/`tofu`/`curl`), network, clock, randomness, and the disk when avoidable. Internal collaborators of the unit under test are stubbed in a unit test and used for real in an integration test. This refines `mocking.md`: "never mock your own modules" applies to integration tests, not to the unit layer.
- **No whole-flow runs to prove one branch.** A test of one branch that runs the whole script or request cycle is an integration test in disguise: rewrite it as a unit test on the function that owns the branch.
- **Build the environment once per file, not once per test**: assemble the sandbox or fixtures once and copy it for each test. Fakes of external commands make the fewest possible subprocesses (shell builtins, no fake that forks N times).
- **Shell**: keep logic in small functions, `source` the script and call the function with stub functions or variables, instead of executing the binary with a fake `PATH` per scenario. Keep one to three integration tests per script that execute it end to end.
- **Alarm signs**: a test for one branch that triggers the whole flow; a file with dozens of tests of about a second each; a fake that runs many subprocesses per call. Fix by moving the scenario down to the unit layer.
- **Do not add a scenario to the integration or e2e layer when it fits the unit layer.**

### The test job of a pull request: under 60 seconds

The test job of the PR's CI takes **less than 60 seconds**, from the start of the job to its end (waiting for a runner does not count). It runs **unit tests, and integration tests at most**. System, browser and end-to-end tests never run in it.

- **Measure before you cut.** Split the job into fixed cost (containers, checkout, toolchain, database, boot) and test time, and get the cost of each test file. The fixed cost comes out of the same 60 seconds.
- **Give the selection a ceiling, not only a filter.** Selecting by diff alone still ends in the whole suite when the diff touches a central file. Record the seconds of each test file and fill a fixed budget in this order: tests changed in the PR (always), tests named after the changed files, impacted unit tests, impacted integration tests.
- **The whole suite is never the fallback.** With no impact data, or a change to a shared input (lockfile, config, test helper), fill the budget with a sample of unit tests.
- **Say what was left out.** The job logs how many test files the ceiling cut. Nothing is deleted: the rest stays runnable on demand (`run/regression` or the project's equivalent).
- **The fixed cost is usually the larger part.** Cut it before cutting tests: boot the app once (prepare the database inside the test process), turn durability off in the throwaway database (`fsync`), and do not download actions or open secrets the test step does not use. A CI runner downloads every action a composite names, even in a skipped step.
- **The ceiling is in summed test seconds, far below 60.** Set it from measured runs on a busy runner, not from the arithmetic of the worker count.
- **Slow scripts run in parallel slices.** A shell test file whose cases each build their own sandbox can be split by case. Waiting inside a test is on a condition, never on a fixed sleep, or it fails once it shares the CPU.
- **More jobs is not free.** Shards that exceed the runner pool trade test time for queue time; measure from push to green, not only the job.
- **The trade-off is explicit.** What the ceiling cuts is not proven before the merge. Where the merge goes straight to production, tell the user, and run the whole suite on demand before merging a large or risky change.

## Anti-patterns

- **Implementation-coupled**: mocks internal collaborators, tests private methods, or verifies through a side channel (querying the database instead of using the interface). The tell: the test breaks on a refactor that changed no behavior.
- **Tautological**: the assertion recomputes the expected value the way the code does (`expect(add(a, b)).toBe(a + b)`, a hand-derived snapshot, a constant compared to itself), so it passes by construction. Expected values must come from an independent source: a known literal, a worked example, the spec.
- **Horizontal slicing**: writing every test first, then every implementation. Bulk tests verify *imagined* behavior and lock in structure before you understand the code. Work in **vertical slices**: one test → one implementation → repeat, each test a **tracer bullet** shaped by what the previous cycle taught you.

## Rules of the loop

- **Red before green.** Failing test first, then only enough code to pass it. No speculative features.
- **A single slice per cycle.** Each pass covers one seam, one test and the smallest implementation that satisfies it.
- **Refactor after green**, with the suite passing; behavior never changes during refactor.

---

## Coverage requirement

Every logical branch has a test:
- `if` → truthy path AND falsy path
- `switch` → every `case`
- Edge cases (empty input, nil, boundary values, error paths) each get their own test

---

## Who does what

Tests belong to the **tester**; production code belongs to the **builder** and the devs (**junior**, **pleno**, **senior**). Nobody else edits tests (enforced by permissions).

| Phase | Owner |
|-------|-------|
| RED — in its own red-first worktree, cut from the builder's stub of the seams: one test per Gherkin scenario of the PR, without reading implementation | tester |
| Verify RED — each test fails for missing behavior against the stub, never for a load error or typo; commit on its own branch, no push | tester |
| GREEN — minimal implementation: devs in their worktrees (first pass), then the builder after the meeting point (merge of the red-first and dev branches) | devs / builder |
| Verify GREEN — `test.diff` + lint, inline by the builder; the PR's CI runs the selection of its test job (under 60 s) | builder |
| REFACTOR — production code only; tests stay green | devs / builder |

The red-first acceptance tests are the outer loop; vertical slicing (one test, one implementation) applies inside the first pass.

A seam the tester cannot observe for a scenario → report it to the builder, who adjusts the stub and the spec's `## seams`.

Need a new or changed test during implementation → ask the tester in the PR's worktree, with the reason; never edit it yourself.

## Fast loop: `run/test.diff`

While implementing, run only the tests related to what changed, not the whole suite. Every project exposes this as `run/test.diff` (or the project's `make <module>.test.diff`); it runs the tests of the files changed since the merge-base with `origin/main`, plus uncommitted and untracked files. The PR's CI applies the same idea under a 60-second ceiling (see "The test job of a pull request"), and the merge waits for it to be green. The full suite is not part of this loop: run it on demand before merging a large or risky change.

This skill ships a generic script, `test.diff`, next to this file. Copy it to `run/test.diff` (`chmod +x`) in a project that has none:

- It maps each changed `.rb` (paths relative to the current directory, so it works from a monorepo module) to its `*_test.rb`/`*_spec.rb` by file name, then runs them with `rspec` (specs), `bin/rails test` (Rails) or plain `ruby -Itest -Ilib` (Minitest). No dependency on any gem.
- `retest` is opt-in (`TEST_DIFF_RETEST=1`, Rails apps only): `retest` 2.5.0 crashes with `exit nil` when it cannot resolve a test (it resolves paths from the repo root, so it fails in a monorepo module) and its `--rake` setup builds a wrong path in gem repos. Prefer the default.
- Argument: an optional base ref (default: merge-base with `origin/main`). No matching test prints a message and exits 0.

Builder and tester call it after every task; a change to a shared helper or config still goes through `test.diff` locally; it is also the case for running the full suite on demand before the merge.

### Analyze, fix in batch, then run

- Before the first `test.diff` after a production change that touches names, counts, paths or contracts, read the production diff (`git diff <base>...HEAD`) and grep the tests for every changed name, constant, count, path and env var to build the impact list (files + assertions).
- Apply every predictable edit in one batch: renames, exact counts like "N namespaces", new keys in fixtures, new objects in lists.
- Run `test.diff` once.
- The loop (run → fix) is only for the residual; after 2 residual rounds, stop and redo the impact analysis instead of a third blind run.
- A failure that is a production bug (not a name, count or contract change) is reported, never "fixed" in the test.
- When a run costs minutes (CI parity suites, bats, system tests), pass `test.diff` the narrowest set that covers the impact list first.

## Executing a spec

When working from a `docs/specs/` file, follow its `# how` in order:

1. Mark the todo `in_progress`
2. Follow the steps exactly — the spec has full paths and exact commands
3. If a step is wrong or unclear, stop and raise it instead of improvising
4. Mark the todo `completed` only after tests are green and the commit is done
5. Move to the next task

After each task, apply `br4zz4:verify` before claiming it complete.

---

## Red flags — stop and correct

| Thought | Reality |
|---------|---------|
| "I'll write the test after, it's faster" | Tests written after pass immediately — they prove nothing |
| "This is too simple to test" | Simple code breaks. The test takes 30 seconds. Write it. |
| "I'll refactor while making it work" | Finish GREEN first |
| "The test is hard to write" | The design is hard to use. Simplify the interface |
| "I only need one test for this function" | Count the branches. One test per branch |
| "I already tested it by hand" | Manual checks leave no record and cannot be re-run |
| "Tests after achieve the same goals" | Tests-after answer "what does this do?"; tests-first answer "what should this do?" |
| Running `test.diff` before the impact analysis | Failures arrive in waves and each run costs minutes; analyze, fix in batch, run once |

---

## When stuck

| Problem | Solution |
|---------|----------|
| Don't know how to test | Write the wished-for API. Assert first, then implement |
| Test too complicated | The design is too complicated. Simplify the interface |
| Must mock everything | At the unit layer that is expected for external collaborators; if you must mock your own internals too, the code is too coupled. Use dependency injection |
| Test setup huge | Extract helpers. Still complex? Simplify the design |

---

## Verification checklist (before marking any task complete)

- [ ] Every new function/method has a test
- [ ] Watched each test fail before implementing
- [ ] Each test failed for the expected reason (feature missing, not a typo)
- [ ] Wrote minimal code to pass each test
- [ ] All tests pass
- [ ] Output pristine (no errors, no warnings)
- [ ] Each test is classified (unit, integration, e2e, regression); every branch is covered by a unit test that is fast and stubs external collaborators
- [ ] Edge cases and error paths covered

Can't check every box? You skipped TDD. Start over.

Apply `br4zz4:verify` before any completion claim.

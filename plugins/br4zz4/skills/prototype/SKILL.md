---
name: prototype
description: Create a disposable prototype that answers a design question. Use when the user wants to sanity-check that a state model or business logic feels right, or to explore how a UI could look.
---

# Prototype

A prototype is **disposable code whose purpose is answering a question**, and the question dictates its form.

## Pick a branch

Work out which question is being asked, from the user's prompt and the code around it, or ask directly if the user is available:

- **Does this logic or state model feel right?** → [LOGIC.md](LOGIC.md). Build one shareable HTML file with free-play buttons and tabbed guided walkthroughs. It drives the state machine through cases that are awkward to reason about on paper, and a non-developer can operate it.
- **"What should this look like?"** → [UI.md](UI.md). Build several radically different variations of a UI in one standalone HTML file (no app route, no preview), switched with a floating bar at the bottom. This branch has a second axis, **fidelity** (wireframe or high fidelity); see "Pick the fidelity" in [UI.md](UI.md).

The artifacts of the two branches differ greatly, so a wrong pick wastes the whole prototype. If the question is truly ambiguous and the user can't be asked, choose the branch that fits the nearby code (a backend module points to logic; a page or component points to UI) and state that assumption at the head of the prototype.

## Shared rules

1. **Disposable from the first minute, and plainly labelled.** Keep the prototype code near where it would really be used (beside the module or page it explores) so its context is obvious, yet name it so that a casual reader knows it is not production. A prototype is a standalone artifact, never a route or preview of the app.
2. **Trivial to run.** One file, opened by double-click. No server, no build, no running app.
3. **No persistence by default.** Hold state in memory. Persistence may be the very thing under test, so the prototype shouldn't lean on it. If the question explicitly involves a database, use a scratch DB or local file whose name screams "PROTOTYPE, wipe me".
4. **Skip the polish** (wireframe fidelity and logic demos; in UI high fidelity the finish is the point). No tests, no error handling beyond what keeps the prototype _runnable_, no abstractions. Learning something quickly is the goal.
5. **Make state visible.** After every action (logic) or variant switch (UI), print or render all the relevant state so the user can tell what changed.
6. **Never start or open anything.** The agent starts no server and opens no browser. The very last line of the hand-over is ONLY the plain-text URL `file:///absolute/path/to/prototype.html` (no backticks, code block, quotes, markdown link, prefix, or trailing punctuation; spaces become `%20`), which the user opens with ctrl+click.
7. **Capture it at the end.** Fold each validated decision into the real code, then keep the prototype itself as a **primary source**. Commit it onto a throwaway branch that stays off main, and put a context pointer to that branch on the implementation issue. Record the answer as well (the verdict, and the question it settled) in the issue or a commit. Main retains only the validated decision.

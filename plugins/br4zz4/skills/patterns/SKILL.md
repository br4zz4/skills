---
name: patterns
description: Apply when writing or reviewing any code. Clean code principles only; the project's architecture lives in ARCHITECTURE.md (br4zz4:architecture).
version: 2.2.0
---

# br4zz4:patterns

> Write code that makes you proud. Simple, readable, maintainable. A senior doesn't write more — they write better.

## Hard rules

They hold in every language and every project, tests included. No exception for existing habits of the file or the project.

- **Code is written in English:** identifiers, file names, test descriptions, log and developer error messages, and the few comments allowed. The language of the conversation or of the team never changes this. Text a person reads in the product is not code: it lives in translation files (i18n), in whatever language it needs.
- **No explanatory comments.** Good code explains itself; when it seems to need a comment, rename or extract until it does not. This covers section markers and doc comments on internal code. What stays: directives a tool reads (shebang, magic comments, lint directives) and the reference documentation of a published public API or endpoint.

A comment or name that breaks these rules in a line you are changing is fixed in the same change; do not sweep untouched files without being asked.

---

## Core Principles

### SOLID
- **S** — Single Responsibility: each function, module, or type does one thing
- **O** — Open/Closed: extend behavior without modifying existing code
- **L** — Liskov Substitution: subtypes must honor the contract of the type they replace
- **I** — Interface Segregation: small, focused interfaces over fat ones
- **D** — Dependency Inversion: depend on abstractions, not concrete implementations

### DRY — Don't Repeat Yourself
- Every piece of logic exists in exactly one place
- If you write the same thing twice, extract it
- Duplication is a maintenance liability

### KISS — Keep It Simple, Stupid
- The simplest solution that works is the right solution
- Complexity must be justified — if it can't be explained simply, rethink it
- Prefer flat over nested, direct over indirect

### Clean Code
- Names reveal intent: `install_recipe`, not `do_thing`
- Functions do one thing and do it well
- Short functions — if it doesn't fit on a screen, split it

---

## Fixed values

A value written in the middle of the logic has no name and no owner. Give each kind its place:

| What it is | Where it goes |
|------------|---------------|
| Number with a meaning (limit, deadline, attempts) | Named constant with its unit: `RETRY_LIMIT`, `TIMEOUT_SECONDS` |
| Regex | Constant named after what it recognizes |
| Status, type or key used in more than one place | The language's closed type (enum, symbol, union) or one constant, declared once |
| Large fixed text, such as AI instructions | YAML, one file per subject |
| Screen text | Translation files (i18n) |
| Value that changes per environment | Configuration or environment variable |
| Value someone edits while the system is running | Database |

Keep in the code the obvious values (`0`, `1`, an empty list) and a value used once that the surrounding name already explains. Without this exception everything turns into a constant.

---

## How to Apply

When writing or reviewing code, ask:

1. **Does this have a single responsibility?** If you struggle to name it in one word, it does too much
2. **Is this written twice?** Extract it
3. **Is this the simplest solution?** Remove every layer that isn't earning its complexity
4. **Would a junior understand this in 30 seconds?** If not, simplify or rename

---

## Code Smells to Eliminate

| Smell | Fix |
|-------|-----|
| Function with 3+ levels of nesting | Extract inner logic to named functions |
| Function doing I/O + logic | Separate pure logic from side effects |
| Large match/switch with repeated branches | Extract shared logic, keep branches minimal |
| Comments explaining *what* the code does | Rewrite the code to be self-explanatory |
| Copy-pasted logic | Extract to a shared function |
| Unnecessary abstractions | Inline when used only once |
| Deep parameter drilling | Group into a struct or pass context |
| Magic number, loose regex or repeated string | Put it where [Fixed values](#fixed-values) says |

---

## UI

### Cards

Never give a card a colored border on one side only (`border-l-4`, `border-t-4`, `border-l-indigo-500`, accent bar).

- Wrong: `<div class="border-l-4 border-l-indigo-500">`
- Right: `<div class="border border-line">`

To show category, status or group, use in this order:
1. The header of the column or group that already contains the card; do not repeat it on the card
2. A small colored dot beside the label, inside the card
3. A text chip/badge

---

## Senior Mindset

- **Less is more**: a solution with fewer lines is almost always better
- **Delete aggressively**: unused code is a liability, not a backup
- **Abstractions must earn their place**: only abstract when you have 2+ concrete cases
- **Readability over cleverness**: the next reader matters more than showing off
- **Name things precisely**: vague names hide poor design

---

## Valid Examples

```rust
// BAD — does too much, repeated logic, vague name
fn do_install(r: &Recipe) {
    if r.meta.kind == RecipeKind::Brew {
        run_cmd(&format!("brew install {}", r.meta.name)).unwrap();
    } else {
        if let Some(cmd) = &r.install.as_ref().unwrap().macos {
            run_cmd(cmd).unwrap();
        }
    }
}

// GOOD — single responsibility, no repetition, reads like prose
fn install(recipe: &Recipe) -> RunResult {
    let steps = recipe.install_steps_for(&platform::detect());
    if steps.is_empty() { return RunResult::NotSupported; }
    steps.iter().try_for_each(|step| platform::current().install(step))
        .map(|_| RunResult::Installed)
        .unwrap_or_else(|e| RunResult::Failed(e.to_string()))
}
```

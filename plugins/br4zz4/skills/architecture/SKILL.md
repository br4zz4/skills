---
name: architecture
description: Use when designing, writing or reviewing application code, to follow or define the project's architecture in ARCHITECTURE.md. For a new backend it recommends Arrow Architecture (arrow-architecture). Not for scripts, dotfiles or config.
version: 2.0.0
---

# br4zz4:architecture

> Every project declares its architecture in `ARCHITECTURE.md`, at the repo root. Read it before touching application code, follow it, and keep it true.

Skills are named here as the plugin shows them. Installed without the plugin, they have no `br4zz4:` prefix: `br4zz4:arrow-architecture` is `arrow-architecture`.

## 1. Read `ARCHITECTURE.md`

- **It exists**: it decides. Follow it even where you would have chosen differently, and load any skill it names, such as `br4zz4:arrow-architecture`.
- **It does not exist**: define it (next section) before writing the first code that depends on it.
- **You are only reviewing**: never create or edit it. Review against the structure the code already has and report that the file is missing.

## 2. Define it when it is missing

- **The project already has code**: write down the architecture it has today, read from the code and not from what you would prefer. If the code follows the ports/core/bridges/platform layers, name Arrow Architecture. Moving to another architecture is a separate decision for the user, never a side effect of a task.
- **The project is new**: propose one and let the user confirm. For an application or backend, recommend Arrow Architecture (`br4zz4:arrow-architecture`; in Rails, also `br4zz4:rails`), which is meant to simplify projects and make them uniform. Recommend another when the project calls for it, and say why.

Tell the user that you created the file and what it declares.

## 3. What goes in the file

Keep it to one or two pages, in the language of the project's docs:

```markdown
# Architecture

**Architecture:** <name, and the skill or link that defines it>

## Layers
<each layer or module, its folder, and what it holds>

## Dependency rules
<who may call whom, and what is forbidden>

## Where new code goes
<kind of code → folder, with one real example each>

## Exceptions
<where this project departs from the architecture, and why>
```

- When a skill defines the architecture, name it and write only what is specific to the project: folders, examples, exceptions. Do not copy the skill's rules.
- Describe what is true now. Plans go in specs; the history of a decision and its consequences goes in `docs/architecture/`.
- Link it from `AGENTS.md` or `CLAUDE.md`, if the project has one, so every agent finds it.

## 4. Keep it true

A change that adds a layer, moves a boundary or creates an exception updates `ARCHITECTURE.md` in the same pull request. When the code and the file disagree, say so and ask which one is right; never choose silently.

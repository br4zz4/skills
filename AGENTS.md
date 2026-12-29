# AGENTS.md

Repo of agent skills published as the Claude plugin `br4zz4`. Glossary in `docs/CONTEXT.md`.

## Everything here is generic

This repo is public, and every repo in `br4zz4` is generic: it must work for any project, anywhere. This holds for every agent and every file, commit message and PR text.

- **Never add anything specific to a project, company or person's environment**: project or organization names, database access, cluster contexts, namespaces, pods, hosts, IPs, cloud projects, table or column names, record ids, internal URLs, or steps that only work in one project.
- **It is not only about secrets.** A command without a password still tells strangers where production is and how to reach it.
- **Where it goes instead:** the project's own repo (its `AGENTS.md`, `docs/` or its own skills). Here, write the general method with placeholders (`<context>`, `$DATABASE_URL`) and tell the agent to look up the values in the project.
- **When a request would put something specific here, stop** and tell the user which repo it belongs in.
- `make validate` rejects known names and commands aimed at real infrastructure. It cannot recognize everything, so passing it does not prove that a text is generic.
- **Never work around the check.** There are no exceptions today. `scripts/generic-baseline.txt` can hold one (`<path>:<exact line>`), only when the user asks for that exact line.
- If something specific was already pushed, tell the user: a new commit does not remove it from the history.

## Rules

- Every skill lives in `plugins/br4zz4/skills/<name>/SKILL.md`; `name` equals the folder name.
- Every change passes `make validate` and `make test`.
- Never reference skills by old prefixes; use `br4zz4:<name>`.
- A skill adapted from someone else's work credits it in a `NOTICE` file in its folder, in the README's Credits and in `skills.sh.json`. Never mention the author or the `NOTICE` in `SKILL.md` or its supporting files, so the credit stays out of the agent's context.
- Run `make hooks` once per clone: a `pre-push` hook validates each pushed commit and blocks the push when it fails, then runs `br4zz4-skills-sync` after pushes to `main`.

## Integração

```
integration: main
```

## Staging

```
staging: none
```

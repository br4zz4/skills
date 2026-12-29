---
name: finish
description: Use when implementation is complete and you need to integrate the work and clean up.
version: 2.8.1
---

# br4zz4:finish

> **TLDR**: Suíte verde → DoD marcado → docs → integra conforme `integration:` do repo (sem perguntar) → devolve a sessão à raiz → remove a worktree → apaga a branch → deixa a main atualizada → fecha o turno (banner + linha de status). Nada é integrado nem removido com testes vermelhos.

---

## When to use

- Implementation is complete, all tasks done
- About to integrate work back into main or hand it off via PR

## Integration rule

Read `integration:` from the `## Integração` section of the repo's `AGENTS.md`:

1. repo `AGENTS.md` declares `integration: main` or `integration: pr` → use it
2. repo has no such section → global default in `~/.config/opencode/AGENTS.md`, which is `pr`

Do not ask the user which option to use; the rule decides. Ask only when the work is to be discarded.

---

## Step 1 — Verify tests

Run `test.diff` and lint locally (the merge waits for green CI; a large or risky change also needs the full suite, on demand, because the PR's test job has a 60-second ceiling):

```bash
<module>.test.diff
```

If tests or CI fail: stop. Do not integrate, do not remove anything. Fix, then restart from Step 1.

Staging is fed by the merge on `main`, so it is verified **after** integration (Step 6), not before.

---

## Step 2 — Close the spec

When the work came from `docs/specs/<file>.md`:

- Mark every verified item of `# definition of done` with `- [x]`
- Set `status: done` and update `updated:` in the frontmatter
- Commit: `docs: close spec <short_description>`

---

## Step 3 — Update docs

Apply `br4zz4:docs`:

- Business rule introduced or changed → create or update the rule file and its index
- A learning emerged → create a learning file
- Nothing to document → state "No documentation changes needed" and move on

Commit any doc changes: `docs: update <topic> documentation`.

---

## Step 4 — Integrate

### `integration: pr`

```bash
git push -u origin <branch>
```

Then apply `br4zz4:pr`. For stacked PRs, open them in the spec's sequence order. The reviewer runs per PR (base...PR branch) in parallel with the CI; do not offer a second review.

**Finalize per PR:** each PR is merged as soon as its CI is green and no blocking finding is open, without waiting for the other PRs of the stack to be ready, and always in the stack's order (PR N+1 merges only after PR N).

Merging into `main` (and so into staging) is always authorized, **by default and without asking**; only an explicit "do not merge" from the user stops it. When the PR is `behind`, merge `main` into the branch (never rebase), rerun the suite, push and wait for CI again. Do not end a turn with a green PR left unmerged, and do not ask "want me to merge?": once a PR's CI is green, merge it with a normal merge (`gh pr merge <n> --merge`), in the stack's order, retargeting each next PR to `main` (`gh pr edit <n> --base main`) and waiting for `CLEAN`. Never merge on a red check (fix at the origin), never force-push, never go to production, except in a repo with `production: merge-main` in the `## Produção` section of its own AGENTS.md: there `main` is deployed to production, and Step 6b decides whether the merge is already in production.

### `integration: main`

Commits go straight to `main` with immediate push:

```bash
git checkout main
git pull --rebase origin main
git merge <branch>
<test command>
git push origin main
```

If working directly on `main` (no branch), just make sure everything is pushed. If tests fail after the merge, investigate before pushing.

---

## Step 5 — Clean up

Only when the work is integrated (merged, or PR pushed) **and** everything of value in the worktree is committed and pushed.

1. **Check the worktree**:

   ```bash
   git -C <worktree> status --porcelain
   ```

   If it prints a change of value (tracked or untracked source, docs, config) or a local commit is not pushed: commit and push it first, then continue. Ignored artifacts (build, cache, key symlink) do not block removal.

2. **Move the session back to the repo root** with `session_move`.
3. **Teardown, then remove the worktree.** Run `make worktree.teardown` inside the worktree before any `worktree_remove` (no commons: skip, nothing to tear down). Then `worktree_remove` with `force`: always authorized (permanent, do not ask) once the work is pushed. A repo with a submodule (`.commons`) cannot be removed without `force`. Worktrees live in `<project>/.worktrees/<name>` (see `br4zz4:worktree`).
4. **Delete the local branch** if already merged:

   ```bash
   git branch -d <branch>
   ```

5. **Prune**:

   ```bash
   git worktree prune
   ```

6. **Update `main` in the repo root** (always, in both integration modes):

   ```bash
   git -C <repo-root> checkout main
   git -C <repo-root> pull --rebase origin main
   git -C <repo-root> status -sb
   ```

   `status` must show `main` clean and with no ahead/behind. After the builder merges the PR(s), pull again so `main` carries them; check the CI of `main` (`gh run list --branch main --limit 1`).

For `integration: pr`, delete the local branch once the PR is merged (the builder merges it).

**Red-first and dev worktrees go at the meeting point.** When the builder merges the red-first and dev branches into the PR branch, it runs `make worktree.teardown` in each sub-worktree, removes it and deletes its local branch, before opening the PR. Their slots are free again after that.

**Merged PR = worktree gone.** The moment a PR is merged, remove its worktree and local branch (steps 1–5 above), without waiting for the rest of the stack or the end of the spec. Never reuse a worktree after its PR merged: any adjustment, fix or follow-up gets a **new** worktree and a new branch from the updated `main` (`br4zz4:worktree`). Unpushed work still blocks removal (step 1).

After cleanup, `git status` and `.worktrees/` must have no leftovers.

---

## Step 6 — Staging check

Merging on `main` is what deploys to staging. After integration, ping the created/edited screens as described in `## Staging` of `AGENTS.md`, or report `staging: none`.

- `integration: main`: ping right after the push.
- `integration: pr`: the builder merges the PR when CI is green, then pings.
- A failed ping is not rolled back: fix forward with a new commit/PR, or report it. Mark the staging item of the spec's DoD only with a successful ping.

---

## Step 6b — Production check (`production: merge-main`)

Green CI, the `main` workflow and the merge do not prove production: the merge only triggers CI; deploy is a separate pipeline (build, then deploy, queued, may take minutes). Only the sha served by the app's version endpoint proves it.

The repo declares in `## Produção` of its `AGENTS.md`:

```
production_version_url: <URL>/version
```

1. Poll `production_version_url` with a bounded retry and timeout (never a fixed sleep); the response carries the served `sha`.
2. In production only if the merge is an ancestor of the served sha (a later commit is fine):

   ```bash
   git fetch
   git merge-base --is-ancestor <merge_sha> <served_sha>
   ```

3. Not an ancestor after the timeout: state is `🔵 NA MAIN`, never `🟢 EM PROD`. Report served sha, merge sha and `git rev-list --count <served_sha>..<merge_sha>`. For diagnosis: `gh run list --limit 15` (`build/core.*` and `production · <tag>` workflows).
4. No `production_version_url` declared: do not guess; report `falta: como verificar produção`.

---

## Step 7 — Fechamento do turno

Siga `Fechamento do turno` do `AGENTS.md` global (banner com `steps:` e a linha de status como última coisa). `FINISHED` só com o DoD completo, integrado, staging ok (ou `staging: none`) e toda linha 🟢.

---

## Discarding work

Confirm first:

> "Isso vai deletar permanentemente a branch `<name>` e os commits: `[list]`. Digite 'descartar' para confirmar."

Wait for the exact confirmation. Then `git checkout main` and `git branch -D <branch>`.

---

## Rules

- Never integrate with failing tests
- Never force-push without explicit user request
- Never delete work without typed confirmation
- Never remove a worktree with unpushed commits or uncommitted changes of value
- `worktree_remove` with `force` is always authorized once the work is pushed; never ask
- Always `make worktree.teardown` before `worktree_remove`
- Always run `br4zz4:docs` before opening a PR

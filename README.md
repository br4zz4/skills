# br4zz4 skills

Agent skills for Claude (web, desktop, mobile, Claude Code) and OpenCode, shipped as one Claude plugin: `br4zz4`. Every skill shows up as `br4zz4:<skill>`.

## Install in Claude

1. Open Customize → Plugins → Add → Add marketplace.
2. Enter `br4zz4/skills`.
3. Add the plugin `br4zz4` and turn on **Sync automatically**.

Claude Code CLI alternative (installs on that machine only; do not combine it with the account sync, or each skill shows up twice):

```
/plugin install br4zz4 --marketplace br4zz4/skills
```

The plugin is saved to your account, so it reaches chat (web, desktop, mobile), Cowork and Claude Code signed in with the same account.

## Layout

```
.claude-plugin/marketplace.json
plugins/br4zz4/.claude-plugin/plugin.json
plugins/br4zz4/skills/<skill>/SKILL.md
scripts/validate.sh
```

## Add or edit a skill

1. Create `plugins/br4zz4/skills/<skill>/SKILL.md` with frontmatter `name` (lowercase, digits and hyphens, equal to the folder name) and `description` (up to 1024 characters).
2. Skills that only make sense on the author's own machine set `compatibility` and start the description with `Local machine only: `.
3. Keep it generic: nothing specific to a project, company or environment (see [AGENTS.md](AGENTS.md)). `make validate` rejects what it can recognize.
4. Run `make hooks` once per clone, then `make validate` and `make test`.
5. Commit to `main`.

## OpenCode

qwert keeps its own clone of this repo, syncs it daily and links each skill into `~/.config/opencode/skills/br4zz4:<skill>`.

## Companion skills

Some skills here work together with [Matt Pocock's originals](https://github.com/mattpocock/skills), which this repo does not copy: `grill-with-docs` and `team` use `domain-modeling`, and `tdd` uses `codebase-design`. Install the ones that have no version of their own here:

```
npx skills@latest add mattpocock/skills --skill ask-matt code-review codebase-design domain-modeling handoff implement improve-codebase-architecture research setup-matt-pocock-skills teach to-questionnaire to-spec to-tickets triage wait-what wayfinder wizard writing-for-agents
```

Then run `/setup-matt-pocock-skills` once per repo. It offers to rename an existing `CONTEXT.md` glossary to `GLOSSARY.md`, the name his skills use.

Installing his whole plugin also works, but the skills listed under Credits then show up twice, once from each repo.

## Credits

These skills are adapted from [Matt Pocock's skills](https://github.com/mattpocock/skills) (MIT). Each one carries a `NOTICE` with its source and license:

- [`diagnosing-bugs`](plugins/br4zz4/skills/diagnosing-bugs), from [`diagnosing-bugs`](https://github.com/mattpocock/skills/tree/main/skills/engineering/diagnosing-bugs)
- [`grill-me`](plugins/br4zz4/skills/grill-me), from [`grill-me`](https://github.com/mattpocock/skills/tree/main/skills/productivity/grill-me)
- [`grill-with-docs`](plugins/br4zz4/skills/grill-with-docs), from [`grill-with-docs`](https://github.com/mattpocock/skills/tree/main/skills/engineering/grill-with-docs)
- [`grilling`](plugins/br4zz4/skills/grilling), from [`grilling`](https://github.com/mattpocock/skills/tree/main/skills/productivity/grilling)
- [`prototype`](plugins/br4zz4/skills/prototype), from [`prototype`](https://github.com/mattpocock/skills/tree/main/skills/engineering/prototype)
- [`tdd`](plugins/br4zz4/skills/tdd), from [`tdd`](https://github.com/mattpocock/skills/tree/main/skills/engineering/tdd)

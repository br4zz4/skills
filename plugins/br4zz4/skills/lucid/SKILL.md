---
name: lucid
description: "Use before writing, designing or reviewing a business action (use case, service object), adding multi-tenancy, building a backoffice or admin panel, or publishing domain events in a Ruby on Rails app, and when choosing, installing or finding the docs of a lucid library (lucid-case, lucid-tenancy, lucid-backoffice, lucid-messenger)."
---

# Lucid libraries

> **TLDR**: Ruby gems for Rails apps, one job each. Pick from the table, install by git tag, read that repo's `docs/getting-started.md` first. For code patterns use `br4zz4:rails`.

## Which one

| Need | Library | Repo and docs | State |
|---|---|---|---|
| Business actions as use cases: commands, queries, guards, steps, cache, outbox events | `lucid-case` | https://github.com/br4zz4/lucid-case | released |
| One PostgreSQL schema per tenant: requests, jobs, migrations | `lucid-tenancy` | https://github.com/br4zz4/lucid-tenancy | released |
| Operation panel: masked data browsing, audit trail, corrective actions | `lucid-backoffice` | https://github.com/br4zz4/lucid-backoffice | released |
| Self-hosted gateway for outbound messages (a service, not a gem) | `lucid-messenger` | https://github.com/br4zz4/lucid-messenger | spec only, no code: do not depend on it |


## Adoption

A project adopts libraries with one line in its `AGENTS.md`, naming the gems:

```
lucid: lucid-case
```

Separate several with commas. `lucid: none` rejects them all. This skill is loaded in many projects, so only that line makes a project adopt: do not add it unless the user asks.

## Hard rules

Check the project before writing code: the `lucid:` line, `grep -n lucid Gemfile`, `AGENTS.md`, `ARCHITECTURE.md` and ADRs, and whether it already solves the need. For each library, the first rule that matches wins.

1. **The project rejects it** (`lucid: none`, another library by decision): follow the project.
2. **Adopted:** MUST use it for new code of its kind, even if the project has its own solution. Add the gem if it is missing. Propose refactors of the old code (see below).
3. **The gem is in the `Gemfile`** but not declared: MUST use it for new code. NEVER hand-roll the same thing.
4. **The project already solves it another way:** new code MUST follow the project's way. NEVER add the gem. Say once that the library would cover it and that the `lucid:` line adopts it.
5. **Nothing solves it yet** and the case below applies: MUST use the library. Name it in your answer before adding it to the `Gemfile`.

NEVER change existing code to use a lucid library without the user's approval.

Adopting a library does not change the folder layout: without an `ARCHITECTURE.md` that says otherwise, cases go where the project already keeps its use cases.

| Library | Applies when | Does not apply when |
|---|---|---|
| `lucid-case` | a new business action someone performs (writes data or calls outside), a reusable business read, or an event that must not be lost | model methods about the record itself, plain CRUD with no business rule, view helpers and presenters |
| `lucid-tenancy` | a multi-tenant app on PostgreSQL that isolates each customer's data | single-tenant app; grouping records inside one account (ask if unsure); PgBouncer in `transaction` pool mode |
| `lucid-backoffice` | operators need to browse or fix the app's data, on PostgreSQL | screens for end users; operators must not see customer records at all |
| `lucid-messenger` | never: there is no code yet | always |

If a library does not apply, or the app is not on Ruby on Rails, do not add it, even when adopted.

## Proposing refactors

Only for adopted libraries.

- Propose when the code you read or change for the task does by hand what the library does: its own result object, guard clauses that raise or return refusals, a manual transaction around several writes.
- One class or action per proposal, with the files, the gain and the size.
- Keep it out of the current change. Record it where the project records work (backlog, issue), or list it at the end of your answer, and wait for approval.
- Do not propose it for parsers, presenters, plain queries or classes that would only be renamed.
- Moving an existing multi-tenancy or admin panel to `lucid-tenancy` or `lucid-backoffice` moves data or access rules: propose a spec, never a refactor.

## Language and requirements

Ruby only. All three gems need Ruby 3.2 or newer and Rails 7.2 or newer (below 9). `lucid-tenancy` and `lucid-backoffice` need PostgreSQL. Other languages have no lucid library: apply `br4zz4:arrow-architecture` there instead.

## Install

The gems install from GitHub, pinned to a tag. Get the latest tag first; the tags quoted inside the repos' READMEs may be old.

```sh
git ls-remote --tags --sort=-v:refname https://github.com/br4zz4/<library> | head -1
```

```ruby
gem "lucid-case", github: "br4zz4/lucid-case", tag: "<tag>"
gem "lucid-tenancy", github: "br4zz4/lucid-tenancy", tag: "<tag>"
gem "lucid-backoffice", github: "br4zz4/lucid-backoffice", tag: "<tag>"
```

Read the docs and `CHANGELOG.md` at the tag the project pins (`Gemfile.lock`), not at `main`: the API changes between versions.

## lucid-case

```sh
bundle install
bin/rails g lucid:case:install
```

```ruby
class Posts::Publish < Lucid::Case::Command
  attributes :post
  validates :post, kind: Post

  fail_if(:already_published) { post.published? }

  act do
    post.update!(published_at: Time.current)
    success(post: post)
  end
end
```

`Command` writes (transaction by default), `Query` only reads (cacheable), `Subscriber` reacts to events. Events need `bin/rails g lucid:case:events` and `bin/rails db:migrate`.

Docs: `getting-started`, `commands`, `queries`, `guards`, `steps`, `catch`, `result`, `cache`, `events`, `event-transports`, `configuration`, `errors`, `logging`, `testing`, `migrating-from-u-case`.

## lucid-tenancy

```sh
bundle install
bin/rails g lucid:tenancy:install
```

Models are tenant models unless they declare `tenancy :shared`; every migration declares `tenancy :tenant` or `tenancy :shared`. Create a tenant's schema with `tenant.provision` and switch with `Lucid::Tenancy.with(tenant: ...) { }`.

Docs: `getting-started`, `tenant-model`, `switching`, `migrations`, `provisioning`, `middleware`, `hosts`, `pooling`, `jobs`, `testing`, `configuration`, `errors`, `decisions`, `migrating-from-hotel`.

## lucid-backoffice

```sh
bundle install
bin/rails g lucid:backoffice:install
bin/rails db:migrate
```

The panel mounts at `/backoffice`. Set `current_operator`, `authenticate` and `authorize` (every screen is a 403 until then). Every column is masked until classified in `config/data_classification.yml`, and nothing is writable unless a resource or action declares it. With `lucid-tenancy`: `require "lucid/backoffice/adapters/lucid_tenancy"` and `config.tenancy = :lucid_tenancy`. Check the setup with `bin/rails lucid:backoffice:check`.

Docs: `getting-started`, `configuration`, `resources`, `classification`, `masking-and-reveals`, `actions`, `activity`, `tenancy`, `impersonation`, `app-links`, `plugins`, `customization`, `security`, `testing`, `diagnostics`.

## Reading the docs

Each name above is `docs/<name>.md` in that repo. Read them from a clone at the pinned tag, or from the installed gem:

```sh
ls "$(bundle show <library>)/docs"
```

If something is not in the docs, read the source and say that it is undocumented.

## Patterns

- `br4zz4:arrow-architecture`: layers, the use case contract and events.
- `br4zz4:rails`: folders, naming, case anatomy, multi-tenancy rules.
- The project's own `AGENTS.md` and `ARCHITECTURE.md` win over both.

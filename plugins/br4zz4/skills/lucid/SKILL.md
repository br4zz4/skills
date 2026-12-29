---
name: lucid
description: "Use before writing a new business action (use case, service object), adding multi-tenancy, building a backoffice or admin panel, or publishing domain events in a Ruby on Rails app, and when choosing, installing or finding the docs of a lucid library (lucid-case, lucid-tenancy, lucid-backoffice, lucid-messenger)."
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


## Hard rules

Check the project before writing code: `grep -n lucid Gemfile`, its `AGENTS.md`, `ARCHITECTURE.md` and ADRs, and whether it already solves the need. The first rule that matches wins.

1. **The project's docs decide otherwise** (another library, or a decision against a lucid one): follow the project.
2. **The gem is in the `Gemfile`:** MUST use it for new code of its kind. NEVER hand-roll the same thing or add another gem for it.
3. **The project already solves it another way** (its own service objects, tenant column or admin panel): new code MUST follow the project's way. NEVER add the gem. Say once in your answer which library would cover it, and adopt it only after the user says yes.
4. **Nothing solves it yet** and the case below applies: MUST use the library. Name it in your answer before adding it to the `Gemfile`.

NEVER migrate existing code to a lucid library unless the user asks for that migration.

| Library | Applies when | Does not apply when |
|---|---|---|
| `lucid-case` | a new business action someone performs (writes data or calls outside), a reusable business read, or an event that must not be lost | model methods about the record itself, plain CRUD with no business rule, view helpers and presenters |
| `lucid-tenancy` | a multi-tenant app on PostgreSQL that isolates each customer's data | single-tenant app; grouping records inside one account (ask if unsure); PgBouncer in `transaction` pool mode |
| `lucid-backoffice` | operators need to browse or fix the app's data, on PostgreSQL | screens for end users; operators must not see customer records at all |
| `lucid-messenger` | never: there is no code yet | always |

If a library does not apply, or the app is not on Ruby on Rails, do not add it.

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

---
name: lucid
description: "Use when choosing, installing or starting with a lucid library (lucid-case, lucid-tenancy, lucid-backoffice, lucid-messenger): use cases, multi-tenancy by schema, backoffice or admin panel, outbox events, or when asked where the lucid docs and repos are."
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

Do not hand-roll what one of these covers, and do not swap in another gem for it in a project that already uses them.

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

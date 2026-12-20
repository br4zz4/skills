---
name: credentials
description: Use when handling Rails credentials or ward secrets.
version: 6.0.0
---

# commons:credentials

> **TLDR**: Rails encrypts secrets in `*.yml.enc`, decrypted by ignored `*.key` files. Each project has its own **ward** vault for runtime env secrets; **bootstrap**'s ward vault is the single source of truth for every project's base keys (Rails `master_key`/`production_key`, `WARD_KEY_COMMONS`). A fresh clone restores its keys from bootstrap during `make setup`.

Whenever you need to read, write, or inspect any secret — use the **ward MCP tools** directly instead of running shell commands. They are always available and require no additional setup.

## The two layers

There are two independent secret systems. Do not conflate them.

| Layer | What it holds | Decrypted by | Lives in |
|-------|---------------|--------------|----------|
| **Rails credentials** | app secrets (SMTP, tokens) baked into the image | `master.key` / `production.key` | each project repo |
| **ward** | runtime env secrets (`DATABASE_URL`, API keys) | age key (`.ward.key` / `WARD_KEY_*`) | each project + `.commons` + `bootstrap` |

Rails keys are themselves stored as ward secrets in **bootstrap** — that is the bridge between the two layers.

## Default secret structure

Every project vault follows a single shape — **module first, kind second, environment third**:

```
<vault>:secrets.<module>.code.<env>.<SECRET_NAME>     # runtime/app secrets
<vault>:secrets.<module>.infra.<env>.<SECRET_NAME>   # infra-only secrets
```

- **`<module>`** — the module the secret belongs to (`core` in single-module
  projects; `api`, `frontend`, … in multi-module ones). It matches
  `modules/<module>/` exactly.
- **`code`** — anything the module's running application needs (`SECRET_KEY_BASE`,
  `RESEND_API_KEY`, API tokens). These are the secrets pushed to the runtime secret store and
  injected as env vars. A database connection string created by Terraform (Neon:
  `DATABASE_URL`, `CACHE_URL`, `CABLE_URL`) is **not** a ward secret: Terraform writes it
  straight into the secret store, and the push script skips it (see `br4zz4:rails`, "Deploy
  default: Cloud Run + Neon").
- **`infra`** — anything only the infra pipeline needs (`TF_VAR_*`, registry/cloud
  credentials, k8s tokens). Never injected into the app.
- **`<env>`** — always explicit: `staging` or `production`. There is no shared/cross-env
  level (see "Ancestors are NOT inherited"): if a value is the same in both envs, it is
  duplicated per env.

**CI-only infra secrets** (tokens/pat's que não variam por ambiente) usam o
escopo `infra.ci` — sem módulo nem `<env>`:

```
<vault>:secrets.infra.ci.<SECRET_NAME>      # CI only (ex: GH_TAG_TOKEN)
```

Eles não vão para a app nem para o terraform: são sincronizados para os **GitHub
Actions secrets** por um script do módulo (`github_secrets_push.sh`), mantendo o
ward como fonte única.

```
has_warranty:secrets.core.code.staging.SECRET_KEY_BASE
has_warranty:secrets.core.code.production.RESEND_API_KEY
myapp:secrets.core.infra.staging.TF_VAR_api_url
commons:secrets.core.infra.staging.eks_access_key    # shared vault, same depth → unions
```

Directory layout inside a vault mirrors the path — one encrypted file per group:

```
.ward/vaults/<vault>/
├── secrets/core/code/staging.ward
├── secrets/core/code/production.ward
├── secrets/core/infra/staging.ward
└── secrets/core/infra/production.ward
```

Do not invent other levels (`app`, `shared`, bare env). `bootstrap` remains a
special vault for project keys (`bootstrap:myapp-api.master_key`) — not env-scoped.

## Scope convention

Every ward command targets secrets via a **scope**, either `secret-path` (all
vaults, unioned) or `vault:secret-path` (one vault).

```
secrets.core.code.staging                     # every vault's secrets.core.code.staging, unioned
myapp:secrets.core.infra.staging.TF_VAR_api_url  # vault=myapp, secret-path=secrets.core.infra.staging.TF_VAR_api_url
commons:secrets.core.infra.staging.eks_access_key # vault=commons,  secret-path=secrets.core.infra.staging.eks_access_key
bootstrap:myapp-api.master_key        # vault=bootstrap, secret-path=myapp-api.master_key
```

- **Unqualified** (`secret-path` only) — **the default form**. Overlays the same
  path across every vault and unions the result, which is how a project picks up
  the shared `commons` values. Valid for `exec`/`secrets`/`tree`; ambiguous for `get`.
- **Qualified** (`vault:secret-path`) — targets one vault. Use it for the specific
  cases: reading a single value with `get`, or deliberately reaching into one vault
  (e.g. `bootstrap:myapp-api.master_key`).
- A plain dot-separated string (`myapp.secrets.core.infra.staging.AWS_KEY`) is a **bare secret-path**, NOT a vault selector. Use `:` to qualify the vault.

### Ancestors are NOT inherited (ward 0.2.x)

Resolving a scope returns **only the values at that exact node**. Nothing from the
levels above it is included — not across vaults, not within one vault, not across
file ancestry:

```
commons.secrets.core.infra.staging.TF_VAR_cloudflare_api_token   # shared vault
myapp.secrets.core.infra.staging.TF_VAR_rails_master_key
myapp.secrets.core.infra.production.TF_VAR_api_url

ward secrets secrets.core.infra.staging   →  ONLY the staging values
                                         the production value is not included
```

So a value only reaches a consumer if it sits at **exactly** the requested depth.
Two consequences when laying out a vault:

- Anything needed by `secrets.<module>.infra.<env>` must live at
  `<vault>.secrets.<module>.infra.<env>.*`, even if it is identical across environments.
- The unqualified union only works when both vaults put the values at the same
  depth (`commons.secrets.<module>.infra.<env>.X` unions with
  `<app>.secrets.<module>.infra.<env>.X`).

Do not model "shared at the parent, overrides one level deeper" — it does not
resolve.

Colliding names are a **hard error** with no precedence: ward refuses to pick a
winner, and scope order does not break the tie. Duplicating a `commons` value into
a project vault therefore breaks the union rather than overriding it.

When calling MCP tools, pass the scope as-is via the `path` parameter. `dir` tells ward where to find `config.yaml` (vault paths and decrypt keys) — it does not change the scope syntax.

## Using ward MCP tools (preferred over shell)

All ward operations are available as MCP tools. Always pass `dir` when not in the project root.

### Read operations

```
ward_tree        → merged tree with source file and line per value
ward_get         → value at a dot-path (or full tree if no path)
ward_envs        → env vars that would be injected (useful to verify before exec)
ward_raw         → decrypted raw YAML of .ward file(s)
ward_inspect     → ancestry chain showing where each value comes from
ward_vaults      → list configured vault paths from .ward/config.yaml
ward_export      → merged secrets as shell export statements
```

### Write operations

```
ward_set         → set a single secret at a dot-path
ward_unset       → remove a single secret at a dot-path
ward_import      → encrypt YAML content into a .ward file
ward_new         → create a new vault (.ward file)
ward_config      → read or write a ward configuration value
```

### File secrets

```
ward_file_add    → store a file's raw content as a single encrypted secret
ward_file_extract → retrieve a file secret's raw content by filename
```

### Run with secrets

```
ward_exec        → execute a command with ward secrets injected as env vars
```

### Common patterns

```
# See everything in a project vault
ward_tree { "dir": "/path/to/myapp" }

# Read a runtime secret  (scope: myapp:secrets.core.code.staging.SECRET_KEY_BASE)
ward_get { "path": "myapp:secrets.core.code.staging.SECRET_KEY_BASE", "dir": "/path/to/myapp" }

# Read an infra secret  (scope: myapp:secrets.core.infra.staging.TF_VAR_api_url)
ward_get { "path": "myapp:secrets.core.infra.staging.TF_VAR_api_url", "dir": "/path/to/myapp" }

# Read from commons vault mounted by myapp  (scope: commons:secrets.core.infra.staging.eks_access_key)
ward_get { "path": "commons:secrets.core.infra.staging.eks_access_key", "dir": "/path/to/myapp" }

# Set a value
ward_set { "path": "myapp:secrets.core.infra.staging.TF_VAR_api_url", "value": "https://...", "dir": "/path/to/myapp" }

# Run a command with secrets injected for one env
ward_exec { "command": "terraform apply", "dir": "/path/to/myapp" }

# Inspect bootstrap (single source of truth for all project keys)
ward_tree { "dir": "/path/to/bootstrap" }
ward_get  { "path": "bootstrap:myapp-api.master_key", "dir": "/path/to/bootstrap" }
```

## Rails credentials

Each project encrypts secrets into committed `*.yml.enc` files. The matching `.key` files are **git-ignored** — losing them means losing the secrets.

```
config/
  credentials.yml.enc              ← base credentials
  master.key                       ← decrypts credentials.yml.enc      (gitignored)
  credentials/
    production.yml.enc             ← production-scoped credentials
    production.key                 ← decrypts production.yml.enc        (gitignored)
    development.yml.enc            ← development-scoped (key optional)
```

Edit credentials with the key present:

```sh
bin/rails credentials:edit                              # base
bin/rails credentials:edit --environment production     # production
```

## Setting up ward in a new project

Every new project gets two vaults by default: its own vault and the shared commons vault.

```yaml
# .ward/config.yaml
vaults:
  - name: <project-name>
    path: .ward/vaults/<project-name>

  - name: commons
    path: $COMMONS_DIR/.ward/vaults/commons
    encryption:
      key_env: WARD_KEY_COMMONS
```

Steps:

1. Create `.ward/config.yaml` with the template above (replace `<project-name>`).
2. Run `ward new <project-name>` to generate the first vault file and key.
3. Add `.ward/*.key` to `.gitignore`.
4. The commons vault is read-only for the project — secrets live in `$COMMONS_DIR/.ward/vaults/commons/` and are decrypted with `WARD_KEY_COMMONS`.

## ward per project

Each project has its own ward vault resolved from `.ward/config.yaml`. It holds runtime secrets injected at runtime — never Rails `.key` files.

The project's vault key resolves from `.ward/<project>.key` (local, gitignored) or `WARD_KEY_<NAME>` in CI. The commons vault is always mounted and decrypted with `WARD_KEY_COMMONS`.

## The bootstrap vault — base keys for every project

`bootstrap/.ward/vaults/bootstrap/` is the **single source of truth** for the keys that bootstrap every other project. Decrypted with the bootstrap key (`bootstrap/.ward/bootstrap.key` locally, or `WARD_KEY_BOOTSTRAP` in CI).

One `.ward` file per project, each under the `bootstrap.<project>` path:

```yaml
# bootstrap/.ward/vaults/bootstrap/checkout-api.ward
bootstrap:
  checkout-api:
    master_key: <value for config/master.key>
    production_key: <value for config/credentials/production.key>
```

Plus the keys that unlock the other vaults:

- `bootstrap.commons.key` → becomes `WARD_KEY_COMMONS` (unlocks the shared commons vault)
- `bootstrap.<project>.ward_key` → the project's own ward vault key (where present)
- `bootstrap.<project>.env.*` → extra bootstrap-time env

## How a fresh clone gets its keys

`make setup` invokes `.commons/shell/tasks/setup/credentials.sh`. For a Rails project it:

1. Detects missing `config/master.key` / `config/credentials/production.key`.
2. Maps each to a bootstrap path: `config/master.key → bootstrap.<project>.master_key`, `production.key → bootstrap.<project>.production_key`.
3. With `WARD_KEY_BOOTSTRAP` set, reads the value from bootstrap's vault, writes the `.key` file, and `chmod 600`s it.
4. If a value is missing and not in `--no-prompt`/CI mode, prompts interactively.

Flow: **bootstrap vault → `.key` files in the project → Rails decrypts `*.yml.enc`.**

## Rules

- **Never commit `.key` files or ward vault keys.** They are gitignored — keep it so.
- **Never print or paste a key value** into logs, PRs, or chat.
- When you generate or rotate a Rails key, store the new value under `bootstrap.<project>.master_key` / `production_key` in the bootstrap vault.
- Adding a new Rails project: create `bootstrap/.ward/vaults/bootstrap/<project>.ward` with its `master_key`/`production_key` before others clone it.
- Project-runtime secrets go in the **project's** ward vault; base/bootstrap keys go in **bootstrap's** vault. Do not mix them.
- In CI, provide keys via env (`WARD_KEY_BOOTSTRAP`, `WARD_KEY_COMMONS`, `RAILS_MASTER_KEY`), never files in the repo.
- **User asked to set a ward secret themselves → give the complete, paste-ready command**, never just the path or a vague hint. Use the qualified scope (`<vault>:secrets.<module>.<kind>.<env>.<NAME>`) and `cd` into the project dir; leave only the value as a placeholder (never invent or print a real one). Prefer the no-echo form so the value stays out of history:
  ```sh
  cd /path/to/myapp && read -rs V && printf %s "$V" | ward set myapp:secrets.core.code.staging.RESEND_API_KEY -
  ```
  Inline form (non-sensitive values): `cd /path/to/myapp && ward set myapp:secrets.core.code.staging.NAME '<value>'`. To copy another stored secret: `ward set <scope> --from <source-scope>`.

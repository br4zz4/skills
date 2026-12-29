---
name: ci
description: Use when creating or reviewing GitHub Actions files.
version: 3.8.0
---

# br4zz4:ci

## Pipeline padrão — `br4zz4/pipelines@v5`

Nenhum projeto escreve workflows à mão. O `conform` gera e verifica os arquivos:

```
.github/workflows/
├── pr.yml      # pull_request → conform → detect → por módulo/lado: check/* → check/pr (gate)
├── main.yml    # push main → conform → detect → split (tag build/<release>)
├── build.yml   # tag build/* → reuse → checks → image → release
├── deploy.yml  # push tag (ambiente padrão) ou dispatch em tag (staging|production)
└── promote.yml # só com a chave `promote` no modules.json
```

São **gerados** por `python3 conform.py --root <projeto> --mode write` (com o `conform.py`/`render.py` da versão em uso) e nunca editados à mão. Qualquer divergência falha o `conform` no início do run.

`v4` e `v5-beta` estão congeladas; a `main` do pipelines é a linha v5. O formato dos workflows gerados não muda dentro da `v5`.

### Estrutura de módulo

```
.github/modules.json               declaração de módulos e serviços
modules/<m>/code/
  mise.toml                        toolchain (Ruby, Node…)
  ci/checks/lint.sh · audit.sh · test.sh · build.sh
modules/<m>/infra/
  mise.toml                        toolchain (Terraform…)
  ci/checks/validate.sh · plan.sh
  ci/deploy/apply.sh · deployment.sh · verify.sh
  ci/deploy/migrate.sh · rollout.sh · notify.sh   (opcionais)
.github/actions/setup/action.yml   único ponto de extensão do projeto
```

### Vocabulário fechado de hooks

| Contexto | Steps | Fase |
|---|---|---|
| `run/` (ou `ci/checks/`) | `lint`, `audit`, `test` | PR e main |
| `ci/checks/` | `validate`, `plan` | PR e main |
| `ci/checks/` | `build` | main (build da imagem) |
| `ci/deploy/` | `apply`, `deployment`, `verify` | deploy |
| `ci/deploy/` | `migrate`, `rollout`, `notify` (opcionais) | deploy |

`lint`, `audit` e `test` são `run/<passo>` (a mesma implementação roda local no container, pelo `make`, e no CI, direto no runner); o `ci/checks/<passo>.sh` continua aceito. `build`, `validate` e `plan` seguem só em `ci/checks/`. O `conform` aceita um ou outro.

Cada hook é **obrigatório**, exceto `migrate`, `rollout` e `notify`: sem o script, o job printa `skipping` e passa. Um hook obrigatório sem nada a fazer printa por quê e sai 0. Um script fora do vocabulário é rejeitado pelo `conform`. **Não existe hook `rollback`** (o `conform` rejeita `rollback.sh`): deploy que falha dispara um deploy da última release verde.

Semântica do deploy: `preflight` → `apply` → `deployment` ∥ `migrate` → `rollout` → `verify` → `record` → `notify`.

- `deployment`: aponta o ambiente para `TAG`; como é do hook (mover tag OCI, revisão nova, update de serviço). Num rollback `TAG` é a release verde anterior. Roda antes do `verify`.
- `rollout`: move o tráfego só depois de `deployment` e `migrate`; quem fornece `rollout` não move tráfego no `deployment`.
- `notify`: roda sempre, nunca reverte deploy; recebe `DEPLOY_RESULT`, `TAG`, `ENVIRONMENT`, `RUN_URL`, `RELEASE_URL`.

Em app com GitOps, o `ci/deploy/apply.sh` não deve dizer que "o Flux do platform é dono da infra do app": o manifest do app é do app (`infra/k8s/`) e o Flux só o consome por `GitRepository` + `Kustomization`.

O hook roda com o diretório do lado (`code/` ou `infra/`) como pwd e recebe `MODULE`, `ENVIRONMENT`, `TAG`, `PREVIOUS_TAG`, `CI_CACHE_DIR`, `TEST_WORKERS` e o que o `setup` do projeto exportou.

O hook é a implementação: o `make <módulo>.<step>` do `br4zz4/commons` roda o mesmo script localmente, com o mesmo pwd e as mesmas variáveis. Todo checkout dos reusables usa `submodules: recursive`, para o `.commons` estar disponível aos hooks de `apply` (`.commons/bin/commons secrets <módulo>`).

### Pipeline — fluxo resumido

```
PR     → conform → detect → módulos alterados: code (lint·audit·test) ∥ infra (validate·plan) → check/pr
main   → conform → detect → split (tag build/<release> por módulo alterado)
build  → conform → target → reuse (pula checks provados pelo PR) → checks → image → release (tag)
tag    → deploy  → conform → releases → por módulo: preflight → apply → deployment ∥ migrate → rollout → verify → record → notify
                                                                      └─► record dispara deploy da release verde anterior (se falhar)
dispatch em tag → mesmo fluxo, ambiente escolhido (staging padrão; production disponível)
dispatch em branch → falha sempre
```

### Nomes dos jobs

Formato `<módulo> / <job>`: `core / check / test`, `gateway / build`, `checkout / rollout`. Nenhum `name:` tem `${{`. Cada step é nomeado.

### Pipeline 100% genérico

**HARD RULE:** tudo que está em `br4zz4` (pipelines, commons, ward, setup-ward, libs, skills) é genérico e não pode depender de nada fora de `br4zz4`: nenhuma org, repo, registry, cluster, nuvem, tenant, host ou ferramenta de deploy de um consumidor. Os consumidores se adaptam ao `br4zz4`, nunca o contrário; qualquer projeto, de qualquer lugar, tem que funcionar.

1. O pipeline (`br4zz4/pipelines`: workflows, actions e `conform`) não conhece cloud, orquestrador, registry nem ferramenta de deploy: nada de gcloud, aws, kubectl, flux, crane, zot, helm, terraform nem nome de registry/host/tenant dentro dele. Ele só sabe jobs, ordem, ambientes, cache, runners e o vocabulário fechado de hooks.
2. Toda implementação específica (tagear imagem, aplicar manifest, esperar rollout, falar com cluster) vive no hook do projeto (`ci/deploy/<step>.sh`) ou em ferramenta do projeto (`mise.toml`, `make`). Um deploy de GCP, AWS ou Kubernetes é só um hook diferente.
3. É proibido criar action ou input do pipeline acoplado a uma stack (ex.: `<stack>-deploy`, `<stack>-publish`). Capacidade nova entra como hook, ou como mecanismo neutro (variável, `setup` do projeto, runner) que qualquer stack usa.
4. Hook obrigatório com nada a fazer printa por quê e sai 0; hook que faz o trabalho não pode ficar duplicado por uma action do pipeline.
5. Ao revisar ou editar `br4zz4/pipelines`, qualquer menção a stack específica no pipeline é bloqueante ([CRÍTICO]).
6. Condição por dono do repo (`github.repository_owner == '...'`) ou default apontando para um consumidor dentro de `br4zz4` é proibido; o que for específico do consumidor entra por input, variável ou hook/`setup` do projeto.
7. O pipeline também não conhece ward, vault nem secret store (ver Secrets).

### Lint de neutralidade — `tasks/check.py`

`python3 tasks/check.py --standard .github/workflows` roda `neutrality` em `.github/workflows/*.yml` e `actions/**` (`examples/` fica fora) e falha com `<arquivo>:<linha>: neutrality: <regra>` quando há:

- `github.repository_owner` em qualquer lugar;
- `uses:` fora da allowlist (`./.github/workflows/*`, o que for do `br4zz4` e `ALLOWED_VENDOR_ACTIONS`, hoje só `jdx/mise-action`);
- URL literal com host que não seja do GitHub (`github.com`, `api.github.com`, `raw.githubusercontent.com`, `docs.github.com`);
- token específico de stack.

**Proibido afrouxar o lint** (ampliar allowlist, host ou regra) para fazer um consumidor passar: o consumidor se adapta, o lint não.

### Job de teste do PR: menos de 60 segundos

O job `test` do PR fecha em menos de 60 s, do início ao fim do job. Roda só testes unitários e, no máximo, integração; sistema, navegador e e2e ficam fora dele (`regression` e `e2e`, ou sob demanda).

- Ao revisar um PR de CI, meça o job: custo fixo (containers, checkout, toolchain, banco, boot) separado do tempo de teste.
- A seleção por diff precisa de teto de tempo. Suíte inteira como plano B do PR é bloqueante.
- O log diz quantos arquivos de teste o teto deixou de fora.
- Antes de dividir em mais jobs, confira a capacidade dos runners: shard demais troca tempo de teste por fila.

O método está em `br4zz4:tdd`.

### Regras obrigatórias

- **Sem `secrets: inherit`** — secrets explícitos em todo caller de reusable.
- **Sem `strategy.matrix`** — cada módulo/step é um job literal.
- **Sem `environment:` em job** — só dentro do `deploy.yml`, nos jobs de produção.
- **`if: always()`** em `notify` e no gate `check/pr`.
- **Sem hook `rollback`** — o `record` dispara um deploy da release verde anterior quando `deployment`, `migrate`, `rollout` ou `verify` falham; `apply` falho não faz rollback.
- **Sem `WARD_KEY_RESTRICTED` fora do `deploy.yml`** — o `conform` rejeita qualquer outra menção.
- **Runner:** declarado pelo projeto em `runners` do `modules.json` (chave por job, `*` para os demais); sem declaração, `ubuntu-24.04`. Nunca `ubuntu-latest` fixo no workflow gerado, e o pipeline não impõe um provedor de runner.

### Secrets — opacos, sem ward no pipeline

O pipeline **não conhece ward**, vault nem secret store: só repassa dois secrets do GitHub como env opaco.

- Chave `secrets` do `modules.json`: `{"default": "<NOME>", "restricted": "<NOME>"}`, com defaults `WARD_KEY_DEFAULT` e `WARD_KEY_RESTRICTED`. Os callers passam esses secrets aos reusables como `WARD_KEY` e `WARD_KEY_RESTRICTED`; outra chave ou nome inválido é erro de render.
- `WARD_KEY` chega a todos os jobs que rodam hook.
- `WARD_KEY_RESTRICTED` só chega ao `deploy.yml`, só em produção (vazio nos demais), e só em job com `environment:` de produção (`${{ inputs.environment == 'production' && 'production' || 'staging' }}`). `build`, `code`, `infra`, `warm` e `promote` nunca a recebem; `record` e `preflight` não recebem nenhuma.
- Nunca secrets colados à mão no GitHub além dessas duas chaves.

### `./.github/actions/setup` — único ponto de extensão

Action do **projeto**, executada antes de todo hook (checks, deploy e notify), com inputs `dir`, `module`, `side`, `environment`, `step` e o env acima. É o único lugar onde o projeto usa `WARD_KEY` (ex.: `br4zz4/setup-ward`), `shared`, OIDC, CLI de nuvem ou exporta variáveis para o hook (o que vai para `$GITHUB_ENV` chega ao hook). O pipeline não interpreta escopos, caminhos de vault nem nomes. Input não declarado é ignorado; use `step`/`side` para pular o que o hook não usa.

### Fora do `br4zz4/pipelines` (gems, libs)

- Workflow próprio com runner **fixo** (`ubuntu-24.04`, `macos-latest`), nunca `ubuntu-latest`: a imagem muda sob você (a action de Postgres quebrou com `apt-key` ausente).
- `ikalnytskyi/action-setup-postgres` exige `postgres-version` explícito; use o output `connection-uri` como `DATABASE_URL`.
- Gem de Ruby: matriz ubuntu com o Ruby mínimo e o atual, mais macOS com o atual. A suíte da gem que fala com o banco roda em todos.
- Depois de `git push` de tag ou de main, confira o run (`gh run watch`) antes de dizer que está pronto.

### Secrets derivados e limpeza no deploy

- O `ops/secrets.sh` do projeto publica os valores do escopo ward e pode **derivar** outros no deploy (por exemplo `CACHE_URL` e `CABLE_URL` da `DATABASE_URL`, trocando só o nome do banco): a senha não vira valor novo no ward nem entra no state do Terraform, e o job de migrate cria os bancos com `db:create` (sem `psql` no runner) e as tabelas com `db:cache:prepare` e `db:cable:prepare`. A lista de chaves do Terraform (`TF_VAR_app_secret_keys`) inclui as derivadas.
- O mesmo script remove secrets órfãos do ambiente (`PRUNE_ORPHANS=1`): só os de prefixo `<projeto>-<env>-` (filtrado no shell, nunca confie no filtro do `gcloud`), que não estejam na lista, e recusa apagar mais de 3 de uma vez.
- O que o CI publica é o vault **commitado**: `ward set` local não chega ao deploy sem commit e push.
- `terraform import` de um secret criado por fora precisa importar também a versão (`.../versions/1`), senão o apply cria uma `CHANGE_ME` por cima do valor real. Um secret renomeado destrói o antigo e cria o novo: publique o valor antes do rollout.
- Bump de provider de Terraform: `validate` não basta, rode `plan` contra o state real (numa cópia, com `TF_DATA_DIR` próprio) e troque a restrição em **todos** os `versions.tf`/`main.tf`. Majors que renomeiam recursos (cloudflare 4→5) exigem migração de state e não entram por merge automático. `.terraform.lock.hcl` fica no `.gitignore`.
- Troca de tipo de recurso entre majors de provider (ex.: `cloudflare_record` → `cloudflare_dns_record` no cloudflare 5): use um bloco `moved { from = ..., to = ... }`, não `terraform state mv` (recusa tipos diferentes) nem recriar. Valide abrindo um PR: o job `plan` do CI tem as credenciais que você não tem local e mostra `has moved to` sem `destroy`. O `apply` com `-target` (pré-requisitos e migrate) recusa o `moved` com `Moved resource instances excluded by targeting`; o `apply.sh` do projeto deve ler os `-target="..."` que o Terraform sugere e repetir o apply com eles (função `targeted_apply`), sem edição manual de alvos e sem repetir em erro de outro tipo.
- Sintaxe do cloudflare 5: `data "cloudflare_zones"` recebe `name = ...` (sem bloco `filter`) e devolve `result[0].id`; `cloudflare_dns_record` exige `ttl` e `name` completo (FQDN, o host inteiro, não o relativo).
- Dependabot não deve atualizar `actions/*` dentro de workflows gerados pelos pipelines: o `conform` reprova. O bump sai na origem (`render.py` e tag `v5`) e o projeto re-renderiza (`conform.py --root . --mode write --ref v5`).
- Conexão com o Postgres do Neon: `-pooler` (PgBouncer em modo transaction) não preserva `SET search_path`; use o endpoint direto. A `lucid-tenancy` recusa o boot com `-pooler`.

### Build da imagem no hook

- `ci/checks/build.sh` chama `.commons/bin/commons build-image <módulo> release --platform linux/amd64 --tag <imagem>:<tag>` e dá `docker push`. O checkout do CI não baixa submódulo: rode `git submodule update --init --depth 1 .commons` antes.
- O build da imagem não tem os segredos de runtime. Código de `config/environments/production.rb` que exige uma variável precisa de uma saída para o `assets:precompile` (`SECRET_KEY_BASE_DUMMY` definido), senão o build quebra só no CI.
- O CI faz eager load de `lib/`: arquivo em `lib/` que não é código da app (cops do rubocop, scripts) sai do autoload (`config.autoload_lib(ignore: %w[... rubocop])`), ou o Zeitwerk derruba a suíte.

### Como proceder

1. Leia `.github/modules.json` para saber os módulos e serviços.
2. Confirme o conjunto: `pr.yml`, `main.yml`, `build.yml`, `deploy.yml`, `promote.yml` (só com `promote`) e os de `extra_workflows`.
3. Nunca edite os workflows gerados — corrija `modules.json` ou os hooks.
4. Para gerar/conferir: `python3 conform.py --root <projeto> --mode write` (ou `--mode check`).
5. Para checar o contrato: `python3 tasks/check.py --standard .github/workflows`.


## Adotar o commons num repo existente

Ordem que funcionou (lunetamagica): submodule `.commons` em `v1` → `commons.ctx` → `Makefile` (`include .commons/make/main.mk`) → hooks → workflows gerados → secrets → proteção da main.

- **`run/` com nome reservado** (`lint audit test build validate plan shell db keys remote secrets`) reprova o `conform`: o conteúdo vira hook em `ci/checks/`. `compose.yml` vira só `include:` dos fragmentos do commons (postgres, redis, mail); o app roda no host via `mise`. Remova `makefile`, `.project/make/_main.mk` e o Makefile do módulo para não duplicar targets.
- **Hooks de infra**: um `ci/lib/env.sh` sourced por todos (projeto, prefixo, região, bucket do state, `TF_VARS`) evita copiar o mesmo `case` em seis scripts. O token do Cloudflare entra em `TF_VARS` a partir de `CLOUDFLARE_API_TOKEN` do escopo `infra`.
- **Hook `test`** prepara o que o ambiente limpo não tem: build dos assets (`tailwindcss:build`, o `tailwind.css` é gitignored) e o schema do banco. Config de teste nunca exige `REDIS_URL` (`ENV["REDIS_URL"].present?`, não `fetch`): o CI só sobe postgres.
- **Workflows offline**: o modo `fix` foi removido na v4 e `GH_PIPELINES_TOKEN` não existe mais. Localmente, baixe `conform.py` e `render.py` do `pipelines@v5` numa pasta temporária e rode `python3 conform.py --root <projeto> --mode write --ref v5`; depois `--mode check` deve dar `ok`.
- **Secrets**: `make git.origin.setup` envia as chaves de `COMMONS_GITHUB_SECRETS` (arquivos `.ward/*.key` locais) como `WARD_KEY_<NS>` e `WARD_KEY_<NS>_RESTRICTED`, ajusta os merges para só merge commit (squash e rebase desligados) e cria o ruleset. Sem `WARD_KEY_<NS>` no repo, o `plan` falha com `no Google Cloud credentials`. `WIF_PROVIDER` e `DEPLOY_SA` não são secrets do GitHub: ficam no ward, em `secrets.<m>.infra.<env>` (valores = outputs do Terraform `github_ci`). O passo do ruleset pode quebrar em `gh` antigo (`gh repo view -R`); os secrets e o merge já foram gravados nesse ponto.
- **Proteção da main**: depois de trocar de pipeline, os checks exigidos antigos (`test`, `lint`, `audit`) não existem mais e o PR fica `BLOCKED`. Troque a exigência para `check/pr`: `gh api -X PATCH repos/<org>/<repo>/branches/main/protection/required_status_checks -F strict=true -f 'contexts[]=check/pr'`.
- **Repo transferido de org**: atualize `origin`, o `github_repository` do Terraform (condição do WIF) e aplique só `-target=module.github_ci`; sem isso a autenticação do deploy quebra. Transferir para uma org sem vaga de colaborador falha com `insufficient collaborator seats`; remova o colaborador (ex.: bot) e repita.
- **Agente**: `make <m>.*` e `git.origin.setup` carregam o ward, que se recusa a ler em modo agente. Valide os hooks direto: `mise exec -C modules/<m>/code -- sh ci/checks/lint.sh`. Console remoto e `make core.remote` o usuário roda no terminal.
- **Depois do merge**: acompanhe `main` (build, release) e `deploy` (apply, rollout, verify, record) com `gh run watch`; só então ping nas telas. O deploy recebe `TENANT_BASE_DOMAIN` e demais envs do Terraform no `apply`.

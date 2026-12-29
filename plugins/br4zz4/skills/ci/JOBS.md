# Jobs e actions do `br4zz4/pipelines@v6`

A chave de runner é a chave de `runners` no `modules.json` que escolhe o label do job.

## Jobs

### `pr.yml` (pull request)

| job | o que faz | runner | teto |
|---|---|---|---|
| `prepare` | `conform` (workflows e hooks no padrão) e `detect` (módulos e lados que mudaram) | `prepare` | 5 min |
| `<m> / lint` | hook `lint` | `lint` | 5 min ¹ |
| `<m> / audit` | hook `audit` | `audit` | 5 min ¹ |
| `<m> / test` | `run/test.diff`, com os `services` do módulo e `BASE_SHA` | `test` | 5 min ¹ |
| `<m> / plan` | hooks `validate` e `plan` (PR de fork só roda `validate`) | `plan` | 50 min |
| `check` | gate: falha se algum job falhou ou foi cancelado; pulado passa. É o único check do ruleset | `check` | 5 min |

`lint`, `audit` e `test` rodam quando o lado `code` mudou, `plan` quando o `infra` mudou, todos em paralelo.

¹ `modules.<m>.code.timeout_minutes`, de 1 a 60.

### `main.yml` (push na main)

| job | o que faz | runner | teto |
|---|---|---|---|
| `split` | `conform`, `detect`, uma build tag `build/<m>.AAAA-MM-DD.NNN` por módulo alterado (cada uma dispara o `build.yml`) e consulta de cache | `split` | 10 min |
| `<m> / warm` | só se o `code` mudou e falta a chave de cache: hook `deps`, para o cache ficar na branch padrão | `warm` | 5 min |

### `build.yml` (um run por build tag)

| job | o que faz | runner | teto |
|---|---|---|---|
| `build / prepare` | `conform`, `target` (o que a tag pede) e `reuse` (o que o PR mergeado já provou) | `prepare` | 10 min |
| `build / checks / …` | só os checks sem prova; com tudo provado, é pulado inteiro | como no `pr` | como no `pr` |
| `build / image` | hook `build` com o nome da release (`TAG`), publica a release tag, dispara o deploy de staging e apaga a build tag | `image` | 40 min (hook 30) |

### `deploy.yml` (uma release, um ambiente)

| job | o que faz | runner | teto |
|---|---|---|---|
| `deploy / prepare` | `conform`, confere a release tag, em produção espera o registro verde de staging e decide se roda `apply` | `prepare` | 15 min |
| `deploy / ship` | `apply` → `deployment` ∥ `migrate` → `rollout` → `verify` num job só, o único com `environment:` | `ship` | 60 min |
| `deploy / record` | grava `success`/`failure` em GitHub Deployments, dispara o promote após staging verde e roda `notify` | `record` | 10 min |

### `promote.yml` (só com a chave `promote`)

| job | o que faz | runner | teto |
|---|---|---|---|
| `prepare` | `conform` e leitura da release no registro verde de `from` | `prepare` | 5 min |
| `promote / regression` | hook `regression`: suíte inteira no commit da tag | `regression` | 60 min |
| `promote / e2e` | hook `e2e` contra `TARGET_URL` | `e2e` | 30 min |
| `promote / promote` | os dois verdes: grava `promoted` e dispara o deploy de `to`; senão `superseded` ou `capped` | `promote` | 10 min |
| `promote / notify` | hook `notify` com o resultado | `record` | 5 min |

## Actions

Quem as chama são os workflows gerados, nunca o projeto. Entradas e saídas estão em cada `action.yml`.

| action | quem usa | o que faz |
|---|---|---|
| `conform` | todo `prepare` e o `split` | renderiza os workflows do registro e falha em qualquer divergência ou hook faltando |
| `detect` | `pr`, `split` | transforma as mudanças em `{módulo: {any, code, infra}}`; documentação não conta |
| `split` | `split` | empurra uma build tag por módulo alterado e dispara o build |
| `tag` | `split` (pelo script) | calcula o próximo `<m>.AAAA-MM-DD.NNN` |
| `target` | `build / prepare` | lê da build tag o módulo, pastas, services, timeout, commit e lados alterados desde a última release |
| `reuse` | `build / prepare` | `true` por check só se um PR mergeado o provou para o mesmo conteúdo; dúvida é `false` |
| `stamp` | `build / image` | publica a release tag anotada, dispara o `deploy.yml` nela e apaga a build tag |
| `step` | todo job com hook | toolchain (mise) → cache → pacotes → `setup` do projeto → hook |
| `packages` | `step` | instala, com cache, os pacotes apt de `modules.<m>.code.packages` |
| `hook` | `step` | acha o script do passo, aponta os caches de ferramenta para `CI_CACHE_DIR` (checks) e roda |
| `together` | `deploy / ship` | prepara `deployment` e `migrate` e roda os dois juntos; `report` mostra o log e o resultado do migrate |
| `releases` | `deploy / prepare` | módulo, tag, pastas e ambiente do run; dispatch em branch falha |
| `requirements` | `deploy / prepare` | a tag tem formato de release, existe e aponta para o commit do run |
| `resolve` | `deploy / prepare`, `apply-needed` | a release verde registrada num ambiente (e espera por ela) |
| `apply-needed` | `deploy / prepare` | se o `apply` precisa rodar: não em release antiga e, em staging, só se a infra mudou |
| `record` | `deploy / record` | grava o resultado da release em GitHub Deployments |
| `promote` | `promote.yml` | `target` lê a release; `decide` grava `promoted` e dispara o deploy seguinte |
| `gate` | `check` | soma o resultado dos outros jobs |

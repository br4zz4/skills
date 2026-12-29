# Como preencher os hooks

Hook é um script do projeto. O pipeline decide quando roda; o script decide como. Linguagem, nuvem e ferramentas são escolha do projeto.

## Onde fica cada arquivo

```
.github/modules.json               os módulos
.github/actions/setup/action.yml   roda antes de todo hook
modules/<m>/code/mise.toml         toolchain do código
modules/<m>/code/run/lint · audit · test · test.diff   (deps, regression, e2e quando usados)
modules/<m>/code/ci/checks/build.sh
modules/<m>/infra/mise.toml        toolchain da infra
modules/<m>/infra/ci/checks/validate.sh · plan.sh
modules/<m>/infra/ci/deploy/apply.sh · deployment.sh · verify.sh
modules/<m>/infra/ci/deploy/migrate.sh · rollout.sh · notify.sh   (opcionais)
```

`lint`, `audit`, `test`, `regression` e `e2e` também podem ser `ci/checks/<passo>.sh`; `run/<passo>` vence. `test.diff` só existe em `run/`.

## Regras de todo script

- O diretório de trabalho é o do lado (`code/` ou `infra/`).
- Saiu 0, verde; qualquer outra coisa, vermelho.
- Todo hook é obrigatório, menos `migrate`, `rollout` e `notify` (e `regression`/`e2e` sem `promote`). Sem nada a fazer, imprima o motivo e saia 0.
- `.sh` fora do vocabulário em `ci/checks/` ou `ci/deploy/` reprova o `conform`. Auxiliar vai fora de `ci/` (`lib/`).
- Se o projeto também roda local, o script precisa funcionar no macOS e no Linux.

```sh
#!/bin/sh
set -eu
echo "nada a validar: este módulo não tem infraestrutura"
```

## Variáveis que o hook recebe

| variável | valor |
|---|---|
| `MODULE` | nome do módulo |
| `ENVIRONMENT` | `test`, `staging` ou `production` |
| `CI_CACHE_DIR` | pasta mantida entre runs; os checks também recebem `BUNDLE_PATH`, `npm_config_cache`, `GOCACHE` e as demais apontando para dentro dela |
| `TEST_WORKERS` | quantos processos os testes podem usar (padrão 4) |
| `TAG` | nome da release (`build`, deploy, `regression`, `e2e`, `notify`) |
| `PREVIOUS_TAG` | última release verde do ambiente (deploy); pode ser vazia ou maior que `TAG` |
| `BASE_SHA` | `test` no PR: o merge-base. Vazio é rodar tudo |
| `TARGET_URL` | `e2e`: a URL da release |
| `WARD_KEY`, `WARD_KEY_RESTRICTED` | os dois secrets opacos; o restrito só no `ship` de produção |

O resto quem exporta é o `setup` do projeto.

## Hook a hook

| hook | o que tem que fazer | cuidado |
|---|---|---|
| `lint` | estilo e análise estática | só leitura |
| `audit` | auditoria de segurança e dependências | só leitura |
| `test` | os testes que a mudança toca | precisa de dois arquivos: o `pr` e o `build` rodam `run/test.diff`; o `conform` também exige `run/test`, a suíte inteira, que os workflows gerados não rodam (é para rodar local); só unitário e integração |
| `deps` | instalar dependências | opcional; sem `run/deps` o `warm` roda o `lint` |
| `validate` | formatar e validar a infra | sem credencial; roda também em fork |
| `plan` | mostrar o que a release mudaria | nunca muda nada |
| `build` | gerar e publicar o artefato da `TAG` | re-run usa a mesma `TAG`: se já existe, saia 0 |
| `apply` | deixar a infra igual à release | "nada a aplicar" é sucesso |
| `deployment` | apontar o ambiente para a `TAG` | aceita release antiga; não move tráfego se houver `rollout` |
| `migrate` | levar o schema até a `TAG` | roda junto do `deployment`: não divida arquivo nem lock; não faz nada se o banco está à frente |
| `rollout` | mover o tráfego | só depois de `deployment` e `migrate` |
| `verify` | provar que o ambiente serve a `TAG` | escreve `url=` (e `release_url=` com `promote`) em `$GITHUB_OUTPUT` |
| `notify` | avisar quem precisa | roda em sucesso e falha; nunca reverte |
| `regression` | suíte inteira e testes lentos | só com `promote` |
| `e2e` | testes reais contra `TARGET_URL` | só com `promote`; os testes ficam em `<code>/e2e/` |

`notify` também recebe `DEPLOY_RESULT`, `NOTIFY_KIND`, `NOTIFY_STATUS`, `NOTIFY_DETAIL`, `RUN_URL` e `RELEASE_URL`.

`regression` e `e2e` podem escrever `<code>/tmp/artifacts/failures.md` (teste, assertion, stack, sem segredo).

## Exemplos

`run/test.diff` (`<runner>` e `tests-for` são do projeto):

```sh
#!/bin/sh
set -eu
if [ -z "${BASE_SHA:-}" ]; then
  exec <runner> --workers "${TEST_WORKERS}"
fi
changed="$(git diff --name-only --relative "${BASE_SHA}" HEAD)"
exec <runner> --workers "${TEST_WORKERS}" $(./lib/tests-for ${changed})
```

`ci/checks/build.sh`:

```sh
#!/bin/sh
set -eu
if <artifact-exists> "${TAG}"; then
  echo "${TAG} already built"
  exit 0
fi
<build-and-publish> "${TAG}"
```

`ci/deploy/verify.sh` (`APP_URL` vem do `setup`):

```sh
#!/bin/sh
set -eu
curl -fsS --retry 30 --retry-delay 5 --retry-all-errors "${APP_URL}/health" | grep -q "${TAG}"
echo "url=${APP_URL}" >> "${GITHUB_OUTPUT}"
echo "release_url=${APP_URL}" >> "${GITHUB_OUTPUT}"
```

## A action `setup`

Único ponto de extensão: autenticação, cliente de segredos e variáveis para os hooks (escreva em `$GITHUB_ENV`). Recebe `dir`, `module`, `side`, `environment` e `step` e roda antes de cada hook, então várias vezes no mesmo job: tem que aceitar isso. Pacote de sistema não é com ela: declare em `modules.<m>.code.packages`.

```yaml
name: setup
description: Project setup
inputs:
  dir:         { required: true }
  module:      { required: false, default: '' }
  side:        { required: false, default: '' }
  environment: { required: true }
  step:        { required: false, default: '' }
runs:
  using: composite
  steps:
    - name: variables
      shell: bash
      env:
        TARGET: ${{ inputs.environment }}
      run: echo "APP_URL=https://${TARGET}.example.com" >> "${GITHUB_ENV}"
```

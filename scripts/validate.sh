#!/usr/bin/env bash
set -u

root="${1:-.}"
errors=0
count=0

fail() {
  printf 'error: %s\n' "$1" >&2
  errors=$((errors + 1))
}

frontmatter_value() {
  awk -v key="$2" '
    NR == 1 && $0 != "---" { exit }
    NR > 1 && $0 == "---" { exit }
    index($0, key ":") == 1 {
      v = substr($0, length(key) + 2)
      sub(/^[ \t]+/, "", v)
      sub(/[ \t]+$/, "", v)
      if ((v ~ /^".*"$/) || (v ~ /^'"'"'.*'"'"'$/)) v = substr(v, 2, length(v) - 2)
      print v
      exit
    }
  ' "$1"
}

command -v jq >/dev/null 2>&1 || { echo "error: jq is required" >&2; exit 2; }

for skill in "$root"/plugins/*/skills/*/SKILL.md; do
  [ -f "$skill" ] || continue
  count=$((count + 1))
  dir="$(basename "$(dirname "$skill")")"
  name="$(frontmatter_value "$skill" name)"
  desc="$(frontmatter_value "$skill" description)"

  if [ -z "$name" ]; then
    fail "$skill: name is missing"
  else
    printf '%s' "$name" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' \
      || fail "$skill: name '$name' must match ^[a-z0-9]+(-[a-z0-9]+)*$ (lowercase, digits, hyphens)"
    [ "${#name}" -le 64 ] || fail "$skill: name exceeds 64 characters"
    [ "$name" = "$dir" ] || fail "$skill: name '$name' must equal directory name '$dir'"
  fi

  if [ -z "$desc" ]; then
    fail "$skill: description is missing or empty"
  elif [ "${#desc}" -gt 1024 ]; then
    fail "$skill: description exceeds 1024 characters (${#desc})"
  fi
done

# NOTICE files credit the original author; agents do not load them.
if [ -d "$root/plugins" ]; then
  while IFS= read -r hit; do
    [ -n "$hit" ] && fail "$hit: forbidden term 'matt'"
  done < <(grep --exclude=NOTICE -rniw matt "$root/plugins" 2>/dev/null)
  while IFS= read -r hit; do
    [ -n "$hit" ] && fail "$hit: forbidden term 'pocock'"
  done < <(grep --exclude=NOTICE -rni pocock "$root/plugins" 2>/dev/null)
  while IFS= read -r hit; do
    [ -n "$hit" ] && fail "$hit: legacy skill prefix (oporpino:|matt:|qwert:)"
  done < <(grep -rniE '(oporpino|matt|qwert):[a-z]' "$root/plugins" 2>/dev/null)
fi

# Everything in br4zz4 is generic: no consumer project's name, access or data.
# Messages give only file:line, never the text, because CI logs are public.
literal="[\"']?[A-Za-z0-9]"

known() { [ -f "$baseline" ] && grep -Fxq -- "$1" "$baseline"; }

generic() { # <what was found> <regex> <allowed regex or ''> <path>...
  local what="$1" regex="$2" allowed="$3" file rest line text
  shift 3
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    file="${hit%%:*}"; rest="${hit#*:}"; line="${rest%%:*}"; text="${rest#*:}"
    if [ -n "$allowed" ]; then
      printf '%s\n' "$text" | sed -E "s#$allowed##g" | grep -Eiq -- "$regex" || continue
    fi
    known "${file#"$root"/}:$text" && continue
    fail "$file:$line: not generic: $what (see 'Everything here is generic' in AGENTS.md)"
  done < <(cd / && grep -HrnEi -- "$regex" "$@" 2>/dev/null)
}

root="$(cd "$root" && pwd)"
baseline="$root/scripts/generic-baseline.txt"
all=("$root/plugins" "$root/docs" "$root/README.md" "$root/AGENTS.md")

generic "name of a consumer project or organization" 'squady|brazza|porpino|porpi\.no' '' "${all[@]}"
generic "command aimed at a real cluster" "--(kube-)?context[= ]+$literal|--kubeconfig[= ]+$literal|(kubectl|helm|flux|stern) (.* )?(-n|--namespace)[= ]*$literal|kubectl (.* )?(exec|logs|port-forward|cp) +(-[a-z]+ +)*$literal" '' "${all[@]}"
generic "command aimed at a real cloud project" "(gcloud|gsutil|bq) .*--(project|account)[= ]+$literal|aws .*--profile[= ]+$literal" '' "${all[@]}"
generic "command aimed at a real database" "(psql|pg_dump|pg_restore|mysql|mongosh|redis-cli) (.* )?-[dhUu][= ]*$literal" '-h[= ]*(localhost|127\.0\.0\.1)' "${all[@]}"
generic "connection string with a real host" '(postgres|postgresql|mysql|redis|rediss|mongodb|amqp)(\+srv)?://([^@/ ]*@)?[A-Za-z0-9]' '[a-z+]+://([^@/ ]*@)?(localhost|127\.0\.0\.1|example\.(com|org))' "${all[@]}"
generic "ssh to a real host" 'ssh +(-[^ ]+ +)*[A-Za-z0-9._-]+@[A-Za-z0-9]' '[A-Za-z0-9._-]+@example\.(com|org)' "${all[@]}"
generic "host of a real environment" '[A-Za-z0-9]\.(svc\.cluster\.local|run\.app|neon\.tech|rds\.amazonaws\.com)' '' "${all[@]}"
generic "IP address" '(^|[^0-9.])([0-9]{1,3}\.){3}[0-9]{1,3}([^0-9]|$)' '(127\.0\.0\.1|0\.0\.0\.0)' "${all[@]}"

# The baseline only shrinks: an entry whose line is gone must go too.
if [ -f "$baseline" ]; then
  while IFS= read -r entry; do
    case "$entry" in ''|'#'*) continue ;; esac
    grep -Fxq -- "${entry#*:}" "$root/${entry%%:*}" 2>/dev/null \
      || fail "$baseline: entry for ${entry%%:*} no longer matches a line; remove it"
  done < "$baseline"
fi

market="$root/.claude-plugin/marketplace.json"
if [ ! -f "$market" ]; then
  fail "$market: file is missing"
else
  jq -e '.name and ((.plugins | length) > 0)' "$market" >/dev/null 2>&1 \
    || fail "$market: invalid JSON or missing required fields (name, plugins)"
fi

for pj in "$root"/plugins/*/.claude-plugin/plugin.json; do
  [ -f "$pj" ] || continue
  jq -e '.name' "$pj" >/dev/null 2>&1 \
    || fail "$pj: invalid JSON or missing required field (name)"
done

if [ "$errors" -gt 0 ]; then
  printf 'validation failed: %d error(s)\n' "$errors" >&2
  exit 1
fi

printf 'ok: %d skills\n' "$count"

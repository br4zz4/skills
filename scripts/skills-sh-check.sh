#!/usr/bin/env bash
set -u

repo="${1:?usage: skills-sh-check.sh <owner/repo> [root]}"
root="${2:-.}"
attempts="${SKILLS_SH_ATTEMPTS:-20}"
delay="${SKILLS_SH_DELAY:-30}"
url="https://skills.sh/$repo"

command -v jq >/dev/null 2>&1 || { echo "error: jq is required" >&2; exit 2; }

expected="$(for f in "$root"/plugins/*/skills/*/SKILL.md; do [ -f "$f" ] && basename "$(dirname "$f")"; done | sort)"
hidden="$(jq -r '.hidden // [] | .[]' "$root/skills.sh.json" 2>/dev/null | sort)"

attempt=1
while :; do
  listed="$(curl -fsSL "$url?nc=$(date +%s)" 2>/dev/null \
    | grep -oE "href=\"/$repo/[a-z0-9-]+\"" \
    | sed -E "s#href=\"/$repo/([a-z0-9-]+)\"#\\1#" | sort -u)"
  missing="$(comm -23 <(printf '%s\n' "$expected") <(printf '%s\n' "$listed") | sed '/^$/d')"
  leaked="$(comm -12 <(printf '%s\n' "$hidden") <(printf '%s\n' "$listed") | sed '/^$/d')"

  if [ -n "$listed" ] && [ -z "$missing" ] && [ -z "$leaked" ]; then
    echo "ok: $url lists all $(printf '%s\n' "$expected" | wc -l | tr -d ' ') skills, none hidden"
    exit 0
  fi

  echo "attempt $attempt/$attempts: not on skills.sh yet [$(echo $missing)], hidden but still shown [$(echo $leaked)]"
  [ "$attempt" -ge "$attempts" ] && break
  attempt=$((attempt + 1))
  sleep "$delay"
done

echo "error: $url is not up to date after $attempts attempts" >&2
exit 1

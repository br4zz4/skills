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

fetch_listed() {
  curl -fsSL "$url?nc=$(date +%s)" 2>/dev/null \
    | grep -oE "href=\"/$repo/[a-z0-9-]+\"" \
    | sed -E "s#href=\"/$repo/([a-z0-9-]+)\"#\\1#" | sort -u
}

words() { printf '%s\n' "$1" | sed '/^$/d' | tr '\n' ' ' | sed 's/ $//'; }
count() { printf '%s\n' "$1" | sed '/^$/d' | wc -l | tr -d ' '; }

attempt=1
while :; do
  listed="$(fetch_listed)"
  missing="$(comm -23 <(printf '%s\n' "$expected") <(printf '%s\n' "$listed") | sed '/^$/d')"
  leaked="$(comm -12 <(printf '%s\n' "$hidden") <(printf '%s\n' "$listed") | sed '/^$/d')"
  orphan="$(comm -13 <(printf '%s\n' "$expected" "$hidden" | sort -u) <(printf '%s\n' "$listed") | sed '/^$/d')"

  if [ "$attempt" -eq 1 ]; then
    published="$(comm -12 <(printf '%s\n' "$expected") <(printf '%s\n' "$listed") | sed '/^$/d')"
    echo "$url: $(count "$published") already published, $(count "$missing") new [$(words "$missing")], $(count "$leaked") to hide [$(words "$leaked")]"
    if [ -n "$orphan" ]; then
      echo "error: removed from the repo but still shown [$(words "$orphan")]; add them to \"hidden\" in skills.sh.json" >&2
      exit 1
    fi
  fi

  if [ -n "$listed" ] && [ -z "$missing" ] && [ -z "$leaked" ]; then
    echo "ok: $url lists all $(count "$expected") skills, none hidden"
    exit 0
  fi

  [ "$attempt" -gt 1 ] && echo "attempt $attempt/$attempts: not on skills.sh yet [$(words "$missing")], hidden but still shown [$(words "$leaked")]"
  [ "$attempt" -ge "$attempts" ] && break
  attempt=$((attempt + 1))
  sleep "$delay"
done

echo "error: $url is not up to date after $attempts attempts" >&2
exit 1

#!/bin/sh
# Run by a repository admin who is logged in with the GitHub CLI.
# Usage: sh scripts/apply-repo-settings.sh [--template]
set -eu
cd "$(dirname "$0")/.."

description="$(awk '/<!-- description -->/ { getline; print; exit }' README.md)"

set -- "$@" -F allow_squash_merge=true -F allow_merge_commit=false -F allow_rebase_merge=false \
  -f squash_merge_commit_title=PR_TITLE -f squash_merge_commit_message=PR_BODY \
  -F delete_branch_on_merge=true -f "description=$description"

if [ "$1" = "--template" ]; then
  shift
  set -- "$@" -F is_template=true
fi

gh api --method PATCH 'repos/{owner}/{repo}' "$@" --jq \
  '{full_name, description, is_template, allow_squash_merge, allow_merge_commit, allow_rebase_merge, delete_branch_on_merge}'

gh api --method PUT 'repos/{owner}/{repo}/topics' -f 'names[]=godot' -f 'names[]=gdscript' -f 'names[]=android' \
  -f 'names[]=android-game' -f 'names[]=endless-runner' -f 'names[]=mobile-game' -f 'names[]=blender' -f 'names[]=india' \
  --jq '.names'

# No direct pushes; a pull request needs the code owner's approval. Only an admin can merge without it, and only through a pull request.
id="$(gh api 'repos/{owner}/{repo}/rulesets' --jq '.[] | select(.name == "Protect master") | .id')"
gh api --method "$([ -n "$id" ] && echo PUT || echo POST)" "repos/{owner}/{repo}/rulesets${id:+/$id}" \
  --input .github/ruleset-master.json --jq '{name, enforcement}'

# The organisation issue forms set these; GitHub drops a label that does not exist.
gh label create needs-triage --color fbca04 --description 'Not yet reviewed' --force
gh label create epic --color 5319e7 --description 'A goal made of several tickets' --force

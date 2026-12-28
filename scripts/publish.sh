#!/usr/bin/env bash
# Ouvre ou met à jour une pull request de synchronisation dans chaque dépôt de config/projects.txt.
# Demande gh et un GH_TOKEN qui a accès à ces dépôts.
set -uo pipefail

source_dir="$(cd "$(dirname "$0")/.." && pwd)"
travail="$(mktemp -d)"
trap 'rm -rf "$travail"' EXIT
branche="sync/ai-tools"

publish() (
  set -e
  depot="$1"
  cd "$travail"
  gh repo clone "$depot" projet -- --quiet --depth 1
  cd projet
  base="$(git branch --show-current)"
  python3 "$source_dir/scripts/sync.py" .
  for d in .agents .claude .codex; do
    if [ -d "$d" ] || [ -n "$(git ls-files "$d")" ]; then git add -A "$d"; fi
  done
  if git diff --cached --quiet; then echo "$depot : déjà à jour"; exit 0; fi

  # Même contenu déjà proposé : ne pas repousser, cela annulerait une relecture en cours.
  if git fetch --quiet --depth 1 origin "$branche" 2>/dev/null &&
     git diff --cached --quiet FETCH_HEAD -- .agents .claude .codex; then
    echo "$depot : branche déjà à jour"
  else
    git switch --quiet -C "$branche"
    git -c user.name="AI-Tools" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
      commit --quiet -m "chore: synchronise les skills et agents communs"
    git push --quiet --force origin "$branche"
  fi

  if [ "$(gh pr list --repo "$depot" --head "$branche" --state open --json number --jq length)" = "0" ]; then
    options=(--repo "$depot" --base "$base" --head "$branche"
      --title "chore: synchronise les skills et agents communs"
      --body "Copie automatique depuis AI-Tools. Passer la PR en « Ready for review » lance la CI.")
    # Les brouillons n'existent pas sur tous les dépôts privés gratuits.
    gh pr create --draft "${options[@]}" || gh pr create "${options[@]}"
  fi
)

echecs=0
while read -r depot || [ -n "$depot" ]; do
  case "$depot" in ""|"#"*) continue ;; esac
  # Lancé hors d'un « if » : sinon bash ignore le « set -e » de la fonction.
  publish "$depot" </dev/null
  if [ $? -ne 0 ]; then echo "::error::Échec pour $depot"; echecs=$((echecs + 1)); fi
  rm -rf "$travail/projet"
done < <(tr -d '\r' < "$source_dir/config/projects.txt")
[ "$echecs" -eq 0 ]

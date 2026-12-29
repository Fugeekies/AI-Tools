#!/usr/bin/env bash
# Ouvre ou met à jour une pull request de synchronisation dans chaque dépôt de config/projects.txt,
# puis active sa fusion automatique : GitHub la fusionne quand les contrôles obligatoires sont verts.
# Demande gh et un GH_TOKEN qui a accès à ces dépôts.
set -uo pipefail

source_dir="$(cd "$(dirname "$0")/.." && pwd)"
travail="$(mktemp -d)"
trap 'rm -rf "$travail"' EXIT
branche="sync/ai-tools"

# Active la fusion automatique. En cas d'impossibilité, la PR reste ouverte et se fusionne à la main.
fusion_auto() {
  local depot="$1" base="$2" pr="$3" commit="$4" controles
  # Sans contrôle obligatoire, GitHub fusionnerait tout de suite, sans attendre la CI.
  controles="$(gh api "repos/$depot/rules/branches/$base" \
    --jq '[.[] | select(.type == "required_status_checks") | .parameters.required_status_checks[]] | length')" || controles=""
  if ! [[ "$controles" =~ ^[1-9][0-9]*$ ]]; then
    echo "::warning::$depot : aucun contrôle obligatoire sur « $base », PR à fusionner à la main"
  elif gh pr merge "$pr" --repo "$depot" --auto --squash --match-head-commit "$commit"; then
    echo "$depot : fusion automatique activée"
  else
    echo "::warning::$depot : fusion automatique refusée par GitHub (« Allow auto-merge » est-il coché ?), PR à fusionner à la main"
  fi
}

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

  # Une PR en brouillon ne lance pas la CI : elle passe en « Ready » avant le nouveau commit.
  pr="$(gh pr list --repo "$depot" --head "$branche" --state open --json number,isDraft --jq '.[0] | select(.) | "\(.number) \(.isDraft)"')"
  if [ "${pr#* }" = true ]; then gh pr ready "${pr% *}" --repo "$depot"; fi
  pr="${pr% *}"

  # Exactement le même commit déjà proposé, sur le dernier « main » : ne pas repousser, cela relancerait la CI.
  # Tout est comparé, pas seulement les skills : rien d'autre ne doit être fusionné avec eux.
  if git fetch --quiet --depth 2 origin "$branche" 2>/dev/null &&
     [ "$(git rev-parse --quiet --verify FETCH_HEAD^)" = "$(git rev-parse HEAD)" ] &&
     git diff --cached --quiet FETCH_HEAD; then
    echo "$depot : branche déjà à jour"
    commit="$(git rev-parse FETCH_HEAD)"
  else
    git switch --quiet -C "$branche"
    git -c user.name="AI-Tools" -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
      commit --quiet -m "chore: synchronise les skills et agents communs"
    git push --quiet --force origin "$branche"
    commit="$(git rev-parse HEAD)"
  fi

  if [ -z "$pr" ]; then
    pr="$(gh pr create --repo "$depot" --base "$base" --head "$branche" \
      --title "chore: synchronise les skills et agents communs" \
      --body "Copie automatique depuis AI-Tools, déjà relue là-bas. Elle se fusionne seule quand les contrôles obligatoires sont verts.")"
  fi
  fusion_auto "$depot" "$base" "$pr" "$commit"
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

#!/usr/bin/env bash
# Essaie scripts/publish.sh sur un dépôt temporaire, avec de fausses commandes gh et python3.
set -euo pipefail
racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier="$(mktemp -d)"
trap 'rm -rf "$dossier"' EXIT
cd "$dossier"
mkdir -p bin source/config source/scripts etat
cp "$racine/scripts/publish.sh" source/scripts/
echo "test/projet" > source/config/projects.txt
echo "version 1" > source/skill

cat > bin/gh <<'FAUX'
#!/usr/bin/env bash
# etat/pr contient « numéro brouillon » quand une PR est ouverte ; les écritures vont dans etat/appels.
case "$*" in
  "auth "*) ;;
  "repo clone "*) git clone --quiet --depth 1 "file://$DEPOT" "$4" ;;
  "pr list "*) cat "$ETAT/pr" 2> /dev/null || true ;;
  "pr ready "*) echo "ready $3" >> "$ETAT/appels"; echo "$3 false" > "$ETAT/pr" ;;
  "pr create "*) case " $* " in *" --draft "*) exit 1 ;; esac
    echo "create" >> "$ETAT/appels"; echo "7 false" > "$ETAT/pr"; echo "https://github.com/test/projet/pull/7" ;;
  "pr merge "*) echo "merge $3 ${*: -1}" >> "$ETAT/appels"
    case "$*" in *"--auto --squash --match-head-commit "*) ;; *) exit 1 ;; esac
    [ -z "${REFUS:-}" ] ;;
  "api repos/test/projet/rules/branches/main "*) [ -z "${ECHEC_REGLES:-}" ] || exit 1; echo "${CONTROLES:-3}" ;;
  *) echo "appel inattendu : $*" >&2; exit 1 ;;
esac
FAUX
# À la place de sync.py, essayé par tests/sync.sh.
cat > bin/python3 <<'FAUX'
#!/usr/bin/env bash
mkdir -p "$2/.claude/skills/shared-essai"
cp "$(dirname "$1")/../skill" "$2/.claude/skills/shared-essai/SKILL.md"
FAUX
chmod +x bin/*
export PATH="$dossier/bin:$PATH" DEPOT="$dossier/depot.git" ETAT="$dossier/etat"
export GIT_CONFIG_GLOBAL="$dossier/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name Test
git config --global user.email test@example.com
git init -q --bare -b main depot.git
git init -q -b main travail
avance() { git -C travail commit -q --allow-empty -m "$1"; git -C travail push -q "$DEPOT" main; }
avance "départ"

echec() { echo "ÉCHEC : $1"; cat sortie; echo "-- appels"; cat etat/appels; exit 1; }
# Git Bash prendrait « branche:chemin » pour une liste de chemins Windows.
lit() { MSYS_NO_PATHCONV=1 git -C depot.git "$@"; }
tete() { git -C depot.git rev-parse "$1"; }
# publie <description> <appels attendus, COMMIT pour la tête de la branche>
publie() {
  : > etat/appels
  bash source/scripts/publish.sh > sortie 2>&1 || echec "$1"
  local attendu="${2//COMMIT/$(git -C depot.git rev-parse -q --verify sync/ai-tools || true)}"
  [ "$(cat etat/appels)" = "$attendu" ] || echec "$1 (appels attendus : $attendu)"
  echo "ok : $1"
}
url=https://github.com/test/projet/pull/7

publie "nouvelle PR, prête, avec fusion automatique" "create
merge $url COMMIT"
[ "$(tete sync/ai-tools^)" = "$(tete main)" ] || echec "branche mal placée"

avant="$(tete sync/ai-tools)"
publie "rien de nouveau : même commit, fusion toujours activée" "merge 7 COMMIT"
[ "$(tete sync/ai-tools)" = "$avant" ] || echec "commit repoussé pour rien"

echo "7 true" > etat/pr
publie "ancienne PR en brouillon : passée en Ready" "ready 7
merge 7 COMMIT"

avance "main avance"
publie "main a avancé : branche remise à jour" "merge 7 COMMIT"
[ "$(tete sync/ai-tools^)" = "$(tete main)" ] || echec "branche en retard sur main"

echo "version 2" > source/skill
publie "skill modifié : nouveau commit" "merge 7 COMMIT"
[ "$(lit show sync/ai-tools:.claude/skills/shared-essai/SKILL.md)" = "version 2" ] || echec "ancien contenu"

# Quelqu'un remplace le commit de la branche par un autre, avec un fichier en plus.
git clone -q -b sync/ai-tools depot.git intrus
echo "autre" > intrus/autre.txt
git -C intrus add autre.txt
git -C intrus commit -q --amend --no-edit
git -C intrus push -q --force origin sync/ai-tools
publie "fichier étranger dans la branche : retiré" "merge 7 COMMIT"
if lit cat-file -e sync/ai-tools:autre.txt 2> /dev/null; then echec "fichier étranger gardé"; fi

CONTROLES=0 publie "aucun contrôle obligatoire : PR laissée ouverte" ""
grep -q "::warning::.*à la main" sortie || echec "avertissement absent"
ECHEC_REGLES=1 publie "règles illisibles : PR laissée ouverte" ""
REFUS=1 publie "fusion automatique refusée : PR laissée ouverte" "merge 7 COMMIT"
grep -q "::warning::.*Allow auto-merge" sortie || echec "avertissement absent"

git -C travail fetch -q "$DEPOT" sync/ai-tools
git -C travail reset -q --hard FETCH_HEAD
git -C travail push -q "$DEPOT" main
rm etat/pr
publie "projet déjà à jour : aucune PR" ""

echo "test/absent" > source/config/projects.txt
DEPOT="$dossier/absent.git"
if bash source/scripts/publish.sh > sortie 2>&1; then echec "un dépôt inaccessible doit se voir"; fi
grep -q "::error::Échec pour test/absent" sortie || echec "erreur absente"
echo "ok : dépôt inaccessible signalé"

#!/usr/bin/env bash
# Essaie scripts/sync.py sur un projet temporaire, avec la configuration du dépôt puis avec tous les outils.
set -euo pipefail
racine="$(cd "$(dirname "$0")/.." && pwd)"
dossier="$(mktemp -d)"
trap 'rm -rf "$dossier"' EXIT
python="${PYTHON:-python3}"
cd "$dossier"
echec() { echo "ÉCHEC : $1"; find projet -type f | sort; exit 1; }

# Une copie du dépôt, pour changer les outils sans toucher au vrai réglage.
mkdir source projet
cp -r "$racine"/{agents,config,scripts,skills} source/
mkdir -p projet/.claude/skills/{shared-ancien,propre-au-projet}
echo "à garder" > projet/.claude/skills/propre-au-projet/SKILL.md

"$python" source/scripts/sync.py projet
for skill in "$racine"/skills/*/; do
  nom="shared-$(basename "$skill")"
  grep -qx "name: $nom" "projet/.claude/skills/$nom/SKILL.md" || echec "skill $nom"
done
for agent in "$racine"/agents/*.md; do
  nom="shared-$(basename "$agent" .md)"
  grep -qx "name: $nom" "projet/.claude/agents/$nom.md" || echec "agent $nom"
done
echo "ok : skills et agents copiés avec leur préfixe"
[ ! -e projet/.claude/skills/shared-ancien ] || echec "skill commun supprimé encore présent"
[ "$(cat projet/.claude/skills/propre-au-projet/SKILL.md)" = "à garder" ] || echec "skill du projet modifié"
echo "ok : anciens communs retirés, skills du projet gardés"
[ ! -e projet/.agents ] && [ ! -e projet/.codex ] || echec "outil inactif alimenté"
echo "ok : outils inactifs ignorés"

printf 'claude\ncodex\nantigravity\n' > source/config/tools.txt
"$python" source/scripts/sync.py projet
[ -f projet/.agents/skills/shared-prepare-pr/SKILL.md ] && [ -f projet/.codex/agents/shared-code-reviewer.toml ] \
  && [ -f projet/.agents/agents/shared-code-reviewer.md ] || echec "outils actifs non alimentés"
echo "ok : Codex et Antigravity alimentés quand ils sont actifs"

echo "inconnu" > source/config/tools.txt
if "$python" source/scripts/sync.py projet > sortie 2>&1 || ! grep -qF "tools.txt" sortie; then cat sortie; echec "outil inconnu accepté"; fi
echo "ok : refus, outil inconnu"

# publish.sh cherche ses fichiers ici : un déplacement ne doit pas le casser en silence.
for f in config/projects.txt scripts/sync.py; do [ -f "$racine/$f" ] && grep -qF "/$f" "$racine/scripts/publish.sh" || echec "publish.sh : $f"; done
bash -n "$racine/scripts/publish.sh"
echo "ok : chemins de publish.sh"

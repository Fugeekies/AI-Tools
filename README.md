# AI-Tools

Skills et agents génériques, écrits une fois et recopiés dans chaque projet au format des outils utilisés. Par défaut : Claude Code et GitHub Copilot.

- `skills/<nom>/SKILL.md` : en-tête limité à `name` et `description`, chacun sur une seule ligne.
- `agents/<nom>.md` : même en-tête, plus `read-only: true` si besoin.
- `config/projects.txt` : les dépôts à tenir à jour.
- `config/tools.txt` : les outils à alimenter (`claude`, `codex`, `antigravity`).
- `scripts/sync.py` : recopie le tout dans un projet, avec le préfixe `shared-`.
- `scripts/publish.sh` : lance `sync.py` sur chaque projet, ouvre une pull request et active sa fusion automatique.
- `templates/project/` : fichiers de départ d'un nouveau projet, selon la [structure commune](skills/organize-files/SKILL.md).

**Ce dépôt est public, avec son historique, ses PR et ses journaux d'Actions.** N'y mettre aucun secret ni donnée personnelle.

## Ce qui a sa place ici

Un skill ou un agent entre dans ce dépôt seulement s'il sert tel quel dans un nouveau projet sans rapport avec les autres. Il ne cite aucun projet, langage, chemin, langue ou commande : il les lit dans l'`AGENTS.md` du projet. Le reste demeure dans le dépôt concerné, même si deux projets se ressemblent.

Exception voulue : les formats communs à tous les projets, soit la feuille de route (`update-roadmap`) et la structure des dossiers (`organize-files`). Ces skills en sont la seule description.

## Mise en route

1. Créer un jeton GitHub « fine-grained » (Settings > Developer settings) :
   - dépôts : seulement ceux de `config/projects.txt` ;
   - droits : **Contents** et **Pull requests** en lecture et écriture, rien d'autre.
2. L'ajouter dans ce dépôt comme secret Actions `PROJECTS_TOKEN`.
3. Lancer « Publish to projects » dans l'onglet Actions.

Ensuite, chaque modification fusionnée dans `main` ouvre ou met à jour une pull request par projet. GitHub la fusionne seul quand les contrôles obligatoires du projet sont verts.

**La relecture se fait donc ici, avant de fusionner dans `main`** : il n'y en a pas d'autre avant que les agents IA des projets suivent le nouveau texte.

La PR reste ouverte, à fusionner à la main, si :

- un contrôle obligatoire échoue ;
- le projet n'a aucun contrôle obligatoire sur sa branche principale ;
- « Allow auto-merge » n'est pas coché dans ses réglages (**Settings > General**) ;
- sa branche principale a avancé entre-temps et ses règles exigent une PR à jour : relancer « Publish to projects ».

## Ajouter un projet

1. Ajouter `proprietaire/nom` à `config/projects.txt`.
2. Ajouter ce dépôt à la liste du jeton.
3. Dans ses réglages, cocher « Allow auto-merge » et rendre obligatoires les contrôles qui doivent bloquer.
4. Si le projet n'a pas d'`AGENTS.md`, y copier le contenu de `templates/project/`, dossiers cachés compris, et compléter les sections.

## Hooks Git

Les hooks de `.githooks/` sont copiés depuis [CI-Tools](https://github.com/Fugeekies/CI-Tools#hooks), à modifier là-bas. Ils cherchent les secrets et vérifient que les messages de commit suivent Conventional Commits. Après chaque clone : `git config core.hooksPath .githooks`. Il faut gitleaks sur le PC : `winget install -e --id Gitleaks.Gitleaks`.

## À savoir

- Les fichiers `shared-*` sont écrasés à chaque synchronisation : les modifier ici, jamais dans un projet.
- La branche `sync/ai-tools` est réécrite à chaque changement : ne pas y ajouter de commit.
- Les skills propres à un projet vont dans son dossier `.claude/skills`, sans le préfixe `shared-`. Si Codex ou Antigravity est actif, les mettre dans `.agents/skills` : ils sont recopiés vers `.claude/skills`.
- Copilot lit les skills de `.claude/skills`. Il lit les agents de `.claude/agents` dans VS Code ; sa ligne de commande et son agent cloud ne documentent que `.github/agents`.
- En lecture seule, Claude Code et Antigravity limitent les outils ; Codex reçoit seulement la consigne.
- En local : `python scripts/sync.py ../mon-projet`

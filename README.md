# AI-Tools

Skills et agents génériques, écrits une fois et recopiés pour Claude Code, Codex et Antigravity (le successeur de Gemini CLI pour les comptes personnels).

- `skills/<nom>/SKILL.md` : en-tête limité à `name` et `description`, chacun sur une seule ligne.
- `agents/<nom>.md` : même en-tête, plus `lecture-seule: true` si besoin.
- `projets.txt` : les dépôts à tenir à jour.
- `sync.py` : recopie le tout dans un projet, avec le préfixe `commun-`.
- `publier.sh` : lance `sync.py` sur chaque projet et ouvre une pull request en brouillon.
- `modele/` : `AGENTS.md` et `CLAUDE.md` de départ d'un nouveau projet.

**Ce dépôt est privé, mais ses skills et agents deviennent publics dès qu'ils sont copiés dans un projet public.** N'y mettre aucun secret.

## Ce qui a sa place ici

Un skill ou un agent entre dans ce dépôt seulement s'il sert tel quel dans un nouveau projet sans rapport avec les autres. Il ne cite aucun projet, langage, chemin, langue ou commande : il les lit dans l'`AGENTS.md` du projet. Le reste demeure dans le dépôt concerné, même si deux projets se ressemblent.

## Mise en route

1. Créer un jeton GitHub « fine-grained » (Settings > Developer settings) :
   - dépôts : seulement ceux de `projets.txt` ;
   - droits : **Contents** et **Pull requests** en lecture et écriture, rien d'autre.
2. L'ajouter dans ce dépôt comme secret Actions `PROJETS_TOKEN`.
3. Lancer « Publier vers les projets » dans l'onglet Actions.

Ensuite, chaque modification fusionnée dans `main` ouvre ou met à jour une pull request par projet. La passer en « Ready for review » lance la CI du projet.

## Ajouter un projet

1. Ajouter `proprietaire/nom` à `projets.txt`.
2. Ajouter ce dépôt à la liste du jeton.
3. Si le projet n'a pas d'`AGENTS.md`, y copier le contenu de `modele/` et compléter les sections.

## À savoir

- Les fichiers `commun-*` sont écrasés à chaque synchronisation : les modifier ici, jamais dans un projet.
- La branche `sync/ai-tools` est réécrite à chaque changement : ne pas y ajouter de commit.
- Les skills propres à un projet vont dans son dossier `.agents/skills`, sans le préfixe `commun-`.
- En lecture seule, Claude Code et Antigravity limitent les outils ; Codex reçoit seulement la consigne.
- En local : `python sync.py ../mon-projet`

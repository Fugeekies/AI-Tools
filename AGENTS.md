# Consignes d'AI-Tools

## Projet

Skills et agents génériques, recopiés dans chaque projet, et modèle de départ d'un nouveau projet. Le dépôt est public : aucun secret, aucune donnée personnelle, aucun nom de projet dans un skill.

## Commandes

```bash
bash tests/sync.sh                      # essais de la copie (Python 3 nécessaire)
bash tests/publish.sh                   # essais de la publication, avec une fausse commande gh
python3 scripts/sync.py ../mon-projet   # copie dans un projet local
```

## Organisation

- `skills/<nom>/SKILL.md` et `agents/<nom>.md` : ce qui est copié dans les projets, avec le préfixe `shared-`.
- `config/` : dépôts à tenir à jour (`projects.txt`) et outils à alimenter (`tools.txt`).
- `scripts/` : copie (`sync.py`) et ouverture et fusion automatique des PR (`publish.sh`).
- `templates/project/` : fichiers de départ d'un projet, selon la [structure commune](skills/organize-files/SKILL.md).

## Conventions

- Textes et commentaires en français, noms des skills et des dossiers en anglais.
- Un skill sert tel quel dans un projet sans rapport avec les autres : il lit le reste dans l'`AGENTS.md` du projet.
- Fusionner un changement de `skills/` ou `agents/` ouvre une PR dans chaque projet, qui se fusionne seule si la CI est verte : relire ici, c'est la seule relecture.
- Jamais de commit direct sur `main`. PR en brouillon, titre selon Conventional Commits, description en français.

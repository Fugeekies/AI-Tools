#!/usr/bin/env python3
"""Recopie les skills et agents communs dans un projet, pour les outils actifs de config/tools.txt.

Usage : python scripts/sync.py CHEMIN_DU_PROJET

Seuls les éléments préfixés par « shared- » sont remplacés ou supprimés.
Si Codex ou Antigravity est actif en plus de Claude, les skills propres au projet
(.agents/skills) sont aussi recopiés vers .claude/skills.
"""
import json
import shutil
import sys
from pathlib import Path

SOURCE = Path(__file__).resolve().parent.parent
PREFIXE = "shared-"
OUTILS = {"claude", "codex", "antigravity"}


def lire(fichier):
    """Sépare l'en-tête (lignes « clé: valeur ») et le corps d'un fichier Markdown."""
    texte = fichier.read_text(encoding="utf-8")
    morceaux = texte.split("---\n", 2)
    if len(morceaux) != 3 or morceaux[0].strip():
        sys.exit(f"{fichier} : en-tête --- manquant")
    entete = {}
    for ligne in morceaux[1].splitlines():
        cle, separateur, valeur = ligne.partition(":")
        if separateur:
            entete[cle.strip()] = valeur.strip()
    for cle in ("name", "description"):
        if not entete.get(cle):
            sys.exit(f"{fichier} : champ « {cle} » manquant")
    return entete, morceaux[2].strip() + "\n"


def lire_outils():
    """Lit les outils actifs : un nom par ligne, « # » pour désactiver."""
    lignes = (SOURCE / "config/tools.txt").read_text(encoding="utf-8").splitlines()
    actifs = {ligne.strip() for ligne in lignes if ligne.strip() and not ligne.strip().startswith("#")}
    if not actifs or actifs - OUTILS:
        sys.exit(f"tools.txt : indiquer au moins un outil parmi {', '.join(sorted(OUTILS))}")
    return actifs


def ecrire(fichier, contenu):
    fichier.parent.mkdir(parents=True, exist_ok=True)
    fichier.write_text(contenu, encoding="utf-8", newline="\n")


def nettoyer(dossier):
    for element in dossier.glob(PREFIXE + "*"):
        shutil.rmtree(element) if element.is_dir() else element.unlink()


def texte(valeur):
    return json.dumps(valeur, ensure_ascii=False)


def main():
    if len(sys.argv) != 2 or not Path(sys.argv[1]).is_dir():
        sys.exit(__doc__)
    projet = Path(sys.argv[1]).resolve()
    communs, claude = projet / ".agents/skills", projet / ".claude/skills"

    outils = lire_outils()
    # Codex et Antigravity lisent tous deux .agents/skills.
    cibles = [claude] if "claude" in outils else []
    if outils & {"codex", "antigravity"}:
        cibles.append(communs)

    # Tout est lu avant d'écrire : une erreur ne laisse pas un projet à moitié à jour.
    skills = [(d, *lire(d / "SKILL.md")) for d in sorted((SOURCE / "skills").iterdir()) if d.is_dir()]
    agents = [lire(f) for f in sorted((SOURCE / "agents").glob("*.md"))]

    for dossier in (communs, claude, projet / ".agents/agents", projet / ".claude/agents", projet / ".codex/agents"):
        nettoyer(dossier)

    for dossier, entete, corps in skills:
        nom = PREFIXE + dossier.name
        for cible in cibles:
            shutil.copytree(dossier, cible / nom)
            ecrire(cible / nom / "SKILL.md",
                   f"---\nname: {nom}\ndescription: {texte(entete['description'])}\n---\n\n{corps}")

    if len(cibles) == 2 and communs.is_dir():
        for dossier in communs.iterdir():
            if dossier.is_dir():
                shutil.copytree(dossier, claude / dossier.name, dirs_exist_ok=True)

    for entete, corps in agents:
        nom, description = PREFIXE + entete["name"], texte(entete["description"])
        lecture_seule = entete.get("read-only") == "true"
        base = f"---\nname: {nom}\ndescription: {description}\n"
        if "claude" in outils:
            ecrire(projet / f".claude/agents/{nom}.md",
                   base + ("tools: Read, Grep, Glob\n" if lecture_seule else "") + f"---\n\n{corps}")
        if "antigravity" in outils:
            ecrire(projet / f".agents/agents/{nom}.md",
                   base + ("tools:\n  - read_file\n  - send_message\n" if lecture_seule else "") + f"---\n\n{corps}")
        if "codex" in outils:
            ecrire(projet / f".codex/agents/{nom}.toml",
                   f"name = {texte(nom)}\ndescription = {description}\ndeveloper_instructions = {texte(corps)}\n")

    print(f"{len(skills)} skill(s) et {len(agents)} agent(s) communs copiés dans {projet} pour {', '.join(sorted(outils))}")


if __name__ == "__main__":
    main()

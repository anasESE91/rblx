# Remplacé (nom provisoire)

[![CI](https://github.com/anasESE91/rblx/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/anasESE91/rblx/actions/workflows/ci.yml)

Jeu Roblox d'horreur légère et de déduction, pour 4 à 8 joueurs. Une nuit dans un chalet, tes amis sont remplacés un par un, et la preuve est gelée dehors dans la neige.

**État** : squelette du projet. Le jeu n'est pas encore jouable.

- [Règles du jeu et MVP](docs/PRD.md)
- [Choix techniques](docs/ARCHITECTURE.md)
- [Méthode de travail et conventions](CLAUDE.md)

## Tester le jeu dans Roblox Studio

Aucun outil à installer à part [Roblox Studio](https://create.roblox.com).

1. Ouvrir la PR à tester, puis l'onglet **Checks** et la page **CI**.
2. En bas de la page, télécharger **Remplace** dans **Artifacts**, puis décompresser le fichier.
3. Ouvrir `Remplace.rbxl` avec Roblox Studio.
4. Lancer le test et suivre la liste écrite dans la PR.

## Développer

Installer [Rokit](https://github.com/rojo-rbx/rokit), puis les outils du projet :

```bash
rokit install
```

Construire le fichier à ouvrir dans Studio :

```bash
mkdir -p build && rojo build -o build/Remplace.rbxl
```

Lancer les tests :

```bash
lune run scripts/test
```

Les autres commandes sont dans [CLAUDE.md](CLAUDE.md).

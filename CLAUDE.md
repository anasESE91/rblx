# CLAUDE.md

Jeu Roblox « Remplacé » (nom provisoire) : horreur légère et déduction, 4 à 8 joueurs. Un joueur isolé est remplacé par un clone, et son corps gelé dans la neige sert de preuve.

- Règles du jeu et MVP : `docs/PRD.md`
- Choix techniques : `docs/ARCHITECTURE.md`

## Au début de chaque session

1. Relire ce fichier.
2. Relire le [tableau Trello](https://trello.com/b/Vp4qkCNM) (privé).
3. Reprendre la carte « En cours » s'il y en a une, sinon la première de « À faire ».

## Avancement

| Phase | État |
|---|---|
| 1. Cadrage | Validée |
| 2. Architecture | Validée |
| 3. GitHub | Validée |
| 4. Trello | Validée |
| 5. Développement | En cours, une carte à la fois |

À la fin de chaque phase : s'arrêter et attendre la validation de l'utilisateur.

## Règles de travail

- Une seule carte en cours à la fois.
- Une branche et une PR par carte : `feat/`, `fix/` ou `chore/`. Jamais de push direct sur `main`.
- Merger seulement après l'OK de l'utilisateur, puis passer la carte en « Terminé ».
- Ne rien ajouter qui n'est pas dans une carte. Les nouvelles idées vont dans Backlog.
- En cas de doute, demander au lieu d'inventer.
- Après 2 échecs sur le même bug, s'arrêter et expliquer la cause probable.
- Aucun secret dans le code. Le dépôt est **public** : pas d'information personnelle non plus.

### Cycle d'une carte

1. Passer la carte en « En cours » et annoncer le plan en quelques lignes.
2. Coder avec les tests, puis les lancer.
3. Ouvrir la PR, mettre son lien sur la carte, passer la carte en « En revue ».
4. Expliquer ce qui a été fait et comment le tester dans Studio, étape par étape.
5. Attendre l'OK, merger, passer la carte en « Terminé ».

## Commandes

Les versions des outils sont dans `rokit.toml`. La CI (`.github/workflows/ci.yml`) lance les mêmes contrôles à chaque PR.

```bash
lune run scripts/test                  # tests des règles
stylua --check src tests scripts       # mise en forme
selene src                             # erreurs courantes
lune run scripts/build-map             # génère la carte
mkdir -p build && rojo build -o build/Remplace.rbxl   # fichier à ouvrir dans Studio
```

Après une modification de `scripts/build-map.luau`, relancer la commande et commiter `assets/Map.rbxmx` : la CI vérifie que les deux correspondent.

Dans une session cloud :

- `rokit install` échoue. Télécharger les outils un par un depuis leur page GitHub Releases, aux versions de `rokit.toml`.
- `selene` refuse le certificat du proxy. La CI fait foi pour ce contrôle.

## Structure

```text
src/shared/          visible par les joueurs : réglages, textes, messages réseau, corps gelé
src/server/Domain/   règles pures, sans API Roblox, testées
src/server/Services/ lien entre les règles et Roblox
src/client/          interface et contrôles
tests/               tests de Domain/
scripts/             tests et génération de la carte
assets/              carte et modèles en .rbxmx
```

## Conventions de code

- `--!strict` en première ligne de chaque fichier de `src/`.
- Noms dans le code en anglais. Commentaires et documentation en français.
- Modules et services en `PascalCase`, variables et fonctions en `camelCase`.
- `Domain/` : pas de `game`, `workspace`, `Instance` ni horloge ou hasard directs. Tout passe en paramètre.
- Dans `Domain/`, `I18n/` et les dessins de tenues (`Outfit/`, sauf `OutfitModel` et `OutfitEffects`), `require("./Voisin")` seulement. Pas de fichier `init.luau`.
- Durées, distances et quantités dans `src/shared/Config.luau`, jamais en dur.
- Textes affichés dans `src/shared/I18n/`, en anglais et en français. Les écrans les lisent avec `TextController.get()`.
- Commits conventionnels, description en français : `feat: ajouter le vote d'exil`.

## Sécurité du jeu

- Le serveur décide de tout. Un message du client est une demande à vérifier : type, phase, distance, temps d'attente, fréquence.
- **Le rôle d'un joueur ne part jamais vers un autre client avant la fin de la partie** : ni message, ni attribut, ni équipe, ni étiquette, ni objet du `Workspace`, ni différence visible. Seule exception, voulue par l'utilisateur : la nuit, un rôdeur reçoit la liste des clones proches de lui (`NearbyClones`, envoyé par `CloneSightService`).
- Un corps gelé n'est envoyé qu'aux joueurs proches.
- L'identité vient du `Player` fourni par Roblox, jamais du contenu d'un message.
- Un robot suit les mêmes règles et les mêmes contrôles qu'un joueur : `PeopleService` réunit les deux. Il n'y a de robots que dans Studio, pour tester seul.

## Avec l'utilisateur

- Répondre en français, simplement.
- Donner les étapes de Studio une par une : c'est un outil nouveau dans ce projet.
- Claude ne peut pas ouvrir Roblox Studio. Ne jamais dire qu'un affichage ou une sensation de jeu a été vérifié.

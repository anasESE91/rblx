# Architecture : Remplacé (nom provisoire)

- **Version** : 1.3, mise à jour avec la boutique
- **Date** : 31 décembre 2026
- **Phase** : 2, architecture, terminée
- **Règles du jeu** : voir [PRD.md](PRD.md)

## 1. Vue d'ensemble

Le jeu tourne entièrement sur Roblox. Il n'y a ni site web, ni serveur à louer, ni base de données à installer.

```mermaid
flowchart LR
    A[Téléphone, PC ou console] -- demandes --> B[Serveur Roblox : 1 partie, 8 joueurs max]
    B -- ce que ce joueur a le droit de voir --> A
    B -- progression --> C[(DataStore Roblox)]
    D[Dépôt GitHub] -- Rojo --> E[Fichier Remplace.rbxl]
    E -- Roblox Studio --> B
```

**Principe central** : le serveur décide de tout. L'appareil du joueur affiche et envoie des demandes, il ne connaît jamais le rôle des autres.

## 2. Outils choisis

| Besoin | Choix | Pourquoi |
|---|---|---|
| Langage | **Luau**, en mode strict | Seul langage des scripts Roblox. Le mode strict repère des erreurs avant de jouer |
| Code vers Roblox | **Rojo** 7.8 | Transforme les fichiers du dépôt en fichier `.rbxl` à ouvrir dans Studio |
| Tests | **Lune** 0.11 | Lance les tests des règles sans ouvrir Roblox |
| Mise en forme | **StyLua** 2 | Style identique partout, sans débat |
| Erreurs courantes | **selene** 0.33 | Repère les variables inutilisées et les mauvais usages de Roblox |
| Vérification des types | **luau-lsp**, dans la CI | Contrôle les types avec les définitions Roblox |
| Versions des outils | **Rokit** (`rokit.toml`) | Mêmes versions pour tout le monde |
| Sauvegarde | **DataStoreService** | Intégré et gratuit |

**Écarté volontairement :**

- **Next.js, Spring Boot, PostgreSQL** : inutiles, Roblox fournit déjà les serveurs et le stockage.
- **Bibliothèques externes dans le jeu** : aucune pour le MVP. Moins de code inconnu, moins de failles.
- **Synchronisation en direct entre VS Code et Studio** : trop d'installations pour débuter. On pourra l'ajouter plus tard.

## 3. Organisation du code

```text
assets/              Carte et modèles, au format texte .rbxmx
docs/                PRD, architecture
scripts/             Lancement des tests, génération de la carte
src/
  shared/            Visible par les joueurs : réglages, textes, noms des messages réseau
    FrozenBody/      Modèle du corps gelé, le même en partie et dans l'aperçu de la boutique
    Outfit/          Tenues des joueurs et corps des rôdeurs, les mêmes en partie et dans l'aperçu. Un
                     fichier `…Look` par dessin, `OutfitPen` pour dessiner, `OutfitFit` pour suivre la
                     taille du corps, `OutfitEffects` pour la lumière et les particules
  server/
    Main.server.luau Démarre les services
    Domain/          Règles pures, sans Roblox : rôles, votes, victoire, expérience
    Services/        Lien entre les règles et Roblox
  client/
    Main.client.luau Démarre l'interface
    Controllers/     Réagit aux messages du serveur
    Ui/              Écrans
tests/               Tests des règles de Domain/
```

- **`Domain/` ne touche jamais à Roblox** : pas de `game`, `workspace` ni `Instance`. L'heure, le hasard et les réglages lui sont passés en paramètres. C'est ce qui permet de tester sans Studio.
- **Un module de `Domain/` n'appelle que ses voisins** avec `require("./Voisin")`, la forme qui marche à la fois dans Roblox et dans Lune.
- **Pas de fichier `init.luau`** : les chemins relatifs y sont interprétés différemment selon les outils.

| Service | Fonctionnalité du PRD | Rôle |
|---|---|---|
| `MatchService` | 1. Boucle de partie | Phases, minuteur, arrivées et départs |
| `SurvivalService` | 2. Survie | Feu, bois porté, générateur |
| `WoodService` | 2. Survie | Tas de bois présents dans la forêt |
| `ReplacementService` | 3. Remplacement | Tempête, attaque des clones, rôles secrets |
| `InvestigationService` | 4. Enquête | Corps gelés, avec la pose et la glace choisies par la victime |
| `VoteService` | 4. Enquête | Votes d'exil |
| `ResultService` | 1. Boucle de partie | Gagnant fixé à l'aube, histoire révélée à la fin |
| `ProwlerService` | 1 et 4 | Rôdeurs : apparence, place dehors, entrée du chalet interdite |
| `CloneSightService` | 3 et 4 | Dit à un rôdeur, et à lui seul, quels joueurs proches sont des clones |
| `ProgressionService` | 5. Progression | Expérience et gains en attente d'enregistrement |
| `LeaderboardService` | 5. Progression | Classement du salon : 10 meilleurs joueurs, par victoires |
| `OutfitService` | 4 et 5 | Tenue choisie ou de bûcheron, avec une couleur par joueur. La remet si Roblox la fait tomber |
| `CosmeticService` | 5. Progression | Lampe portée par chaque joueur, avec la couleur ou le décor choisi |
| `ShopService` | 5. Progression | Passes et packs achetés, vérifiés auprès de Roblox |
| `ProfileStore` | 5. Progression | Profils et classement : DataStore, ou mémoire dans Studio |
| `SurpriseService` | 2. Survie | Tire la surprise de la nuit et la lance, avec le bouton de test de Studio |
| `WeatherService` | Toutes | Jour ou nuit, écrit dans l'attribut `Weather` de `Lighting` |
| `PositionService` | Toutes | Position des joueurs, dedans ou dehors, et trajets entre le salon et le chalet |
| `MapLights` | 2. Survie | Lampes, fenêtres et lanternes de la carte : allumées la nuit, éteintes le jour |
| `MovementService` | Toutes | Refuse les déplacements impossibles d'un tricheur |
| `PeopleService` | Toutes | Joueurs et robots réunis, pour les règles communes |
| `BotService` | 1. Boucle de partie | Robots : ce qu'ils voient et ce qu'ils font. `BotBody` crée leur personnage, `BotWalker` les fait marcher |
| `NetService` | Toutes | Création des messages et filtrage des demandes |

## 4. Déroulement d'une partie

```mermaid
stateDiagram-v2
    [*] --> Salon
    Salon --> Intro : 4 joueurs prêts
    Intro --> Nuit
    Nuit --> Jour : nuits 1 et 2
    Jour --> Nuit : fin du vote
    Jour --> Aube : plus aucun humain
    Nuit --> Aube : nuit 3
    Nuit --> Aube : plus aucun humain
    Aube --> Resultat
    Resultat --> Salon
```

| Phase | Durée de départ |
|---|---|
| Intro | 15 s |
| Nuit (3 fois) | 140 s |
| Jour et vote (2 fois) | 60 s |
| Aube | 5 s |
| Résultat | 20 s |
| **Total** | **Environ 10 min** |

- Il y a deux journées, donc **deux votes d'exil** par partie. On vote depuis le chalet. Une égalité n'exile personne, et l'abstention compte comme un choix.
- Le feu baisse la nuit seulement, plus vite quand il y a plus de joueurs. On ramasse le bois la nuit, une bûche à la fois, ou deux avec le bonus « Gros bras ».
- **Le bois** a 24 places dans la forêt, tout autour du chalet, et 12 tas de 2 bûches à la fois. Un tas vide disparaît et un autre apparaît à plus de 45 studs de tous les joueurs. Ainsi les joueurs ne passent pas tous au même endroit, et un corps gelé n'est pas découvert tout de suite.
- Le générateur tombe en panne une fois par nuit, à un moment imprévisible. Jusqu'à la réparation, les lampes du chalet sont éteintes et le feu brûle plus vite. Au matin, il repart tout seul.
- **Une surprise** arrive chaque nuit, entre 20 et 95 secondes après son début : rafale, lampes éteintes ou feu qui faiblit. Elle ne change ni les distances de témoin et d'attaque, ni les durées. Une rafale ne se voit que dehors.
- Si le feu s'éteint, le chalet ne protège plus. On peut le rallumer avec du bois. Il doit brûler à l'aube.
- Un joueur est **isolé** s'il est exposé, sans témoin à moins de 35 studs, pendant 8 secondes. Un rôdeur n'est pas un témoin.
- **La tempête** prend un joueur isolé tant qu'il y a moins d'un clone pour 4 joueurs. Vingt secondes avant la fin de la nuit 1, s'il n'y a aucun clone, elle prend le joueur le plus exposé, même au chalet.
- **Un clone** attaque à 10 studs, la nuit, quand la cible et lui sont exposés et sans autre témoin à moins de 35 studs. Il attend 15 secondes après son remplacement, puis 35 secondes entre deux attaques. Il attaque d'un clic droit court sur le joueur, avec la touche F ou avec le bouton « Geler » sur téléphone : les trois envoient la même demande, vérifiée par le serveur. Le bouton ne s'allume que si l'attaque est possible d'après son écran (`AttackHint`, mêmes règles que `Domain/Attack`).
- **Un corps gelé** reste à l'endroit exact jusqu'à la fin de la partie. Un témoin proche ne le voit pas surgir : il le découvre après s'être éloigné une fois. Une victime prise au chalet devant les autres laisse son corps au dernier endroit où elle était dehors.
- **Un rôdeur** est un exilé, un retardataire ou un joueur revenu après avoir quitté. Il attaque comme un clone, ne vote pas, ne nourrit pas le feu et ne compte pas à l'aube. La nuit, il voit en bleu le pseudo des clones à moins de 35 studs, qu'il ne peut pas geler. Un retardataire arrivé pendant l'intro joue comme humain.
- **Le salon** est une pièce fermée, 200 studs au-dessus du chalet, cachée par le brouillard. On y attend entre deux parties. Pendant une partie, le serveur ramène au chalet toute personne qui s'y trouverait.
- Un joueur qui meurt ou tombe réapparaît au chalet et garde son rôle.
- Un joueur qui quitte ne compte plus. S'il reste moins de 2 joueurs, la partie s'arrête et tout le monde revient au salon.
- Toutes les durées sont dans `src/shared/Config.luau`.
- Quand 4 joueurs sont prêts, **tous les présents jouent**, même ceux qui n'ont pas appuyé sur « Prêt ».
- **À moins de 4**, la partie ne démarre pas, et l'écran du salon dit combien de joueurs manquent. La règle est dans `Domain/Lobby`.
- **Dans Studio seulement**, elle démarre dès que tous les présents sont prêts, et des robots la complètent jusqu'à 4. Elle s'arrête quand le dernier vrai joueur part.

### Robots

- Il n'y en a que dans Studio, pour tester une partie seul.
- Un robot est une `Person`, comme un joueur : un numéro, un nom et un personnage. Son numéro est négatif, à partir de -1001. Il n'a ni message, ni sauvegarde, ni achat.
- **Ses actions passent par les mêmes fonctions que celles des joueurs** (`WoodService.take`, `SurvivalService.feedFire` et `repair`, `ReplacementService.attack`, `VoteService.cast`), avec les mêmes contrôles de phase, de distance et de témoins.
- **Ses décisions** sont dans `Domain/BotBrain`, sans Roblox. Il ne sait que ce qu'un joueur saurait à sa place : les gens à moins de 60 studs, son propre rôle, et les corps gelés près desquels il est passé. Il reconnaît une victime 6 fois sur 10.
- **Son chemin** est calculé par `Domain/PathGrid` : la carte est découpée en carrés de 2 studs, et il contourne les arbres et les murs. Un second découpage ferme le chalet, pour les rôdeurs. On n'utilise pas le `PathfindingService` de Roblox, impossible à tester hors de Studio.

## 5. Modèle de données

### Pendant la partie, sur le serveur uniquement

| Donnée | Contenu |
|---|---|
| `Match` | identifiant, phase, numéro de nuit, heure de fin de phase, niveau du feu |
| `Participant` | `userId`, rôle (`human`, `clone`, `prowler`), heure du remplacement, temps passé seul, attente avant la prochaine attaque |
| `FrozenBody` | identifiant, `userId` de la victime, position, nuit |
| `Vote` | jour, votant, cible ou abstention |

Rien de tout cela n'est écrit dans un attribut, une équipe, une étiquette ou un objet du `Workspace` : ces éléments sont copiés chez tous les joueurs.

### Entre les parties, dans le DataStore

Magasin `PlayerProfile`, clé `u_<userId>` :

| Champ | Type | Rôle |
|---|---|---|
| `version` | nombre | Permet de faire évoluer le format |
| `xp` | nombre | Le niveau et les apparences débloquées en sont déduits |
| `gamesPlayed`, `winsHuman`, `winsClone` | nombres | Statistiques |
| `equipped` | texte | Lampe choisie |
| `pose`, `ice` | textes | Pose et glace choisies pour le corps gelé |
| `outfit` | texte | Tenue choisie |
| `recentMatches` | 5 identifiants max | Évite de compter deux fois la même partie |

Magasin ordonné `Wins`, clé `<userId>` : nombre de victoires, humain et clone confondus. Il est recopié depuis le profil à chaque arrivée et à chaque victoire, et sert seulement à trouver les 10 meilleurs joueurs. On classe par victoires et non par points, pour qu'un bonus payant ne fasse monter personne.

- **Points** : 50 par partie finie, 50 de plus en cas de victoire. Le bonus « Double points » double ce total.
- **Achats** : ils ne sont pas enregistrés ici. Roblox les garde, et le serveur les redemande à chaque connexion.
- **Écriture** : une fois en fin de partie, avec `UpdateAsync`, qui ajoute des points au lieu de remplacer la valeur. Deux serveurs ne peuvent donc pas effacer la progression l'un de l'autre.
- **Panne** : le joueur joue quand même. Ses gains attendent dans la mémoire du serveur, avec un nouvel essai toutes les 30 secondes, même après son départ, et jusqu'à l'arrêt du serveur.
- **Dans Studio** : une sauvegarde en mémoire remplace le DataStore. On peut tester sans publier le jeu et sans toucher aux vraies données.

## 6. API : messages entre joueur et serveur

Il n'y a pas d'API web. L'équivalent est une liste fermée de messages, définie dans `src/shared/Net.luau`.

**Du joueur vers le serveur (demandes)**

| Message | Contenu | Le serveur vérifie |
|---|---|---|
| `SetReady` | oui ou non | Phase salon ou écran de fin |
| `RequestFreeze` | cible | Rôle, nuit, les deux dehors, distance, aucun témoin proche, temps d'attente |
| `CastVote` | cible ou abstention | Jour, votant dans le chalet, cible valide, un seul vote |
| `EquipCosmetic` | identifiant | Apparence débloquée ou achetée |

`NetService` filtre toutes les demandes : il refuse d'abord celles qui dépassent la limite, puis celles qui sont mal formées. Le service concerné vérifie ensuite le reste. Dans Studio, chaque refus s'affiche dans la fenêtre Output.

Le bois et le générateur utilisent les `ProximityPrompt` de Roblox, compatibles avec le tactile. Le serveur revérifie la phase et la distance.

Le temps d'appui est compté par l'appareil du joueur, donc un tricheur peut le raccourcir. Pour le générateur, le serveur mesure depuis quand le joueur est sur place pendant la panne : 4 secondes, ou 2 avec le bonus « Boîte à outils », avec 1 seconde de marge pour le réseau.

**Du serveur vers le joueur**

| Message | Destinataire | Contenu |
|---|---|---|
| `MatchState` | Tous | Phase, numéro de nuit, heure de fin, joueurs prêts, joueurs manquants, robots à venir |
| `PrivateRole` | **Joueur concerné seulement** | Son rôle, et pour un clone l'heure de sa prochaine attaque |
| `NearbyClones` | **Un rôdeur seulement**, la nuit | Numéros des clones à moins de 35 studs de lui. Liste vide quand il n'y en a plus |
| `VoteState` | Tous | Qui peut être visé, qui a voté mais pas pour qui, puis le résultat sans dire si l'exilé était un clone |
| `Ranking` | Tous, au salon ou en fin de partie | Nom et nombre de victoires des 10 meilleurs joueurs |
| `MatchResult` | Tous, en fin de partie | Gagnant, qui a été remplacé et quand, qui a été exilé |
| `ProfileChanged` | Joueur concerné seulement | Expérience, niveau, points gagnés, lampe, pose, glace et tenue choisies, passes achetés, premier essai ou non |

Le niveau du feu est public. Il est écrit dans l'attribut `FireLevel` du `Workspace`, comme la panne dans `GeneratorBroken` et la surprise en cours dans `Surprise`, que Roblox copie chez tous les joueurs.

`PrivateRole`, `NearbyClones` et `ProfileChanged` sont déclarés privés : `NetService` refuse de les envoyer à tous les joueurs à la fois.

**Les achats passent par Roblox**, pas par nos messages. L'appareil ouvre la fenêtre d'achat, puis le serveur demande à Roblox si le joueur possède le pass.

**Les corps gelés ne passent pas par un message.** Le serveur copie le personnage de la victime, ce qui donne son apparence exacte sans requête web. Il place ensuite une copie dans le `PlayerGui` des joueurs proches, que Roblox n'envoie qu'à son propriétaire, et la retire quand ils s'éloignent.

## 7. Authentification

- Roblox connecte le joueur. Le jeu ne voit ni mot de passe, ni e-mail, ni âge.
- L'identité vient toujours du `Player` fourni par Roblox au serveur, jamais d'un identifiant envoyé dans un message.
- Il n'y a pas de rôle administrateur dans le MVP.

## 8. Sécurité

Un tricheur peut lire tout ce que son appareil reçoit et envoyer n'importe quel message.

| Menace | Protection |
|---|---|
| Lire qui est clone | Le rôle n'est envoyé qu'au joueur concerné, et aux rôdeurs proches la nuit. Un test vérifie que les messages publics ne le contiennent pas et ne changent pas avec le nombre d'humains |
| Voir les corps gelés à travers la carte | Le corps n'est pas dans le `Workspace` du serveur. Il est affiché seulement chez les joueurs proches, et la nuit le brouillard de la tempête cache son apparition |
| Deviner un remplacement par un détail | Même vitesse, mêmes animations et même apparence pour un clone et un humain. Ce qui change est sur l'écran et dans les oreilles du joueur concerné : son objectif secret, et le froid, qu'un clone ne ressent plus |
| Attaquer de loin ou voter deux fois | Tout est revérifié par le serveur |
| Inonder le serveur de messages | Limite par joueur et par type de message |
| Modifier sa progression | Aucun message ne permet d'envoyer de l'expérience |
| Annoncer un faux achat | L'annonce vient de l'appareil du joueur : elle ne donne rien. Le serveur demande la réponse à Roblox, 12 fois au plus |
| Se téléporter ou aller trop vite | `MovementService` suit chaque joueur 4 fois par seconde, et juste avant chaque action. Au-delà de 22 studs par seconde en moyenne, avec 2,5 secondes de blocage du réseau pardonnées, le joueur est ramené à sa dernière bonne place et ses actions sont refusées pendant 4 secondes. Les trajets décidés par le serveur passent tous par `PositionService`, qui le prévient |
| Fuite de secret, le dépôt étant public | Aucun secret nécessaire au MVP. Scan automatique dans la CI, secrets GitHub si besoin plus tard |

### Ce qu'un tricheur peut lire pendant la partie

Liste relue avec la carte 20. `tests/Confidentiality.spec.luau` refuse tout ajout qui n'y est pas.

| Élément visible par tous | Contenu | Trahit un rôle ? |
|---|---|---|
| Message `MatchState` | Phase, nuit, heure de fin, joueurs prêts, joueurs manquants, robots à venir | Non. Il ne part pas au moment d'un remplacement |
| Message `VoteState` | Joueurs à viser, qui a voté, nom de l'exilé | Non. Les cibles sont secrètes |
| Message `Ranking` | Meilleurs joueurs et leurs victoires | Non. Il n'est envoyé à tous qu'au salon ou à l'écran de fin, quand les rôles sont déjà révélés. Un joueur qui arrive en pleine partie reçoit celui d'avant la partie |
| Message `MatchResult` | Toute l'histoire | Oui, mais seulement à l'écran de fin |
| Attributs `FireLevel`, `GeneratorBroken`, `Weather` | État du monde | Non |
| Attribut `Surprise` | Surprise en cours | Non. Elle est tirée au sort sans regarder les rôles. Il reste vide jusqu'à ce qu'elle commence : on ne peut pas la lire à l'avance |
| Tas de bois `Wood1` à `Wood24` | Où il reste du bois | Non. Un tas bouge quand il est vide, quel que soit le rôle du joueur |
| Bûches portées `CarriedLog` | Joueur qui rapporte du bois. Plus d'une bûche : il a le bonus ou la tenue Yéti | Non. Humains et clones peuvent en porter autant |
| Apparence de rôdeur : contour `ProwlerLook` et chasseur de glace dans `Outfit` | Exilés et retardataires | Rôle public. La même, que l'exilé ait été humain ou clone, et quelle que soit sa tenue d'avant : ni sa tête, ni sa couleur n'y restent, et la lumière de l'arc ne dépend pas de son avantage |
| Tenue `Outfit`, attributs `PlayerColor`, `IsHeld` et `OutfitTransparency` | Tenue choisie au salon, et couleur donnée à l'arrivée, première libre | Non. Elle reste la même toute la partie, même si le joueur en choisit une autre, et rien n'y change au moment d'un remplacement. Le bras tendu d'une tenue avec un sceptre, sa lumière et ses particules en dépendent seulement. Un rôdeur la perd |
| Attribut `WornOutfit` du joueur | Nom de la tenue portée, d'où vient son avantage (`OutfitPerks`) | Non. La tenue se voit déjà, et il ne change qu'au salon |
| Lumière du bâton du Roi des glaces | La nuit, elle porte 2 fois plus loin qu'une lampe | Non. La même pour un humain et un clone. Un corps gelé et un rôdeur n'en ont pas |
| Lampe `BeltLamp` | Couleur ou décor choisi au salon | Non. Même lumière pour tous, et rien n'y change au moment d'un remplacement. Un rôdeur n'en a pas |
| Personnage du joueur | Position, apparence, animations | Non. Rien n'y change au moment d'un remplacement |
| Dossier `Bots` et attribut `BotId` | Personnages des robots et leur numéro | Non. Leur nom dit déjà que ce sont des robots. Leur rôle reste dans la mémoire du serveur, et rien ne change sur eux au moment d'un remplacement. Un robot devenu clone ne se trahit que par sa conduite, comme un joueur |

Un joueur proche reçoit aussi la copie du corps gelé, qui montre la victime : c'est la preuve prévue par le jeu. Une pose ou une glace achetée ne se voit que sur ce corps. À plus de 20 studs, toutes les glaces ont la même couleur : un achat n'aide pas à trouver le corps. Pour la même raison, un corps gelé perd la lumière et les particules de sa tenue, et ses cristaux ne brillent plus. Les achats d'un joueur ne sont envoyés qu'à lui.

Les sons sont joués par l'appareil du joueur, à partir de ce qu'il voit déjà : météo, feu, panne, corps et joueurs proches. Le serveur n'en crée aucun, donc un remplacement ne s'entend pas. Tant qu'un son n'a pas son numéro dans `Config.sounds`, le jeu prend un son que Roblox donne à chaque personnage : le vent d'une chute pour la tempête, un choc d'atterrissage ralenti pour le cœur, la panne et la découverte d'un corps. Le feu reste muet.

Le givre et le cœur qui bat (`ColdController`) préviennent un joueur seul dehors la nuit. Son appareil les calcule avec les positions qu'il a déjà, et n'envoie rien. Ils ne disent pas si la tempête va vraiment frapper : le nombre de clones reste secret.

Les silhouettes (`SilhouetteController`) n'existent que sur l'appareil du joueur qui les voit, et rien n'est envoyé. Un humain et un clone en voient autant. Elles ne montrent que des membres noirs, ou le corps d'un rôdeur, dont le rôle est déjà public : ni nom, ni couleur, ni tenue de quelqu'un, donc aucune fausse preuve.

Les demandes refusées ne reçoivent aucune réponse, pour ne rien apprendre à un tricheur.

**Vie privée** : on stocke seulement l'identifiant Roblox et des statistiques de jeu. Deux clés par joueur, son profil et sa ligne du classement, permettent de tout effacer sur demande.

**Chat** : on garde celui de Roblox, sans zone de texte libre à nous. Il n'y a donc rien à filtrer.

**Limites assumées** : on ne peut pas empêcher des amis de se parler en appel vocal. Un rôdeur sait qui est clone autour de lui, et peut donc le dire à ses amis, en appel ou dans le chat de Roblox. Pour limiter cela, la liste ne part que la nuit, pour les clones proches, et jamais pendant le vote.

## 9. Tests

| Niveau | Quoi | Qui |
|---|---|---|
| Automatique | Règles de `Domain/` : victoire, votes, choix de la victime, confidentialité, expérience, textes présents dans les deux langues | Claude et la CI, à chaque PR |
| Studio | Mode « Server & Clients » avec 4 joueurs simulés sur ton PC, en suivant une liste écrite dans la PR | Toi |
| Réel | Parties avec tes amis, y compris sur téléphone | Toi et tes amis |

Les tests automatiques ne couvrent pas l'affichage, la carte ni les sensations de jeu.

## 10. Intégration continue

Le fichier `.github/workflows/ci.yml` lance deux contrôles à chaque PR :

- `qualite` : StyLua, selene, luau-lsp, tests Lune, carte à jour, puis construction du `.rbxl`, joint au résultat.
- `securite` : scan des secrets dans tout l'historique avec gitleaks, et scan des dépendances ajoutées par la PR.

Les actions et les téléchargements directs sont fixés par empreinte, pour qu'une version modifiée en douce soit refusée. Dependabot propose les mises à jour des actions une fois par mois.

Le merge est bloqué en cas d'échec seulement si la protection de `main` est activée dans les réglages GitHub.

## 11. Comment tu testes une carte

1. Tu reçois `Remplace.rbxl` avec la PR.
2. Tu l'ouvres dans Roblox Studio.
3. Tu lances « Server & Clients » avec 4 joueurs.
4. Tu suis la liste de vérification et tu me dis OK ou ce qui ne va pas.

**Attention** : une modification faite dans Studio disparaît au fichier suivant. Pour garder un changement de la carte, exporte l'objet en `.rbxmx` et envoie-le-moi.

La publication se fait à la main depuis Studio. L'automatiser demanderait une clé secrète, donc on verra plus tard.

## 12. Performances et mobile

- Carte unique d'environ 300 studs, en formes simples, avec un chargement par zones (`StreamingEnabled`). `scripts/build-map.luau` la génère, et un test vérifie que le bois est réparti tout autour du chalet, que les chemins serpentent et qu'il n'y a pas de coin fermé.
- Boutons assez grands pour le pouce, aucune action réservée au clavier.
- La caméra est celle de Roblox, avec un dézoom limité à 16 studs. `CameraController` rend transparentes les branches qui cachent le joueur, sur son écran seulement, et tourne la vue devant lui après un trajet décidé par le serveur.
- Zoomer à fond, la touche V ou le bouton « Vue » passent à la première personne. Roblox cache alors le personnage et sa tenue, et bloque la souris au centre : un panneau ouvert (`Theme.createPanel`) et le bouton de vote la libèrent. Pour les autres boutons, il faut revenir à la vue de dos.
- Textes dans `src/shared/I18n/`, en anglais et en français, un fichier par langue. La langue vient de `Player.LocaleId`, celle du compte Roblox. L'anglais sert de secours. Un test échoue si un texte manque dans une langue.

## 13. Décisions validées

| # | Question | Décision |
|---|---|---|
| D1 | Que fait un joueur qui arrive en pleine partie ? Attendre jusqu'à 10 minutes le ferait partir. | Il joue tout de suite comme **rôdeur**, dehors. Ce rôle existe déjà et ne compte pas à l'aube |
| D2 | Les clones se connaissent-ils entre eux ? | **Non.** Attaquer un autre clone ne fait rien, à part consommer le temps d'attente. La paranoïa touche aussi les clones |

## 14. Vérifié et à vérifier

**Testé le 31 décembre 2026 sur un prototype jetable** : génération d'une carte simple, tests des règles avec Lune, construction d'un `.rbxl` contenant scripts et carte.

**Confirmé dans Studio par l'utilisateur, avec la carte 01** : l'ouverture du fichier et le corps gelé.

**À vérifier :**

- les surprises de la carte 54 : pendant une rafale, on doit encore se voir soi-même, et la nuit sans lampes doit rester jouable sur un téléphone ;
- les silhouettes de la carte 53 : leur contour (`Highlight`) doit se voir à travers le brouillard, d'après [un message du forum de Roblox](https://devforum.roblox.com/t/outline-effect-through-fog/1811462) et non la documentation ;
- les `require("./...")` dans Studio ;
- les poses des corps gelés, sur les personnages récents de Roblox (`AnimationConstraint`) comme sur les anciens (`Motor6D`) ;
- le temps d'affichage du corps, avec le panneau de test, puis sur un vrai téléphone (carte 26).

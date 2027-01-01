# PRD : Remplacé (nom provisoire)

- **Version** : 1.9, du 1er janvier 2027 : des robots complètent les parties à moins de 4 joueurs
- **Date** : 31 décembre 2026
- **Phase** : 1, cadrage, terminée

> Les durées et les nombres sont des valeurs de départ, à régler pendant les tests.

**Choix validés** : public dès 9 ans, corps gelé comme preuve, joueur exilé qui devient rôdeur, ambiance flippante et drôle, jeu en anglais et en français, « Remplacé » comme nom provisoire.

## 1. Le jeu en une phrase

Une nuit dans un chalet, tes amis sont remplacés un par un, et la preuve est gelée dehors dans la neige.

## 2. Problème

- Dans la plupart des jeux d'imposteur, le méchant est tiré au sort au début. Les innocents attendent et parlent, et les joueurs éliminés regardent les autres jouer.
- Ces jeux reposent sur la discussion. Or, sur Roblox, le chat demande une vérification d'âge et ne marche qu'entre tranches d'âge proches. Une partie des joueurs d'un même serveur ne peut donc pas se parler.

**Notre réponse** : personne n'est méchant au départ, on le devient en cours de partie. La preuve se voit au lieu de se discuter, et personne ne finit simple spectateur.

## 3. Cible

- **Principale** : groupes de 2 à 5 amis, 9 à 17 ans, qui aiment l'horreur légère et les jeux d'imposteur.
- **Secondaire** : joueurs seuls qui rejoignent un serveur public.
- **Au lancement** : surtout des joueurs de 16 ans et plus. Roblox n'ouvre un jeu aux 9-15 ans qu'après une évaluation avec de vrais joueurs. Le jeu doit donc plaire aussi aux plus âgés.
- **Appareils** : téléphone d'abord, puis PC et console.
- **Classification visée** : accessible dès 9 ans. Pas de sang : les victimes sont prises dans la glace.
- **Langues** : anglais et français dès le MVP. Aucun texte n'est écrit en dur dans le code.
- **Ambiance** : flippante et drôle. La tempête et l'isolement font peur, les poses gelées et les votes ratés font rire.

## 4. Concurrence

| Jeu | Ce qu'il fait | Différence avec nous |
|---|---|---|
| **Deceive** (Roblox, septembre 2026, alpha) | Horreur et déduction dans un asile, jusqu'à 7 joueurs. Un infecté caché dès le début se transforme et chasse. Environ 2 000 à 3 000 joueurs simultanés, 92 à 94 % d'avis positifs. | **Concurrent direct.** Chez nous, on devient clone en cours de partie et le corps gelé sert de preuve. |
| **Clone Infection** (Roblox) | Les infectés deviennent des copies de l'avatar du premier infecté. | Jeu de poursuite, sans déduction. |
| **The Pretender** (Roblox) | Des démons se font passer pour des membres de la famille. | Pas de preuve physique liée à l'avatar des joueurs, d'après sa description. |
| **Murder Mystery 2** (Roblox) | Un meurtrier caché, manches très courtes. | Rôles fixes, peu d'enquête. |
| **Among Us, Deceit 2** (hors Roblox) | Références du genre. | Rôles attribués au départ. |

Les chiffres viennent de sites de statistiques externes qui se contredisent. Aucun de ces jeux n'a encore été testé par nous : jouer à Deceive fait partie du cadrage.

## 5. Règles d'une partie

- 4 à 8 joueurs, environ 10 minutes, 3 nuits séparées par de courtes journées.
- **À moins de 4 joueurs**, des robots complètent la partie jusqu'à 6. Leur nom commence par « Bot ». Ils rapportent du bois, réparent, votent, et peuvent être remplacés, attaquer et être exilés, avec les mêmes règles que les joueurs. Une partie avec des robots rapporte 2 fois moins de points.
- **La nuit**, il faut sortir chercher du bois et réparer le générateur. Les tâches sont éloignées, donc le groupe doit se séparer.
- **Le remplacement** : un joueur isolé dehors peut être pris par la tempête. Son corps reste gelé dans la neige et il rejoue aussitôt comme clone, avec la même apparence. Lui seul le sait.
- **Le froid** : un joueur seul dehors la nuit voit du givre avancer sur son écran et entend son cœur accélérer, pendant 8 secondes. Ensuite, la tempête peut le prendre. Revenir près de quelqu'un ou au chaud arrête tout.
- **Les silhouettes** : la nuit, un joueur seul dehors croit parfois voir quelqu'un au bord du brouillard. La forme est noire, sans nom ni couleur, et s'efface quand il s'approche. Lui seul la voit. S'il y a un vrai rôdeur dehors, elle lui ressemble une fois sur deux.
- **Une surprise par nuit**, la même pour tous, à un moment imprévisible. Jamais la même deux nuits de suite :
  - **Rafale** : pendant 15 secondes, on ne voit presque plus rien dehors, même pas la lumière du chalet.
  - **Lampes éteintes** : pendant 15 secondes, seul le feu éclaire.
  - **Feu qui faiblit** : il perd d'un coup l'équivalent de deux à trois bûches, sans jamais s'éteindre à cause de cela.
- **La tenue** : chacun garde le visage de son avatar et porte une tenue de bûcheron, ou une tenue de la boutique, avec une couleur que personne d'autre n'a. On reconnaît ainsi un corps gelé d'un coup d'œil.
- Un premier clone existe au plus tard à la fin de la nuit 1, pour éviter une partie sans menace.
- **Un clone** peut geler un humain s'il est seul avec lui dehors, avec un temps d'attente entre deux attaques.
- **Les clones ne se connaissent pas entre eux.** Attaquer un autre clone ne fait rien, à part consommer le temps d'attente.
- **Un joueur qui arrive en pleine partie** joue tout de suite comme rôdeur.
- **Le jour**, le groupe peut voter une fois pour exiler quelqu'un. L'exilé devient un rôdeur : il reste dehors, peut attaquer les joueurs isolés, et ne compte plus à l'aube. Il prend l'apparence d'un chasseur squelette de glace, la même pour tous les rôdeurs : elle ne dit pas qui il était.
- **À l'aube de la troisième nuit**, les humains gagnent si le feu brûle encore et s'ils sont plus nombreux que les clones. Sinon, les clones gagnent.

## 6. Parcours utilisateur

1. Le joueur voit la miniature : un ami à côté de lui, et le même ami gelé dans la neige.
2. Il arrive dans le salon d'attente et comprend le but en moins de 10 secondes, sans long texte. S'il veut en savoir plus, cinq panneaux avec une petite scène en 3D expliquent les règles.
3. La partie démarre dès que 4 joueurs sont prêts : tout le monde part au chalet. À moins de 4, elle démarre quand tous les présents sont prêts, avec des robots.
4. Première nuit : il reçoit une tâche claire et sort.
5. Soit il revient humain et observe les autres, soit il est remplacé et reçoit son objectif secret.
6. Quelqu'un trouve un corps gelé. Les soupçons montent, puis le vote a lieu.
7. À l'aube, l'écran de fin montre qui était clone et à quel moment chacun a été remplacé.
8. Il gagne de l'expérience et relance une partie en un bouton.

## 7. MVP : 5 fonctionnalités

| # | Fonctionnalité | Terminé quand |
|---|---|---|
| 1 | **Boucle de partie** : salon, 3 nuits, fin, relance | Une partie complète à 4 joueurs se joue sans intervention, même si un joueur quitte |
| 2 | **Survie** : feu, bois, générateur | Le feu baisse avec le temps et les tâches obligent à se séparer |
| 3 | **Remplacement** : passage d'humain à clone | Seul le joueur concerné est informé, et aucun autre client ne reçoit cette information |
| 4 | **Enquête** : corps gelés et vote d'exil | Le corps a l'apparence exacte du joueur remplacé, et le vote fonctionne sans chat |
| 5 | **Progression** : expérience, niveau, quelques apparences à débloquer ou à acheter | La progression et les achats sont retrouvés après déconnexion |

**Contraintes pour toutes les fonctionnalités** :

- jouable au tactile ;
- règles décidées par le serveur ;
- textes en anglais et en français ;
- 1 seule carte, le chalet, faite de formes simples et sans modélisation 3D avancée.

### Boutique

La boutique vend des apparences et trois bonus. Depuis le 1er janvier 2027, payer peut donc donner un avantage. Il est limité : en partie, un bonus aide surtout le groupe, et il marche pareil pour un humain et un clone. Aucun n'aide à geler, à voter ou à échapper à la tempête.

| Objet | Contenu | Prix de départ |
|---|---|---|
| Poses gelées | Statue, danse, chute : la pose que prend ton corps gelé | 99 Robux |
| Glaces spéciales | Dorée, arc-en-ciel, pastèque | 99 Robux |
| Lampes rares | Flammes, étoiles, citrouille | 49 Robux |
| Pack Hiver | Les poses, les glaces et les lampes ensemble | 179 Robux |
| Tenues Trappeur et Explorateur polaire | Chacune s'achète à part | 99 Robux |
| Tenues Pingouin et Bonhomme de neige | Chacune s'achète à part | 149 Robux |
| Tenue Yéti | | 199 Robux |
| Tenue Roi des glaces | | 249 Robux |
| Bonus Gros bras | Porter 2 bûches à la fois au lieu d'une | 99 Robux |
| Bonus Boîte à outils | Réparer le générateur en 2 secondes au lieu de 4 | 99 Robux |
| Bonus Double points | 2 fois plus de points à la fin de chaque partie | 149 Robux |
| Serveur privé entre amis | Réglage de Roblox | 100 Robux par mois |

Avant d'acheter, le joueur voit la tenue, la pose ou la glace sur son propre avatar. Cet aperçu n'est visible que par lui.

Chaque tenue garde des éléments à la couleur du joueur, comme l'écharpe ou la ceinture : deux joueurs qui portent la même restent faciles à distinguer. Une tenue se change seulement avant la partie, pour qu'un clone ressemble toujours à son corps gelé.

Chaque tenue payante donne aussi un petit avantage, seulement quand elle est portée :

| Tenue | Avantage |
|---|---|
| Trappeur | Prendre une bûche en 0,4 seconde au lieu de 0,8 |
| Explorateur polaire | La nuit, une boussole montre le tas de bois le plus proche |
| Pingouin | 25 % de points en plus à la fin de chaque partie, cumulés avec Double points |
| Bonhomme de neige | Ses bûches donnent 25 % de feu en plus |
| Yéti | Porter une bûche de plus, cumulée avec Gros bras |
| Roi des glaces | La nuit, son bâton éclaire 2 fois plus loin qu'une lampe, pour lui et ses voisins |

Les objets se vendent avec les [passes de Roblox](https://create.roblox.com/docs/production/monetization/passes) : on paie une fois et on garde.

## 8. Hors périmètre du MVP

- Payer pour être clone, survivre ou voter deux fois
- Coffres payants au contenu tiré au hasard
- Autres cartes, événements et rôles spéciaux
- Chat vocal de proximité
- Clans et échanges
- Portage hors Roblox

Ces idées iront dans la liste Backlog avec le label « plus tard ».

## 9. Risques

| Risque | Gravité | Réponse |
|---|---|---|
| Deceive occupe déjà le créneau | Forte | Tout miser sur le corps gelé, visible dès la miniature |
| Serveurs vides au lancement | Forte | Des robots complètent la partie à moins de 4 joueurs. Parties courtes, invitations d'amis, lancement groupé avec des testeurs |
| Peu de raisons de revenir le lendemain | Forte | Progression dans le MVP, puis nouvelles cartes si le test est bon |
| Des amis en appel vocal se disent qui est clone | Moyenne | Récompenser la victoire du clone. Impossible à bloquer totalement |
| Règles trop compliquées pour les plus jeunes | Moyenne | Un seul objectif affiché à la fois, test avec de vrais joueurs |
| Rester groupé devient la stratégie parfaite | Moyenne | Tâches simultanées et éloignées, le feu punit l'inaction |
| Le concept est copié rapidement | Moyenne | Sortir vite un MVP soigné, puis mettre à jour souvent |
| Accès aux moins de 16 ans refusé ou retardé, alors que c'est le cœur de la cible | Forte | Vérifier l'éligibilité du compte avant de développer, prévoir les frais de publication (section 11) et réussir d'abord le lancement auprès des 16 ans et plus |

## 10. Comment on saura si ça marche

Avant d'ajouter du contenu, on fait 10 parties avec de vrais joueurs :

- Les testeurs comprennent le but sans explication orale.
- Au moins la moitié des testeurs relancent une partie d'eux-mêmes.
- Les humains gagnent entre 40 et 60 % des parties.

Après la sortie, on suit les signaux que Roblox utilise pour recommander un jeu : clics menant à une partie, départs dès la première session, jours de jeu par joueur et jeu entre amis. Les objectifs chiffrés seront fixés avec les premières données réelles.

Ces deux seuils sont des repères de départ, pas des statistiques Roblox. Dix parties donnent une tendance, pas une preuve.

Si le test échoue, on change les règles avant d'écrire plus de code.

## 11. Budget

| Poste | Quand | Coût estimé |
|---|---|---|
| Roblox Studio, dépôt GitHub public, CI, Trello | Pendant le développement | 0 € |
| Frais de publication pour les moins de 16 ans : 1 000 Robux par jeu | À la sortie | Environ 12 à 15 € |
| Publicité Roblox, facultative | Après des tests réussis | Environ 35 €, soit 5 $ par jour pendant 7 jours |

**Minimum : environ 15 €. Confortable : environ 50 €.**

- Les frais de 1 000 Robux sont annoncés comme remboursables, en Robux, environ 3 mois plus tard, sauf si le jeu est sanctionné par la modération.
- L'autre option est l'abonnement Roblox Plus (4,99 $ par mois), à garder au moins 2 mois de suite avant de publier. Les frais uniques sont plus simples.
- Publier seulement pour les 16 ans et plus est gratuit.
- Les prix en euros viennent de sites externes : vérifier le montant affiché par Roblox avant de payer.

## 12. Sources

- [Deceive sur Roblox](https://www.roblox.com/games/107432910600267/Deceive)
- Statistiques de Deceive : [Rival Ducks](https://rivalducks.com/apps/radar/games/10765739841-deceive), [Routility](https://routility.io/games/10765739841), [Bloxarchive](https://bloxarchive.com/deceive-codes)
- [Vérification d'âge pour le chat](https://about.roblox.com/newsroom/2025/11/roblox-requires-age-checks-limits-minor-and-adult-chat)
- [Publication pour les moins de 16 ans](https://create.roblox.com/docs/production/publishing/kids-and-select)
- [Frais de publication, annonce Roblox](https://devforum.roblox.com/t/alternate-publishing-requirements-for-roblox-kids-and-select/4630944)
- [Prix de Roblox Plus](https://about.roblox.com/newsroom/2026/04/introducing-roblox-plus-subscription)
- [Budget minimum des publicités](https://create.roblox.com/docs/cloud/guides/advertising)
- Prix des Robux en euros : [CoinGate](https://coingate.com/fr/gift-cards/articles/article/robux-prices-how-much-is-robux-in-dollars-euros-and-more), [Rewardly](https://rewardly.gg/blog/roblox-plus-worth-it)
- [Signaux de recommandation Roblox](https://create.roblox.com/docs/discovery)

Ces pages ont été consultées à travers des résultats de recherche, pas lues en entier.

--!strict
-- Réglages du jeu. Ce fichier est visible par les joueurs : ne rien y mettre de secret.

-- Boutique : des apparences et des bonus. `passId` est le numéro du pass sur Roblox, 0 tant qu'il
-- n'est pas en vente. `kind` est le champ du profil où ranger le choix, ou "perk" pour un bonus.
local passes: { [string]: { passId: number, kind: string, items: { string } } } = {
	poses = { passId = 2136009922, kind = "pose", items = { "statue", "dance", "fall" } },
	ices = { passId = 2136363028, kind = "ice", items = { "gold", "rainbow", "watermelon" } },
	lamps = { passId = 2136518719, kind = "equipped", items = { "flame", "stars", "pumpkin" } },
	-- Chaque tenue s'achète à part.
	trapper = { passId = 2135936036, kind = "outfit", items = { "trapper" } },
	explorer = { passId = 2136446325, kind = "outfit", items = { "explorer" } },
	penguin = { passId = 2136005982, kind = "outfit", items = { "penguin" } },
	snowman = { passId = 2136283651, kind = "outfit", items = { "snowman" } },
	yeti = { passId = 2136309156, kind = "outfit", items = { "yeti" } },
	iceKing = { passId = 2136157840, kind = "outfit", items = { "iceKing" } },
	-- Un bonus sert dès l'achat : il n'y a rien à choisir.
	strongArms = { passId = 2136546573, kind = "perk", items = {} },
	toolbox = { passId = 2136165606, kind = "perk", items = {} },
	doublePoints = { passId = 2136363034, kind = "perk", items = {} },
}
-- Un pack est un pass de plus, qui donne tous ceux de sa liste.
local packs: { [string]: { passId: number, passes: { string } } } = {
	winter = { passId = 2136107740, passes = { "poses", "ices", "lamps" } },
}
-- Choix gratuits, par sorte : une pose tirée au sort à chaque fois, la glace normale et la tenue de
-- bûcheron. Pour les lampes, ce sont celles de `cosmetics`.
local free: { [string]: string } = { pose = "random", ice = "plain", outfit = "lumberjack" }

-- Avantage d'une tenue payante, tant qu'elle est portée. Aucun n'aide à geler, à voter ou à échapper
-- à la tempête.
export type OutfitPerk = {
	-- Temps d'appui pour prendre du bois.
	woodHoldFactor: number?,
	-- Boussole vers le tas de bois le plus proche.
	hasCompass: boolean?,
	-- Points de fin de partie.
	xpFactor: number?,
	-- Ce que chaque bûche donne au feu.
	logFactor: number?,
	-- Bûches portées en plus, avec ou sans le bonus « Gros bras ».
	extraLogs: number?,
	-- La nuit, portée de la lumière du bâton par rapport à celle d'une lampe.
	lightFactor: number?,
}
local outfitPerks: { [string]: OutfitPerk } = {
	trapper = { woodHoldFactor = 0.5 },
	explorer = { hasCompass = true },
	penguin = { xpFactor = 1.25 },
	snowman = { logFactor = 1.25 },
	yeti = { extraLogs = 1 },
	iceKing = { lightFactor = 2 },
}

-- Durée de chaque surprise de la nuit, en secondes. Le feu, lui, faiblit d'un coup.
local surpriseSeconds: { [string]: number } = { gust = 15, lampsOut = 15, fireDip = 5 }

-- Petites particules autour d'une tenue.
export type Particles = {
	color: string,
	size: number,
	rate: number,
	seconds: number,
	speed: number,
	rise: number,
	glow: number,
}

local Config = {
	players = {
		min = 4,
		max = 8,
	},
	-- Robots qui complètent une partie jusqu'à `players.min`, dans Studio seulement.
	bots = {
		-- Niveau du feu au-dessus duquel ils se reposent, et en dessous duquel ils repartent.
		restAbove = 65,
		workBelow = 45,
		-- Ils choisissent un tas de bois parmi les plus proches.
		pileChoices = 4,
		-- Distance à laquelle ils voient les gens, à peu près comme un joueur dans la tempête.
		sightDistance = 60,
		-- Part des prudents, qui rentrent après ce temps passé seuls dehors. Ils restent au chaud
		-- pendant `calmSeconds`.
		carefulShare = 0.5,
		nervousSeconds = 6,
		calmSeconds = 10,
		-- Chances de reconnaître un corps gelé, et de s'abstenir sans soupçon.
		noticeShare = 0.6,
		abstainShare = 0.75,
		-- Pause après une bûche rapportée, entre les deux.
		pauseShortest = 2,
		pauseLongest = 9,
		-- Temps avant d'aller réparer, pour laisser faire les joueurs.
		repairAfter = 8,
		-- Hésitation avant de geler quelqu'un, entre les deux.
		hesitateShortest = 0.6,
		hesitateLongest = 2.5,
		-- Moment du vote, en secondes après le début du jour.
		voteEarliest = 12,
		voteLatest = 48,
		-- Distance à laquelle ils peuvent agir sur un objet.
		reach = 7,
		-- Temps entre deux décisions, et entre deux pas.
		thinkSeconds = 0.5,
		walkSeconds = 0.15,
		-- Chemins : côté d'un carré, et largeur laissée autour d'un obstacle.
		cellSize = 2,
		margin = 1.6,
	},
	-- Durées en secondes.
	match = {
		nights = 3,
		introSeconds = 15,
		nightSeconds = 140,
		daySeconds = 60,
		dawnSeconds = 5,
		resultSeconds = 20,
		-- En dessous de ce nombre de joueurs, la partie en cours s'arrête.
		abortBelow = 2,
		-- Temps entre deux contrôles du minuteur.
		checkSeconds = 0.25,
	},
	-- Distances en studs. La nuit, le brouillard cache l'apparition des corps gelés.
	weather = {
		transitionSeconds = 8,
		nightViewDistance = 35,
		dayViewDistance = 140,
		-- La lumière du chalet s'affiche au-delà de cette distance.
		beaconFrom = 30,
	},
	-- Caméra, distances en studs. Le dézoom maximum est dans default.project.json.
	camera = {
		-- Un déplacement plus long en une image est un trajet décidé par le serveur.
		turnAfter = 40,
		-- Largeur dégagée entre la caméra et le joueur.
		clearWidth = 3,
		branchTransparency = 0.85,
		fadeSeconds = 0.2,
		-- Recul en quittant la première personne. Moins que `CameraMaxZoomDistance`, réglé dans
		-- `default.project.json`.
		behindDistance = 12,
		-- Temps laissé à Roblox pour déplacer la caméra quand le joueur change de vue.
		switchSeconds = 0.1,
	},
	-- Le feu baisse la nuit : `burnPerSecond` + `burnPerPlayer` fois le nombre de joueurs.
	fire = {
		max = 100,
		-- En dessous, l'objectif affiché devient « rapporter du bois ».
		low = 40,
		perLog = 12,
		burnPerSecond = 0.4,
		burnPerPlayer = 0.2,
		-- Pendant une panne du générateur, le feu brûle plus vite.
		breakdownFactor = 1.5,
		updateSeconds = 1,
	},
	-- Une couleur par joueur, portée par sa tenue. Elles restent faciles à distinguer à travers la glace.
	outfit = {
		colors = {
			"c8201c",
			"2050b0",
			"e7be16",
			"3aa040",
			"bac6d1",
			"8a3fc8",
			"26282e",
			"ff5fae",
		},
		-- Un joueur sans tenue est habillé après ce temps, sans attendre Roblox davantage.
		waitSeconds = 3,
		checkSeconds = 0.5,
		-- Animation de Roblox pour tenir un objet, bras droit tendu.
		holdAnimation = "rbxassetid://507768375",
		-- Effets d'une tenue, légers pour les téléphones. `rate` : particules par seconde. `rise` :
		-- vers le haut, ou vers le bas si elle est négative.
		magic = {
			-- Lumière du bâton au salon et le jour. La nuit, `outfitPerks.iceKing` la fait porter plus loin.
			lightRange = 7,
			lightBrightness = 0.7,
			particles = {
				color = "6fdcff",
				size = 0.2,
				rate = 6,
				seconds = 1.2,
				speed = 0.8,
				rise = 0.8,
				glow = 0.8,
			},
		},
		snow = {
			color = "e6f2ff",
			size = 0.14,
			rate = 6,
			seconds = 2.2,
			speed = 0.9,
			rise = -1,
			glow = 0.3,
		},
		-- Souffle du rôdeur.
		mist = {
			color = "bfe4f2",
			size = 1.1,
			rate = 5,
			seconds = 1.3,
			speed = 1.2,
			rise = 0.6,
			glow = 0.2,
		},
	},
	outfitPerks = outfitPerks,
	-- Bois : `places` possibles dans la forêt, dont `piles` avec du bois. Un tas vide laisse sa place
	-- à un autre, à plus de `appearBeyond` studs des joueurs : personne ne le voit surgir.
	wood = {
		places = 24,
		piles = 12,
		logsPerPile = 2,
		appearBeyond = 45,
		-- Bûches portées en même temps, sans puis avec le bonus de la boutique.
		carried = 1,
		carriedWithPerk = 2,
	},
	-- Panne du générateur : une par nuit, entre ces deux moments en secondes.
	generator = {
		breakEarliest = 25,
		breakLatest = 80,
		-- Temps d'appui, sans puis avec le bonus de la boutique.
		repairSeconds = 4,
		repairSecondsWithPerk = 2,
		-- Le serveur mesure le temps passé au générateur, avec cette marge pour le réseau.
		repairMargin = 1,
	},
	-- Surprise : une par nuit, entre ces deux moments en secondes. Elle finit avant le jour et laisse
	-- le temps de rapporter du bois.
	surprise = {
		earliest = 20,
		latest = 95,
		seconds = surpriseSeconds,
		-- Durée du message qui l'annonce, et passage d'une ambiance à l'autre.
		noticeSeconds = 5,
		transitionSeconds = 1.5,
		-- Rafale : on voit juste un peu plus loin que soi, caméra reculée au maximum.
		gustViewDistance = 20,
		-- Lampes éteintes : part de la lumière du ciel qui reste.
		darkShare = 0.6,
		-- Ce que le feu perd d'un coup, et le niveau sous lequel cette perte ne descend pas.
		fireLoss = 30,
		fireFloor = 15,
		checkSeconds = 0.25,
	},
	-- Tâches : distance en studs acceptée par le serveur et temps d'appui.
	tasks = {
		reach = 16,
		holdSeconds = 0.8,
		-- Temps entre deux contrôles des joueurs au générateur.
		checkSeconds = 0.25,
	},
	-- Isolé : exposé à la tempête sans témoin à cette distance, pendant ce temps.
	isolation = {
		witnessDistance = 35,
		seconds = 8,
	},
	-- Froid ressenti par un joueur seul, sur son écran seulement. Il est au plus fort au bout de
	-- `isolation.seconds`.
	cold = {
		graceSeconds = 1.5,
		recoverSeconds = 1.5,
		-- Temps entre deux battements de cœur, au début puis au plus fort.
		slowBeatSeconds = 1.1,
		fastBeatSeconds = 0.55,
		-- Durée d'un battement à l'écran.
		pulseSeconds = 0.4,
		checkSeconds = 0.25,
	},
	-- La tempête prend un joueur isolé tant qu'il y a moins d'un clone pour 4 joueurs.
	storm = {
		playersPerClone = 4,
		strikesPerSecond = 0.1,
		-- Nuit 1 : sans clone à ce moment-là, le joueur le plus exposé est pris.
		forceBeforeEnd = 20,
		checkSeconds = 0.5,
	},
	-- Attaque d'un clone : distance en studs, et attente avant la première puis entre deux.
	attack = {
		reach = 10,
		firstSeconds = 15,
		cooldownSeconds = 35,
		-- Un clic droit plus long, ou pendant lequel la souris bouge plus, tourne la caméra.
		clickSeconds = 0.35,
		clickPixels = 12,
		-- Marge autour du corps visé, en studs : on voit mal dans la tempête.
		clickRadius = 3.5,
	},
	prowlers = {
		-- Temps entre deux contrôles de la porte du chalet, interdite aux rôdeurs.
		checkSeconds = 0.2,
		-- Membres noirs des silhouettes, et du rôdeur sous sa tenue.
		skinColor = "10121a",
		-- Contour bleu glace, qui se voit à travers le brouillard. Le corps garde ses couleurs.
		look = { outline = "6fdcff", outlineTransparency = 0.15, fillTransparency = 1 },
	},
	-- Un rôdeur voit en bleu le pseudo des clones à moins de `distance` studs, la nuit : jamais plus
	-- loin que le brouillard.
	cloneSight = {
		distance = 35,
		checkSeconds = 0.5,
	},
	-- Silhouettes qu'un joueur seul croit voir la nuit, sur son écran seulement. Distances en studs.
	silhouettes = {
		-- Temps passé seul avant la suivante, tiré au sort entre les deux.
		waitShortest = 12,
		waitLongest = 28,
		stayShortest = 3,
		stayLongest = 6,
		fadeInSeconds = 1.2,
		fadeOutSeconds = 0.5,
		-- Distance à la caméra : au bord du brouillard, qui finit à `weather.nightViewDistance`.
		nearest = 28,
		farthest = 32,
		-- Jamais plus près du joueur, même quand la caméra est loin derrière lui.
		keepAway = 14,
		-- Elle a disparu quand le joueur s'en est approché d'autant.
		approachStuds = 6,
		-- Écart avec le centre de la vue : 0 au milieu, 1 au bord de l'écran.
		sideFrom = 0.2,
		sideTo = 0.7,
		-- Largeur et hauteur libres autour d'elle.
		clearWidth = 4,
		clearHeight = 6,
		-- Places essayées à la suite, puis attente si un arbre les cachait toutes.
		tries = 10,
		retrySeconds = 1,
		checkSeconds = 0.25,
		-- Contour pâle. S'il y a un vrai rôdeur dehors, elle lui ressemble une fois sur deux.
		look = { outline = "8ca5d2", outlineTransparency = 0.55, fillTransparency = 0.2 },
		prowlerShare = 0.5,
		-- Tête un peu penchée, en degrés.
		headTilt = 10,
	},
	-- Durée d'affichage du résultat du vote.
	vote = {
		resultSeconds = 5,
	},
	-- Durée de l'annonce faite au joueur remplacé.
	roles = {
		noticeSeconds = 5,
	},
	-- Expérience. Une partie jouée jusqu'au bout rapporte `matchXp`, plus `winXp` en cas de victoire.
	-- Classement du salon.
	leaderboard = {
		size = 10,
		-- Temps entre deux lectures, et attente après une victoire.
		refreshSeconds = 60,
		soonSeconds = 3,
	},
	progression = {
		matchXp = 50,
		winXp = 50,
		-- Avec le bonus « Double points ».
		perkFactor = 2,
		-- Expérience totale pour atteindre chaque niveau, à partir du niveau 1.
		levelXp = { 0, 100, 250, 450, 700, 1000, 1400, 1900, 2500, 3200 },
		-- Parties retenues pour ne pas en compter une deux fois.
		recentMatches = 5,
		-- Temps entre deux essais quand Roblox ne répond pas.
		retrySeconds = 30,
		-- Temps laissé aux derniers enregistrements quand le serveur s'éteint.
		closeSeconds = 25,
	},
	-- Lampe portée par chaque joueur, allumée la nuit. Lumière identique pour tous.
	lamp = {
		range = 14,
		brightness = 1,
	},
	-- Lampes, fenêtres et lanternes de la carte quand elles sont éteintes.
	lightOffColor = "8f9aa6",
	-- Couleurs de lampe, débloquées par niveau. La première est celle de départ.
	cosmetics = {
		{ id = "amber", level = 1, color = "ffaa46" },
		{ id = "ice", level = 2, color = "5ac8ff" },
		{ id = "aurora", level = 3, color = "50f0a0" },
		{ id = "rose", level = 5, color = "ff6eaf" },
		{ id = "violet", level = 8, color = "aa6eff" },
	},
	shop = {
		passes = passes,
		packs = packs,
		free = free,
		-- Vérification d'un pass : essais quand Roblox ne répond pas ou n'a pas encore enregistré
		-- l'achat, et temps entre deux.
		maxTries = 12,
		retrySeconds = 5,
	},
	-- Sons. `id` est le numéro d'un son envoyé sur Roblox. Tant qu'il vaut 0, on entend `stock`, un son
	-- que Roblox donne à chaque personnage, joué `speed` fois plus vite. Sans l'un ni l'autre : muet.
	sounds = {
		-- Le vent d'une chute. Pendant une rafale, la tempête est plus forte de `gustFactor`.
		storm = {
			id = 0,
			stock = "FreeFalling",
			speed = 0.6,
			volume = 0.6,
			insideShare = 0.35,
			dayShare = 0.2,
			gustFactor = 1.5,
		},
		fire = { id = 0, stock = "", speed = 1, volume = 0.5 },
		-- Le choc d'un atterrissage, ralenti : un coup sourd.
		breakdown = { id = 0, stock = "Landing", speed = 0.3, volume = 0.8 },
		discovery = { id = 0, stock = "Landing", speed = 0.22, volume = 1 },
		heartbeat = { id = 0, stock = "Landing", speed = 0.5, volume = 0.8 },
		-- Le son de Roblox n'a qu'un coup : le second vient après ce temps, plus faible.
		secondBeatSeconds = 0.17,
		secondBeatShare = 0.7,
		checkSeconds = 0.5,
	},
	-- Déplacements impossibles d'un tricheur. La vitesse normale est de 16 studs par seconde.
	movement = {
		maxSpeed = 22,
		-- Blocage du réseau pardonné.
		lagSeconds = 2.5,
		checkSeconds = 0.25,
		-- Après un trajet décidé par le serveur, temps pendant lequel l'appareil du joueur peut encore
		-- annoncer son ancienne place.
		tripSeconds = 3,
		-- Temps sans contrôle quand un personnage apparaît.
		spawnSeconds = 2,
		-- Actions refusées après un déplacement impossible.
		blockSeconds = 4,
	},
	-- Demandes des joueurs, comptées par joueur et par type de message.
	requests = {
		maxPerWindow = 10,
		windowSeconds = 5,
		maxTextLength = 32,
	},
	-- Corps gelés. Distances en studs.
	body = {
		-- Deux seuils pour qu'un corps ne clignote pas quand un joueur reste à la limite.
		showWithin = 33,
		hideBeyond = 35,
		-- Durée d'apparition et de disparition à l'écran.
		fadeSeconds = 0.8,
		checkSeconds = 0.25,
		-- Attente maximale de toutes les pièces d'un corps, côté joueur.
		receiveSeconds = 2,
		iceMargin = 1.6,
		iceTransparency = 0.5,
		frostTransparency = 0.65,
		-- Glace normale. De loin, toutes les glaces ont cette couleur : une glace achetée ne se
		-- révèle qu'entre ces deux distances, pour ne pas aider à trouver le corps.
		iceColor = "96cdff",
		iceRevealFrom = 20,
		iceRevealFull = 10,
	},
}

return Config

-- Tout ce que le serveur écrit ici arrive chez tous les joueurs, tricheurs compris.
-- Un ajout fait échouer ce test : vérifier qu'il ne trahit aucun rôle, puis compléter la liste
-- ici et dans docs/ARCHITECTURE.md, section 8.

local fs = require("@lune/fs")

local Net = require("../src/shared/Net")

local ATTRIBUTES = {
	FireLevel = true,
	GeneratorBroken = true,
	Weather = true,
	-- Surprise de la nuit, écrite seulement quand elle commence.
	Surprise = true,
	-- Sur les copies de corps gelés, envoyées aux joueurs proches seulement.
	PieceCount = true,
	SentAt = true,
	-- Sur la tenue d'un joueur : sa couleur, les formes tenues en main, et les accessoires que cache
	-- sa coiffe.
	PlayerColor = true,
	IsHeld = true,
	OutfitTransparency = true,
	-- Sur le joueur : nom de sa tenue, que tout le monde voit déjà.
	WornOutfit = true,
	-- Sur le personnage d'un robot : son numéro. Son nom dit déjà que c'est un robot.
	BotId = true,
}
local PUBLIC_MESSAGES = { MatchState = true, VoteState = true, MatchResult = true, Ranking = true }

local function readServer(folder: string, sources: { [string]: string })
	for _, name in fs.readDir(folder) do
		local path = `{folder}/{name}`
		if fs.isDir(path) then
			readServer(path, sources)
		elseif string.match(name, "%.luau$") then
			-- Sans les déclarations de fonctions, qui ne sont pas des appels.
			sources[path] = string.gsub(fs.readFile(path), "function [%w%.:]+%b()", "")
		end
	end
	return sources
end

local sources = readServer("src/server", {})
-- Le serveur se sert aussi de modules visibles par les joueurs.
local withShared = readServer("src/shared", table.clone(sources))

-- Chaque appel doit donner son nom en toutes lettres et figurer dans la liste.
local function checkCalls(call: string, allowed: { [string]: boolean })
	local found = 0
	for path, source in withShared do
		for argument in string.gmatch(source, `[%.:]{call}%(%s*([^%),]*)`) do
			local name = string.match(argument, '^"(%w+)"$')
			assert(name and allowed[name], `{path} : {call}({argument}) n'est pas dans la liste`)
			found += 1
		end
	end
	assert(found > 0, `aucun {call} trouvé : le test ne contrôle plus rien`)
end

return {
	["seuls les attributs relus sont visibles par tous"] = function()
		checkCalls("SetAttribute", ATTRIBUTES)
	end,

	["seuls les messages relus partent chez tous"] = function()
		checkCalls("sendToAll", PUBLIC_MESSAGES)
	end,

	["le rôle d'un autre ne part que vers un rôdeur, dans un message privé"] = function()
		assert(table.find(Net.privateEvents, "NearbyClones"))
		assert(not table.find(Net.publicEvents, "NearbyClones"))
		for path, source in sources do
			local isSender = string.find(path, "CloneSightService", 1, true) ~= nil
			local isNamed = string.find(source, "NearbyClones", 1, true) ~= nil
			assert(isNamed == isSender, path)
			if isSender then
				-- Les listes viennent toutes de la règle testée, qui vérifie le rôle et la phase.
				local _, sent = string.gsub(source, "NetService%.send", "")
				local _, listed = string.gsub(source, "CloneSight%.list", "")
				assert(sent == 1 and listed == 1, `{sent} envois, {listed} listes`)
			end
		end
	end,

	["aucune équipe, étiquette ni score visible"] = function()
		for path, source in sources do
			for _, word in { "AddTag", "%.Team", "TeamColor", "leaderstats" } do
				assert(not string.find(source, word), `{path} utilise {word}`)
			end
		end
	end,

	["seul NetService parle aux joueurs"] = function()
		for path, source in sources do
			if not string.find(path, "NetService", 1, true) then
				for _, word in { "FireAllClients", "FireClient", "RemoteEvent", "RemoteFunction" } do
					assert(not string.find(source, word), `{path} utilise {word}`)
				end
			end
		end
	end,
}

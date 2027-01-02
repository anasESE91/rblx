local Config = require("../src/shared/Config")
local MatchFlow = require("../src/server/Domain/MatchFlow")
local Net = require("../src/shared/Net")
local PublicMatch = require("../src/server/Domain/PublicMatch")

-- Seuls champs autorisés. En ajouter un demande de vérifier qu'il ne trahit aucun rôle.
local ALLOWED = {
	phase = true,
	night = true,
	endsAt = true,
	aborted = true,
	readyCount = true,
	neededCount = true,
	missingCount = true,
	botCount = true,
}
local ROLE_WORDS = { "human", "clone", "prowler", "role" }

local function assertNoRole(value, path)
	if type(value) == "table" then
		for key, child in value do
			assertNoRole(key, path)
			assertNoRole(child, `{path}.{key}`)
		end
	elseif type(value) == "string" then
		for _, word in ROLE_WORDS do
			assert(
				not string.find(string.lower(value), word),
				`rôle trouvé dans {path} : {value}`
			)
		end
	end
end

-- Joue une partie entière et vérifie chaque message public.
local function describeWholeMatch(situation)
	local messages = {}
	local now = 0
	local state = MatchFlow.start(now, Config.match)
	while state.phase ~= "lobby" do
		table.insert(
			messages,
			PublicMatch.describe(state, 0, { neededCount = 4, missingCount = 0, botCount = 0 })
		)
		now += 1
		state = MatchFlow.step(state, now, situation, Config.match)
	end
	return messages
end

return {
	["les messages publics n'ont que des champs autorisés, sans rôle"] = function()
		for _, message in describeWholeMatch({ playerCount = 4, humanCount = 2 }) do
			for key in message do
				assert(ALLOWED[key], `champ {key} non autorisé`)
			end
			assertNoRole(message, "MatchState")
		end
	end,

	["le nombre d'humains ne change rien aux messages publics"] = function()
		local many = describeWholeMatch({ playerCount = 4, humanCount = 4 })
		local few = describeWholeMatch({ playerCount = 4, humanCount = 1 })
		assert(#many == #few)
		for index, message in many do
			for key, value in message do
				assert(few[index][key] == value, `{key} trahit le nombre d'humains`)
			end
		end
	end,

	["le rôle fait partie des messages privés"] = function()
		assert(table.find(Net.privateEvents, "PrivateRole"))
		assert(not table.find(Net.publicEvents, "PrivateRole"))
	end,
}

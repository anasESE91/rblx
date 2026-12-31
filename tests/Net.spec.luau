local Config = require("../src/shared/Config")
local Net = require("../src/shared/Net")
local RequestShape = require("../src/server/Domain/RequestShape")

local EXAMPLES = { boolean = true, userId = 1, ["userId?"] = 1, shortText = "a" }

return {
	["chaque nom de message est unique"] = function()
		local seen = {}
		local function add(name)
			assert(not seen[name], `{name} existe deux fois`)
			seen[name] = true
		end
		for _, group in { Net.requests, Net.studioRequests } do
			for name in group do
				add(name)
			end
		end
		for _, group in { Net.publicEvents, Net.privateEvents } do
			for _, name in group do
				add(name)
			end
		end
	end,

	["chaque demande peut être acceptée"] = function()
		for _, group in { Net.requests, Net.studioRequests } do
			for name, kinds in group do
				local contents = { n = #kinds }
				for index, kind in kinds do
					contents[index] = EXAMPLES[kind]
				end
				assert(RequestShape.isValid(kinds, contents, 32), `{name} serait toujours refusé`)
			end
		end
	end,

	["le rôle est un message privé"] = function()
		assert(table.find(Net.privateEvents, "PrivateRole"))
		assert(not table.find(Net.publicEvents, "PrivateRole"))
	end,

	["un joueur ne peut envoyer que ces demandes, jamais d'expérience"] = function()
		local allowed = { SetReady = 1, RequestFreeze = 1, CastVote = 1, EquipCosmetic = 1 }
		for name in Net.requests do
			assert(allowed[name], `{name} n'a pas été relu`)
		end
		assert(table.find(Net.privateEvents, "ProfileChanged"))
	end,

	["la limite de demandes est active"] = function()
		assert(Config.requests.maxPerWindow >= 1)
		assert(Config.requests.windowSeconds > 0)
	end,
}

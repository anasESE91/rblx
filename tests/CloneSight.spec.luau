local CloneSight = require("../src/server/Domain/CloneSight")
local Config = require("../src/shared/Config")

local DISTANCE = Config.cloneSight.distance
local ROLES = { "prowler", "clone", "human", "clone", "prowler" }

-- Le joueur 1 est un rôdeur, 2 et 4 sont des clones. `positions` : place de chacun.
local function list(viewerId, phase, positions)
	local people = {}
	for userId, x in positions do
		table.insert(people, {
			userId = userId,
			x = x,
			z = 0,
			isExposed = true,
			isWitness = ROLES[userId] ~= "prowler",
		})
	end
	return CloneSight.list({
		phase = phase,
		viewerId = viewerId,
		people = people,
		getRole = function(userId)
			return ROLES[userId]
		end,
	}, DISTANCE)
end

return {
	["un rôdeur voit les clones proches, et eux seulement"] = function()
		local found = list(1, "night", { 0, DISTANCE, 5, -DISTANCE, 3 })
		assert(table.concat(found, ",") == "2,4")
		assert(table.concat(list(1, "night", { 0, DISTANCE + 1, 5, 10, 3 }), ",") == "4")
	end,

	["un humain et un clone n'apprennent rien"] = function()
		for _, viewerId in { 2, 3, 4 } do
			assert(#list(viewerId, "night", { 0, 1, 2, 3, 4 }) == 0, `joueur {viewerId}`)
		end
		-- Un inconnu non plus.
		assert(#list(99, "night", { 0, 1, 2, 3, 4 }) == 0)
	end,

	["rien hors de la nuit : le vote se fait sans cette aide"] = function()
		for _, phase in { "lobby", "intro", "day", "dawn", "result" } do
			assert(#list(1, phase, { 0, 1, 2, 3, 4 }) == 0, phase)
		end
	end,

	["un rôdeur sans personnage ne voit rien"] = function()
		assert(#list(1, "night", { [2] = 1, [4] = 2 }) == 0)
	end,

	["jamais plus loin que le brouillard"] = function()
		assert(DISTANCE <= Config.weather.nightViewDistance)
	end,
}

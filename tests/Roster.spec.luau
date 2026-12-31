local Roster = require("../src/server/Domain/Roster")

local ANNA, BOB, CHLOE = 1, 2, 3

local function newRoster()
	local roster = Roster.new()
	roster.join(CHLOE, "Chloé", "human")
	roster.join(ANNA, "Anna", "human")
	roster.join(BOB, "Bob", "clone")
	return roster
end

return {
	["un joueur parti ne compte plus"] = function()
		local roster = newRoster()
		roster.leave(ANNA)
		assert(#roster.list() == 2)
		assert(#roster.list("human") == 1)
		assert(roster.get(ANNA) == nil)
	end,

	["on peut compter un seul rôle"] = function()
		local roster = newRoster()
		assert(#roster.list("human") == 2)
		assert(#roster.list("clone") == 1)
		assert(#roster.list("prowler") == 0)
	end,

	["l'ordre de la liste est toujours le même"] = function()
		local names = {}
		for _, participant in newRoster().list() do
			table.insert(names, participant.name)
		end
		assert(table.concat(names, " ") == "Anna Bob Chloé")
	end,

	["un inconnu ne participe pas"] = function()
		local roster = newRoster()
		roster.leave(99)
		assert(roster.get(99) == nil and #roster.list() == 3)
	end,

	["seul un humain présent peut être remplacé"] = function()
		local roster = newRoster()
		assert(roster.replace(ANNA, 2))
		assert(roster.get(ANNA).role == "clone" and roster.get(ANNA).replacedNight == 2)
		assert(not roster.replace(ANNA, 3), "déjà clone")
		assert(roster.get(ANNA).replacedNight == 2)
		roster.leave(CHLOE)
		assert(not roster.replace(CHLOE, 2), "partie")
		assert(not roster.replace(99, 2), "inconnu")
	end,

	["un exilé devient rôdeur et ne compte plus parmi les humains ni les clones"] = function()
		local roster = newRoster()
		roster.exile(ANNA, 1)
		roster.exile(BOB, 2)
		assert(#roster.list("human") == 1 and #roster.list("clone") == 0)
		assert(roster.get(ANNA).role == "prowler" and roster.get(ANNA).exiledDay == 1)
		assert(#roster.list() == 3, "il joue encore")
	end,

	["une arrivée en cours de partie donne un rôdeur"] = function()
		local roster = newRoster()
		roster.joinLate(4, "Dan")
		assert(roster.get(4).role == "prowler")
		assert(#roster.listGroup() == 3 and #roster.list() == 4)
	end,

	["un joueur qui revient est rôdeur et garde son histoire"] = function()
		local roster = newRoster()
		roster.replace(ANNA, 1)
		roster.leave(ANNA)
		roster.joinLate(ANNA, "Anna")
		assert(roster.get(ANNA).role == "prowler" and roster.get(ANNA).replacedNight == 1)
	end,

	["la liste se vide entre deux parties"] = function()
		local roster = newRoster()
		roster.clear()
		assert(#roster.list() == 0 and roster.get(BOB) == nil)
	end,
}

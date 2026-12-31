local Outcome = require("../src/server/Domain/Outcome")
local Roster = require("../src/server/Domain/Roster")

return {
	["les humains gagnent si le feu brûle et s'ils sont plus nombreux"] = function()
		assert(Outcome.getWinner(true, 3, 2) == "humans")
		assert(Outcome.getWinner(true, 1, 0) == "humans")
	end,

	["à égalité, les clones gagnent"] = function()
		assert(Outcome.getWinner(true, 2, 2) == "clones")
		assert(Outcome.getWinner(true, 0, 0) == "clones")
	end,

	["si le feu est éteint, les clones gagnent"] = function()
		assert(Outcome.getWinner(false, 8, 0) == "clones")
	end,

	["sans humain, les clones gagnent"] = function()
		assert(Outcome.getWinner(true, 0, 1) == "clones")
	end,

	["l'histoire montre les remplacés dans l'ordre, même partis ou exilés"] = function()
		local roster = Roster.new()
		for userId, name in { "Anna", "Bob", "Chloé", "Dan" } do
			roster.join(userId, name, "human")
		end
		roster.replace(3, 1)
		roster.replace(2, 2)
		roster.exile(3, 1)
		roster.leave(2)
		local stories = Outcome.tell(roster.listAll())
		local names = {}
		for _, story in stories do
			table.insert(names, story.name)
		end
		assert(table.concat(names, " ") == "Chloé Bob Anna Dan")
		assert(stories[1].replacedNight == 1 and stories[1].exiledDay == 1)
		assert(stories[1].isProwler and not stories[2].isProwler)
		assert(stories[2].hasLeft and not stories[3].hasLeft)
		assert(stories[3].replacedNight == nil)
	end,
}

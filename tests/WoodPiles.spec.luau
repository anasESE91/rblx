local Config = require("../src/shared/Config")
local WoodPiles = require("../src/server/Domain/WoodPiles")

local PLACES = { { x = 0, z = 0 }, { x = 50, z = 0 }, { x = 100, z = 0 }, { x = 150, z = 0 } }

-- Renvoie chaque valeur tour à tour.
local function createRoll(values)
	local index = 0
	return function()
		index = index % #values + 1
		return values[index]
	end
end

local function pickNext(used, people, roll)
	return WoodPiles.pickNext(
		PLACES,
		function(index)
			return used[index] == true
		end,
		people,
		45,
		function()
			return roll
		end
	)
end

return {
	["les places de départ sont toutes différentes"] = function()
		for _, values in { { 0 }, { 1 }, { 0.999 }, { 0.3, 0.8, 0.1 } } do
			local seen = {}
			local picked =
				WoodPiles.pickStart(Config.wood.places, Config.wood.piles, createRoll(values))
			assert(#picked == Config.wood.piles)
			for _, index in picked do
				assert(index >= 1 and index <= Config.wood.places and not seen[index])
				seen[index] = true
			end
		end
	end,

	["on ne demande jamais plus de tas qu'il n'y a de places"] = function()
		assert(#WoodPiles.pickStart(3, 10, createRoll({ 0.5 })) == 3)
		assert(Config.wood.piles < Config.wood.places, "un tas vide n'aurait nulle part où aller")
	end,

	["un nouveau tas apparaît loin des joueurs, sur une place libre"] = function()
		local people = { { x = 10, z = 0 } }
		for _, roll in { 0, 0.5, 1 } do
			local index = pickNext({ [3] = true }, people, roll)
			assert(index == 4, `place {index}`)
		end
	end,

	["s'il y a du monde partout, la place la plus éloignée est choisie"] = function()
		local people = { { x = 0, z = 10 }, { x = 75, z = 0 }, { x = 120, z = 0 } }
		assert(pickNext({}, people, 0) == 4)
	end,

	["aucune place libre : rien"] = function()
		assert(pickNext({ true, true, true, true }, {}, 0) == nil)
	end,

	["un nouveau tas apparaît au-delà de ce qu'on voit la nuit"] = function()
		assert(Config.wood.appearBeyond > Config.weather.nightViewDistance)
	end,
}

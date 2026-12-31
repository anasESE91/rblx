local BodyVisibility = require("../src/server/Domain/BodyVisibility")
local Config = require("../src/shared/Config")

local LIMITS = { showWithin = 33, hideBeyond = 35 }

return {
	["un joueur proche reçoit le corps"] = function()
		assert(BodyVisibility.shouldSee(false, 0, LIMITS))
		assert(BodyVisibility.shouldSee(false, 32.9, LIMITS))
	end,

	["un joueur éloigné ne reçoit pas le corps"] = function()
		assert(not BodyVisibility.shouldSee(false, 33, LIMITS))
		assert(not BodyVisibility.shouldSee(false, 300, LIMITS))
	end,

	["un corps affiché reste entre les deux seuils"] = function()
		assert(BodyVisibility.shouldSee(true, 34, LIMITS))
		assert(not BodyVisibility.shouldSee(false, 34, LIMITS))
	end,

	["un corps affiché est retiré dès la limite"] = function()
		assert(not BodyVisibility.shouldSee(true, 35, LIMITS))
		assert(not BodyVisibility.shouldSee(true, 300, LIMITS))
	end,

	["un joueur sans personnage ne voit aucun corps"] = function()
		assert(not BodyVisibility.shouldSee(true, nil, LIMITS))
		assert(not BodyVisibility.shouldSee(false, nil, LIMITS))
	end,

	["une position invalide ne révèle rien"] = function()
		assert(not BodyVisibility.shouldSee(true, 0 / 0, LIMITS))
	end,

	["les réglages gardent les corps à moins de 35 studs"] = function()
		assert(Config.body.showWithin < Config.body.hideBeyond, "les seuils sont inversés")
		assert(Config.body.hideBeyond <= 35, "un corps serait visible trop loin")
	end,
}

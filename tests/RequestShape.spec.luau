local Config = require("../src/shared/Config")
local Net = require("../src/shared/Net")
local RequestShape = require("../src/server/Domain/RequestShape")

local function isValid(name, ...)
	return RequestShape.isValid(Net.requests[name], table.pack(...), Config.requests.maxTextLength)
end

return {
	["les demandes normales sont acceptées"] = function()
		assert(isValid("SetReady", true))
		assert(isValid("SetReady", false))
		assert(isValid("RequestFreeze", 123456789))
		assert(isValid("RequestFreeze", -1), "joueur simulé par Studio")
		assert(isValid("CastVote", 123456789))
		assert(isValid("EquipCosmetic", "lampe_bleue"))
	end,

	["on peut s'abstenir de voter"] = function()
		assert(isValid("CastVote"))
		assert(isValid("CastVote", nil))
	end,

	["un contenu du mauvais type est refusé"] = function()
		assert(not isValid("SetReady", "true"))
		assert(not isValid("SetReady", 1))
		assert(not isValid("RequestFreeze", "123"))
		assert(not isValid("RequestFreeze", { 123 }))
		assert(not isValid("CastVote", false))
		assert(not isValid("EquipCosmetic", 5))
	end,

	["un contenu manquant est refusé"] = function()
		assert(not isValid("SetReady"))
		assert(not isValid("RequestFreeze", nil))
		assert(not isValid("EquipCosmetic"))
	end,

	["un contenu en trop est refusé"] = function()
		assert(not isValid("SetReady", true, true))
		assert(not isValid("CastVote", nil, 123))
		assert(not isValid("CastVote", 123, nil))
	end,

	["les nombres piégés sont refusés"] = function()
		assert(not isValid("RequestFreeze", 0 / 0), "NaN")
		assert(not isValid("RequestFreeze", math.huge), "infini")
		assert(not isValid("RequestFreeze", -math.huge), "moins l'infini")
		assert(not isValid("RequestFreeze", 1.5), "nombre à virgule")
		assert(not isValid("RequestFreeze", 2 ^ 60), "nombre trop grand")
	end,

	["un texte vide ou trop long est refusé"] = function()
		local max = Config.requests.maxTextLength
		assert(isValid("EquipCosmetic", string.rep("a", max)))
		assert(not isValid("EquipCosmetic", string.rep("a", max + 1)))
		assert(not isValid("EquipCosmetic", ""))
	end,

	["un type de contenu inconnu est refusé"] = function()
		assert(not RequestShape.isValid({ "inconnu" }, table.pack(true), 32))
	end,
}

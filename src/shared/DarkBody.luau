--!strict
-- Corps tout noir, sans rien qui désigne un joueur : celui des rôdeurs, et des silhouettes qu'un
-- joueur seul croit voir.

local Config = require(script.Parent.Config)
local OutfitModel = require(script.Parent.Outfit.OutfitModel)

local SKIN = Color3.fromHex(Config.prowlers.skinColor)

export type Look = { outline: string, outlineTransparency: number }

local DarkBody = {}

-- Retire tenue, vêtements et accessoires, puis noircit les membres.
function DarkBody.paint(character: Model)
	OutfitModel.remove(character)
	for _, item in character:GetDescendants() do
		if
			item:IsA("Clothing")
			or item:IsA("ShirtGraphic")
			or item:IsA("Accessory")
			-- Il remettrait la couleur de la chemise.
			or item:IsA("BodyColors")
		then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Color = SKIN
			if item:IsA("MeshPart") then
				item.TextureID = ""
			end
		end
	end
end

-- Le brouillard ne cache pas un Highlight, mais un arbre le cache. `opacity` va de 0 à 1.
function DarkBody.setLook(highlight: Highlight, look: Look, opacity: number)
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = SKIN
	highlight.FillTransparency = 1 - (1 - Config.prowlers.skinTransparency) * opacity
	highlight.OutlineColor = Color3.fromHex(look.outline)
	highlight.OutlineTransparency = 1 - (1 - look.outlineTransparency) * opacity
end

return DarkBody

--!strict
-- Corps sans rien qui désigne un joueur : celui des rôdeurs, et des silhouettes qu'un joueur seul
-- croit voir.

local Config = require(script.Parent.Config)
local OutfitModel = require(script.Parent.Outfit.OutfitModel)
local Outfits = require(script.Parent.Outfit.Outfits)

local SKIN = Color3.fromHex(Config.prowlers.skinColor)
-- Le corps du rôdeur n'a aucune partie à la couleur du joueur : la même pour tous.
local NO_PLAYER_COLOR = Color3.fromHex(Config.outfit.colors[1])

export type Look = { outline: string, outlineTransparency: number, fillTransparency: number }

local DarkBody = {}

-- Retire tenue, visage, vêtements et accessoires, puis noircit les membres.
function DarkBody.paint(character: Model)
	OutfitModel.remove(character)
	for _, item in character:GetDescendants() do
		if
			item:IsA("Clothing")
			or item:IsA("ShirtGraphic")
			or item:IsA("Accessory")
			or item:IsA("Decal")
			or item:IsA("SurfaceAppearance")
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

-- Chasseur de glace, exactement le même pour tous. Le crâne remplace la tête de l'avatar.
function DarkBody.dressAsProwler(character: Model)
	DarkBody.paint(character)
	OutfitModel.dress(character, Outfits.prowler, NO_PLAYER_COLOR)
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") and OutfitModel.isWorn(character) then
		head.Transparency = 1
	end
end

-- Le brouillard ne cache pas un Highlight, mais un arbre le cache. `opacity` va de 0 à 1.
function DarkBody.setLook(highlight: Highlight, look: Look, opacity: number)
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = SKIN
	highlight.FillTransparency = 1 - (1 - look.fillTransparency) * opacity
	highlight.OutlineColor = Color3.fromHex(look.outline)
	highlight.OutlineTransparency = 1 - (1 - look.outlineTransparency) * opacity
end

return DarkBody

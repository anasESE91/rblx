--!strict
-- Met une tenue à un personnage. Il garde sa tête, ses cheveux et son chapeau.

local Outfits = require(script.Parent.Outfits)

local FOLDER_NAME = "Outfit"

-- Part de noir dans la version sombre de la couleur du joueur.
local SHADE = 0.4

local OutfitModel = {}

-- Même corps simple pour tous : les blocs d'une tenue tombent juste, et personne n'est plus petit
-- ou plus mince que les autres. Attend une réponse de Roblox.
function OutfitModel.simplifyBody(humanoid: Humanoid)
	local isDone, problem = pcall(function()
		local look = humanoid:GetAppliedDescription()
		-- Vide, un membre reprend la forme de base de Roblox.
		look.Torso = 0
		look.LeftArm = 0
		look.RightArm = 0
		look.LeftLeg = 0
		look.RightLeg = 0
		look.Shirt = 0
		look.Pants = 0
		look.GraphicTShirt = 0
		look.BodyTypeScale = 0
		look.ProportionScale = 0
		look.HeightScale = 1
		look.WidthScale = 1
		look.DepthScale = 1
		humanoid:ApplyDescriptionAsync(look)
	end)
	-- La tenue est mise quand même, sur la silhouette d'origine.
	if not isDone then
		warn(`[Tenue] Silhouette non simplifiée : {problem}`)
	end
end

-- Un accessoire tient par un point d'attache du même nom sur un membre.
local function isAttachedTo(accessory: Accessory, limb: Instance?): boolean
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not limb then
		return false
	end
	for _, item in handle:GetChildren() do
		if item:IsA("Attachment") and limb:FindFirstChild(item.Name) then
			return true
		end
	end
	return false
end

-- Retire les vêtements de l'avatar, et garde ce qui tient à la tête : cheveux, chapeau, lunettes.
local function removeOldClothes(character: Model)
	local head = character:FindFirstChild("Head")
	for _, item in character:GetChildren() do
		if
			item:IsA("Clothing")
			or item:IsA("ShirtGraphic")
			or (item:IsA("Accessory") and not isAttachedTo(item, head))
		then
			item:Destroy()
		elseif item:IsA("MeshPart") and item ~= head then
			item.TextureID = ""
		end
	end
end

-- Cache ce qui traverserait la coiffe, et remontre ce que cachait la tenue d'avant. L'attribut
-- garde la transparence d'origine.
local function hideAccessories(character: Model, hides: { string })
	for _, item in character:GetChildren() do
		local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			local isHidden = false
			for _, name in hides do
				isHidden = isHidden or handle:FindFirstChild(name) ~= nil
			end
			local before = handle:GetAttribute("OutfitTransparency")
			if isHidden and before == nil then
				handle:SetAttribute("OutfitTransparency", handle.Transparency)
				handle.Transparency = 1
			elseif not isHidden and type(before) == "number" then
				handle.Transparency = before
				handle:SetAttribute("OutfitTransparency", nil)
			end
		end
	end
end

-- Roblox ne colore que des membres entiers : gants, ceinture et bottes sont des blocs.
local function colorBody(character: Model, top: Color3, legs: Color3)
	local colors = character:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	colors.TorsoColor3 = top
	colors.LeftArmColor3 = top
	colors.RightArmColor3 = top
	colors.LeftLegColor3 = legs
	colors.RightLegColor3 = legs
	colors.Parent = character
	-- Sans attendre Roblox, qui peut ne rien faire sur la copie de l'aperçu.
	for _, limb in character:GetChildren() do
		if limb:IsA("BasePart") then
			if string.find(limb.Name, "Leg") or string.find(limb.Name, "Foot") then
				limb.Color = legs
			elseif
				string.find(limb.Name, "Torso")
				or string.find(limb.Name, "Arm")
				or string.find(limb.Name, "Hand")
			then
				limb.Color = top
			end
		end
	end
end

local function addPiece(folder: Folder, limb: BasePart, piece: Outfits.Piece, color: Color3)
	local part = Instance.new("Part")
	part.Name = "Piece"
	part.Size = limb.Size * Vector3.new(piece.size.x, piece.size.y, piece.size.z)
	part.Color = color
	-- Comme le corps. Le tissu de Roblox assombrit beaucoup les couleurs.
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	local place = limb.Size * Vector3.new(piece.at.x, piece.at.y, piece.at.z)
	part.CFrame = limb.CFrame * CFrame.new(place)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = part
	weld.Parent = part
	part.Parent = folder
end

function OutfitModel.find(character: Model): Instance?
	return character:FindFirstChild(FOLDER_NAME)
end

function OutfitModel.remove(character: Model)
	local old = OutfitModel.find(character)
	if old then
		old:Destroy()
	end
end

-- Couleur du joueur dans la tenue portée, pour lui en montrer une autre dans la boutique.
function OutfitModel.getColor(character: Model): Color3?
	local outfit = OutfitModel.find(character)
	local color = outfit and outfit:GetAttribute("PlayerColor")
	return if typeof(color) == "Color3" then color else nil
end

function OutfitModel.dress(character: Model, outfit: Outfits.Outfit, playerColor: Color3)
	local function getColor(name: string): Color3
		if name == "player" then
			return playerColor
		elseif name == "playerShade" then
			return playerColor:Lerp(Color3.new(), SHADE)
		end
		return Color3.fromHex(name)
	end

	OutfitModel.remove(character)
	removeOldClothes(character)
	hideAccessories(character, outfit.hides)
	colorBody(character, getColor(outfit.top), getColor(outfit.legs))

	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder:SetAttribute("PlayerColor", playerColor)
	for _, piece in outfit.pieces do
		local limb = character:FindFirstChild(piece.limb)
		if limb and limb:IsA("BasePart") then
			addPiece(folder, limb, piece, getColor(piece.color))
		end
	end
	folder.Parent = character
end

return OutfitModel

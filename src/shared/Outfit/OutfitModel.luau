--!strict
-- Met une tenue à un personnage. Il garde sa tête, ses cheveux et son chapeau.

local Outfits = require(script.Parent.Outfits)

local FOLDER_NAME = "Outfit"

-- Part de noir dans les carreaux de la chemise.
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

-- Cheveux, chapeau, lunettes : tout ce qui s'attache à la tête.
local function isOnHead(accessory: Accessory, head: Instance?): boolean
	local handle = accessory:FindFirstChild("Handle")
	if not handle or not head then
		return false
	end
	for _, item in handle:GetChildren() do
		if item:IsA("Attachment") and head:FindFirstChild(item.Name) then
			return true
		end
	end
	return false
end

local function removeOldClothes(character: Model)
	local head = character:FindFirstChild("Head")
	for _, item in character:GetChildren() do
		if
			item:IsA("Clothing")
			or item:IsA("ShirtGraphic")
			or (item:IsA("Accessory") and not isOnHead(item, head))
		then
			item:Destroy()
		elseif item:IsA("MeshPart") and item ~= head then
			item.TextureID = ""
		end
	end
end

-- Roblox ne colore que des membres entiers : gants, ceinture et bottes sont des blocs.
local function colorBody(character: Model, shirt: Color3, legs: Color3)
	local colors = character:FindFirstChildOfClass("BodyColors") or Instance.new("BodyColors")
	colors.TorsoColor3 = shirt
	colors.LeftArmColor3 = shirt
	colors.RightArmColor3 = shirt
	colors.LeftLegColor3 = legs
	colors.RightLegColor3 = legs
	colors.Parent = character
end

local function addPiece(folder: Folder, limb: BasePart, piece: Outfits.Piece, color: Color3)
	local part = Instance.new("Part")
	part.Name = "Piece"
	part.Size = limb.Size * Vector3.new(piece.size.x, piece.size.y, piece.size.z)
	part.Color = color
	part.Material = Enum.Material.Fabric
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	local at = piece.at or { x = 0, y = 0, z = 0 }
	part.CFrame = limb.CFrame * CFrame.new(limb.Size * Vector3.new(at.x, at.y, at.z))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = part
	weld.Parent = part
	part.Parent = folder
end

function OutfitModel.remove(character: Model)
	local old = character:FindFirstChild(FOLDER_NAME)
	if old then
		old:Destroy()
	end
end

function OutfitModel.dress(character: Model, outfit: Outfits.Outfit, shirt: Color3)
	OutfitModel.remove(character)
	removeOldClothes(character)
	colorBody(character, shirt, Color3.fromHex(outfit.legs))

	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	for _, piece in outfit.pieces do
		local limb = character:FindFirstChild(piece.limb)
		if limb and limb:IsA("BasePart") then
			local color = if piece.color == "shirt"
				then shirt
				elseif piece.color == "shade" then shirt:Lerp(Color3.new(), SHADE)
				else Color3.fromHex(piece.color)
			addPiece(folder, limb, piece, color)
		end
	end
	folder.Parent = character
end

return OutfitModel

--!strict
-- Met une tenue à un personnage. Il garde sa tête, et ses cheveux si rien ne les couvre.

local BodyPoser = require(script.Parent.Parent.FrozenBody.BodyPoser)
local Config = require(script.Parent.Parent.Config)
local OutfitEffects = require(script.Parent.OutfitEffects)
local OutfitFit = require(script.Parent.OutfitFit)
local OutfitPen = require(script.Parent.OutfitPen)
local Outfits = require(script.Parent.Outfits)

local FOLDER_NAME = "Outfit"
-- Nom de l'animation qui tient un objet en main.
local HOLD_TRACK = "Hold"

-- Part de noir dans la version sombre de la couleur du joueur.
local SHADE = 0.4
local DEFAULT_SKIN = Color3.fromRGB(204, 142, 105)
-- En studs cubes.
local SHADOW_VOLUME = 0.5

local OutfitModel = {}

-- Même corps simple pour tous : personne n'est plus petit que les autres. Roblox ne le donne pas
-- toujours, et `OutfitFit` s'adapte alors. Attend une réponse de Roblox.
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

-- Le corps est entièrement dessiné par la tenue : il ne reste que la tête de l'avatar.
local function setLimbsHidden(character: Model, isHidden: boolean)
	for name in OutfitPen.body do
		local limb = character:FindFirstChild(name)
		if name ~= "Head" and limb and limb:IsA("BasePart") then
			limb.Transparency = if isHidden then 1 else 0
		end
	end
end

-- Place de chaque membre, debout sans bouger. Un membre dont l'articulation n'est pas lisible garde
-- sa place du moment : la tenue est un peu moins bien ajustée, mais elle est là.
local function getRest(character: Model): { [string]: CFrame }
	local rest = BodyPoser.getRest(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		for name in OutfitPen.body do
			local limb = character:FindFirstChild(name)
			if not rest[name] and limb and limb:IsA("BasePart") then
				rest[name] = root.CFrame:ToObjectSpace(limb.CFrame)
			end
		end
	end
	return rest
end

local function measureLimbs(
	character: Model,
	rest: { [string]: CFrame }
): { [string]: OutfitFit.Limb }
	local limbs: { [string]: OutfitFit.Limb } = {}
	for name in OutfitPen.body do
		local limb, place = character:FindFirstChild(name), rest[name]
		if limb and limb:IsA("BasePart") and place then
			local at, size = place.Position, limb.Size
			limbs[name] = {
				at = { x = at.X, y = at.Y, z = at.Z },
				size = { x = size.X, y = size.Y, z = size.Z },
			}
		end
	end
	return limbs
end

-- Étirement d'une forme tournée : chacun de ses axes suit ceux du corps qu'il longe.
local function stretchSize(size: Vector3, turn: CFrame, stretch: Vector3): Vector3
	local function along(axis: Vector3): number
		local parts = axis:Abs()
		return parts:Dot(stretch) / (parts.X + parts.Y + parts.Z)
	end
	return size * Vector3.new(along(turn.RightVector), along(turn.UpVector), along(turn.LookVector))
end

local function createPart(piece: OutfitPen.Piece, size: Vector3): Part
	local shape = piece.shape
	local part = Instance.new("Part")
	part.Name = piece.name
	if piece.isHeld then
		part:SetAttribute("IsHeld", true)
	end
	part.Size = size
	if shape == "ball" then
		-- Une boule de Roblox reste ronde. Ce modèle accepte d'être aplati ou allongé.
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	elseif shape == "cylinder" then
		-- Un cylindre de Roblox est couché.
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(size.Y, size.X, size.Z)
	elseif shape == "wedge" then
		part.Shape = Enum.PartType.Wedge
	elseif shape == "corner" then
		part.Shape = Enum.PartType.CornerWedge
	end
	-- Lisse le plus souvent : le tissu de Roblox assombrit beaucoup les couleurs.
	part.Material = (Enum.Material :: any)[piece.material]
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	-- L'ombre des grandes formes suffit.
	part.CastShadow = size.X * size.Y * size.Z > SHADOW_VOLUME
	return part
end

function OutfitModel.find(character: Model): Instance?
	return character:FindFirstChild(FOLDER_NAME)
end

-- Vrai si la tenue est là et cache bien le corps. Roblox peut donner de nouveaux membres à un
-- personnage déjà habillé : la tenue tombe, et ces membres se voient.
function OutfitModel.isWorn(character: Model): boolean
	local outfit = OutfitModel.find(character)
	if not outfit or #outfit:GetChildren() == 0 then
		return false
	end
	for name in OutfitPen.body do
		local limb = character:FindFirstChild(name)
		if name ~= "Head" and limb and limb:IsA("BasePart") and limb.Transparency < 1 then
			return false
		end
	end
	return true
end

local function getAnimator(character: Model): Animator?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid:FindFirstChildOfClass("Animator")
end

-- La tenue a un objet à tenir, comme un sceptre.
function OutfitModel.isHolding(character: Model): boolean
	local outfit = OutfitModel.find(character)
	for _, part in if outfit then outfit:GetChildren() else {} do
		if part:GetAttribute("IsHeld") then
			return true
		end
	end
	return false
end

-- Règle la lumière de la tenue, comme celle d'un bâton. Sans effet si elle n'en a pas.
function OutfitModel.setLight(character: Model, range: number, brightness: number)
	local outfit = OutfitModel.find(character)
	for _, item in if outfit then outfit:GetDescendants() else {} do
		if item:IsA("PointLight") then
			item.Range = range
			item.Brightness = brightness
		end
	end
end

-- Tend le bras droit tant que la tenue a un objet à tenir. Lancé par le serveur, tous le voient.
function OutfitModel.hold(character: Model)
	local animator = getAnimator(character)
	if not animator or not OutfitModel.isHolding(character) then
		return
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = Config.outfit.holdAnimation
	local track = animator:LoadAnimation(animation)
	track.Name = HOLD_TRACK
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = true
	track:Play()
end

-- Tenue d'un corps gelé. Rien en main : un sceptre dépasserait de la glace. Rien ne brille : on
-- trouverait le corps de loin. Tout est ancré : sans ses attaches, la copie est plus légère.
function OutfitModel.freeze(body: Model)
	local outfit = OutfitModel.find(body)
	if not outfit then
		return
	end
	for _, part in outfit:GetChildren() do
		if part:GetAttribute("IsHeld") then
			part:Destroy()
		elseif part:IsA("BasePart") then
			if part.Material == Enum.Material.Neon then
				part.Material = Enum.Material.SmoothPlastic
			end
			local weld = part:FindFirstChildOfClass("WeldConstraint")
			if weld then
				weld:Destroy()
			end
		end
	end
end

function OutfitModel.remove(character: Model)
	local animator = getAnimator(character)
	for _, track in if animator then animator:GetPlayingAnimationTracks() else {} do
		if track.Name == HOLD_TRACK then
			track:Stop()
		end
	end
	local old = OutfitModel.find(character)
	if old then
		old:Destroy()
		setLimbsHidden(character, false)
	end
end

-- Couleur du joueur dans la tenue portée, pour lui en montrer une autre dans la boutique.
function OutfitModel.getColor(character: Model): Color3?
	local outfit = OutfitModel.find(character)
	local color = outfit and outfit:GetAttribute("PlayerColor")
	return if typeof(color) == "Color3" then color else nil
end

function OutfitModel.dress(character: Model, outfit: Outfits.Outfit, playerColor: Color3)
	local head = character:FindFirstChild("Head")
	local skin = if head and head:IsA("BasePart") then head.Color else DEFAULT_SKIN
	local function getColor(name: string): Color3
		if name == "player" then
			return playerColor
		elseif name == "playerShade" then
			return playerColor:Lerp(Color3.new(), SHADE)
		elseif name == "skin" then
			return skin
		end
		return Color3.fromHex(name)
	end

	OutfitModel.remove(character)
	removeOldClothes(character)
	hideAccessories(character, outfit.hides)

	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder:SetAttribute("PlayerColor", playerColor)
	local rest = getRest(character)
	local limbs = measureLimbs(character, rest)
	for _, piece in outfit.pieces do
		local limb = character:FindFirstChild(piece.limb)
		local at, stretch = OutfitFit.place(limbs, piece.limb, piece.at)
		if not at or not stretch or not limb or not limb:IsA("BasePart") then
			continue
		end
		local turn =
			CFrame.Angles(math.rad(piece.turn.x), math.rad(piece.turn.y), math.rad(piece.turn.z))
		local size = stretchSize(
			Vector3.new(piece.size.x, piece.size.y, piece.size.z),
			turn,
			Vector3.new(stretch.x, stretch.y, stretch.z)
		)
		local part = createPart(piece, size)
		part.Color = getColor(piece.color)
		if piece.effect then
			OutfitEffects.add(part, piece.effect)
		end
		-- Place sur le personnage debout, puis par rapport au membre, qui peut être en mouvement.
		local place = rest[piece.limb]:Inverse() * CFrame.new(at.x, at.y, at.z) * turn
		if piece.shape == "cylinder" then
			place *= CFrame.Angles(0, 0, math.rad(90))
		end
		part.CFrame = limb.CFrame * place
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = limb
		weld.Part1 = part
		weld.Parent = part
		part.Parent = folder
	end
	folder.Parent = character
	-- Jamais un joueur invisible, même si son corps n'a pas pu être mesuré.
	setLimbsHidden(character, #folder:GetChildren() > 0)
end

return OutfitModel

--!strict
-- Décor des lampes rares : flammes, étoiles, citrouille. Aucun décor n'ajoute de lumière.

local BLACK = Color3.fromRGB(30, 20, 15)
local GREEN = Color3.fromRGB(70, 120, 50)

local LampModel = {}

local function addPart(decor: Folder, lamp: BasePart, size: Vector3, place: Vector3, color: Color3)
	local part = Instance.new("Part")
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Massless = true
	part.CFrame = lamp.CFrame * CFrame.new(place)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = lamp
	weld.Part1 = part
	weld.Parent = part
	part.Parent = decor
end

local decorators: { [string]: (decor: Folder, lamp: BasePart) -> () } = {
	flame = function(_, lamp)
		local fire = Instance.new("Fire")
		fire.Size = 2
		fire.Heat = 2
		fire.Parent = lamp
	end,
	stars = function(_, lamp)
		local stars = Instance.new("ParticleEmitter")
		stars.Color = ColorSequence.new(lamp.Color)
		stars.Size = NumberSequence.new(0.25)
		stars.Lifetime = NumberRange.new(0.5, 0.9)
		stars.Speed = NumberRange.new(0.6)
		stars.SpreadAngle = Vector2.new(180, 180)
		stars.Rate = 6
		stars.LockedToPart = true
		stars.Parent = lamp
	end,
	-- Le visage regarde vers l'extérieur, du côté droit du joueur.
	pumpkin = function(decor, lamp)
		addPart(decor, lamp, Vector3.new(0.1, 0.18, 0.1), Vector3.new(0, 0.34, 0), GREEN)
		addPart(decor, lamp, Vector3.new(0.06, 0.1, 0.1), Vector3.new(0.27, 0.07, -0.11), BLACK)
		addPart(decor, lamp, Vector3.new(0.06, 0.1, 0.1), Vector3.new(0.27, 0.07, 0.11), BLACK)
		addPart(decor, lamp, Vector3.new(0.06, 0.06, 0.28), Vector3.new(0.26, -0.11, 0), BLACK)
	end,
}

-- Met le décor de la lampe `name`, ou aucun pour une lampe gratuite. Appeler après avoir choisi
-- la couleur.
function LampModel.dress(lamp: BasePart, name: string)
	local old = lamp:FindFirstChildOfClass("Folder")
	if old then
		if old.Name == name then
			return
		end
		old:Destroy()
		for _, item in lamp:GetChildren() do
			if item:IsA("Fire") or item:IsA("ParticleEmitter") then
				item:Destroy()
			end
		end
	end
	local decorate = decorators[name]
	if decorate then
		local decor = Instance.new("Folder")
		decor.Name = name
		decorate(decor, lamp)
		decor.Parent = lamp
	end
end

-- Allumée la nuit seulement, décor compris.
function LampModel.setLit(lamp: BasePart, isLit: boolean)
	for _, item in lamp:GetChildren() do
		if item:IsA("Light") or item:IsA("Fire") or item:IsA("ParticleEmitter") then
			(item :: any).Enabled = isLit
		end
	end
end

return LampModel

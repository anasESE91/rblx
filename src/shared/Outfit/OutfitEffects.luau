--!strict
-- Lumière et particules d'une tenue. Les mêmes pour un humain et pour un clone. Un corps gelé et un
-- rôdeur n'en ont pas.

local Config = require(script.Parent.Parent.Config)

local OutfitEffects = {}

local function createParticles(settings: Config.Particles): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(Color3.fromHex(settings.color))
	particles.Size = NumberSequence.new(settings.size, 0)
	particles.Rate = settings.rate
	particles.Lifetime = NumberRange.new(settings.seconds * 0.6, settings.seconds)
	particles.Speed = NumberRange.new(settings.speed * 0.4, settings.speed)
	particles.SpreadAngle = Vector2.new(180, 180)
	-- Toujours vers le haut ou le bas du monde, même quand le bras bouge.
	particles.Acceleration = Vector3.new(0, settings.rise, 0)
	particles.LightEmission = settings.glow
	return particles
end

local effects: { [string]: (part: BasePart) -> () } = {
	magic = function(part)
		local settings = Config.outfit.magic
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex(settings.particles.color)
		light.Range = settings.lightRange
		light.Brightness = settings.lightBrightness
		light.Parent = part
		createParticles(settings.particles).Parent = part
	end,
	snow = function(part)
		createParticles(Config.outfit.snow).Parent = part
	end,
}

-- Noms acceptés par les dessins.
function OutfitEffects.add(part: BasePart, name: string)
	local effect = effects[name]
	assert(effect, `Effet inconnu : {name}`)
	effect(part)
end

return OutfitEffects

--!strict
-- Tempête, jour, nuit et surprises : le serveur choisit, l'appareil du joueur fait la transition.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ChaletController = require(script.Parent.ChaletController)
local Config = require(ReplicatedStorage.Shared.Config)

type Look = { [string]: any }

local NIGHT: Look = {
	ClockTime = 0,
	Brightness = 0.6,
	Ambient = Color3.fromRGB(62, 68, 92),
	OutdoorAmbient = Color3.fromRGB(56, 64, 92),
	FogColor = Color3.fromRGB(24, 30, 46),
	FogStart = 6,
	FogEnd = Config.weather.nightViewDistance,
}

local function changeNight(changes: Look): Look
	local look = table.clone(NIGHT)
	for name, value in changes do
		look[name] = value
	end
	return look
end

local LOOKS: { [string]: Look } = {
	night = NIGHT,
	gust = changeNight({
		FogColor = Color3.fromRGB(44, 52, 72),
		FogStart = 2,
		FogEnd = Config.surprise.gustViewDistance,
	}),
	lampsOut = changeNight({
		Brightness = NIGHT.Brightness * Config.surprise.darkShare,
		Ambient = Color3.new():Lerp(NIGHT.Ambient, Config.surprise.darkShare),
		OutdoorAmbient = Color3.new():Lerp(NIGHT.OutdoorAmbient, Config.surprise.darkShare),
	}),
	day = {
		ClockTime = 9,
		Brightness = 1.8,
		Ambient = Color3.fromRGB(120, 126, 138),
		OutdoorAmbient = Color3.fromRGB(140, 146, 158),
		FogColor = Color3.fromRGB(196, 206, 222),
		FogStart = 20,
		FogEnd = Config.weather.dayViewDistance,
	},
}

local LAMP_COLOR = Color3.fromRGB(255, 190, 100)

local WeatherController = {}

local currentWeather: string? = nil
local currentLook: string? = nil

-- Ambiance à montrer. Une rafale ne se sent que dehors.
local function pickLook(weather: string): string
	local surprise = workspace:GetAttribute("Surprise")
	if weather == "night" and surprise == "gust" and not ChaletController.isInside() then
		return "gust"
	elseif weather == "night" and surprise == "lampsOut" then
		return "lampsOut"
	end
	return weather
end

local function updateLook()
	local weather = Lighting:GetAttribute("Weather") :: string?
	local look = if weather then pickLook(weather) else nil
	if not look or look == currentLook or not LOOKS[look] then
		return
	end
	-- À l'arrivée du joueur, rien à faire évoluer.
	local seconds = if not currentWeather
		then 0
		elseif weather ~= currentWeather then Config.weather.transitionSeconds
		else Config.surprise.transitionSeconds
	currentWeather, currentLook = weather, look
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	TweenService:Create(Lighting, info, LOOKS[look]):Play()
end

local function createLocalPart(size: Vector3, position: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = size
	part.Position = position
	return part
end

-- Le brouillard ne couvre pas le ciel. Ces murs lointains, toujours noyés dans le brouillard,
-- cachent le ciel et la forme des arbres au loin.
local function buildStormWalls(parent: Instance)
	local far = 400
	local walls = {
		{ Vector3.new(far * 2, far, 4), Vector3.new(0, far / 2 - 20, far) },
		{ Vector3.new(far * 2, far, 4), Vector3.new(0, far / 2 - 20, -far) },
		{ Vector3.new(4, far, far * 2), Vector3.new(far, far / 2 - 20, 0) },
		{ Vector3.new(4, far, far * 2), Vector3.new(-far, far / 2 - 20, 0) },
		{ Vector3.new(far * 2, 4, far * 2), Vector3.new(0, far - 20, 0) },
	}
	for _, wall in walls do
		createLocalPart(wall[1], wall[2]).Parent = parent
	end
end

-- Pendant une rafale, la neige tombe plus dru et part de côté.
local function setGust(flakes: ParticleEmitter, isGust: boolean)
	flakes.Rate = if isGust then 260 else 140
	flakes.Speed = if isGust then NumberRange.new(18, 24) else NumberRange.new(9, 13)
	flakes.Acceleration = if isGust then Vector3.new(24, 0, 12) else Vector3.new(6, 0, 3)
end

local function buildSnow(parent: Instance): (Part, ParticleEmitter)
	local cloud = createLocalPart(Vector3.new(70, 1, 70), Vector3.zero)
	cloud.Transparency = 1
	cloud.Parent = parent

	local flakes = Instance.new("ParticleEmitter")
	flakes.EmissionDirection = Enum.NormalId.Bottom
	flakes.Lifetime = NumberRange.new(2.5, 3.5)
	flakes.Size = NumberSequence.new(0.25)
	flakes.Color = ColorSequence.new(Color3.new(1, 1, 1))
	flakes.LightEmission = 0.2
	setGust(flakes, false)
	flakes.Parent = cloud
	return cloud, flakes
end

-- Une étiquette n'est pas cachée par le brouillard : elle guide les joueurs vers le chalet.
local function buildBeacon(parent: Instance): BillboardGui
	local anchor = createLocalPart(Vector3.one, Vector3.new(0, 20, 0))
	anchor.Transparency = 1
	anchor.Parent = parent

	local beacon = Instance.new("BillboardGui")
	beacon.AlwaysOnTop = true
	beacon.LightInfluence = 0
	beacon.Size = UDim2.fromOffset(56, 56)
	beacon.Adornee = anchor
	for _, ring in { { 1, 0.85 }, { 0.6, 0.65 }, { 0.25, 0.1 } } do
		local glow = Instance.new("Frame")
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.5)
		glow.Size = UDim2.fromScale(ring[1], ring[1])
		glow.BackgroundColor3 = LAMP_COLOR
		glow.BackgroundTransparency = ring[2]
		glow.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = glow
		glow.Parent = beacon
	end
	beacon.Parent = anchor
	return beacon
end

function WeatherController.start()
	local storm = Instance.new("Folder")
	storm.Name = "Storm"
	buildStormWalls(storm)
	local cloud, flakes = buildSnow(storm)
	local beacon = buildBeacon(storm)
	storm.Parent = workspace

	local map = workspace:WaitForChild("Map")
	local roofsOnly = RaycastParams.new()
	roofsOnly.FilterType = Enum.RaycastFilterType.Include
	roofsOnly.FilterDescendantsInstances = { map:WaitForChild("Chalet"), map:WaitForChild("Salon") }

	updateLook()
	local wasGust = false
	RunService.Heartbeat:Connect(function()
		updateLook()
		local isGust = currentLook == "gust"
		if isGust ~= wasGust then
			wasGust = isGust
			setGust(flakes, isGust)
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local eye = camera.CFrame.Position
		cloud.Position = eye + Vector3.yAxis * 18
		-- Pas de neige sous le toit.
		flakes.Enabled = workspace:Raycast(eye, Vector3.yAxis * 60, roofsOnly) == nil
		-- Une rafale cache aussi la lumière du chalet.
		beacon.Enabled = not isGust
			and (eye * Vector3.new(1, 0, 1)).Magnitude > Config.weather.beaconFrom
	end)
end

return WeatherController

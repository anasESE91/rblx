--!strict
-- Sons du jeu, joués seulement sur l'appareil du joueur.
--
-- Ils ne dépendent que de ce que le joueur voit déjà : la météo, le feu, la panne, les corps et
-- les joueurs proches. Un remplacement ne déclenche aucun son chez les autres.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local ChaletController = require(script.Parent.ChaletController)
local Config = require(ReplicatedStorage.Shared.Config)

local SoundController = {}

local FADE = TweenInfo.new(1)

-- Volume visé par les sons continus, pour ne pas relancer un fondu déjà en cours.
local targets: { [Sound]: number } = {}
local foundBodies: { [string]: boolean } = {}
local discovery: Sound? = nil
local heartbeat: Sound? = nil

-- nil tant que le son n'est pas choisi dans Config : le jeu marche sans.
local function createSound(
	name: string,
	choice: { id: number, volume: number },
	parent: Instance,
	isLooped: boolean
): Sound?
	if choice.id == 0 then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{choice.id}`
	sound.Volume = if isLooped then 0 else choice.volume
	sound.Looped = isLooped
	sound.Parent = parent
	if isLooped then
		sound:Play()
	end
	return sound
end

local function fadeTo(sound: Sound?, volume: number)
	if sound and targets[sound] ~= volume then
		targets[sound] = volume
		TweenService:Create(sound, FADE, { Volume = volume }):Play()
	end
end

-- Une seule fois par corps, reconnu à sa place : il est renvoyé à chaque fois qu'on s'approche.
function SoundController.onBodyShown(body: Model)
	local place = tostring(body:GetPivot().Position)
	if discovery and not foundBodies[place] then
		foundBodies[place] = true
		discovery:Play()
	end
end

-- Un battement de cœur, plus fort quand `strength` approche de 1.
function SoundController.beat(strength: number)
	if heartbeat then
		heartbeat.Volume = Config.sounds.heartbeat.volume * strength
		heartbeat:Play()
	end
end

function SoundController.setPhase(phase: string)
	if phase == "lobby" then
		table.clear(foundBodies)
	end
end

local function reportMissing()
	for _, name in { "storm", "fire", "breakdown", "discovery", "heartbeat" } do
		if (Config.sounds :: any)[name].id == 0 then
			print(`[Remplacé] Son « {name} » pas encore choisi`)
		end
	end
end

local function findFirePoint(): Instance?
	local map = workspace:FindFirstChild("Map")
	local chalet = map and map:FindFirstChild("Chalet")
	return if chalet then chalet:FindFirstChild("FirePoint") else nil
end

function SoundController.start()
	if RunService:IsStudio() then
		reportMissing()
	end
	discovery = createSound("discovery", Config.sounds.discovery, SoundService, false)
	heartbeat = createSound("heartbeat", Config.sounds.heartbeat, SoundService, false)
	local storm = createSound("storm", Config.sounds.storm, SoundService, true)
	local breakdown = createSound("breakdown", Config.sounds.breakdown, SoundService, false)
	if breakdown then
		workspace:GetAttributeChangedSignal("GeneratorBroken"):Connect(function()
			if workspace:GetAttribute("GeneratorBroken") then
				breakdown:Play()
			end
		end)
	end

	task.spawn(function()
		local fire: Sound? = nil
		while true do
			local isNight = Lighting:GetAttribute("Weather") == "night"
			local share = if not isNight
				then Config.sounds.storm.dayShare
				elseif ChaletController.isInside() then Config.sounds.storm.insideShare
				else 1
			if workspace:GetAttribute("Surprise") == "gust" then
				share *= Config.sounds.storm.gustFactor
			end
			fadeTo(storm, Config.sounds.storm.volume * share)

			-- Loin du chalet, Roblox peut retirer le feu, et le son avec lui.
			local firePoint = findFirePoint()
			if firePoint and (not fire or not fire.Parent) then
				fire = createSound("fire", Config.sounds.fire, firePoint, true)
			end
			local level = workspace:GetAttribute("FireLevel")
			local isBurning = type(level) == "number" and level > 0
			fadeTo(fire, if isBurning then Config.sounds.fire.volume else 0)
			task.wait(Config.sounds.checkSeconds)
		end
	end)
end

return SoundController

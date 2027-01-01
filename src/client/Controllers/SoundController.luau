--!strict
-- Sons du jeu, joués seulement sur l'appareil du joueur.
--
-- Ils ne dépendent que de ce que le joueur voit déjà : la météo, le feu, la panne, les corps et
-- les joueurs proches. Un remplacement ne déclenche aucun son chez les autres.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local ChaletController = require(script.Parent.ChaletController)
local Config = require(ReplicatedStorage.Shared.Config)

type Choice = { id: number, stock: string, speed: number, volume: number }

local SoundController = {}

local FADE = TweenInfo.new(1)
-- Sons que Roblox donne à chaque personnage, sous ces noms.
local STOCK: { [string]: string } = {
	FreeFalling = "rbxasset://sounds/action_falling.ogg",
	Landing = "rbxasset://sounds/action_jump_land.mp3",
}

-- Volume visé par les sons continus, pour ne pas relancer un fondu déjà en cours.
local targets: { [Sound]: number } = {}
local foundBodies: { [string]: boolean } = {}
local discovery: Sound? = nil
-- Un ou deux coups par battement.
local heartbeats: { Sound } = {}
-- Sons de Roblox en service, et leur nom dans le personnage.
local stocks: { [Sound]: string } = {}

-- Un choc trop net devient un coup sourd, avec ou sans écho.
local function muffle(sound: Sound, hasEcho: boolean)
	local filter = Instance.new("EqualizerSoundEffect")
	filter.HighGain = -50
	filter.MidGain = -10
	filter.LowGain = 6
	filter.Parent = sound
	if hasEcho then
		local echo = Instance.new("ReverbSoundEffect")
		echo.DecayTime = 4
		echo.WetLevel = 2
		echo.Parent = sound
	end
end

-- nil sans numéro ni son de Roblox dans Config : le jeu marche sans.
local function createSound(
	name: string,
	choice: Choice,
	parent: Instance,
	isLooped: boolean
): Sound?
	local stock = if choice.id == 0 then STOCK[choice.stock] else nil
	if choice.id == 0 and not stock then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = stock or `rbxassetid://{choice.id}`
	if stock then
		stocks[sound] = choice.stock
		sound.PlaybackSpeed = choice.speed
		if choice.stock == "Landing" then
			muffle(sound, name ~= "heartbeat")
		end
	end
	sound.Volume = if isLooped then 0 else choice.volume
	sound.Looped = isLooped
	sound.Parent = parent
	if isLooped then
		sound:Play()
	end
	return sound
end

-- Roblox peut renommer ses fichiers : ceux du personnage font foi. Renvoie vrai une fois vérifiés.
local function matchStocks(): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:FindFirstChild("Landing") then
		return false
	end
	for sound, name in stocks do
		local original = root:FindFirstChild(name)
		if original and original:IsA("Sound") and original.SoundId ~= sound.SoundId then
			sound.SoundId = original.SoundId
			if sound.Looped then
				sound:Play()
			end
		end
	end
	return true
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
	local volume = Config.sounds.heartbeat.volume * strength
	for index, sound in heartbeats do
		if index == 1 then
			sound.Volume = volume
			sound:Play()
		else
			sound.Volume = volume * Config.sounds.secondBeatShare
			task.delay(Config.sounds.secondBeatSeconds, sound.Play, sound)
		end
	end
end

function SoundController.setPhase(phase: string)
	if phase == "lobby" then
		table.clear(foundBodies)
	end
end

local function reportMissing()
	for _, name in { "storm", "fire", "breakdown", "discovery", "heartbeat" } do
		local choice: Choice = (Config.sounds :: any)[name]
		if choice.id == 0 then
			local now = if STOCK[choice.stock] then "celui de Roblox en attendant" else "muet"
			print(`[Remplacé] Son « {name} » pas encore envoyé : {now}`)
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
	-- Un son envoyé sur Roblox contient déjà les deux coups.
	for _ = 1, if Config.sounds.heartbeat.id == 0 then 2 else 1 do
		local beat = createSound("heartbeat", Config.sounds.heartbeat, SoundService, false)
		if beat then
			table.insert(heartbeats, beat)
		end
	end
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
		local areMatched = false
		while true do
			areMatched = areMatched or matchStocks()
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

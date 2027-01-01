--!strict
-- Surprise de la nuit : une par nuit, la même pour tous, quel que soit leur rôle. Son nom et son
-- moment restent dans la mémoire du serveur. L'attribut, copié chez tous les joueurs, n'est écrit
-- que lorsqu'elle commence : un tricheur ne peut pas la lire à l'avance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local MatchService = require(ServerScriptService.Server.Services.MatchService)
local Surprise = require(ServerScriptService.Server.Domain.Surprise)

local SurpriseService = {}

local random = Random.new()
local handlers: { (kind: Surprise.Kind?) -> () } = {}
-- Surprise en cours, et la dernière de la partie.
local current: Surprise.Kind? = nil
local last: Surprise.Kind? = nil
-- Vide quand aucune surprise n'est prévue.
local startsAt: number? = nil
local endsAt = 0

local function set(kind: Surprise.Kind?)
	current = kind
	workspace:SetAttribute("Surprise", kind)
	for _, handler in handlers do
		handler(kind)
	end
end

local function begin(kind: Surprise.Kind)
	last = kind
	startsAt = nil
	endsAt = os.clock() + Config.surprise.seconds[kind]
	set(kind)
	if RunService:IsStudio() then
		print(`[Test] Surprise : {kind}`)
	end
end

function SurpriseService.areLampsOut(): boolean
	return current == "lampsOut"
end

-- `handler` est appelé au début et à la fin de chaque surprise. À la fin, il ne reçoit rien.
function SurpriseService.onChange(handler: (kind: Surprise.Kind?) -> ())
	table.insert(handlers, handler)
end

-- Lance tout de suite la surprise suivante de la liste. Sert aux tests dans Studio.
function SurpriseService.showNext()
	if MatchService.getPhase() ~= "night" then
		print("[Test] Les surprises n'arrivent que la nuit")
		return
	end
	local index = if last then table.find(Surprise.kinds, last) or 0 else 0
	begin(Surprise.kinds[index % #Surprise.kinds + 1])
end

-- `canFireDip` dit si le feu est assez fort pour faiblir.
function SurpriseService.start(canFireDip: () -> boolean)
	MatchService.onPhase(function(state)
		if current then
			set(nil)
		end
		if state.phase == "lobby" then
			last = nil
		end
		startsAt = if state.phase == "night"
			then os.clock() + Surprise.pickMoment(random:NextNumber(), Config.surprise)
			else nil
	end)

	local function update()
		local now = os.clock()
		if startsAt and now >= startsAt then
			begin(Surprise.pick(random:NextNumber(), last, canFireDip()))
		elseif current and now >= endsAt then
			set(nil)
		end
	end
	task.spawn(function()
		while true do
			-- Dans un fil à part : une erreur ne doit pas arrêter les surprises.
			task.spawn(update)
			task.wait(Config.surprise.checkSeconds)
		end
	end)
end

return SurpriseService

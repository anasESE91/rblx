local Config = require("../src/shared/Config")
local MatchFlow = require("../src/server/Domain/MatchFlow")

local SETTINGS = Config.match
local FULL = { playerCount = 4, humanCount = 4 }

-- Avance seconde par seconde. Renvoie les phases traversées et l'heure du retour au salon.
local function play(state, situationAt)
	local phases = { state.phase }
	local now = 0
	while state.phase ~= "lobby" do
		now += 1
		assert(now < 5000, "la partie ne finit jamais")
		local after = MatchFlow.step(state, now, situationAt(now), SETTINGS)
		if after ~= state then
			table.insert(phases, after.phase)
		end
		state = after
	end
	return table.concat(phases, " "), now, state
end

return {
	["une partie complète suit toutes les phases"] = function()
		local phases, duration, state = play(MatchFlow.start(0, SETTINGS), function()
			return FULL
		end)
		assert(phases == "intro night day night day night dawn result lobby", phases)
		assert(duration >= 540 and duration <= 660, `durée : {duration} s`)
		assert(not state.aborted)
	end,

	["les nuits sont numérotées"] = function()
		local state = MatchFlow.start(0, SETTINGS)
		assert(state.night == 0)
		state = MatchFlow.step(state, SETTINGS.introSeconds, FULL, SETTINGS)
		assert(state.phase == "night" and state.night == 1)
		assert(state.endsAt == SETTINGS.introSeconds + SETTINGS.nightSeconds)
	end,

	["la partie finit plus tôt s'il n'y a plus d'humain"] = function()
		local phases = play(MatchFlow.start(0, SETTINGS), function(now)
			return { playerCount = 4, humanCount = if now < 60 then 1 else 0 }
		end)
		assert(phases == "intro night dawn result lobby", phases)
	end,

	["la partie finit aussi pendant le jour s'il n'y a plus d'humain"] = function()
		local dayStart = SETTINGS.introSeconds + SETTINGS.nightSeconds
		local phases = play(MatchFlow.start(0, SETTINGS), function(now)
			return { playerCount = 4, humanCount = if now < dayStart + 10 then 1 else 0 }
		end)
		assert(phases == "intro night day dawn result lobby", phases)
	end,

	["la partie s'arrête à moins de 2 joueurs"] = function()
		local phases, duration, state = play(MatchFlow.start(0, SETTINGS), function(now)
			return { playerCount = if now < 50 then 2 else 1, humanCount = 1 }
		end)
		assert(phases == "intro night lobby", phases)
		assert(duration == 50 and state.aborted)
	end,

	["le résultat reste affiché quand les joueurs partent"] = function()
		local state = { phase = "result", night = 3, endsAt = 100, aborted = false }
		local nobody = { playerCount = 1, humanCount = 0 }
		assert(MatchFlow.step(state, 99, nobody, SETTINGS) == state)
		local after = MatchFlow.step(state, 100, nobody, SETTINGS)
		assert(after.phase == "lobby" and not after.aborted)
	end,

	["rien ne change avant l'heure"] = function()
		local state = MatchFlow.start(0, SETTINGS)
		assert(MatchFlow.step(state, SETTINGS.introSeconds - 0.1, FULL, SETTINGS) == state)
		local lobby = MatchFlow.newLobby()
		assert(MatchFlow.step(lobby, 10000, FULL, SETTINGS) == lobby)
	end,
}

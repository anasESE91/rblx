local RateLimiter = require("../src/server/Domain/RateLimiter")

local ALICE, BOB = 1, 2

-- Envoie `count` demandes et renvoie le nombre de demandes acceptées.
local function send(limiter, userId, name, count, now)
	local accepted = 0
	for _ = 1, count do
		if limiter.allow(userId, name, now) then
			accepted += 1
		end
	end
	return accepted
end

return {
	["les demandes au-dessus de la limite sont refusées"] = function()
		local limiter = RateLimiter.new(3, 5)
		assert(send(limiter, ALICE, "SetReady", 100, 0) == 3)
	end,

	["la limite se compte par joueur"] = function()
		local limiter = RateLimiter.new(3, 5)
		send(limiter, ALICE, "SetReady", 100, 0)
		assert(send(limiter, BOB, "SetReady", 3, 0) == 3)
	end,

	["la limite se compte par type de message"] = function()
		local limiter = RateLimiter.new(3, 5)
		send(limiter, ALICE, "SetReady", 100, 0)
		assert(send(limiter, ALICE, "CastVote", 3, 0) == 3)
	end,

	["les demandes sont de nouveau acceptées après l'attente"] = function()
		local limiter = RateLimiter.new(3, 5)
		send(limiter, ALICE, "SetReady", 100, 10)
		assert(send(limiter, ALICE, "SetReady", 1, 14.9) == 0)
		assert(send(limiter, ALICE, "SetReady", 100, 15) == 3)
	end,

	["un joueur parti est oublié"] = function()
		local limiter = RateLimiter.new(3, 5)
		send(limiter, ALICE, "SetReady", 100, 0)
		limiter.forget(ALICE)
		assert(send(limiter, ALICE, "SetReady", 3, 0) == 3)
	end,
}

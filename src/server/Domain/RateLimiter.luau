--!strict
-- Limite le nombre de demandes de chaque joueur, séparément pour chaque type de message.

type Window = {
	startedAt: number,
	count: number,
}

local RateLimiter = {}

function RateLimiter.new(maxPerWindow: number, windowSeconds: number)
	local windowsByUser: { [number]: { [string]: Window } } = {}
	local limiter = {}

	-- `now` est l'heure en secondes. Une demande refusée compte aussi.
	function limiter.allow(userId: number, name: string, now: number): boolean
		local windows = windowsByUser[userId] or {}
		windowsByUser[userId] = windows

		local window = windows[name]
		if not window or now - window.startedAt >= windowSeconds then
			window = { startedAt = now, count = 0 }
			windows[name] = window
		end
		window.count += 1
		return window.count <= maxPerWindow
	end

	-- À appeler au départ d'un joueur, sinon la mémoire du serveur se remplit.
	function limiter.forget(userId: number)
		windowsByUser[userId] = nil
	end

	return limiter
end

return RateLimiter

local Config = require("../src/shared/Config")
local Silhouette = require("../src/shared/Silhouette")

local SETTINGS = Config.silhouettes
local FRAME = 1 / 60

-- Fait vivre une silhouette et rend la durée avant sa disparition.
local function live(roll: number, mayStayAt: (seconds: number) -> boolean): (number, number)
	local state = Silhouette.begin(roll, SETTINGS)
	local seconds, highest = 0, 0
	while not Silhouette.isGone(state) do
		state = Silhouette.advance(state, mayStayAt(seconds), FRAME, SETTINGS)
		seconds += FRAME
		highest = math.max(highest, state.level)
		assert(seconds < 60, "elle ne part jamais")
	end
	return seconds, highest
end

return {
	["un humain et un clone seuls en voient autant, un rôdeur aucune"] = function()
		assert(Silhouette.canAppear(true, "human") and Silhouette.canAppear(true, "clone"))
		assert(not Silhouette.canAppear(true, "prowler"))
		for _, role in { "human", "clone", "prowler" } do
			assert(not Silhouette.canAppear(false, role), role)
		end
	end,

	["elle reste rare"] = function()
		local shortest = Silhouette.pickWait(0, SETTINGS)
		assert(shortest == SETTINGS.waitShortest)
		assert(Silhouette.pickWait(1, SETTINGS) == SETTINGS.waitLongest)
		-- Pas avant que la tempête puisse frapper : le premier signe de danger reste le froid.
		assert(shortest > Config.isolation.seconds)
		assert(Config.match.nightSeconds / SETTINGS.waitLongest <= 5)
	end,

	["elle apparaît dans l'écran, à gauche comme à droite, sans être au centre"] = function()
		-- Ordinateur, téléphone couché, téléphone debout.
		for _, aspect in { 16 / 9, 844 / 390, 390 / 844 } do
			local edge = math.atan(math.tan(math.rad(70) / 2) * aspect)
			for _, roll in { 0, 0.5, 1 } do
				local right = Silhouette.pickTurn(0.9, roll, 70, aspect, SETTINGS)
				local left = Silhouette.pickTurn(0.1, roll, 70, aspect, SETTINGS)
				assert(right > 0 and left == -right)
				assert(right >= edge * 0.1 and right <= edge * 0.8, `{aspect} : {right}`)
			end
		end
	end,

	["elle vient doucement, puis repart seule"] = function()
		for _, roll in { 0, 1 } do
			local seconds, highest = live(roll, function()
				return true
			end)
			local stay = if roll == 0 then SETTINGS.stayShortest else SETTINGS.stayLongest
			assert(highest == 1, "elle doit être vue en entier")
			assert(math.abs(seconds - stay - SETTINGS.fadeOutSeconds) < 0.1, seconds)
		end
		-- Aucune apparition brutale.
		local first = Silhouette.advance(Silhouette.begin(0, SETTINGS), true, 0.1, SETTINGS)
		assert(first.level < 0.15)
	end,

	["elle part dès qu'on n'est plus seul, et ne revient pas"] = function()
		local seconds = live(1, function(now)
			return now < 2 or now > 2.1
		end)
		assert(seconds < 2 + SETTINGS.fadeOutSeconds + 0.1, seconds)
	end,

	["elle s'efface quand on s'approche"] = function()
		local state = { level = 1, seconds = 2, staySeconds = 5, isLeaving = false }
		local far = SETTINGS.approachStuds
		assert(Silhouette.getOpacity(state, 0, SETTINGS) == 1)
		assert(math.abs(Silhouette.getOpacity(state, far / 2, SETTINGS) - 0.5) < 1e-9)
		assert(Silhouette.getOpacity(state, far, SETTINGS) == 0)
		-- Reculer ne la rend pas plus nette.
		assert(Silhouette.getOpacity(state, -5, SETTINGS) == 1)
		-- Le joueur ne peut jamais l'atteindre.
		assert(SETTINGS.keepAway - far > 6)
	end,

	["elle se tient au bord du brouillard"] = function()
		assert(SETTINGS.nearest < SETTINGS.farthest)
		assert(SETTINGS.farthest < Config.weather.nightViewDistance)
		assert(SETTINGS.nearest > Config.weather.nightViewDistance * 0.75)
	end,
}

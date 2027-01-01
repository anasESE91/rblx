--!strict
-- Endroit où les profils et le classement sont enregistrés : DataStore de Roblox, ou mémoire dans
-- Studio.
-- Une fonction d'ici peut échouer ou prendre du temps : c'est à l'appelant de le prévoir.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

export type Store = {
	get: (key: string) -> any,
	-- `change` peut être appelée plusieurs fois. Elle reçoit la valeur enregistrée, ou nil.
	update: (key: string, userId: number, change: (saved: any) -> any) -> any,
}

-- `key` est le numéro du joueur, `value` ses victoires.
type Line = { key: string, value: number }

-- Victoires par joueur, rangées par Roblox.
export type Ranking = {
	set: (userId: number, wins: number) -> (),
	-- Les meilleurs d'abord.
	list: (count: number) -> { Line },
}

local ProfileStore = {}

local function createRobloxStore(): Store
	local store = DataStoreService:GetDataStore("PlayerProfile")
	return {
		get = function(key)
			return (store:GetAsync(key))
		end,
		update = function(key, userId, change)
			return (
				store:UpdateAsync(key, function(saved)
					-- L'identifiant permet à Roblox de signaler une demande d'effacement.
					return change(saved), { userId }
				end)
			)
		end,
	}
end

-- Oublié à l'arrêt du test. Le passage par du texte imite le DataStore, qui refuse certaines valeurs.
local function createMemoryStore(): Store
	local values: { [string]: string } = {}
	local function get(key: string): any
		return if values[key] then HttpService:JSONDecode(values[key]) else nil
	end
	return {
		get = get,
		update = function(key, _, change)
			values[key] = HttpService:JSONEncode(change(get(key)))
			return get(key)
		end,
	}
end

function ProfileStore.create(): Store
	return if RunService:IsStudio() then createMemoryStore() else createRobloxStore()
end

local function createRobloxRanking(): Ranking
	local store = DataStoreService:GetOrderedDataStore("Wins")
	return {
		set = function(userId, wins)
			store:SetAsync(tostring(userId), wins)
		end,
		list = function(count)
			return store:GetSortedAsync(false, count):GetCurrentPage() :: any
		end,
	}
end

local function createMemoryRanking(): Ranking
	local values: { [number]: number } = {}
	return {
		set = function(userId, wins)
			values[userId] = wins
		end,
		list = function(count)
			local lines: { Line } = {}
			for userId, wins in values do
				table.insert(lines, { key = tostring(userId), value = wins })
			end
			table.sort(lines, function(a: Line, b: Line)
				return a.value > b.value
			end)
			return table.move(lines, 1, math.min(count, #lines), 1, {})
		end,
	}
end

function ProfileStore.createRanking(): Ranking
	return if RunService:IsStudio() then createMemoryRanking() else createRobloxRanking()
end

return ProfileStore

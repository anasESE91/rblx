--!strict
-- Endroit où les profils sont enregistrés : DataStore de Roblox, ou mémoire dans Studio.
-- Une fonction d'ici peut échouer ou prendre du temps : c'est à l'appelant de le prévoir.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

export type Store = {
	get: (key: string) -> any,
	-- `change` peut être appelée plusieurs fois. Elle reçoit la valeur enregistrée, ou nil.
	update: (key: string, userId: number, change: (saved: any) -> any) -> any,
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

return ProfileStore

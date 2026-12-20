--!strict
--[[
	DataManager (Lite)  —  Reliable player data saving for Roblox
	Free lite version of the Core Systems Pack.

	WHAT THIS LITE VERSION DOES
	• Loads and saves each player's data in a DataStore.
	• Automatic retries with exponential backoff on DataStore failures.
	• Autosave on a timer, a save when the player leaves, and a final save
	  on server shutdown (BindToClose) so data isn't lost on a normal exit.
	• RTBF-safe keys: keys look like "Player_123456" and the UserId is tagged
	  on every write, so Roblox's automated "right to be forgotten" deletion
	  works once you register "Player_{UserId}" in Creator Hub.

	WHAT THE FULL (PAID) PACK ADDS
	• Session locking — stops two live servers writing the same player at once.
	  This is the #1 defence against the classic "data loss / item duplication"
	  bug, and it's the main reason to upgrade. See README for the link.

	HOW TO USE
	1. Put this ModuleScript in ServerScriptService (inside a folder, e.g.
	   CoreSystems).
	2. Edit DEFAULT_DATA below to match your game.
	3. From a server Script:

		local DataManager = require(game.ServerScriptService.CoreSystems.DataManager)
		DataManager.Start()                       -- call once

		local profile = DataManager.WaitForProfile(player)
		print(profile.Data.Coins)                 -- read
		profile.Data.Coins += 100                 -- write (saved automatically)

	4. Register "Player_{UserId}" in Creator Hub > Data Stores > RTBF so player
	   deletion requests are honoured automatically.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

-- ===== CONFIG =================================================================

local STORE_NAME = "PlayerData_v1"   -- bump the version to wipe everyone's data
local KEY_PREFIX = "Player_"         -- register "Player_{UserId}" in Creator Hub
local AUTOSAVE_INTERVAL = 60         -- seconds between autosaves
local MAX_RETRIES = 4                -- DataStore retry attempts

-- Starting data for a brand-new player. Keep it flat and simple.
local DEFAULT_DATA = {
	Coins = 0,
	Level = 1,
	XP = 0,
	Inventory = {},      -- array of item ids
}

-- ===== INTERNAL ===============================================================

local store = DataStoreService:GetDataStore(STORE_NAME)

export type Profile = {
	Data: { [string]: any },
	UserId: number,
	_loaded: boolean,
	_releasing: boolean,
}

local DataManager = {}
local profiles: { [Player]: Profile } = {}
local started = false

local function keyFor(userId: number): string
	return KEY_PREFIX .. userId
end

-- Deep-copies the default table so each player gets their own tables.
local function copyDefaults(): { [string]: any }
	local function deep(t)
		local out = {}
		for k, v in pairs(t) do
			out[k] = typeof(v) == "table" and deep(v) or v
		end
		return out
	end
	return deep(DEFAULT_DATA)
end

-- Fills in any keys added to DEFAULT_DATA after this player last saved.
local function reconcile(data: { [string]: any })
	for k, v in pairs(DEFAULT_DATA) do
		if data[k] == nil then
			data[k] = typeof(v) == "table" and copyDefaults()[k] or v
		end
	end
end

-- Runs a DataStore call with retries + exponential backoff. Returns ok, result.
local function retry(fn): (boolean, any)
	local attempt = 0
	while true do
		attempt += 1
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if attempt >= MAX_RETRIES then
			warn(("[DataManager] DataStore call failed after %d attempts: %s"):format(attempt, tostring(result)))
			return false, result
		end
		task.wait(2 ^ attempt) -- 2, 4, 8 ... seconds
	end
end

-- ===== LOAD ===================================================================

local function loadProfile(player: Player): Profile?
	local key = keyFor(player.UserId)
	local loadedData

	local ok = retry(function()
		-- UpdateAsync (not GetAsync) so the UserId tag is written for RTBF.
		store:UpdateAsync(key, function(saved)
			saved = saved or { data = copyDefaults() }
			loadedData = saved.data or copyDefaults()
			saved.data = loadedData
			return saved, { player.UserId }
		end)
	end)

	if not ok or not loadedData then
		return nil
	end

	reconcile(loadedData)
	return {
		Data = loadedData,
		UserId = player.UserId,
		_loaded = true,
		_releasing = false,
	}
end

-- ===== SAVE ===================================================================

local function saveProfile(player: Player)
	local profile = profiles[player]
	if not profile or not profile._loaded then
		return
	end
	local key = keyFor(player.UserId)

	retry(function()
		store:UpdateAsync(key, function(saved)
			saved = saved or {}
			saved.data = profile.Data
			return saved, { player.UserId }
		end)
	end)
end

-- ===== PUBLIC API =============================================================

function DataManager.WaitForProfile(player: Player): Profile?
	local waited = 0
	while not profiles[player] and player.Parent and waited < 20 do
		task.wait(0.1)
		waited += 0.1
	end
	return profiles[player]
end

function DataManager.GetProfile(player: Player): Profile?
	return profiles[player]
end

-- Force an immediate save (e.g. after something you must not lose).
function DataManager.Save(player: Player)
	saveProfile(player)
end

function DataManager.Start()
	if started then return end
	started = true

	local function onJoin(player: Player)
		local profile = loadProfile(player)
		if not profile then
			-- Could not load (DataStore down). Kick so the player can rejoin
			-- cleanly rather than play on unsaved default data.
			player:Kick("Couldn't load your data. Please rejoin in a moment.")
			return
		end
		if not player.Parent then
			-- Left during load.
			return
		end
		profiles[player] = profile
	end

	local function onLeave(player: Player)
		local profile = profiles[player]
		if not profile or profile._releasing then return end
		profile._releasing = true
		saveProfile(player)
		profiles[player] = nil
	end

	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end
	Players.PlayerAdded:Connect(onJoin)
	Players.PlayerRemoving:Connect(onLeave)

	-- Autosave loop.
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player in pairs(profiles) do
				saveProfile(player)
			end
		end
	end)

	-- Final save on shutdown. Roblox gives us up to 30s here.
	game:BindToClose(function()
		if RunService:IsStudio() then
			task.wait(0.5)
			return
		end
		for player in pairs(profiles) do
			task.spawn(saveProfile, player)
		end
		task.wait(5) -- let the saves finish
	end)
end

return DataManager

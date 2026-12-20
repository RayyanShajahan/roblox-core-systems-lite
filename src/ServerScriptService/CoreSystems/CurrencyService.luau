--!strict
--[[
	CurrencyService  —  Coins / currency built on DataManager
	Free lite version of the Core Systems Pack.

	• Keeps one numeric currency (rename as you like) in the player's saved data.
	• Mirrors it into leaderstats so it shows on the in-game player list.
	• Safe add/remove with a "can they afford it?" check.

	USAGE (server):
		local CurrencyService = require(script.Parent.CurrencyService)
		CurrencyService.Start()                 -- call once, after DataManager.Start()

		CurrencyService.Add(player, 100)
		if CurrencyService.TrySpend(player, 50) then  -- returns false if too poor
			-- give them the thing
		end
		print(CurrencyService.Get(player))
]]

local Players = game:GetService("Players")
local DataManager = require(script.Parent.DataManager)

local CURRENCY_NAME = "Coins"  -- the field in DEFAULT_DATA and the leaderstats name

local CurrencyService = {}
local started = false

local function setupLeaderstats(player: Player, amount: number)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local coins = Instance.new("IntValue")
	coins.Name = CURRENCY_NAME
	coins.Value = amount
	coins.Parent = leaderstats
	leaderstats.Parent = player
end

local function getStat(player: Player): IntValue?
	local ls = player:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild(CURRENCY_NAME) :: IntValue?
end

function CurrencyService.Get(player: Player): number
	local profile = DataManager.GetProfile(player)
	return profile and profile.Data[CURRENCY_NAME] or 0
end

function CurrencyService.Add(player: Player, amount: number)
	local profile = DataManager.GetProfile(player)
	if not profile then return end
	profile.Data[CURRENCY_NAME] = math.max(0, (profile.Data[CURRENCY_NAME] or 0) + amount)
	local stat = getStat(player)
	if stat then stat.Value = profile.Data[CURRENCY_NAME] end
end

-- Returns true and spends if the player can afford it, otherwise false.
function CurrencyService.TrySpend(player: Player, cost: number): boolean
	local profile = DataManager.GetProfile(player)
	if not profile then return false end
	if (profile.Data[CURRENCY_NAME] or 0) < cost then
		return false
	end
	CurrencyService.Add(player, -cost)
	return true
end

function CurrencyService.Start()
	if started then return end
	started = true

	local function onJoin(player: Player)
		local profile = DataManager.WaitForProfile(player)
		if not profile then return end
		setupLeaderstats(player, profile.Data[CURRENCY_NAME] or 0)
	end

	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(onJoin, p)
	end
	Players.PlayerAdded:Connect(onJoin)
end

return CurrencyService

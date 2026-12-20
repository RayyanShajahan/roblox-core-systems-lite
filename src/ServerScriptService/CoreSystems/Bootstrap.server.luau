--!strict
--[[
	Bootstrap  —  starts the lite Core Systems in the right order.
	Put this Script in ServerScriptService alongside the CoreSystems folder,
	or move the require paths to match your layout.
]]

local CoreSystems = script.Parent

local DataManager = require(CoreSystems.DataManager)
local CurrencyService = require(CoreSystems.CurrencyService)

-- Order matters: data first, then anything that reads it.
DataManager.Start()
CurrencyService.Start()

print("[CoreSystems Lite] started")

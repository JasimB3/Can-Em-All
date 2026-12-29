--!strict

local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Biomes = require(Shared.BiomeCatalog)
local Config = require(Shared.EndgameCatalog)

local Operations = require(script.Parent.OperationsData)

export type Data = {
	biome: string, unlocked: { [string]: boolean }, ascensions: number, credits: number, perks: { [string]: boolean },
	research: { [string]: boolean }, path: string, progress: { [string]: number }, claimed: { [string]: boolean },
	operations: Operations.Data, tutorial: number, settings: { [string]: number },
}

local Data = {}
function Data.new(): Data
	return { biome = "factory", unlocked = { factory = true }, ascensions = 0, credits = 0, perks = {},
		operations = Operations.new(), research = {}, path = "balanced", progress = {}, claimed = {}, tutorial = 0, settings = {} }
end

local function count(value: any, max: number): boolean
	return typeof(value) == "number" and value >= 0 and value <= max and value % 1 == 0
end

local function flags(input: any, catalog: { [string]: any }): { [string]: boolean }?
	if typeof(input) ~= "table" then return nil end
	local output = {}
	for id, value in input do
		if typeof(id) ~= "string" or not catalog[id] or value ~= true then return nil end
		output[id] = true
	end
	return output
end

function Data.read(raw: any): Data?
	if raw == nil then return Data.new() end
	if typeof(raw) ~= "table" or typeof(raw.biome) ~= "string" or not Biomes.ById[raw.biome]
		or typeof(raw.path) ~= "string" or not Config.Paths[raw.path] or not count(raw.ascensions, 1000000)
		or not count(raw.credits, 1000000) or not count(raw.tutorial, 8)
		or typeof(raw.progress) ~= "table" or typeof(raw.settings) ~= "table" then return nil end
	local unlocked, perks = flags(raw.unlocked, Biomes.ById), flags(raw.perks, Config.Perks)
	local research, claimed = flags(raw.research, Config.Research), flags(raw.claimed, Config.Contracts)
	if not unlocked or not unlocked[raw.biome] or not perks or not research or not claimed then return nil end
	local operations = Operations.read(raw.operations)
	if not operations then return nil end
	local progress, settings = {}, {}
	for id, value in raw.progress do
		local goal = Config.Contracts[id]
		if not goal or not count(value, goal.amount) then return nil end
		progress[id] = value
	end
	for id, value in raw.settings do
		if id ~= "master" and id ~= "music" and id ~= "effects" and id ~= "damage" and id ~= "pets" and id ~= "reduced" and id ~= "skip" then return nil end
		if not count(value, if id == "master" or id == "music" or id == "effects" then 100 else 1) then return nil end
		settings[id] = value
	end
	return { biome = raw.biome, unlocked = unlocked, ascensions = raw.ascensions, credits = raw.credits, perks = perks,
		operations = operations, research = research, path = raw.path, progress = progress, claimed = claimed, tutorial = raw.tutorial, settings = settings }
end

return Data

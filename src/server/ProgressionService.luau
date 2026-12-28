--!strict

local Http = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Biomes = require(Shared.BiomeCatalog)
local Config = require(Shared.EndgameCatalog)
local Data = require(script.Parent.ProgressionData)
local Profiles = require(script.Parent.ProfileService)
local Schema = require(script.Parent.ProfileSchema)
local Economy = require(script.Parent.PlayerEconomy)
local Upgrades = require(script.Parent.UpgradeService)
local Index = require(script.Parent.CollectionIndex)

local Service = {}
local profiles: { [Player]: Data.Data } = {}
local metrics: { [string]: { string } } = {}
for id, contract in Config.Contracts do
	local keys = metrics[contract.metric] or {}
	table.insert(keys, id)
	metrics[contract.metric] = keys
end
local tutorial = { "kill", "collect", "deposit", "can", "sell", "upgrade", "automation", "auto_can" }

local function publish(player: Player, state: Data.Data)
	player:SetAttribute("FactoryJourney", Http:JSONEncode(state))
	player:SetAttribute("FactoryBiome", state.biome)
	player:SetAttribute("AscensionCount", state.ascensions)
	for id in state.unlocked do player:SetAttribute("FacilityUnlocked_" .. id, true) end
end

local function effects(player: Player, state: Data.Data)
	local totals: { [string]: number } = {}
	for stat, amount in Config.Paths[state.path].effects do totals[stat] = amount end
	for id in state.research do
		for stat, amount in Config.Research[id].effects do totals[stat] = (totals[stat] or 0) + amount end
	end
	for id in state.perks do
		for stat, amount in Config.Perks[id].effects do totals[stat] = (totals[stat] or 0) + amount end
	end
	Upgrades.setJourneyBonuses(player, totals)
end

function Service.load(player: Player, saved: Data.Data?)
	local state = Data.read(saved) or Data.new()
	profiles[player] = state
	effects(player, state)
	publish(player, state)
	for id in state.unlocked do Index.discover(player, "biome_" .. id) end
	if state.ascensions > 0 then Index.discover(player, "achievement_ascension") end
end

function Service.hasBiome(player: Player, biome: string): boolean
	local state = profiles[player]
	return state ~= nil and state.unlocked[biome] == true
end

function Service.snapshot(player: Player): Data.Data?
	local state = profiles[player]
	return if state then Data.read(state) else nil
end

function Service.remove(player: Player)
	profiles[player] = nil
end

function Service.record(player: Player, metric: string)
	local state = profiles[player]
	if not state then return end
	local changed = false
	for _, id in metrics[metric] or {} do
		local count = state.progress[id] or 0
		local goal = Config.Contracts[id].amount
		if count < goal then state.progress[id] = count + 1; changed = true end
	end
	if tutorial[state.tutorial + 1] == metric then
		state.tutorial += 1
		if state.tutorial == #tutorial then Index.discover(player, "achievement_factory_shift") end
		changed = true
	end
	if changed then publish(player, state) end
end

function Service.travel(player: Player, id: string): boolean
	local state = profiles[player]
	if not state or not Biomes.allowed(id, player:GetAttribute("PrestigeCount") :: number? or 0, state.ascensions, state.unlocked) then return false end
	state.unlocked[id], state.biome = true, id
	Index.discover(player, "biome_" .. id)
	publish(player, state)
	return true
end

function Service.resetTutorial(player: Player): boolean
	local state = profiles[player]
	if not state or not Profiles.active(player) then return false end
	state.tutorial = 0
	publish(player, state)
	return true
end

function Service.action(player: Player, action: string, id: string, value: unknown): string?
	local state = profiles[player]
	if not state or not Profiles.active(player) then return nil end
	if action == "Research" then
		local definition = Config.Research[id]
		if not definition or state.research[id] or not state.unlocked[definition.biome]
			or (definition.requires and not state.research[definition.requires]) then return "Research locked." end
		if not Economy.spendResource(player, definition.resource, definition.amount) then return "Not enough matching crystals in handheld storage." end
		state.research[id] = true
		effects(player, state)
	elseif action == "Specialize" then
		if not Config.Paths[id] or state.path == id then return nil end
		if not Economy.trySpend(player, Config.SwitchCost) then return "More money is needed to switch." end
		state.path = id
		effects(player, state)
	elseif action == "Claim" then
		local contract = Config.Contracts[id]
		if not contract or state.claimed[id] or (state.progress[id] or 0) < contract.amount then return "Contract reward unavailable." end
		state.claimed[id] = true
		Economy.creditMoney(player, contract.money)
	elseif action == "AscensionPerk" then
		local perk = Config.Perks[id]
		if not perk or state.perks[id] or state.credits < perk.cost or (perk.requires and not state.perks[perk.requires]) then return "Ascension upgrade locked." end
		state.credits -= perk.cost
		state.perks[id] = true
		effects(player, state)
	elseif action == "SkipTutorial" then
		state.tutorial = #tutorial
	elseif action == "Setting" then
		local volume = id == "master" or id == "music" or id == "effects"
		if not volume and id ~= "pets" and id ~= "damage" and id ~= "reduced" and id ~= "skip" then return nil end
		if typeof(value) ~= "number" or value < 0 or value > (if volume then 100 else 1) or value % 1 ~= 0 then return nil end
		state.settings[id] = value
	else return nil end
	publish(player, state)
	return "Updated."
end

function Service.ascend(player: Player, expected: unknown, capture: () -> Schema.Data, finish: (boolean) -> ()): string
	local state = profiles[player]
	if not state or expected ~= state.ascensions or not Profiles.active(player) then return "Ascension request expired." end
	local current = capture()
	local rule = Config.Ascension
	local perkCount, bossCount = 0, 0
	if current.prestige then for _ in current.prestige.perks do perkCount += 1 end end
	if current.collection then for id in current.collection.found do if id:match("^boss_") then bossCount += 1 end end end
	if not current.prestige or current.prestige.count < rule.Prestige or not state.unlocked[rule.Biome]
		or #current.upgrades < rule.Upgrades or perkCount < rule.Perks or bossCount < rule.Bosses then return "Ascension requirements are not yet met." end
	local preserved = assert(Data.read(state))
	preserved.ascensions += 1
	preserved.credits += rule.Reward
	preserved.biome, preserved.path, preserved.research = "factory", "balanced", {}
	local reset = Schema.new()
	reset.journey = preserved
	reset.pets, reset.collection, reset.bossTokens = current.pets, current.collection, current.bossTokens
	for id in preserved.perks do reset.money += Config.Perks[id].startingMoney end
	if not Profiles.replaceAndClose(player, reset, "ascension", finish) then return "Saving is busy. Try again." end
	return "Ascension is saving."
end

return Service

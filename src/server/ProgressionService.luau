--!strict

local Http = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Biomes = require(Shared.BiomeCatalog)
local Operations = require(Shared.OperationsCatalog)
local Config = require(Shared.EndgameCatalog)
local Data = require(script.Parent.ProgressionData)
local Profiles = require(script.Parent.ProfileService)
local Schema = require(script.Parent.ProfileSchema)
local Economy = require(script.Parent.PlayerEconomy)
local Upgrades = require(script.Parent.UpgradeService)
local PetCatalog = require(Shared.PetCatalog)
local Pets = require(script.Parent.PetService)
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
	player:SetAttribute("FactoryMastery", state.operations.mastery[state.biome] or 0)
	player:SetAttribute("AscensionCount", state.ascensions)
	player:SetAttribute("AscensionCredits", state.credits)
	player:SetAttribute("AscensionPetHarness", state.perks.legacy_harness == true)
	local operations = state.operations
	local expedition, boss = 0, 0
	for _, record in operations.expeditions do expedition = math.max(expedition, record.rank) end
	for _, rank in operations.bossRank do boss = math.max(boss, rank) end
	player:SetAttribute("ExpeditionRank", expedition)
	player:SetAttribute("BossChallengeRank", boss)
	player:SetAttribute("MutationResearchComplete", operations.research)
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
	if state.operations.research then totals.Resistance = (totals.Resistance or 0) + 6 end
	Upgrades.setJourneyBonuses(player, totals)
end

function Service.storeWeapons(player: Player, slots: { [number]: string })
	local state = profiles[player]
	if not state then return end
	state.operations.weaponSlots = {}
	for slot, id in slots do state.operations.weaponSlots[tostring(slot)] = id end
end

function Service.recordWeaponHit(player: Player, id: string)
	local state = profiles[player]
	if not state or not Profiles.active(player) then return end
	local hits = math.min(1000000, (state.operations.masteryHits[id] or 0) + 1)
	state.operations.masteryHits[id] = hits
	-- Small independent counters avoid republishing the full journey document on every hit.
	player:SetAttribute("WeaponHits_" .. id, hits)
end

function Service.storeAbilities(player: Player, slots: { [number]: string })
	local state = profiles[player]
	if not state then return end
	state.operations.equipped = {}
	for slot, id in slots do state.operations.equipped[tostring(slot)] = id end
end

function Service.masteryBonus(player: Player): number
	local state = profiles[player]
	return if state then math.min(Operations.MasteredOrders, state.operations.mastery[state.biome] or 0) * 0.02 else 0
end

function Service.routeCan(player: Player, variant: string): boolean
	local state = profiles[player]
	if not state or not Profiles.active(player) then return false end
	local operations = state.operations
	local key = state.biome
	local board = Operations.Orders[key]
	local book = operations.orders
	local order = book[key]
	local function needs(candidate: typeof(order)): boolean
		if not candidate then return false end
		return (candidate.counts[variant] or 0) < (board[candidate.id].needs[variant] or 0)
	end
	if not needs(order) and Upgrades.owns(player, "parallel_orders") then
		book = operations.parallelOrders
		order = book[key]
	end
	if not order or not needs(order) then return false end
	local definition = board[order.id]
	order.counts[variant] = (order.counts[variant] or 0) + 1
	for id, amount in definition.needs do
		if (order.counts[id] or 0) < amount then publish(player, state); return true end
	end
	book[key] = nil
	if book == operations.orders and operations.parallelOrders[key] then
		operations.orders[key], operations.parallelOrders[key] = operations.parallelOrders[key], nil
	end
	operations.mastery[state.biome] = math.min(1000000, (operations.mastery[state.biome] or 0) + 1)
	Economy.creditMoney(player, math.floor(definition.reward * (if Upgrades.owns(player, "contract_bonus") then 1.12 else 1) + 0.5))
	Index.discover(player, "factory_order_" .. state.biome)
	publish(player, state)
	return true
end

function Service.bossRank(player: Player, id: string): number
	local state = profiles[player]
	return if state then state.operations.bossRank[id] or 0 else 0
end

function Service.recordBossRank(player: Player, id: string, level: number)
	local state = profiles[player]
	if not state or not Profiles.active(player) then return end
	state.operations.bossRank[id] = math.max(state.operations.bossRank[id] or 0, level)
	if level > 1 then state.operations.fragments = math.min(1000000, state.operations.fragments + level * 3) end
	publish(player, state)
end

function Service.awardElite(player: Player, fragments: number)
	local state = profiles[player]
	if not state or not Profiles.active(player) then return end
	state.operations.elites = math.min(1000000, state.operations.elites + 1)
	state.operations.fragments = math.min(1000000, state.operations.fragments + fragments)
	Index.discover(player, "achievement_elite")
	publish(player, state)
end

function Service.awardExpedition(player: Player, biome: string, rank: number, tokens: number, elapsed: number?)
	local state = profiles[player]
	if not state or not Profiles.active(player) then return end
	local operations = state.operations
	operations.tokens = math.min(1000000, operations.tokens + tokens)
	if elapsed then
		local record = operations.expeditions[biome] or { turns = 0, rank = 0, best = 0 }
		local first = record.turns == 0
		record.turns = math.min(1000000, record.turns + 1)
		record.rank = math.max(record.rank, rank)
		local seconds = math.max(1, math.ceil(elapsed))
		record.best = if record.best == 0 then seconds else math.min(record.best, seconds)
		operations.expeditions[biome] = record
		operations.bosses = math.min(1000000, operations.bosses + 1)
		operations.fragments = math.min(1000000, operations.fragments + rank * 3)
		Index.discover(player, "expedition_" .. biome)
		if first then Pets.grantCrates(player, PetCatalog.ExpeditionTiers[biome], 1) end
	end
	publish(player, state)
end

function Service.load(player: Player, saved: Data.Data?)
	local state = Data.read(saved) or Data.new()
	profiles[player] = state
	effects(player, state)
	publish(player, state)
	for id, hits in state.operations.masteryHits do player:SetAttribute("WeaponHits_" .. id, hits) end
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
	if action == "AcceptOrder" then
		local board = Operations.Orders[state.biome]
		local definition = board[id]
		local active, parallel = state.operations.orders[state.biome], state.operations.parallelOrders[state.biome]
		if not definition or (active and active.id == id) or (parallel and parallel.id == id)
			or (state.operations.mastery[state.biome] or 0) < definition.mastery then return "Order unavailable." end
		if active then
			if parallel or not Upgrades.owns(player, "parallel_orders") then return "All order slots are in use." end
			state.operations.parallelOrders[state.biome] = { id = id, counts = {} }
		else
			state.operations.orders[state.biome] = { id = id, counts = {} }
		end
	elseif action == "ExpeditionExchange" then
		if state.operations.tokens < 20 or not Pets.grantCrates(player, PetCatalog.ExpeditionTiers[state.biome], 1) then return "You need 20 expedition tokens and room for a crate." end
		state.operations.tokens -= 20
	elseif action == "MutationResearch" then
		if state.operations.research or state.operations.fragments < 15 then return "Research requires 15 mutation fragments." end
		state.operations.fragments -= 15
		state.operations.research = true
		effects(player, state)
	elseif action == "Research" then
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
		if id == "legacy_harness" then player:SetAttribute("AscensionPetHarness", true); Pets.refresh(player) end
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

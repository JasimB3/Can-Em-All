--!strict

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.FactoryShared
local Catalog = require(Shared.UpgradeCatalog)
local Combat = require(Shared.CombatConfig)
local Weapons = require(Shared.WeaponCatalog)
local Variants = require(Shared.CreatureVariants)
local Machines = require(Shared.AutomationCatalog)
local Automation = require(script.Parent.Config.Automation)
local Vacuum = require(Shared.VacuumConfig)
local Creatures = require(script.Parent.Config.Creatures)
local Survival = require(script.Parent.Config.Survival)
local Factory = require(script.Parent.Config.Factory)
local Rules = require(script.Parent.Config.UpgradeRules)
local Economy = require(script.Parent.PlayerEconomy)
local Profiles = require(script.Parent.ProfileService)

local base: { [string]: number } = table.freeze({
	BossDamage = 0, BossResistance = 0, BossResources = 0, BossTokens = 0,
	ShinyChance = Factory.ShinyChance, ShinyProcess = 0,
	WeaponPower = 0, AttackSpeed = 0, CriticalChance = 0, CriticalPower = 150,
	MaxHealth = Survival.MaxHealth, HealthRegen = Survival.RegenPerSecond,
	WalkSpeed = Survival.WalkSpeed, Resistance = 0, DashCooldown = Survival.DashCooldown,
	MeleeDamage = Combat.Damage, MeleeRange = Combat.Range, MeleeCooldown = Combat.Cooldown,
	VacuumRange = Vacuum.Range, SuctionSpeed = Vacuum.SuctionSpeed,
	CollectionRate = Vacuum.CollectionsPerSecond, StorageCapacity = Vacuum.StorageCapacity,
	SpawnRate = 1 / Creatures.SpawnInterval, Population = Creatures.MaxPopulation, DropUnits = Factory.UnitsPerCreature,
	ProcessRate = Factory.CansPerSecond, BeltSpeed = Factory.ConveyorSpeed,
	QueueCapacity = Factory.QueueCapacity, DepositRange = Factory.DepositRange,
	CanValue = Factory.MoneyPerCan, SaleBonus = 0,
	TurretDamage = Automation.TurretDamage, TurretRange = Automation.TurretRange, TurretRate = Automation.TurretRate,
	AutoVacuumRange = Automation.VacuumRange, AutoVacuumSpeed = Automation.VacuumSpeed,
	AutoVacuumRate = Automation.VacuumRate, HopperCapacity = Automation.HopperCapacity,
	TransportSpeed = Automation.TransportSpeed, TransportRate = Automation.TransportRate,
	AutoProcessRate = Automation.ProcessorRate, AutoQueueCapacity = Automation.ProcessorCapacity,
	AutoBeltSpeed = Automation.BeltSpeed,
})
local replicated = { "MeleeRange", "MeleeCooldown", "StorageCapacity", "DepositRange" }

type Progress = {
	owned: { [string]: boolean },
	bonuses: { [string]: number },
	permanent: { [string]: number },
	petBonuses: { [string]: number },
	journeyBonuses: { [string]: number },
	prestige: number,
	weapons: { [string]: boolean },
	machines: { [string]: boolean },
	variants: { [string]: boolean },
	weightBonuses: { [string]: number },
	folder: Folder,
	spawnWeights: { [string]: number },
	nextPurchase: number,
}
local players: { [Player]: Progress } = {}
local defaultWeights: { [string]: number } = table.freeze({ common = Variants.ById.common.weight })
local Upgrades = {}
local activeBuffs: { [Player]: { [string]: { untilTime: number, effects: { [string]: number } } } } = {}

function Upgrades.owns(player: Player, id: string): boolean
	local state = players[player]
	return state ~= nil and state.owned[id] == true
end

function Upgrades.setTimedBonus(player: Player, id: string, duration: number, effects: { [string]: number })
	local bonuses = activeBuffs[player] or {}
	activeBuffs[player] = bonuses
	bonuses[id] = { untilTime = os.clock() + duration, effects = effects }
end

function Upgrades.canUseWeapon(player: Player, id: string): boolean
	local weapon = Weapons.ById[id]
	local state = players[player]
	return weapon ~= nil and (weapon.starter == true or (state ~= nil and state.weapons[id] == true))
end

function Upgrades.hasMachine(player: Player, id: string): boolean
	local state = players[player]
	return state ~= nil and state.machines[id] == true
end

function Upgrades.spawnWeights(player: Player): { [string]: number }
	local state = players[player]
	return if state then state.spawnWeights else defaultWeights
end

local function combined(key: string, change: number): number
	local value = base[key] + change
	if key == "MeleeCooldown" then
		return math.max(math.min(Rules.MinimumMeleeCooldown, base[key]), value)
	end
	return value
end

function Upgrades.stat(player: Player?, key: string): number
	local state = if player then players[player] else nil
	local extra = 0
	if player and activeBuffs[player] then
		for id, buff in activeBuffs[player] do
			if os.clock() >= buff.untilTime then activeBuffs[player][id] = nil else extra += buff.effects[key] or 0 end
		end
	end
	return combined(key, extra + (if state then (state.bonuses[key] or 0) + (state.permanent[key] or 0) + (state.petBonuses[key] or 0) + (state.journeyBonuses[key] or 0) else 0))
end

function Upgrades.maximum(key: string): number
	local bonus = 0
	for _, node in Catalog.List do
		bonus += node.effects[key] or 0
	end
	return combined(key, bonus)
end

local function rebuildWeights(state: Progress)
	local weights = table.clone(defaultWeights)
	for id in state.variants do
		weights[id] = Variants.ById[id].weight + (state.weightBonuses[id] or 0)
	end
	state.spawnWeights = table.freeze(weights)
end

local function validateCatalog()
	local marks: { [string]: number } = {}
	local function visit(id: string)
		local node = assert(Catalog.ById[id], "Unknown prerequisite " .. id)
		assert(marks[id] ~= 1, "Circular prerequisite " .. id)
		if marks[id] == 2 then
			return
		end
		marks[id] = 1
		for _, prerequisite in node.requires do
			visit(prerequisite)
		end
		marks[id] = 2
	end
	local branchIds: { [string]: boolean } = {}
	for _, branch in Catalog.Branches do
		branchIds[branch.id] = true
	end
	for _, node in Catalog.List do
		assert(node.price >= 0 and node.price < math.huge and node.price % 1 == 0 and branchIds[node.branch],
			"Invalid price or branch for " .. node.id)
		assert(string.match(node.id, "^[%w_]+$") and #node.id <= 60, "Invalid upgrade ID " .. node.id)
		local unlock = node.unlock
		assert(next(node.effects) ~= nil or unlock, "Missing effect for " .. node.id)
		if unlock then
			assert(not unlock.weapon or Weapons.ById[unlock.weapon], "Invalid weapon for " .. node.id)
			assert(not unlock.variant or Variants.ById[unlock.variant], "Invalid variant for " .. node.id)
			assert(not unlock.machine or Machines[unlock.machine], "Invalid machine for " .. node.id)
			for id, bonus in unlock.weights or {} do
				assert(id ~= "common" and Variants.ById[id] and bonus > 0 and bonus < math.huge,
					"Invalid spawn weight in " .. node.id)
			end
		end
		for key, amount in node.effects do
			local spec = Catalog.Stats[key]
			assert(base[key] and spec and math.abs(amount) < math.huge, "Invalid stat " .. key)
			assert(if key == "MeleeCooldown" or key == "DashCooldown" then amount < 0 else amount > 0, "Upgrade must improve " .. key)
			if key == "Population" or key == "DropUnits" or key == "QueueCapacity"
				or key == "StorageCapacity" or key == "CanValue" or key == "HopperCapacity"
				or key == "AutoQueueCapacity" then
				assert(amount % 1 == 0, "Upgrade must add whole units to " .. key)
			end
		end
		visit(node.id)
	end
end

local function publishStats(player: Player)
	for _, key in replicated do
		player:SetAttribute("Stat_" .. key, Upgrades.stat(player, key))
	end
end


local function applyNode(state: Progress, node: Catalog.Node)
	state.owned[node.id] = true
	for key, amount in node.effects do
		state.bonuses[key] = (state.bonuses[key] or 0) + amount
	end
	local unlock = node.unlock
	if unlock then
		if unlock.weapon then
			state.weapons[unlock.weapon] = true
		end
		if unlock.variant then
			state.variants[unlock.variant] = true
		end
		if unlock.machine then
			state.machines[unlock.machine] = true
		end
		for variant, bonus in unlock.weights or {} do
			state.weightBonuses[variant] = (state.weightBonuses[variant] or 0) + bonus
		end
	end
end

function Upgrades.load(player: Player, owned: { string })
	assert(not players[player], "Upgrades already loaded")
	local folder = Instance.new("Folder")
	folder.Name = "PurchasedUpgrades"
	local state: Progress = {
		owned = {}, bonuses = {}, permanent = {}, petBonuses = {}, journeyBonuses = {}, prestige = 0, weapons = {}, machines = {}, variants = {}, weightBonuses = {},
		folder = folder, nextPurchase = 0, spawnWeights = defaultWeights,
	}
	players[player] = state
	for _, id in owned do
		if not state.owned[id] then
			local node = Catalog.ById[id]
			if node then
				applyNode(state, node)
				folder:SetAttribute(id, true)
			else
				state.owned[id] = true -- Preserve IDs from retired nodes until a schema migration removes them.
			end
		end
	end
	rebuildWeights(state)
	publishStats(player)
	folder.Parent = player
end

function Upgrades.setPermanent(player: Player, count: number, effects: { [string]: number })
	local state = assert(players[player])
	state.permanent, state.prestige = table.clone(effects), count
	publishStats(player)
end

function Upgrades.setPetBonuses(player: Player, effects: { [string]: number })
	local state = assert(players[player])
	state.petBonuses = table.clone(effects)
	publishStats(player)
end

function Upgrades.setJourneyBonuses(player: Player, bonuses: { [string]: number })
	assert(players[player]).journeyBonuses = table.clone(bonuses)
	publishStats(player)
end

function Upgrades.snapshot(player: Player): { string }
	local out = {}
	for id in assert(players[player]).owned do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

function Upgrades.remove(player: Player)
	activeBuffs[player] = nil
	local state = players[player]
	if state then
		state.folder:Destroy()
		players[player] = nil
	end
end

local function meetsProgression(player: Player, state: Progress, node: Catalog.Node): boolean
	local milestone = node.unlock and node.unlock.milestone
	if milestone then
		local progress = player:GetAttribute(milestone.attribute)
		local value = if typeof(progress) == "number" then progress elseif progress == true then 1 else 0
		if value < milestone.minimum then return false end
	end
	return state.prestige >= (node.prestige or 0)
		and (not node.biome or player:GetAttribute("FacilityUnlocked_" .. node.biome) == true)
		and (player:GetAttribute("AscensionCount") :: number? or 0) >= (node.ascension or 0)
end

local function purchase(player: Player, id: unknown): (boolean?, string?)
	local state = players[player]
	if not state or not Profiles.active(player) then
		return nil, nil
	end
	local now = os.clock()
	if now < state.nextPurchase then
		return nil, nil
	end
	state.nextPurchase = now + Rules.PurchaseCooldown
	if typeof(id) ~= "string" or #id > 60 then
		return false, "Invalid upgrade."
	end

	local node = Catalog.ById[id]
	if not node or state.owned[id] then
		return false, "Upgrade unavailable."
	end
	if not meetsProgression(player, state, node) then return false, "Meet the listed progression requirements first." end
	for _, required in node.requires do
		if not state.owned[required] then
			return false, "Purchase the prerequisite upgrades first."
		end
	end
	if not Economy.trySpend(player, node.price) then
		return false, "Not enough money."
	end

	applyNode(state, node)
	rebuildWeights(state)
	publishStats(player)
	state.folder:SetAttribute(id, true)
	return true, "Purchased " .. node.name .. "."
end

function Upgrades.start(remote: RemoteEvent, onUnlocked: ((Player, Catalog.Node) -> ())?)
	validateCatalog()

	remote.OnServerEvent:Connect(function(player: Player, id: unknown)
		local ok, message = purchase(player, id)
		if ok ~= nil then
			remote:FireClient(player, ok, message)
			if ok and onUnlocked and typeof(id) == "string" then
				onUnlocked(player, Catalog.ById[id])
			end
		end
	end)

	if RunService:IsStudio() then
		local byBranch: { [string]: { Catalog.Node } } = {}
		for _, branch in Catalog.Branches do
			byBranch[branch.id] = {}
		end
		for _, node in Catalog.List do
			table.insert(byBranch[node.branch], node)
		end
		local maxBranch = Instance.new("RemoteEvent")
		maxBranch.Name = "FactoryDevMaxBranch"
		maxBranch.OnServerEvent:Connect(function(player: Player, branch: unknown)
			local state = players[player]
			if not state or not Profiles.active(player) or typeof(branch) ~= "string" then
				return
			end
			local nodes = byBranch[branch]
			if not nodes then
				return
			end
			local granted: { Catalog.Node } = {}
			for _, node in nodes do
				if not state.owned[node.id] and meetsProgression(player, state, node) then
					applyNode(state, node)
					table.insert(granted, node)
				end
			end
			if #granted == 0 then
				return
			end
			rebuildWeights(state)
			publishStats(player)
			for _, node in granted do
				state.folder:SetAttribute(node.id, true)
				if onUnlocked then
					onUnlocked(player, node)
				end
			end
		end)
		maxBranch.Parent = ReplicatedStorage
	end
end

return Upgrades

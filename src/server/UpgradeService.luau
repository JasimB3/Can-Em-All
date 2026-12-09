--!strict

local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").FactoryShared
local Catalog = require(Shared.UpgradeCatalog)
local Combat = require(Shared.CombatConfig)
local Vacuum = require(Shared.VacuumConfig)
local Creatures = require(script.Parent.Config.Creatures)
local Factory = require(script.Parent.Config.Factory)
local Rules = require(script.Parent.Config.UpgradeRules)
local Economy = require(script.Parent.PlayerEconomy)

local base: { [string]: number } = table.freeze({
	MeleeDamage = Combat.Damage, MeleeRange = Combat.Range, MeleeCooldown = Combat.Cooldown,
	VacuumRange = Vacuum.Range, SuctionSpeed = Vacuum.SuctionSpeed,
	CollectionRate = Vacuum.CollectionsPerSecond, StorageCapacity = Vacuum.StorageCapacity,
	SpawnRate = 1 / Creatures.SpawnInterval, Population = Creatures.MaxPopulation, DropUnits = Factory.UnitsPerCreature,
	ProcessRate = Factory.CansPerSecond, BeltSpeed = Factory.ConveyorSpeed,
	QueueCapacity = Factory.QueueCapacity, DepositRange = Factory.DepositRange,
	CanValue = Factory.MoneyPerCan, SaleBonus = 0,
})
local replicated = { "MeleeRange", "MeleeCooldown", "StorageCapacity", "DepositRange" }

type Progress = {
	owned: { [string]: boolean },
	bonuses: { [string]: number },
	folder: Folder,
	nextPurchase: number,
}
local players: { [Player]: Progress } = {}
local globalBonuses: { [string]: number } = {}
local Upgrades = {}

local function combined(key: string, change: number): number
	local value = base[key] + change
	if key == "MeleeCooldown" then
		return math.max(math.min(Rules.MinimumMeleeCooldown, base[key]), value)
	end
	return value
end

function Upgrades.stat(player: Player?, key: string): number
	local state = if player then players[player] else nil
	return combined(key, if state then state.bonuses[key] or 0 else 0)
end

function Upgrades.maximum(key: string): number
	local bonus = 0
	for _, node in Catalog.List do
		bonus += node.effects[key] or 0
	end
	return combined(key, bonus)
end

function Upgrades.shared(key: string): number
	return combined(key, globalBonuses[key] or 0)
end

local function refreshShared()
	for key, spec in Catalog.Stats do
		if spec.shared then
			local highest = 0
			for _, state in players do
				highest = math.max(highest, state.bonuses[key] or 0)
			end
			globalBonuses[key] = highest
		end
	end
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
		assert(next(node.effects) ~= nil, "Missing effect for " .. node.id)
		for key, amount in node.effects do
			local spec = Catalog.Stats[key]
			assert(base[key] and spec and math.abs(amount) < math.huge, "Invalid stat " .. key)
			assert(if key == "MeleeCooldown" then amount < 0 else amount > 0, "Upgrade must improve " .. key)
			if key == "Population" or key == "DropUnits" or key == "QueueCapacity"
				or key == "StorageCapacity" or key == "CanValue" then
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

local function init(player: Player)
	if players[player] then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "PurchasedUpgrades"
	players[player] = { owned = {}, bonuses = {}, folder = folder, nextPurchase = 0 }
	publishStats(player)
	folder.Parent = player
end

local function purchase(player: Player, id: unknown): (boolean?, string?)
	local state = players[player]
	if not state then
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
	for _, required in node.requires do
		if not state.owned[required] then
			return false, "Purchase the prerequisite upgrades first."
		end
	end
	if not Economy.trySpend(player, node.price) then
		return false, "Not enough money."
	end

	state.owned[id] = true
	for key, amount in node.effects do
		state.bonuses[key] = (state.bonuses[key] or 0) + amount
	end
	refreshShared()
	publishStats(player)
	state.folder:SetAttribute(id, true)
	return true, "Purchased " .. node.name .. "."
end

function Upgrades.start(remote: RemoteEvent)
	validateCatalog()
	Players.PlayerAdded:Connect(init)
	Players.PlayerRemoving:Connect(function(player)
		players[player] = nil
		refreshShared()
	end)
	for _, player in Players:GetPlayers() do
		init(player)
	end

	remote.OnServerEvent:Connect(function(player: Player, id: unknown)
		local ok, message = purchase(player, id)
		if ok ~= nil then
			remote:FireClient(player, ok, message)
		end
	end)
end

return Upgrades

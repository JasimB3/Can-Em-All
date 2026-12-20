local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local menu = { FactoryShared = {} }
local workspace = { Raycast = function() return nil end, BulkMoveTo = function() end }
local function object()
	return { attributes = {}, SetAttribute = function(self, key, value) self.attributes[key] = value end,
		GetAttribute = function(self, key) return self.attributes[key] end,
		Destroy = function(self) self.destroyed = true end }
end
local libs = { Config = {}, SourcedVisuals = {}, ProductionStats = {
	addPlayer = function() end, record = function() end,
} }
local function loadScript(path, extras, returnOverride)
	local text = fs.readFile(path)
	if returnOverride then text = text:gsub("return %w+%s*$", returnOverride) end
	local code = assert(loadstring(text, path))
	local bindings = {
		Vector2 = rb.Vector2, Vector3 = rb.Vector3, Color3 = rb.Color3, CFrame = rb.CFrame, Enum = rb.Enum,
		script = { Parent = libs },
		Instance = { new = object },
		game = { GetService = function(_, name)
			return if name == "ReplicatedStorage" then menu elseif name == "Workspace" then workspace else {}
		end },
		require = function(m) return m end,
	}
	for key, value in extras or {} do bindings[key] = value end
	setfenv(code, setmetatable(bindings, { __index = getfenv() }))
	return code()
end
local function server(name, extras, override)
	return loadScript("src/server/" .. name .. ".luau", extras, override)
end
libs.Config.Creatures = server("Config/Creatures")
libs.Config.Factory = server("Config/Factory")
libs.Config.Automation = server("Config/Automation")
libs.Config.Persistence = server("Config/Persistence")
menu.FactoryShared.CreatureVariants = loadScript("src/shared/CreatureVariants.luau")
menu.FactoryShared.ProductVariants = loadScript("src/shared/ProductVariants.luau", { script = { Parent = menu.FactoryShared } })
menu.FactoryShared.PresentationAssets = { sound = function() end, burst = function() end }
local V = server("ResourceVariants")
libs.ResourceVariants = V
menu.FactoryShared.PetCatalog = loadScript("src/shared/PetCatalog.luau", { script = { Parent = menu.FactoryShared } })
libs.PetData = server("PetData")
local Schema = server("ProfileSchema")
local legacy = Schema.new()
legacy.storage, legacy.manualWork, legacy.hopper, legacy.autoWork = 3, 4, 2, { 5 }
local decoded = assert(Schema.read({ version = 1, data = legacy })).data
assert(decoded.storageVariants.common == 3 and decoded.manualVariants.common == 4)
assert(decoded.hopperVariants.common == 2 and decoded.autoVariants[1].common == 5)
legacy.storageVariants = { fast = 1, golden = 2 }
legacy.autoVariants = { { rare = 3, heavy = 2 } }
decoded = assert(Schema.read({ version = 1, data = legacy })).data
assert(decoded.storageVariants.golden == 2 and decoded.autoVariants[1].rare == 3)
legacy.storageVariants.golden = 3
assert(not Schema.read({ version = 1, data = legacy }), "Rejected inconsistent totals")

libs.SourcedVisuals.attach = function() return nil end
local meshed = {}
libs.SourcedVisuals.attachCan = function(_, _, variant) table.insert(meshed, variant); return true end
local Economy = server("PlayerEconomy")
libs.PlayerEconomy = Economy
menu.FactoryShared.EncounterCatalog = loadScript("src/shared/EncounterCatalog.luau")
menu.FactoryShared.CollectionCatalog = loadScript("src/shared/CollectionCatalog.luau", { script = { Parent = menu.FactoryShared } })
libs.ProfileService = { active = function() return true end }
libs.CollectionIndex = server("CollectionIndex")
local player = object()
Economy.load(player, 0, 0)
libs.CollectionIndex.load(player)
local Drops = server("ResourceDrops")
local drops = Drops.new(object(), 0)
local cell = rb.Vector3.zero
drops:add(cell, 2, nil, "golden")
drops:add(cell, 1, nil, "fast")
local counts = {}
for _ = 1, 3 do
	local crystal, ground = drops:claim(cell, 5, {})
	assert(crystal and ground)
	local variant = crystal:GetAttribute("ResourceVariant")
	assert(crystal.Color == V.color(variant))
	V.credit(counts, variant, 1)
	if _ == 1 then
		drops:add(ground, 1, crystal)
		local returned = drops:claim(cell, 5, {})
		assert(returned and returned:GetAttribute("ResourceVariant") == variant)
	end
	assert(Economy.collect(player, 3, variant))
end
assert(counts.fast == 1 and counts.golden == 2)
assert(not Economy.collect(player, 3, "rare"))
local amount, input = Economy.withdraw(player, 3)
assert(amount == 3 and input.fast == 1 and input.golden == 2)

libs.UpgradeService = { stat = function(_, stat)
	return ({ QueueCapacity = 10, AutoQueueCapacity = 10, BeltSpeed = 7, AutoBeltSpeed = 7,
		ProcessRate = 2, AutoProcessRate = 2, CanValue = 5, SaleBonus = 0, TransportRate = 2,
		TransportSpeed = 10, AutoVacuumRange = 10, AutoVacuumSpeed = 10, AutoVacuumRate = 2,
		HopperCapacity = 10, ShinyProcess = 0 })[stat]
end }
local Line = server("FactoryLine")
local function line()
	return setmetatable({
		owner = player, model = object(), processor = object(), sellZone = object(),
		inlet = rb.Vector3.zero, beltLength = 16, saleDistance = 18, pending = 0, progress = 0,
		spacingRemaining = 0, queue = {}, cans = {}, moveParts = {}, moveFrames = {},
	}, Line)
end
local manual = line()
manual:enqueue(player, amount, input)
manual:update(0.5)
assert(meshed[1] == "fast" and manual.cans[1].part:GetAttribute("ResourceVariant") == "fast")
local snapshot = manual:workVariants()
assert(snapshot.fast == 1 and snapshot.golden == 2 and manual:work() == 3)
local restored = line()
restored:restore(manual:work(), snapshot)
for _ = 1, 12 do restored:update(0.5) end
assert(Economy.snapshot(player) == 15 and restored:work() == 0, "Sale value or count changed")

local Auto = server("AutomationService", nil,
	"return { service = Automation, suck = updateVacuum, dispatch = dispatchParcel, transport = updateTransport }")
local claimed = object()
claimed:SetAttribute("ResourceVariant", "heavy")
local Vacuum = server("VacuumService")
local manualVacuum = setmetatable({ owner = player, sessions = { [player] = { flights = { { part = claimed } } } } }, Vacuum)
for _ = 1, 2 do
	local _, stored, kinds = Economy.snapshot(player)
	assert(stored == 0 and manualVacuum:snapshotFlights(kinds) == 1 and kinds.heavy == 1)
end
manualVacuum.sessions[player].flights = {}
assert(Economy.collect(player, 10, "heavy"))
local _, after, afterKinds = Economy.snapshot(player)
assert(after + manualVacuum:snapshotFlights(afterKinds) == 1 and afterKinds.heavy == 1)

local lane = { destination = rb.Vector3.new(1, 0, 0), line = line(), reserved = 0 }
local second = { destination = rb.Vector3.new(2, 0, 0), line = line(), reserved = 0 }
local station = { lanes = { lane, second }, parcels = {}, flights = {}, stockVariants = {}, stock = 0,
	hopper = object(), dispatch = object(), vacuum = object(), nextClaim = 0, nextLane = 1, nextDispatch = 0,
	model = object() }
station.vacuum.Position, station.vacuum.Size = cell, rb.Vector3.one
station.dispatch.Position = cell
local service = { stations = { [player] = station }, owner = player, drops = drops, moveParts = {}, moveFrames = {} }
drops:add(cell, 1, nil, "rare")
Auto.suck(service, player, station, 0, 1)
local flightStock, _, flightKinds = Auto.service.snapshot(service)
assert(station.stock == 0 and flightStock == 1 and flightKinds.rare == 1)
Auto.suck(service, player, station, 1, 1)
assert(station.stock == 1 and station.stockVariants.rare == 1)
Auto.dispatch(player, station, 2)
assert(lane.reserved == 1 and station.stock == 0)
local stock, work, stockTypes, workTypes = Auto.service.snapshot(service)
assert(stock == 0 and next(stockTypes) == nil and work[1] == 1 and workTypes[1].rare == 1)
Auto.transport(service, player, station, 1)
assert(lane.reserved == 0 and lane.line:workVariants().rare == 1 and lane.line:work() == 1)
lane.line:update(0.5)
assert(meshed[#meshed] == "rare")
drops:add(cell, 1, nil, "shiny_golden")
Auto.suck(service, player, station, 1, 3)
Auto.dispatch(player, station, 3)
assert(second.reserved == 1 and lane.reserved == 0)
local _, pending, _, products = Auto.service.snapshot(service)
assert(pending[2] == 1 and products[2].shiny_golden == 1)
Auto.transport(service, player, station, 1)
local before = Economy.snapshot(player)
for _ = 1, 10 do
	lane.line:update(0.5)
	second.line:update(0.5)
end
assert(Economy.snapshot(player) == before + 20 and lane.line:work() + second.line:work() == 0)
print("Production passed: legacy saves, variant pickup, repeat snapshots during suction, parcel reservation and sales on both lanes")

local saved = Schema.new()
saved.storage, saved.storageVariants = 1, { shiny_golden = 1 }
for _, id in { "slime_golden", "slime_fast", "slime_common" } do libs.CollectionIndex.discover(player, id) end
local cash = Economy.snapshot(player)
assert(libs.CollectionIndex.claim(player, "discover_6"))
assert(not libs.CollectionIndex.claim(player, "discover_6"))
assert(Economy.snapshot(player) == cash + 75)
saved.collection = libs.CollectionIndex.snapshot(player)
saved = assert(Schema.read({ version = 2, data = saved })).data
assert(saved.storageVariants.shiny_golden == 1)
libs.CollectionIndex.remove(player)
libs.CollectionIndex.load(player, saved.collection)
assert(not libs.CollectionIndex.claim(player, "discover_6"))
print("Shiny payout, save validation, collection discovery and one-time claims passed")

-- Exercise the actual lease code against an UpdateAsync double that commits once
-- and then throws, as a real backend can do when the acknowledgement is lost.
local persisted
local failAcknowledgement = false
local sequence = 0
local backingStore = {
	UpdateAsync = function(_, _, transform)
		local result = transform(persisted)
		if result then persisted = result end
		if failAcknowledgement then
			failAcknowledgement = false
			error("lost acknowledgement after commit")
		end
		return result
	end,
}
libs.Config.Persistence = server("Config/Persistence")
libs.ProfileSchema = Schema
local services = {
	HttpService = { GenerateGUID = function() sequence += 1; return tostring(sequence) end },
	DataStoreService = { GetDataStore = function() return backingStore end },
	RunService = { IsStudio = function() return false end },
}
local profiles = server("ProfileService", {
	game = { GameId = 1, GetService = function(_, service) return services[service] end },
	task = { spawn = function(fn) fn() end, wait = function() end },
})
libs.ProfileService = profiles
libs.UpgradeService.setPermanent = function() end
menu.FactoryShared.PrestigeCatalog = loadScript("src/shared/PrestigeCatalog.luau")
local prestige = server("PrestigeService")
player.UserId = 17
profiles.start()
assert(profiles.open(player))
Economy.load(player, 3500, 4)
prestige.load(player)
profiles.attach(player, function() error("reset attempted to snapshot old regular progression") end)
local done = false
failAcknowledgement = true
assert(prestige.reset(player, 0, function()
	local current = Schema.new()
	current.collection = saved.collection
	current.bossTokens = 11
	current.pets = { stacks = { ["1_3_0"] = { count = 1, equipped = 1, locked = true, favorite = false } }, crates = { ["2"] = 2 }, seconds = 94 }
	return current
end, function(ok) done = ok end) == "Saving your new prestige level…")
assert(done and not profiles.active(player))
assert(prestige.reset(player, 0, function() error("repeated reset ran") end, function() end) == "Prestige request expired.")
local afterPrestige = assert(profiles.open(player))
assert(afterPrestige.prestige.count == 1 and afterPrestige.prestige.credits == 1 and afterPrestige.money == 0)
assert(afterPrestige.storage == 0 and afterPrestige.collection.claimed.discover_6 and afterPrestige.bossTokens == 11)
assert(afterPrestige.pets.crates["2"] == 2 and afterPrestige.pets.stacks["1_3_0"].equipped == 1)
prestige.load(player, afterPrestige.prestige)
assert(prestige.buy(player, "starting_funds") == "Purchased Starting Funds.")
assert(prestige.buy(player, "starting_funds") == "Perk unavailable.")
print("Prestige transaction passed: committed retry, disconnect fence, collection retention and one-time perk purchase")

local function shared(name)
	return loadScript("src/shared/" .. name .. ".luau", { script = { Parent = menu.FactoryShared } })
end
for _, module in { "UpgradeRanks", "UpgradeCatalog", "CombatConfig", "WeaponCatalog", "AutomationCatalog", "VacuumConfig" } do
	menu.FactoryShared[module] = shared(module)
end
libs.Config.UpgradeRules = server("Config/UpgradeRules")
libs.Config.Survival = server("Config/Survival")
libs.ProfileService = { active = function() return true end }
local time = 0
local upgrades = server("UpgradeService", { os = { clock = function() return time end },
	game = { GetService = function(_, name)
		if name == "ReplicatedStorage" then return menu end
		return { IsStudio = function() return false end }
	end } })
local invoke
local result
upgrades.start({
	OnServerEvent = { Connect = function(_, callback) invoke = callback end },
	FireClient = function(_, _, ok) result = ok end,
})
local function buy(id)
	time += 1
	result = nil
	invoke(player, id)
	return result
end
Economy.load(player, 3000, 0)
upgrades.load(player, { "honed_edge", "market_leader" })
assert(not buy("armory_power_2") and not buy("prestige_trade"))
assert(buy("armory_power_1") and buy("armory_power_2"))
assert(not buy("armory_power_2") and upgrades.stat(player, "WeaponPower") == 20)
upgrades.setPermanent(player, 1, { SaleBonus = 10 })
assert(buy("prestige_trade") and upgrades.stat(player, "CanValue") == 9 and upgrades.stat(player, "SaleBonus") == 40)
local purchased = upgrades.snapshot(player)
upgrades.remove(player)
upgrades.load(player, purchased)
assert(upgrades.stat(player, "WeaponPower") == 20 and upgrades.stat(player, "CanValue") == 9)
upgrades.setPetBonuses(player, { WeaponPower = 3 })
assert(upgrades.stat(player, "WeaponPower") == 23)
print("Upgrade catalog and purchases passed: ranks, prerequisites, prestige gate, effects and stable save IDs")

local petClock = 0
local petEffects
libs.UpgradeService = { setPetBonuses = function(_, effects) petEffects = effects end }
local Pets = server("PetService", {
	os = { clock = function() return petClock end },
	Random = { new = function() return { NextNumber = function() return 0.01 end } end },
	game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then menu else { JSONEncode = function() return "inventory" end }
	end },
})
local function petRequest(action, key)
	petClock += 1
	return Pets.request(player, action, key)
end
Pets.load(player)
assert(not Pets.advance(player, 1799) and Pets.advance(player, 1))
for _ = 1, 3 do Pets.award(player, 2) end
for _ = 1, 3 do
	local _, key = petRequest("Open", "2")
	assert(key == "2_1_0")
end
assert(petRequest("Open", "2") == "No crate available.")
assert(Pets.snapshot(player).seconds == 0)
petRequest("Equip", "2_1_0")
assert(petEffects.SuctionSpeed > 0 and Pets.snapshot(player).stacks["2_1_0"].equipped == 1)
assert(petRequest("Evolve", "2_1_0") ~= "Updated.")
petRequest("Unequip", "2_1_0")
petRequest("Lock", "2_1_0")
assert(petRequest("Evolve", "2_1_0") ~= "Updated.")
petRequest("Lock", "2_1_0")
assert(petRequest("Evolve", "2_1_0") == "Updated.")
assert(Pets.snapshot(player).stacks["2_1_0"] == nil)
petRequest("Best", "")
Pets.award(player, 4)
local petSave = Schema.new()
petSave.pets = Pets.snapshot(player)
petSave = assert(Schema.read({ version = Schema.Version, data = petSave })).data
assert(petSave.pets.stacks["2_1_1"].equipped == 1 and petSave.pets.crates["4"] == 1)
Pets.remove(player)
Pets.load(player, petSave.pets)
assert(petEffects.SuctionSpeed > 1.5)
petSave.pets.stacks["2_1_1"].equipped = 4
assert(not Schema.read({ version = Schema.Version, data = petSave }))
assert(libs.CollectionIndex.snapshot(player).found.pet_2_1_0 and libs.CollectionIndex.snapshot(player).found.pet_2_1_1)
print("Pets passed: encounter timer, earned crate redemption, equipment buffs, protected evolution and save round trip")

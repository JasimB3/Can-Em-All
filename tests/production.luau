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
libs.ProgressionService = { record = function() end, routeCan = function() return false end, masteryBonus = function() return 0 end }
local function loadScript(path, extras, returnOverride)
	local text = fs.readFile(path)
	if returnOverride then text = text:gsub("return %w+%s*$", returnOverride) end
	local code = assert(loadstring(text, path))
	local bindings = {
		Vector2 = rb.Vector2, Vector3 = rb.Vector3, Color3 = rb.Color3, CFrame = rb.CFrame, Enum = rb.Enum,
		script = { Parent = libs },
		Instance = { new = object },
		game = { GetService = function(_, name)
			return if name == "ReplicatedStorage" then menu elseif name == "Workspace" then workspace elseif name == "HttpService" then { JSONEncode = function() return "{}" end } else {}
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
libs.Config.EncounterAdmins = { TestPlaceIds = {} }
menu.FactoryShared.BiomeCatalog = loadScript("src/shared/BiomeCatalog.luau")
menu.FactoryShared.CreatureVariants = loadScript("src/shared/CreatureVariants.luau", { script = { Parent = menu.FactoryShared } })
menu.FactoryShared.ProductVariants = loadScript("src/shared/ProductVariants.luau", { script = { Parent = menu.FactoryShared } })
menu.FactoryShared.PresentationAssets = { sound = function() end, burst = function() end }
local V = server("ResourceVariants")
libs.ResourceVariants = V
menu.FactoryShared.PetCatalog = loadScript("src/shared/PetCatalog.luau", { script = { Parent = menu.FactoryShared } })
libs.PetData = server("PetData")
menu.FactoryShared.EndgameCatalog = loadScript("src/shared/EndgameCatalog.luau")
menu.FactoryShared.OperationsCatalog = loadScript("src/shared/OperationsCatalog.luau")
menu.FactoryShared.AbilityCatalog = loadScript("src/shared/AbilityCatalog.luau")
menu.FactoryShared.CombatConfig = loadScript("src/shared/CombatConfig.luau")
menu.FactoryShared.WeaponCatalog = loadScript("src/shared/WeaponCatalog.luau", { script = { Parent = menu.FactoryShared } })
libs.OperationsData = server("OperationsData")
libs.ProgressionData = server("ProgressionData")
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
local regionalLine = line()
regionalLine:enqueue(player, 2, { frozen_1 = 1, shiny_frozen_1 = 1 })
local regionalWork = regionalLine:workVariants()
assert(regionalWork.frozen_1 == 1 and regionalWork.shiny_frozen_1 == 1)
local regionalCash = Economy.snapshot(player)
for _ = 1, 12 do regionalLine:update(0.5) end
assert(Economy.snapshot(player) == regionalCash + 27 and regionalLine:work() == 0)
assert(libs.CollectionIndex.snapshot(player).found.can_shiny_frozen_1)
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
	game = { GameId = 1, PlaceId = 100, GetService = function(_, service) return services[service] end },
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
for _, module in { "AbilityCatalog", "AbilityPaths", "UpgradeRanks", "UpgradeCatalog", "CombatConfig", "WeaponCatalog", "AutomationCatalog", "VacuumConfig" } do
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
petSave.pets.stacks["2_1_1"].equipped = 1
assert(libs.CollectionIndex.snapshot(player).found.pet_2_1_0 and libs.CollectionIndex.snapshot(player).found.pet_2_1_1)
local RegionalPets = menu.FactoryShared.PetCatalog
assert(RegionalPets.RegionalTiers.frozen == 11 and RegionalPets.Tiers[11] == "frozen_3")
assert(menu.FactoryShared.EncounterCatalog.Bosses.cosmic.crate == 18)
assert(Pets.grantCrates(player, 18, 1))
local _, regionalPet = petRequest("Open", "18")
assert(regionalPet == "18_1_0" and libs.CollectionIndex.snapshot(player).found.pet_18_1_0)
assert(assert(Pets.snapshot(player)).stacks["18_1_0"].count == 1)

print("Pets passed: encounter timer, earned crate redemption, equipment buffs, protected evolution and save round trip")

libs.UpgradeService = upgrades
libs.ProfileService = profiles
libs.PetService = Pets
local Journey = server("ProgressionService", {
	game = { GetService = function(_, name)
		return if name == "ReplicatedStorage" then menu else { JSONEncode = function() return "journey" end }
	end },
})
Economy.load(player, 12000, 0)
upgrades.remove(player)
upgrades.load(player, { "finishing_cut" })
Journey.load(player, afterPrestige.journey)
player:SetAttribute("PrestigeCount", 0)
assert(not Journey.travel(player, "frozen") and not Journey.travel(player, "unknown"))
assert(not buy("cryogenic_temper"))
player:SetAttribute("PrestigeCount", 1)
assert(Journey.travel(player, "frozen") and Journey.hasBiome(player, "frozen"))
assert(buy("cryogenic_temper") and upgrades.stat(player, "WeaponPower") == 12)
assert(Journey.action(player, "Research", "cooling") == "Research locked.")
for _ = 1, 20 do assert(Economy.collect(player, 200, "common")) end
for _ = 1, 12 do assert(Economy.collect(player, 200, "frozen_1")) end
assert(Journey.action(player, "Research", "separator") == "Updated.")
local processRate = upgrades.stat(player, "ProcessRate")
assert(Journey.action(player, "Research", "cooling") == "Updated.")
assert(upgrades.stat(player, "ProcessRate") == processRate + 0.4)
local beforeClaim = Economy.snapshot(player)
for _, metric in { "kill", "collect", "deposit", "can", "sell", "upgrade", "automation", "auto_can" } do
	Journey.record(player, metric)
end
assert(Journey.snapshot(player).tutorial == 8 and libs.CollectionIndex.snapshot(player).found.achievement_factory_shift)
assert(Journey.action(player, "Claim", "first_can") == "Updated.")
assert(Journey.action(player, "Claim", "first_can") == "Contract reward unavailable.")
assert(Economy.snapshot(player) == beforeClaim + 35)
assert(Journey.action(player, "Specialize", "premium") == "Updated.")
assert(Journey.action(player, "Setting", "effects", 50) == "Updated.")

local current = Schema.new()
current.money, current.bossTokens, current.pets = 9000, 12, petSave.pets
current.pets.stacks["2_1_1"].equipped = 1
current.prestige = { count = 4, credits = 0, perks = { starting_funds = true, veteran_armory = true } }
current.upgrades = { "honed_edge", "quick_grip", "long_blade", "tempered_steel", "finishing_cut", "pistol_license",
	"shotgun_license", "machine_gun_license", "tuned_press", "fast_belt", "loading_chute", "buffer_hopper" }
current.collection = libs.CollectionIndex.snapshot(player)
local capture = function() return current end
assert(Journey.ascend(player, 0, capture, function() error("ascended before Orbital unlock") end) == "Ascension requirements are not yet met.")
player:SetAttribute("PrestigeCount", 4)
assert(Journey.travel(player, "orbital"))
assert(Journey.ascend(player, 0, capture, function() error("ascended before boss discovery") end) == "Ascension requirements are not yet met.")
current.collection.found.boss_slimeking = true
local ascended = false
failAcknowledgement = true
assert(Journey.ascend(player, 0, capture, function(ok) ascended = ok end) == "Ascension is saving." and ascended)
assert(Journey.ascend(player, 0, capture, function() error("repeated ascension") end) == "Ascension request expired.")
local restored = assert(profiles.open(player))
assert(restored.money == 0 and #restored.upgrades == 0 and (not restored.prestige or restored.prestige.count == 0))
assert(restored.bossTokens == 12 and restored.pets.crates["4"] == 1 and restored.collection.found.boss_slimeking)
assert(restored.journey.biome == "factory" and restored.journey.unlocked.orbital and restored.journey.research.cooling == nil)
assert(restored.journey.ascensions == 1 and restored.journey.credits == 2 and restored.journey.settings.effects == 50 and restored.journey.claimed.first_can)
Journey.load(player, restored.journey)
player:SetAttribute("PrestigeCount", 0)
assert(Journey.travel(player, "orbital"))
print("Journey passed: facility and skill gates, variant research, tutorial, one-time claim, settings and fenced ascension")

local Product = menu.FactoryShared.ProductVariants
assert(Product.valid("shiny_frozen_1") and Product.isShiny("shiny_frozen_1") and Product.value("shiny_frozen_1") > Product.value("common"))
local v4 = Schema.new()
v4.journey = nil
local migrated = assert(Schema.read({ version = 4, data = v4 })).data
assert(libs.ProgressionData.read(migrated.journey).biome == "factory")
v4.journey = restored.journey
v4.journey.settings.effects = 101
assert(not Schema.read({ version = Schema.Version, data = v4 }))

local requestedScope
libs.Config.EncounterAdmins.TestPlaceIds[101] = true
local scopeFixture = server("ProfileService", {
	game = { GameId = 1, PlaceId = 101, GetService = function(_, service)
		if service == "DataStoreService" then
			return { GetDataStore = function(_, _, scope) requestedScope = scope; return backingStore end }
		end
		return services[service]
	end },
})
scopeFixture.start()
assert(requestedScope == "encounter-test-101" and requestedScope ~= libs.Config.Persistence.LiveScope)
print("Migration and test-place save isolation passed")


prestige.load(player, { count = 4, credits = 2, perks = { starting_funds = true } })
local beforeMax = Economy.snapshot(player)
prestige.maxForTesting(player)
local maxed = prestige.snapshot(player)
assert(maxed.count == menu.FactoryShared.PrestigeCatalog.MaxPrestiges and maxed.credits == 28)
assert(maxed.perks.starting_funds and Economy.snapshot(player) == beforeMax)
assert(player:GetAttribute("PrestigeAtLimit") and player:GetAttribute("PrestigeCount") == maxed.count)
prestige.maxForTesting(player)
assert(prestige.snapshot(player).credits == maxed.credits)
print("Max prestige passed: level, credits, preserved inventory and repeat safety")

assert(Journey.travel(player, "factory"))
assert(Journey.action(player, "AcceptOrder", "premium") == "Order unavailable.")
assert(Journey.action(player, "AcceptOrder", "standard") == "Updated.")
assert(not Journey.routeCan(player, "heavy"))
local beforeShipment = Economy.snapshot(player)
for _ = 1, 4 do assert(Journey.routeCan(player, "common")) end
assert(not Journey.routeCan(player, "common") and Economy.snapshot(player) == beforeShipment)
for _ = 1, 3 do assert(Journey.routeCan(player, "fast")) end
assert(not Journey.routeCan(player, "fast") and Economy.snapshot(player) > beforeShipment)
assert(Journey.masteryBonus(player) == 0.02)
Journey.awardExpedition(player, "factory", 1, 4)
assert(Journey.snapshot(player).operations.expeditions.factory == nil)
Journey.awardExpedition(player, "factory", 1, 16, 30.2)
Journey.awardExpedition(player, "factory", 2, 18, 29.2)
local progress = Journey.snapshot(player).operations
assert(progress.tokens == 38 and progress.expeditions.factory.rank == 2)
assert(progress.expeditions.factory.best == 30 and progress.expeditions.factory.turns == 2)
local operationsSave = Schema.new()
operationsSave.journey = Journey.snapshot(player)
assert(Schema.read({version = Schema.Version, data = operationsSave}).data.journey.operations.mastery.factory == 1)
operationsSave.journey.operations.tokens = -1
assert(not Schema.read({version = Schema.Version, data = operationsSave}))
print("Operations passed: exact order routing, overflow sales, partial and full expedition ledger, mastery and save validation")

local loadoutProfile = Journey.snapshot(player)
loadoutProfile.operations.weaponSlots = { ["1"] = "sword", ["2"] = "pistol" }
loadoutProfile.operations.masteryHits = { pistol = 55 }
local loadoutSave = Schema.new()
loadoutSave.journey = loadoutProfile
local decodedLoadout = assert(Schema.read({ version = Schema.Version, data = loadoutSave })).data.journey.operations
assert(decodedLoadout.weaponSlots["2"] == "pistol" and decodedLoadout.masteryHits.pistol == 55)
loadoutProfile.operations.weaponSlots["2"] = "sword"
assert(not Schema.read({ version = Schema.Version, data = loadoutSave }))
loadoutProfile.operations.weaponSlots["2"] = "launch_admin"
assert(not Schema.read({ version = Schema.Version, data = loadoutSave }))
print("Loadout saves passed: equipped IDs and mastery round trip, duplicate and invalid weapon rejection")

upgrades.remove(player)
upgrades.load(player, { "parallel_orders", "contract_bonus" })
assert(Journey.action(player, "AcceptOrder", "standard") == "Updated.")
assert(Journey.action(player, "AcceptOrder", "bulk") == "Updated.")
assert(Journey.action(player, "AcceptOrder", "standard") == "Order unavailable.")
local balanceBeforeOrders = Economy.snapshot(player)
assert(Journey.routeCan(player, "heavy"), "Secondary order did not accept matching product")
for _ = 1, 4 do assert(Journey.routeCan(player, "common")) end
for _ = 1, 3 do assert(Journey.routeCan(player, "fast")) end
local activeOrder = Journey.snapshot(player).operations.orders.factory
assert(activeOrder.id == "bulk" and activeOrder.counts.heavy == 1)
assert(Economy.snapshot(player) == balanceBeforeOrders + 151)
print("Parallel orders passed: secondary routing, no duplicate order, promotion and reward bonus")

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local shared = {}
local function load(path, scope)
	local source = assert(loadstring(fs.readFile(path), path))
	setfenv(source, setmetatable(scope, { __index = getfenv() }))
	return source()
end
local function sharedModule(name)
	shared[name] = load("src/shared/" .. name .. ".luau", { script = { Parent = shared },
		require = function(module) return module end, Vector2 = roblox.Vector2, Color3 = roblox.Color3 })
end
for _, name in { "AbilityCatalog", "AbilityPaths", "UpgradeRanks", "UpgradeCatalog", "SkillGraphLayout" } do sharedModule(name) end
local points, regions, subtrees = shared.SkillGraphLayout.layout()
local occupied = {}
local count = 0
for _, node in shared.UpgradeCatalog.List do
	local point, region = points[node.id], regions[shared.SkillGraphLayout.branchOf(node)]
	assert(point and region, "Unplaced node " .. node.id)
	assert(point.X - 67 >= region.start.X and point.X + 67 <= region.start.X + region.size.X)
	assert(point.Y - 39 >= region.start.Y and point.Y + 77 <= region.start.Y + region.size.Y + 5)
	for _, other in occupied do
		assert(math.abs(point.X - other.X) >= 134 or math.abs(point.Y - other.Y) >= 116, "Overlapping tiles")
	end
	table.insert(occupied, point)
	count += 1
end
-- Abilities should have their own individually bounded paths and category.
for id in shared.AbilityCatalog do
	local subtree = assert(subtrees[id])
	for _, node in shared.UpgradeCatalog.List do
		if node.unlock and node.unlock.ability == id then
			local point = points[node.id]
			assert(point.X - 67 >= subtree.start.X and point.X + 67 <= subtree.start.X + subtree.size.X)
			assert(point.Y - 36 >= subtree.start.Y and point.Y + 73 <= subtree.start.Y + subtree.size.Y)
		end
	end
end
for _, group in shared.SkillGraphLayout.groups do
	local column, bottom = nil, 0
	for _, id in group.branches do
		local region = regions[id]
		if region then
			assert(not column or column == region.start.X, "A category left its group")
			assert(region.start.Y >= bottom, "Category panels overlap")
			column, bottom = region.start.X, region.start.Y + region.size.Y
		end
	end
end
print("Skill layout passed for " .. count .. " nodes")

local attrs, clock, uses = {}, 100, 0
local purchased = { ability_nano_repair = true, ability_nano_repair_path_5 = true }
local player = { SetAttribute = function(_, key, value) attrs[key] = value end }
local modules = {
	UpgradeService = { owns = function(_, id) return purchased[id] == true end, setTimedBonus = function() end },
	ProgressionService = { snapshot = function() return { operations = { equipped = {} } } end, storeAbilities = function() end },
	FactoryPlots = {}, CreatureService = {},
}
local service = load("src/server/ActiveAbilities.luau", { script = { Parent = modules },
	require = function(module) return module end,
	game = { GetService = function() return { FactoryShared = shared } end },
	workspace = { GetServerTimeNow = function() return clock end },
	os = { clock = function() return clock end },
})
local humanoid = { Health = 1, MaxHealth = 200 }
local plot = { survival = { humanoid = humanoid, target = function() return nil end } }
service.load(player)
assert(service.equip(player, plot, "shockwave", 1):find("Unlock"))
assert(service.equip(player, plot, "nano_repair", 2):find("unavailable"))
assert(service.equip(player, plot, "nano_repair", 1):find("equipped"))
local function activate()
	local before = humanoid.Health
	service.activate(player, plot, {}, 1)
	if humanoid.Health > before then uses += 1 end
end
activate()
activate()
activate()
assert(uses == 2 and attrs.AbilityCharges1 == 0 and attrs.AbilityReady1 == 134)
clock = 134
activate()
activate()
assert(uses == 3 and attrs.AbilityReady1 == 168, "Charges did not refill sequentially")
clock = 202
activate()
activate()
assert(uses == 5 and attrs.AbilityCharges1 == 0)
print("Ability loadout passed: ownership and slot checks, two-charge capacity and sequential recovery")

local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local clock, awarded, playersById = 10, {}, {}
local function object()
	local value = { Position = rb.Vector3.zero, attributes = {} }
	function value:SetAttribute(key, data) self.attributes[key] = data end
	function value:IsA(kind) return kind == "BasePart" end
	function value:PivotTo(frame) self.CFrame = frame end
	function value:FindFirstChild() return nil end
	function value:Destroy() self.destroyed = true end
	function value:Clone() return table.clone(self) end
	return value
end
local function load(path, parent, shared, services)
	local main = assert(loadstring(fs.readFile(path), path))
	setfenv(main, setmetatable({
		script = { Parent = parent }, require = function(value) return value end,
		game = { GetService = function(_, name) return services[name] end }, workspace = {},
		Instance = { new = object }, Vector3 = rb.Vector3, CFrame = rb.CFrame, Enum = rb.Enum, Color3 = rb.Color3, UDim2 = rb.UDim2,
		os = { clock = function() return clock end },
		Random = { new = function() return { NextInteger = function(_, low) return low end } end },
	}, { __index = getfenv() }))
	return main()
end
local shared = {}
shared.BiomeCatalog = load("src/shared/BiomeCatalog.luau", shared, shared, {})
shared.CreatureVariants = { Order = { "common", "fast", "heavy", "rare", "giant" }, Pools = {} }
shared.OperationsCatalog = load("src/shared/OperationsCatalog.luau", shared, shared, {})
local services = {
	ReplicatedStorage = { FactoryShared = shared, WaitForChild = function() return {} end },
	Players = { GetPlayerByUserId = function(_, id) return playersById[id] end },
}
local field
local modules = {
	FactoryPlots = {},
	CreatureService = { new = function()
		field = { count = 0, expeditionAllies = {} }
		function field:setBiome() end
		function field:spawnExpedition() self.count += 1 end
		function field:remaining() return self.count end
		function field:clearExpedition() self.count = 0 end
		function field:update() end
		return field
	end },
	WeaponService = { new = function() return { reset = function() end, handle = function() end, update = function() end } end },
	ProgressionService = {
		snapshot = function() return { biome = "factory", unlocked = { factory = true }, operations = { expeditions = {} } } end,
		awardExpedition = function(player, _, _, tokens, elapsed)
			table.insert(awarded, { player = player, tokens = tokens, success = elapsed ~= nil })
		end,
	},
	CombatCast = {
		start = function() return {} end, clear = function() end, update = function() return true end,
	},
}
local function participant(id)
	local player, root, terminal = object(), object(), object()
	player.UserId = id
	player.Character = {
		FindFirstChild = function() return root end,
		PivotTo = function(_, frame) root.Position = frame.Position end,
	}
	local survival = { center = rb.Vector3.zero }
	function survival:target() return root end
	local plot = {
		center = rb.Vector3.zero, root = { FindFirstChild = function() return terminal end },
		spawn = { CFrame = rb.CFrame.new(), Position = rb.Vector3.zero }, survival = survival,
		drops = { add = function() end }, weapons = { reset = function() end },
	}
	playersById[id] = player
	return player, root, plot
end
for _, name in { "EncounterArt", "EncounterScenery" } do
	modules[name] = load("src/server/" .. name .. ".luau", modules, shared, services)
end
local Expedition = load("src/server/ExpeditionService.luau", modules, shared, services)
local host, hostRoot, hostPlot = participant(101)
local guest, guestRoot, guestPlot = participant(202)
assert(Expedition.start(host, hostPlot, "hard") == "Clear the previous difficulty in this facility first.")
assert(Expedition.start(host, hostPlot, "normal") == "Expedition started.")
assert(hostPlot.survival.center.Z == 3200 and field.expedition)
assert(Expedition.join(guest, guestPlot, 101) == "Joined expedition." and field.expeditionAllies[guest])
field.count = 0
Expedition.update(host, 0.1)
Expedition.leave(guest)
assert(#awarded == 1 and awarded[1].player == guest and awarded[1].tokens == 2 and not awarded[1].success)
assert(guestPlot.survival.center == guestPlot.center and not Expedition.active(guest))
Expedition.leave(host)
assert(#awarded == 2 and not Expedition.active(host) and hostPlot.survival.center == hostPlot.center)

assert(Expedition.start(host, hostPlot, "normal") == "Expedition started.")
for _ = 1, 5 do
	local label = host.attributes.ExpeditionStatus
	if label:find("Cross the hazards", 1, true) then
		hostRoot.Position = hostPlot.survival.center + rb.Vector3.new(-20, 2.5, -21)
	elseif label:find("Survive", 1, true) then
		clock += 23
	else
		field.count = 0
	end
	Expedition.update(host, 0.1)
end
assert(Expedition.active(host) and host.attributes.ExpeditionStatus:find("extraction"))
hostRoot.Position = hostPlot.survival.center + rb.Vector3.new(-20, 2.5, -21)
Expedition.update(host, 0.1)
assert(not Expedition.active(host) and #awarded == 3 and awarded[3].success and awarded[3].tokens == 16)
Expedition.leave(host)
assert(#awarded == 3, "Rewarded a finished expedition twice")
print("Expeditions passed: difficulty gate, early party join, partial payout, extraction, restoration and one-time reward")

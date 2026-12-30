local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local now = 0
local instances = {}
local function object(class)
	local instance = { ClassName = class, attributes = {} }
	function instance:GetChildren()
		local children = {}
		for _, child in instances do if child.Parent == self then table.insert(children, child) end end
		return children
	end
	function instance:IsA(kind) return self.ClassName == kind or (self.ClassName == "Part" and kind == "BasePart") end
	function instance:ClearAllChildren() end
	function instance:FindFirstChild() return nil end
	function instance:Destroy() self.destroyed = true; self.Parent = nil end
	function instance:SetAttribute(name, value) self.attributes[name] = value end
	function instance:GetAttribute(name) return self.attributes[name] end
	table.insert(instances, instance)
	return setmetatable(instance, { __index = function(self, key) if key == "Position" then return self.CFrame.Position end end })
end
local shared, modules, services = {}, { Config = {} }, {}
modules.ProgressionService = { record = function() end }
local published, broadcasts = {}, {}
local remote = {}
function remote:FireClient(player, kind, payload)
	published[kind] = published[kind] or {}
	published[kind][player] = payload
end
function remote:FireAllClients(kind, payload)
	broadcasts[kind] = payload
end
local world = { GetServerTimeNow = function() return now end }
local players = {}
services.Players = players
services.ServerStorage = object("Folder")
services.CollectionService = { AddTag = function() end }
services.ReplicatedStorage = { FactoryShared = shared, WaitForChild = function() return remote end }
services.TweenService = { Create = function() return { Play = function() end } end }
local function load(path, parent, more)
	local code = assert(loadstring(fs.readFile(path), path))
	local scope = {
		script = { Parent = parent }, require = function(value) return value end, workspace = world,
		game = { GetService = function(_, key) return services[key] end },
		Vector3 = rb.Vector3, Vector2 = rb.Vector2, CFrame = rb.CFrame, Enum = rb.Enum, Color3 = rb.Color3, UDim2 = rb.UDim2,
		TweenInfo = { new = function() return {} end },
		Instance = { new = function(class) local item = object(class); item.Triggered = { Connect = function() end }; return item end }, Random = { new = function()
			return { NextInteger = function(_, a) return a end, NextNumber = function(_, a) return a end }
		end }, os = { clock = function() return now end },
	}
	for key, value in more or {} do scope[key] = value end
	setfenv(code, setmetatable(scope, { __index = getfenv() }))
	return code()
end
local function server(name, more) return load("src/server/" .. name .. ".luau", modules, more) end
for _, name in { "BiomeCatalog", "CreatureVariants", "PetCatalog", "EncounterCatalog", "EncounterEffectPalette" } do
	shared[name] = load("src/shared/" .. name .. ".luau", shared)
end
modules.BossBalance = server("BossBalance")
local novice, veteran = modules.BossBalance.profile(1, 0, 0, 0), modules.BossBalance.profile(6, 3, 60, 25)
assert(novice.cap < veteran.cap and novice.required < veteran.required)
assert(modules.BossBalance.health({ novice, veteran }, 1) > novice.required + veteran.required)
assert(modules.BossBalance.apply(novice, math.huge, 1000, 1000) < 60)
assert(modules.BossBalance.apply(novice, 10, 1000, 1000) == 0)
modules.BossBalance.regenerate(novice, 0.5)
assert(modules.BossBalance.apply(novice, 1000, 1000, 1000) == novice.cap * 0.5)

local money, tokens, crates, discoveries, resources = {}, {}, {}, {}, {}
modules.SurvivalService = {}
modules.SourcedVisuals = { attach = function() return nil end }
modules.PlayerEconomy = { creditMoney = function(player, amount) money[player] = (money[player] or 0) + amount end }
modules.BossWallet = { credit = function(player, amount) tokens[player] = (tokens[player] or 0) + amount end }
modules.PetService = {
	grantCrates = function(player, tier, amount) crates[player] = { tier, amount }; return true end,
	grantPet = function() return true end,
}
modules.CollectionIndex = { discover = function(player, id) discoveries[player] = id; return true end }
modules.ProfileService = { active = function(player) return player.Parent == players end }
modules.UpgradeService = { spawnWeights = function() return { common = 100 } end,
	stat = function(_, key) return if key == "ProcessRate" then 2 else 0 end }
local function signal()
	return { Connect = function(self, callback) self.callback = callback; return { Disconnect = function() end } end }
end
local function player(id)
	local member = object("Player")
	member.Parent, member.UserId, member.Chatted = players, id, signal()
	member.Character = {
		GetPivot = function() return rb.CFrame.identity end,
		PivotTo = function(character, frame) character.frame = frame end,
	}
	return member
end
local owner, visitor = player(101), player(202)
function players:GetPlayers() return { owner, visitor } end
function players:GetPlayerByUserId(id) return if id == 101 then owner elseif id == 202 then visitor else nil end
players.PlayerAdded, players.PlayerRemoving = signal(), signal()
modules.Config.CombatKits = server("Config/CombatKits")
for _, name in { "EncounterArt", "CreatureArt", "EncounterScenery", "CombatPatterns", "CombatEffects", "CombatCast" } do modules[name] = server(name) end
-- Exercise every art entry using the same constructors that mount during play.
for _, id in shared.CreatureVariants.AllOrder do
	local hitbox = object("Part")
	hitbox.CFrame, hitbox.Size = rb.CFrame.identity, rb.Vector3.new(2, 2, 2)
	modules.CreatureArt.mount(hitbox, id, rb.Color3.fromRGB(90, 160, 125), false)
	local body = hitbox:GetChildren()[1]
	assert(hitbox.Transparency == 1 and body and body.Name == "SourcedCreature" and not body.CanQuery, id)
	assert(#body:GetChildren() >= 3, id .. " should have a face and silhouette pieces")
end
for id, def in shared.EncounterCatalog.Bosses do
	local hitbox = object("Part")
	hitbox.CFrame, hitbox.Size = rb.CFrame.identity, rb.Vector3.new(7, 6, 7)
	modules.CreatureArt.mount(hitbox, def.variant, def.color, false, id)
	local body = hitbox:GetChildren()[1]
	assert(body and #body:GetChildren() >= 8, id .. " should mount a layered boss model")
end
for _, id in shared.BiomeCatalog.Order do
	local area = object("Folder")
	local sign = modules.EncounterScenery.build(area, rb.Vector3.zero, 36, 26, id)
	modules.EncounterScenery.checkpoint(sign, id, 2, "Survive")
	assert(sign.Text:find("02 ", 1, true) and sign.Text:find("SURVIVE", 1, true))
	local folder = area:GetChildren()[1]
	for _, part in folder:GetChildren() do
		if part:IsA("BasePart") then assert(not part.CanQuery and not part.CanCollide and not part.CanTouch, id) end
	end
end
local Boss = server("SharedBoss")
modules.SharedBoss = Boss
Boss.setResourceReward(function(player, _, count) resources[player] = count end)
local root = { Position = shared.EncounterCatalog.ArenaCenter + rb.Vector3.yAxis * 2 }
local survival = { humanoid = { Health = 100 }, target = function() return root end, damage = function() end }
assert(Boss.start("slimeking") and not Boss.start("golden"))
assert(Boss.join(owner, survival) and not Boss.join(owner, survival))
now += shared.EncounterCatalog.Registration
Boss.update(0.1, now)
Boss.publish()
assert(published.Boss[owner].state == "Combat")
local target
for _, item in instances do if item.Name == "Slime King" then target = item end end
assert(target and Boss.contains(target))
local original = target.attributes.Health
assert(Boss.damage(visitor, target, 999) == nil)
assert(Boss.damage(owner, target, 999) < original and target.attributes.Health > original - 60)
for _ = 1, 65 do
	now += 1
	Boss.update(1, now)
	Boss.damage(owner, target, 999)
	if not Boss.contains(target) then break end
end
assert(published.Result[owner].victory and money[owner] > 0 and tokens[owner] == 3 and crates[owner][1] == 7
	and discoveries[owner] == "boss_slimeking" and resources[owner] > 0)
assert(not money[visitor] and not Boss.forceVictory())
assert(Boss.stop() and not Boss.active() and survival.encounterCenter == nil)
assert(Boss.start("golden"))
assert(Boss.join(owner, survival))
now += shared.EncounterCatalog.Registration
Boss.update(0.1, now)
local paid = money[owner]
assert(Boss.stop() and money[owner] == paid)

assert(Boss.start("slimeking") and Boss.join(owner, survival))
now += shared.EncounterCatalog.Registration
Boss.update(0.1, now)
local jumpBody
for _, instance in instances do
	if instance.Name == "Slime King" and Boss.contains(instance) then jumpBody = instance; break end
end
assert(jumpBody)
root.Position = shared.EncounterCatalog.ArenaCenter + rb.Vector3.new(7, 2, 0)
assert(Boss.testMove(owner, 1))
now += 0.75
Boss.update(0.1, now)
assert(jumpBody.Position.Y > 4, "Boss jump did not rise during the warning")
assert(Boss.testMove(owner, 3))
assert(jumpBody.Position.Y == 3, "Replacing a jump left the boss airborne")
now += 1.35
Boss.update(0.1, now)
local add
for _, instance in instances do
	if instance.Name == "Boss Minion" and instance.Parent then add = instance; break end
end
assert(add, "Summon warning did not spawn a minion")
local previous = add.Position.X
root.Position = shared.EncounterCatalog.ArenaCenter + rb.Vector3.new(18, 2, 0)
assert(Boss.testMove(owner, 2))
now += 0.25
Boss.update(0.25, now)
assert(add.Position.X > previous, "Minion stopped pursuing during a boss cast")
assert(Boss.stop())

assert(Boss.start("golden") and Boss.join(owner, survival))
now += shared.EncounterCatalog.Registration
Boss.update(0.1, now)
assert(Boss.forceVictory() and not Boss.forceVictory())
assert(tokens[owner] == 9 and crates[owner][1] == 10)
paid = money[owner]
assert(Boss.stop())

local Events = server("WorldEvents")
modules.WorldEvents = Events
local cleared, spawned = 0, 0
Events.init({
	spawn = function(_, _, _, units) spawned += units; return units end,
	clear = function() cleared += 1 end,
})
assert(Events.start("shiny") and not Events.startBoss("golden"))
now += 10
Events.update(0.1)
local golden, shiny = Events.spawnBonuses()
assert(golden == 0 and shiny > 0 and Events.stop(false))
golden, shiny = Events.spawnBonuses()
assert(golden == 0 and shiny == 0 and cleared == 2)
assert(Events.start("swarm"))
now += 10
Events.update(0.1)
Events.toggle(owner)
now += 2
Events.update(0.1)
assert(spawned == 4 and Events.stop(false) and cleared == 4)
assert(Events.start("factory"))
now += 10
Events.update(0.1)
Events.production(owner, 1000)
Events.production(visitor, 6)
now += 110
Events.update(0.1)
assert(money[owner] == paid + 110 and not money[visitor])
assert(Events.start("boss") and Boss.active())
assert(Events.stop(false) and not Boss.active())

services.RunService = { IsStudio = function() return false end }
services.TextChatService = {}
services.GroupService = {}
modules.Config.EncounterAdmins = { UserIds = {}, TestPlaceIds = {} }
local Commands = server("EncounterCommands", {
	game = { GameId = 1, PlaceId = 4, CreatorId = owner.UserId, CreatorType = rb.Enum.CreatorType.User,
		GetService = function(_, key) return services[key] end },
})
Commands.start(remote, function() error("live rare spawn escaped test place gate") end)
visitor.Chatted.callback("!boss crystal")
assert(not Boss.active())
owner.Chatted.callback("!givecrate common 3")
assert(published.Notice[owner]:find("authorized test place", 1, true))
now += 1
owner.Chatted.callback("!boss crystal")
assert(Boss.active())
now += 1
owner.Chatted.callback("!stopboss")
assert(not Boss.active())
print("Encounters passed: scaling, DPS budget, owner-only damage, qualifying payout, stopped boss, event cleanup, fair production and admin authorization")

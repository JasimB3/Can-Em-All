local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local clock = 0
local world
local function object(fields)
	fields = fields or {}
	fields.attributes = {}
	function fields:SetAttribute(key, value) self.attributes[key] = value end
	function fields:GetAttribute(key) return self.attributes[key] end
	function fields:IsA(class) return self.class == class end
	function fields:Destroy() self.Parent = nil end
	return fields
end
world = { Raycast = function() return nil end, GetServerTimeNow = function() return clock end }
local shared = { PlotConfig = { QueryGroup = "FactoryTest" } }
local modules = { Config = { Arena = { Size = rb.Vector2.new(72, 52) } } }
local stats = { MaxHealth = 100, WalkSpeed = 16, Resistance = 0, HealthRegen = 6, DashCooldown = 2.4 }
modules.UpgradeService = { stat = function(_, key) local value = assert(stats[key], key); return value end }
local services = { Workspace = world, ReplicatedStorage = { FactoryShared = shared }, Debris = {},
	TweenService = { Create = function() return { Play = function() end } end } }
local function load(name)
	local code = assert(loadstring(fs.readFile("src/server/" .. name .. ".luau"), name))
	setfenv(code, setmetatable({
		workspace = world, script = { Parent = modules }, require = function(module) return module end,
		game = { GetService = function(_, service) return services[service] end },
		Vector3 = rb.Vector3, CFrame = rb.CFrame, Color3 = rb.Color3, Enum = rb.Enum,
		RaycastParams = { new = function() return {} end }, Instance = { new = function() return object() end },
		os = { clock = function() return clock end },
	}, { __index = getfenv() }))
	return code()
end
modules.Config.Survival = load("Config/Survival")
local Survival = load("SurvivalService")
modules.SurvivalService = Survival
local Attacks = load("SlimeAttacks")
local root = object({ class = "BasePart", Position = rb.Vector3.new(1, 2, 0), CFrame = rb.CFrame.new(),
	AssemblyMass = 5, AssemblyLinearVelocity = rb.Vector3.zero, ApplyImpulse = function() end })
local player = object({ Character = { FindFirstChild = function() return root end } })
local humanoid = { TakeDamage = function(self, damage) self.Health = math.max(0, self.Health - damage) end }
local survival = Survival.new(player, rb.Vector3.zero)
survival:spawn(player.Character, humanoid)
assert(humanoid.Health == 100 and survival:target() == root)
assert(not survival:damage(root, 10, rb.Vector3.zero, 0), "Respawn protection failed")
clock = 4
root.Position = rb.Vector3.new(1, 2, 32)
assert(not survival:damage(root, 10, rb.Vector3.zero, 0), "Workshop safe zone failed")
root.Position = rb.Vector3.new(1, 2, 0)
local attacks = Attacks.new(survival, {})
local source = object({ Position = rb.Vector3.new(0, 1, 0), Parent = {}, CanQuery = true })
assert(attacks:begin(source, "common", root, clock))
assert(not attacks:begin(source, "fast", root, clock))
clock = 4.8
attacks:update(root, clock)
assert(humanoid.Health == 91, "Telegraphed attack did not land")
assert(not survival:damage(root, 9, rb.Vector3.zero, 0), "Overlapping hits ignored protection")
clock = 5.5
assert(attacks:begin(source, "common", root, clock))
root.Position = rb.Vector3.new(10, 2, 0)
clock = 6.3
attacks:update(root, clock)
assert(humanoid.Health == 91, "Attack followed the player after the warning")
survival:dash()
assert(root.AssemblyLinearVelocity.Magnitude == 42)
assert(player.attributes.DodgeReadyAt == clock + stats.DashCooldown)
root.AssemblyLinearVelocity = rb.Vector3.zero
survival:dash()
assert(root.AssemblyLinearVelocity.Magnitude == 0, "Dodge ignored cooldown")
survival:update(1)
assert(humanoid.Health == 91)
clock = 11
survival:update(1)
assert(humanoid.Health == 97, "Delayed regeneration failed")
stats.MaxHealth, stats.WalkSpeed = 115, 17.5
survival:update(0)
assert(humanoid.MaxHealth == 115 and humanoid.Health == 112 and humanoid.WalkSpeed == 17.5)
humanoid.Health = 0
survival:update(1)
assert(humanoid.Health == 0 and not survival:target(), "Dead player regenerated")
print("Survival passed: spawn and safe-zone protection, attack warning and evasion, dodge cooldown, regeneration and stat updates")

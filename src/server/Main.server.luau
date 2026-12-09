--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(script.Parent.Arena)
local CreatureService = require(script.Parent.CreatureService)
local WeaponService = require(script.Parent.WeaponService)
local WeaponInventory = require(script.Parent.WeaponInventory)
local FactoryConfig = require(script.Parent.Config.Factory)
local PlayerEconomy = require(script.Parent.PlayerEconomy)
local ResourceDrops = require(script.Parent.ResourceDrops)
local VacuumService = require(script.Parent.VacuumService)
local FactoryLine = require(script.Parent.FactoryLine)
local Upgrades = require(script.Parent.UpgradeService)

assert(FactoryConfig.UpdateInterval > 0 and FactoryConfig.MaxUpdateDelta >= FactoryConfig.UpdateInterval,
	"Invalid factory update timing")

local creatureFolder = Arena.create()
local root = assert(creatureFolder.Parent)
local drops = ResourceDrops.new(root)
local creatures = CreatureService.new(creatureFolder, function(position, killer, creatureYield)
	local bonus = Upgrades.stat(killer, "DropUnits") - FactoryConfig.UnitsPerCreature
	drops:add(position, creatureYield + bonus)
end)
PlayerEconomy.start()

local combat = ReplicatedStorage:WaitForChild("FactoryCombat") :: RemoteEvent
local vacuumRemote = ReplicatedStorage:WaitForChild("FactoryVacuum") :: RemoteEvent
local weapons = WeaponService.new(combat, creatures, root)
weapons:connect()
WeaponInventory.start()

local vacuum = VacuumService.new(vacuumRemote, drops)
local deposit = ReplicatedStorage:FindFirstChild("FactoryDeposit")
local line = FactoryLine.new(root, if deposit and deposit:IsA("RemoteEvent") then deposit else nil)
local elapsed = 0

RunService.Heartbeat:Connect(function(dt)
	creatures:update(dt)
	weapons:update(dt)
	elapsed += dt
	if elapsed >= FactoryConfig.UpdateInterval then
		local step = math.min(elapsed, FactoryConfig.MaxUpdateDelta)
		elapsed = 0
		vacuum:update(step)
		line:update(step)
	end
end)

-- Base gameplay uses default stats while the skill tree is initializing.
task.defer(function()
	local remote = ReplicatedStorage:WaitForChild("FactoryUpgrade", 10)
	if remote and remote:IsA("RemoteEvent") then
		Upgrades.start(remote, WeaponInventory.grant)
	else
		warn("FactoryUpgrade is missing. Base gameplay is still available.")
	end
end)

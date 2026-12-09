--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(script.Parent.Arena)
local CreatureService = require(script.Parent.CreatureService)
local MeleeService = require(script.Parent.MeleeService)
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
local creatures = CreatureService.new(creatureFolder, function(position, killer)
	drops:add(position, Upgrades.stat(killer, "DropUnits"))
end)
PlayerEconomy.start()
Upgrades.start(ReplicatedStorage:WaitForChild("FactoryUpgrade") :: RemoteEvent)

local swing = ReplicatedStorage:WaitForChild("FactorySwing") :: RemoteEvent
local vacuumRemote = ReplicatedStorage:WaitForChild("FactoryVacuum") :: RemoteEvent
MeleeService.start(swing, creatures)

local vacuum = VacuumService.new(vacuumRemote, drops)
local line = FactoryLine.new(root)
local elapsed = 0

RunService.Heartbeat:Connect(function(dt)
	creatures:update(dt)
	elapsed += dt
	if elapsed >= FactoryConfig.UpdateInterval then
		local step = math.min(elapsed, FactoryConfig.MaxUpdateDelta)
		elapsed = 0
		vacuum:update(step)
		line:update(step)
	end
end)

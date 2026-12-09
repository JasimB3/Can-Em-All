--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(script.Parent.Arena)
local CreatureService = require(script.Parent.CreatureService)
local MeleeService = require(script.Parent.MeleeService)

local creatures = CreatureService.new(Arena.create())
local swing = ReplicatedStorage:WaitForChild("FactorySwing") :: RemoteEvent
MeleeService.start(swing, creatures)

RunService.Heartbeat:Connect(function(dt)
	creatures:update(dt)
end)

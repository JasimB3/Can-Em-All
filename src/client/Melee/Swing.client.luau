--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local config = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("CombatConfig") :: ModuleScript)
local swing = ReplicatedStorage:WaitForChild("FactorySwing") :: RemoteEvent
local tool = script.Parent :: Tool
local nextSwing = 0

tool.Activated:Connect(function()
	local camera = Workspace.CurrentCamera
	local now = os.clock()
	if camera and now >= nextSwing then
		nextSwing = now + config.Cooldown
		swing:FireServer(camera.CFrame.LookVector)
	end
end)

local Players = game:GetService("Players")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local reticle: ScreenGui? = nil

local function removeReticle()
	if reticle then
		reticle:Destroy()
		reticle = nil
	end
end

tool.Equipped:Connect(function()
	removeReticle()

	local gui = Instance.new("ScreenGui")
	gui.Name = "MeleeReticle"
	gui.ScreenInsets = Enum.ScreenInsets.None

	local dot = Instance.new("Frame")
	dot.Name = "AimPoint"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(5, 5)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.BorderColor3 = Color3.new(0, 0, 0)
	dot.Parent = gui

	reticle = gui
	gui.Parent = playerGui
end)

tool.Unequipped:Connect(removeReticle)
tool.Destroying:Connect(removeReticle)

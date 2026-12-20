--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("VacuumConfig") :: ModuleScript)
local Presentation = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("PresentationAssets") :: ModuleScript)
local remote = ReplicatedStorage:WaitForChild("FactoryVacuum") :: RemoteEvent
local player = Players.LocalPlayer
local tool = script.Parent :: Tool
local playerGui = player:WaitForChild("PlayerGui")
local holding: thread? = nil
local suction: Sound? = nil
local suctionParticles: ParticleEmitter? = nil

local function enableSuctionParticles(handle: BasePart)
	local id = Presentation.id("SuctionSprite")
	if not id then return end
	local particles = suctionParticles
	if not particles then
		local nozzle = Instance.new("Attachment")
		nozzle.Name = "SuctionVisual"
		nozzle.Position = Config.NozzleOffset
		nozzle.Parent = handle
		particles = Instance.new("ParticleEmitter")
		particles.Texture = id
		particles.Rate = 8
		particles.Lifetime = NumberRange.new(0.12, 0.2)
		particles.Speed = NumberRange.new(1, 3)
		particles.EmissionDirection = Enum.NormalId.Front
		particles.SpreadAngle = Vector2.new(12, 12)
		particles.Size = NumberSequence.new(0.3, 0)
		particles.Parent = nozzle
		suctionParticles = particles
	end
	particles.Enabled = true
end

local function stop()
	if holding then
		task.cancel(holding)
		holding = nil
		if suction then suction:Stop() end
		if suctionParticles then suctionParticles.Enabled = false end
		remote:FireServer(false)
	end
end

local function start()
	if holding or not player.Character or tool.Parent ~= player.Character or not tool.Enabled
		or playerGui:GetAttribute("FactoryCursorFree") then
		return
	end
	remote:FireServer(true)
	local handle = tool:FindFirstChild("Handle")
	if handle then
		suction = Presentation.sound(handle, "VacuumLoop", 0.18, true)
		if suction then suction:Play() end
		if handle:IsA("BasePart") then enableSuctionParticles(handle) end
	end
	holding = task.spawn(function()
		while true do
			task.wait(Config.HoldRefreshInterval)
			remote:FireServer(true)
		end
	end)
end

tool.Activated:Connect(start)
tool.Deactivated:Connect(stop)
tool.Unequipped:Connect(stop)
local mouseDown = UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
		start()
	end
end)
local mouseUp = UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		stop()
	end
end)
local focusLost = UserInputService.WindowFocusReleased:Connect(stop)
local menuChanged = playerGui:GetAttributeChangedSignal("FactoryCursorFree"):Connect(function()
	if playerGui:GetAttribute("FactoryCursorFree") then
		stop()
	end
end)

tool.Destroying:Connect(function()
	stop()
	mouseDown:Disconnect()
	mouseUp:Disconnect()
	focusLost:Disconnect()
	menuChanged:Disconnect()
end)

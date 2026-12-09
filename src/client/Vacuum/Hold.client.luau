--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("VacuumConfig") :: ModuleScript)
local remote = ReplicatedStorage:WaitForChild("FactoryVacuum") :: RemoteEvent
local player = Players.LocalPlayer
local tool = script.Parent :: Tool
local playerGui = player:WaitForChild("PlayerGui")
local holding: thread? = nil

local function stop()
	if holding then
		task.cancel(holding)
		holding = nil
		remote:FireServer(false)
	end
end

local function start()
	if holding or not player.Character or tool.Parent ~= player.Character or not tool.Enabled
		or playerGui:GetAttribute("FactorySkillTreeOpen") then
		return
	end
	remote:FireServer(true)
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
local menuChanged = playerGui:GetAttributeChangedSignal("FactorySkillTreeOpen"):Connect(function()
	if playerGui:GetAttribute("FactorySkillTreeOpen") then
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

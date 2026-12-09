--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local gui = script.Parent :: ScreenGui

local card = Instance.new("Frame")
card.Name = "Balances"
card.Position = UDim2.fromOffset(16, 14)
card.Size = UDim2.fromOffset(205, 82)
card.BackgroundColor3 = Color3.fromRGB(23, 30, 41)
card.BorderSizePixel = 0
card.Parent = gui

local radius = Instance.new("UICorner")
radius.CornerRadius = UDim.new(0, 8)
radius.Parent = card

local function row(name: string, y: number, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Position = UDim2.fromOffset(12, y)
	text.Size = UDim2.new(1, -24, 0, 22)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.GothamMedium
	text.TextColor3 = color
	text.TextSize = 15
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Parent = card
	return text
end

local storage = row("Storage", 5, Color3.fromRGB(183, 230, 255))
local money = row("Money", 27, Color3.fromRGB(159, 235, 177))
local open = Instance.new("TextButton")
open.Name = "OpenSkillTree"
open.Position = UDim2.fromOffset(10, 51)
open.Size = UDim2.new(1, -20, 0, 24)
open.BackgroundColor3 = Color3.fromRGB(52, 70, 93)
open.BorderSizePixel = 0
open.Font = Enum.Font.GothamBold
open.Text = "Skill tree  [K]"
open.TextColor3 = Color3.new(1, 1, 1)
open.TextSize = 14
open.Parent = card

local function update()
	local capacity = player:GetAttribute("Stat_StorageCapacity")
	storage.Text = if typeof(capacity) == "number"
		then string.format("Storage  %d / %d", player:GetAttribute("Resources") or 0, capacity)
		else string.format("Storage  %d", player:GetAttribute("Resources") or 0)
	money.Text = string.format("Money  $%d", player:GetAttribute("Money") or 0)
end

player:GetAttributeChangedSignal("Resources"):Connect(update)
player:GetAttributeChangedSignal("Money"):Connect(update)
player:GetAttributeChangedSignal("Stat_StorageCapacity"):Connect(update)
update()

-- The server exposes the largest possible prompt distance and checks each player independently.
task.spawn(function()
	local root = Workspace:WaitForChild("FactoryTest")
	local line = root:WaitForChild("ProcessingLine")
	local processor = line:WaitForChild("Processor")
	local intake = processor:WaitForChild("Intake")
	local prompt = intake:WaitForChild("DepositResources") :: ProximityPrompt
	local function updatePrompt()
		local reach = player:GetAttribute("Stat_DepositRange")
		if typeof(reach) == "number" then
			prompt.MaxActivationDistance = reach
		end
	end
	player:GetAttributeChangedSignal("Stat_DepositRange"):Connect(updatePrompt)
	updatePrompt()
end)

local toggle: (() -> ())? = nil
local requested = false
local function toggleTree()
	if toggle then
		toggle()
	else
		requested = true
	end
end

open.Activated:Connect(toggleTree)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.K then
		toggleTree()
	end
end)

local remote = ReplicatedStorage:WaitForChild("FactoryUpgrade") :: RemoteEvent
local purchases = player:WaitForChild("PurchasedUpgrades") :: Folder
local tree = require(script.Parent.SkillTree)
toggle = tree.mount(gui, player, purchases, remote)
if requested and toggle then
	toggle()
end

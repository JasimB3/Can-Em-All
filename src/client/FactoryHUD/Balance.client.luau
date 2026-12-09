--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("VacuumConfig") :: ModuleScript)
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "FactoryBalances"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local card = Instance.new("Frame")
card.Name = "Balances"
card.AnchorPoint = Vector2.new(1, 0)
card.Position = UDim2.new(1, -20, 0, 16)
card.Size = UDim2.fromOffset(182, 60)
card.BackgroundColor3 = Color3.fromRGB(28, 35, 45)
card.BackgroundTransparency = 0.12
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

local storage = row("Storage", 7, Color3.fromRGB(183, 230, 255))
local money = row("Money", 31, Color3.fromRGB(159, 235, 177))

local function updateStorage()
	storage.Text = string.format("Storage  %d / %d", player:GetAttribute("Resources") or 0, Config.StorageCapacity)
end

local function updateMoney()
	money.Text = string.format("Money  $%d", player:GetAttribute("Money") or 0)
end

player:GetAttributeChangedSignal("Resources"):Connect(updateStorage)
player:GetAttributeChangedSignal("Money"):Connect(updateMoney)
updateStorage()
updateMoney()

--!strict

require(script.MachineMotion)
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Presentation = require(ReplicatedStorage:WaitForChild("FactoryShared"):WaitForChild("PresentationAssets") :: ModuleScript)
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
local previous = playerGui:FindFirstChild("FactoryHUD")
if previous and previous:IsA("ScreenGui") then
	previous:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "FactoryHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui
require(script.SurvivalHUD).start(gui)
require(script.PrestigeMenu).mount(gui, playerGui, player)

local card = Instance.new("Frame")
card.Name = "Balances"
card.AnchorPoint = Vector2.new(0, 1)
card.Position = UDim2.new(0, 16, 1, -18)
card.Size = UDim2.fromOffset(205, 108)
card.BackgroundColor3 = Color3.fromRGB(23, 30, 41)
card.BorderSizePixel = 0
card.Parent = gui
require(script.FactoryTheme).panel(card)

local panelId = Presentation.id("HUDPanel")
if panelId then
	local panel = Instance.new("ImageLabel")
	panel.Name = "PanelArt"
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundTransparency = 1
	panel.Image = panelId
	panel.ImageTransparency = 0.42
	panel.Parent = card
end
local clickSound = Presentation.sound(gui, "UIClick", 0.22)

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

local cursorButton = open:Clone()
cursorButton.Name = "ToggleCursor"
cursorButton.Position = UDim2.fromOffset(10, 78)
cursorButton.Text = "Free cursor  [Left Alt]"
cursorButton.Parent = card
require(script.Cursor).start(player, playerGui, cursorButton)
require(script.MenuFocus).bindClose(playerGui)
require(script.PetMenu).mount(gui, playerGui, player)
require(script.PetFollowers).start(playerGui)
require(script.EncounterHUD).mount(gui, playerGui, player)
require(script.JourneyMenu).mount(gui, playerGui, player)
task.spawn(function()
	local owned = player:WaitForChild("PurchasedUpgrades", 25)
	if owned and owned:IsA("Folder") then require(script.InventoryMenu).mount(gui, player, owned) end
end)
task.spawn(function()
	local index = player:WaitForChild("FactoryCollection", 25)
	if index and index:IsA("Folder") then
		require(script.CollectionMenu).mount(gui, index, playerGui)
	end
end)
require(script.ProductionPanel).mount(gui, player)

local function update()
	local capacity = player:GetAttribute("Stat_StorageCapacity")
	storage.Text = if typeof(capacity) == "number"
		then string.format("Storage  %d / %d", player:GetAttribute("Resources") or 0, capacity)
		else string.format("Storage  %d", player:GetAttribute("Resources") or 0)
	money.Text = if player:GetAttribute("DevInfiniteMoney") then "Money  ∞ (DEV)"
		else string.format("Money  $%d", player:GetAttribute("Money") or 0)
end

player:GetAttributeChangedSignal("Resources"):Connect(update)
player:GetAttributeChangedSignal("Money"):Connect(update)
player:GetAttributeChangedSignal("DevInfiniteMoney"):Connect(update)
player:GetAttributeChangedSignal("Stat_StorageCapacity"):Connect(update)
update()

local notice = Instance.new("TextLabel")
notice.Name = "ProcessorNotice"
notice.AnchorPoint = Vector2.new(0, 1)
notice.Position = UDim2.new(0, 16, 1, -136)
notice.Size = UDim2.fromOffset(250, 48)
notice.BackgroundColor3 = Color3.fromRGB(23, 30, 41)
notice.BorderSizePixel = 0
notice.Font = Enum.Font.GothamMedium
notice.TextColor3 = Color3.new(1, 1, 1)
notice.TextSize = 14
notice.TextWrapped = true
notice.Visible = false
notice.Parent = gui

local noticeVersion = 0
local function notify(message: string)
	noticeVersion += 1
	local version = noticeVersion
	notice.Text = message
	notice.Visible = true
	task.delay(4, function()
		if version == noticeVersion then
			notice.Visible = false
		end
	end)
end

if RunService:IsStudio() then
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("FactoryDevMoney", 10)
		if not remote or not remote:IsA("RemoteEvent") then
			return
		end
		card.Size = UDim2.fromOffset(205, 135)
		notice.Position = UDim2.new(0, 16, 1, -163)

		local devButton = open:Clone()
		devButton.Name = "ToggleInfiniteMoney"
		devButton.Position = UDim2.fromOffset(10, 105)
		local function updateDevButton()
			devButton.Text = if player:GetAttribute("DevInfiniteMoney") then "Infinite money: ON" else "Infinite money: OFF"
		end
		devButton.Activated:Connect(function()
			remote:FireServer()
		end)
		player:GetAttributeChangedSignal("DevInfiniteMoney"):Connect(updateDevButton)
		updateDevButton()
		devButton.Parent = card
	end)
end

-- The native prompt handles most input. The keyboard fallback calls the same
-- validated deposit path when the prompt is hidden by the first-person camera.
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("FactoryDeposit", 10)
	if not remote or not remote:IsA("RemoteEvent") then
		return
	end

	remote.OnClientEvent:Connect(notify)

	local prompt: ProximityPrompt? = nil
	local function findPrompt(): ProximityPrompt?
		if prompt and prompt:IsDescendantOf(Workspace) then
			return prompt
		end
		local plots = Workspace:FindFirstChild("Factories")
		local root = plots and plots:FindFirstChild("Factory_" .. player.UserId)
		local line = root and root:FindFirstChild("ProcessingLine")
		local intake = line and line:FindFirstChild("ProcessorIntake")
		local found = intake and intake:FindFirstChild("DepositResources")
		if found and found:IsA("ProximityPrompt") then
			prompt = found
			return found
		end
		return nil
	end

	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.E or UserInputService:GetFocusedTextBox()
			or playerGui:GetAttribute("FactorySkillTreeOpen") then
			return
		end
		local currentPrompt = findPrompt()
		local intake = currentPrompt and currentPrompt.Parent
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if currentPrompt and intake and intake:IsA("BasePart") and root and root:IsA("BasePart") then
			local range = player:GetAttribute("Stat_DepositRange") or currentPrompt.MaxActivationDistance
			if (intake.Position - root.Position).Magnitude <= range then
				remote:FireServer()
			end
		end
	end)
end)

type TreeToggle = () -> ()
local toggle: TreeToggle? = nil
local loading = false

local function toggleTree()
	if toggle then
		toggle()
		return
	end
	if loading then
		return
	end
	loading = true
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("FactoryUpgrade", 8)
		local purchases = player:WaitForChild("PurchasedUpgrades", 8)
		if remote and remote:IsA("RemoteEvent") and purchases and purchases:IsA("Folder") then
			local success, result = pcall(function()
				return require(script.SkillTree).mount(gui, player, purchases, remote)
			end)
			if success then
				toggle = result
				result()
			else
				local partial = gui:FindFirstChild("SkillTree")
				if partial then
					partial:Destroy()
				end
				warn("Factory skill tree failed to start:", result)
				notify("Skill tree could not start. See Studio Output.")
			end
		else
			notify("Skill tree is unavailable in this Play session.")
		end
		loading = false
	end)
end

open.Activated:Connect(toggleTree)
open.Activated:Connect(function()
	if clickSound then clickSound:Play() end
end)
ContextActionService:BindActionAtPriority("FactoryToggleSkillTree", function(_, state)
	if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then
		toggleTree()
	end
	return Enum.ContextActionResult.Pass
end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.K)

--!strict

local Theme = require(script.Parent.FactoryTheme)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.FactoryShared.PrestigeCatalog)
local MenuFocus = require(script.Parent.MenuFocus)
local Menu = {}

function Menu.mount(gui: ScreenGui, playerGui: PlayerGui, player: Player)
	local remote = ReplicatedStorage:WaitForChild("FactoryPrestige") :: RemoteEvent
	local card = Instance.new("Frame")
	card.Name, card.Visible, card.Active = "PrestigePanel", false, true
	card.AnchorPoint, card.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	card.Size, card.BackgroundColor3, card.ZIndex = UDim2.fromScale(0.9, 0.8), Theme.Panel, 12
	card.Parent = gui
	Theme.panel(card, Theme.Accents.Prestige)
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize, bounds.Parent = Vector2.new(480, 520), card

	local function button(parent: Instance, caption: string): TextButton
		local item = Instance.new("TextButton")
		item.Text, item.Font, item.TextSize = caption, Enum.Font.GothamBold, 14
		item.TextColor3, item.BackgroundColor3 = Theme.Ink, Theme.Button
		item.ZIndex, item.Parent = 13, parent
		Theme.button(item)
		return item
	end

	local open = button(gui, "Prestige")
	open.Size, open.Position, open.ZIndex = UDim2.fromOffset(103, 28), UDim2.new(0, 16, 1, -214), 1
	local info = Instance.new("TextLabel")
	info.Size, info.Position = UDim2.new(1, -24, 0, 109), UDim2.fromOffset(12, 8)
	info.TextWrapped, info.BackgroundTransparency = true, 1
	info.Font, info.TextSize, info.TextColor3 = Enum.Font.GothamMedium, 15, open.TextColor3
	info.ZIndex, info.Parent = 13, card
	local reset = button(card, "Confirm prestige")
	reset.Size, reset.Position = UDim2.new(1, -24, 0, 32), UDim2.new(0, 12, 1, -78)
	local close = button(card, "Close")
	close.Size, close.Position, close.Modal = UDim2.new(1, -24, 0, 29), UDim2.new(0, 12, 1, -37), true
	local perkButtons: { [string]: TextButton } = {}
	local requirements: { [string]: TextLabel } = {}
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name, scroll.BackgroundTransparency, scroll.BorderSizePixel = "Perks", 1, 0
	scroll.Position, scroll.Size = UDim2.fromOffset(12, 116), UDim2.new(1, -24, 1, -204)
	scroll.CanvasSize, scroll.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
	scroll.ScrollBarThickness, scroll.ZIndex, scroll.Parent = 5, 13, card
	local layout = Instance.new("UIListLayout")
	layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0, 5), Enum.SortOrder.LayoutOrder, scroll
	for index, id in Config.Order do
		local perk = Config.Perks[id]
		local plate = Theme.card(scroll, "◆  " .. perk.name, perk.description, Theme.Accents.Prestige, 128)
		plate.LayoutOrder = index
		local item = button(plate, perk.name)
		item.Size, item.Position, item.TextWrapped = UDim2.new(1, -16, 0, 32), UDim2.new(0, 8, 1, -38), true
		local body = plate:FindFirstChild("Description")
		if body and body:IsA("TextLabel") then requirements[id] = body end
		item.Activated:Connect(function() if item.Active then remote:FireServer("perk", id) end end)
		perkButtons[id] = item
	end
	local confirmed, pending = false, false
	local function refresh(message: string?)
		local count = player:GetAttribute("PrestigeCount") :: number? or 0
		local required = player:GetAttribute("PrestigeRequiredMoney") :: number? or Config.FirstRequirement
		local credits = player:GetAttribute("PrestigeCredits") :: number? or 0
		local limit = player:GetAttribute("PrestigeAtLimit") == true
		close.Text = if playerGui:GetAttribute("FactoryPrestigeReturn") then "‹ Back" else "Close"
		info.Text = string.format("Prestige %d · %d credits\nRequires $%d to earn %d credit\nResets money, storage, upgrades, weapons and factory work. Keeps collections and prestige perks.%s",
			count, credits, required, Config.Reward, if message then "\n" .. message else "")
		reset.Active = not pending and not limit and (player:GetAttribute("Money") :: number? or 0) >= required
		reset.AutoButtonColor = reset.Active
		reset.Text = if pending then "Saving…" elseif limit then "Prestige limit reached"
			elseif confirmed then "Reset and rejoin" else "Review and confirm prestige"
		for id, item in perkButtons do
			local perk, owned = Config.Perks[id], player:GetAttribute("Prestige_" .. id)
			local missing = if count < (perk.prestige or 0) then "Prestige " .. tostring(perk.prestige)
				elseif perk.requires and not player:GetAttribute("Prestige_" .. perk.requires) then Config.Perks[perk.requires].name else nil
			item.Active = not owned and not pending and not missing and credits >= perk.cost
			item.AutoButtonColor = item.Active
			item.Text = if owned then "Owned" elseif missing then "Requires " .. missing
				elseif credits < perk.cost then perk.cost .. " credits needed" else "Purchase · " .. perk.cost .. " credits"
			item.BackgroundColor3 = Theme.Button:Lerp(Theme.Accents.Prestige, if item.Active then 0.30 else 0.09)
			if requirements[id] then requirements[id].Text = perk.description end
		end
	end
	local function show(opened: boolean)
		card.Visible, confirmed = opened, false
		if opened then
			MenuFocus.open(playerGui, "FactoryPrestigeOpen")
			refresh()
		else
			playerGui:SetAttribute("FactoryPrestigeOpen", false)
		end
	end
	playerGui:GetAttributeChangedSignal("FactoryPrestigeOpen"):Connect(function()
		if playerGui:GetAttribute("FactoryPrestigeOpen") then
			if not card.Visible then card.Visible, confirmed = true, false; refresh() end
		else card.Visible, confirmed = false, false end
	end)
	open.Activated:Connect(function() show(not card.Visible) end)
	close.Activated:Connect(function()
		local destination = playerGui:GetAttribute("FactoryPrestigeReturn")
		playerGui:SetAttribute("FactoryPrestigeReturn", nil)
		show(false)
		if destination == "Tree" then MenuFocus.open(playerGui, "FactorySkillTreeOpen")
		elseif destination == "Console" then MenuFocus.open(playerGui, "FactoryJourneyOpen") end
	end)
	reset.Activated:Connect(function()
		if not reset.Active then return end
		if confirmed then
			pending = true
			remote:FireServer("reset", player:GetAttribute("PrestigeCount"))
		else
			confirmed = true
		end
		refresh()
	end)
	remote.OnClientEvent:Connect(function(message)
		if typeof(message) ~= "string" then return end
		pending = message == "Saving your new prestige level…"
		if not pending then confirmed = false end
		refresh(message)
	end)
	player.AttributeChanged:Connect(function(name)
		if card.Visible and (name == "Money" or name:sub(1, 8) == "Prestige") then refresh() end
	end)
end

return Menu

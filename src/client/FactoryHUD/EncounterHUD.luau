--!strict

local Theme = require(script.Parent.FactoryTheme)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.FactoryShared.EncounterCatalog)
local Focus = require(script.Parent.MenuFocus)
local HUD = {}
local navy = Color3.fromRGB(26, 44, 62)
local cream = Color3.fromRGB(252, 234, 197)

local function text(parent: Instance, size: UDim2, position: UDim2, fontSize: number): TextLabel
	local item = Instance.new("TextLabel")
	item.Size, item.Position, item.BackgroundTransparency = size, position, 1
	item.Font, item.TextColor3, item.TextSize, item.TextWrapped = Enum.Font.GothamBold, cream, fontSize, true
	item.Parent = parent
	return item
end

local function button(parent: Instance, label: string, width: number, position: UDim2): TextButton
	local item = Instance.new("TextButton")
	item.Size, item.Position, item.Text = UDim2.fromOffset(width, 30), position, label
	item.BackgroundColor3, item.TextColor3, item.Font, item.TextSize = Color3.fromRGB(54, 85, 109), cream, Enum.Font.GothamBold, 13
	item.Parent = parent
	return item
end

function HUD.mount(gui: ScreenGui, playerGui: PlayerGui, player: Player)
	local remote = ReplicatedStorage:WaitForChild("FactoryEncounters") :: RemoteEvent
	local card = Instance.new("Frame")
	card.Size, card.AnchorPoint, card.Position = UDim2.new(0.89, 0, 0, 122), Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.04)
	card.BackgroundColor3, card.Visible, card.Parent = navy, false, gui
	Theme.panel(card)
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize, limit.Parent = Vector2.new(465, 122), card
	local title = text(card, UDim2.new(1, -14, 0, 24), UDim2.fromOffset(7, 4), 16)
	local progress = Instance.new("Frame")
	progress.Size, progress.Position, progress.BackgroundColor3, progress.Parent = UDim2.new(1, -20, 0, 8), UDim2.fromOffset(10, 32), Color3.fromRGB(14, 28, 47), card
	local fill = Instance.new("Frame")
	fill.BorderSizePixel, fill.Parent = 0, progress
	local details = text(card, UDim2.new(1, -16, 0, 42), UDim2.fromOffset(8, 42), 12)
	local toggle = button(card, "", 105, UDim2.new(0.5, -52, 1, -34))
	toggle.Modal = false
	local notice = text(gui, UDim2.new(0.83, 0, 0, 45), UDim2.new(0.5, 0, 0.27, 0), 14)
	notice.AnchorPoint = Vector2.new(0.5, 0)
	notice.BackgroundColor3, notice.BackgroundTransparency, notice.Visible = navy, 0.14, false
	local function notify(message: string)
		notice.Text, notice.Visible = message, true
		task.delay(5, function() if notice.Text == message then notice.Visible = false end end)
	end

	local open = button(gui, "Boss exchange", 108, UDim2.new(0, 16, 1, -278))
	local modal = Instance.new("Frame")
	modal.Size, modal.AnchorPoint, modal.Position = UDim2.new(0.91, 0, 0, 223), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	modal.BackgroundColor3, modal.Visible, modal.ZIndex, modal.Parent = navy, false, 16, gui
	local modalLimit = Instance.new("UISizeConstraint")
	modalLimit.MaxSize, modalLimit.Parent = Vector2.new(490, 223), modal
	local modalInfo = text(modal, UDim2.new(1, -22, 0, 106), UDim2.fromOffset(11, 8), 14)
	modalInfo.ZIndex = 17
	local money = button(modal, string.format("$%d · %d tokens", Config.Exchange.Money, Config.Exchange.MoneyCost), 133, UDim2.new(0.5, -140, 0, 128))
	local crate = button(modal, string.format("Pet crate · %d tokens", Config.Exchange.CrateCost), 138, UDim2.new(0.5, 3, 0, 128))
	local close = button(modal, "Close", 90, UDim2.new(0.5, -45, 1, -40))
	money.ZIndex, crate.ZIndex, close.ZIndex, close.Modal = 17, 17, 17, true
	local function show(kind: string, message: string)
		modalInfo.Text, modal.Visible = message, true
		money.Visible, crate.Visible = kind == "Exchange", kind == "Exchange"
		if kind == "Help" then modalInfo.TextSize = 11 else modalInfo.TextSize = 14 end
		Focus.open(playerGui, "FactoryEncountersOpen")
	end
	playerGui:GetAttributeChangedSignal("FactoryEncountersOpen"):Connect(function()
		if not playerGui:GetAttribute("FactoryEncountersOpen") then modal.Visible = false end
	end)
	local function exchange()
		show("Exchange", "Boss exchange\n" .. tostring(player:GetAttribute("BossTokens") or 0) .. " boss tokens")
	end
	open.Activated:Connect(exchange)
	close.Activated:Connect(function() playerGui:SetAttribute("FactoryEncountersOpen", false) end)
	money.Activated:Connect(function() remote:FireServer("ExchangeMoney") end)
	crate.Activated:Connect(function() remote:FireServer("ExchangeCrate") end)
	player:GetAttributeChangedSignal("BossTokens"):Connect(function() if modal.Visible and money.Visible then exchange() end end)

	local boss: any = nil
	local event: any = nil
	local action = ""
	local function refresh()
		local state = boss or event
		card.Visible = state ~= nil
		action = ""
		if not state then return end
		local seconds = math.max(0, math.ceil(state.ends - workspace:GetServerTimeNow()))
		local timeText = string.format("%d:%02d", seconds // 60, seconds % 60)
		if boss then
			title.Text = string.format("%s   ·   %s   ·   %s", state.name, state.state == "Combat" and ("Phase " .. state.phase) or state.state, timeText)
			fill.Size = UDim2.fromScale(if state.maximum > 0 then state.health / state.maximum else 1, 1)
			fill.BackgroundColor3 = state.color
			if state.joined then
				details.Text = string.format("HP %d/%d · %d fighters · %s\nPersonal %d/%d · %d DPS cap · %s", state.health, state.maximum,
					state.members, state.condition, state.damage, state.required, state.cap,
					if state.required > 0 and state.damage >= state.required then "Qualified" else "Contribute")
				action = "Leave"
			else
				details.Text = string.format("%d registered · Join your server’s shared boss arena", state.members)
				if state.canJoin then action = "Join" end
			end
		else
			title.Text = state.name .. "   ·   " .. (if state.active then "" else "Starts in ") .. timeText
			fill.Size = UDim2.fromScale(if state.goal > 0 then math.clamp(state.total / state.goal, 0, 1) else 0, 1)
			fill.BackgroundColor3 = Color3.fromRGB(101, 210, 175)
			details.Text = state.description .. (if state.quota > 0 then string.format("\nPersonal %d/%d · Shared %d/%d%s",
				state.progress, state.quota, state.total, state.goal,
				if state.waves then string.format(" · Wave %d/%d · %d left", state.wave, state.waves, state.enemies) else "") else "")
			if state.toggle then action = "EventToggle" end
		end
		toggle.Visible = action ~= ""
		toggle.Text = if action == "EventToggle" then (if state.joined then "Leave waves" else "Join waves") else action
	end
	toggle.Activated:Connect(function() if action ~= "" then remote:FireServer(action) end end)
	remote.OnClientEvent:Connect(function(kind, value)
		if kind == "Boss" then boss = value; refresh()
		elseif kind == "Event" then event = value; refresh()
		elseif kind == "Notice" then notify(value)
		elseif kind == "Help" then show("Help", value)
		elseif kind == "Result" then
			show("Result", string.format("%s · %s\n%d damage contributed\n$%d · %d tokens · %d pet crates · %d crystals%s",
				if value.victory then "Victory" else "Failure", value.boss, value.damage, value.money, value.tokens, value.crates,
				value.resources, if value.discovery then "\nNew boss collection entry" else ""))
		end
	end)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		if not card.Visible then return end
		elapsed += dt
		if elapsed >= 0.3 then elapsed = 0; refresh() end
	end)
end

return HUD

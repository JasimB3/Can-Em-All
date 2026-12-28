--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local HUD = {}

function HUD.start(gui: ScreenGui)
	local player = Players.LocalPlayer
	local playerGui = assert(gui.Parent)
	local remote = ReplicatedStorage:WaitForChild("FactoryDash") :: RemoteEvent
	ContextActionService:BindAction("FactoryDodge", function(_, state)
		if state == Enum.UserInputState.Begin and not playerGui:GetAttribute("FactoryCursorFree") and not UserInputService:GetFocusedTextBox() then
			remote:FireServer()
		end
		return Enum.ContextActionResult.Pass
	end, true, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
	ContextActionService:SetTitle("FactoryDodge", "Dodge")

	local tint = Instance.new("Frame")
	tint.Name, tint.Size, tint.BorderSizePixel = "DamageFlash", UDim2.fromScale(1, 1), 0
	tint.BackgroundColor3, tint.BackgroundTransparency = Color3.fromRGB(194, 43, 47), 1
	tint.Parent = gui
	local health = Instance.new("TextLabel")
	health.Name, health.Size, health.Position = "SurvivalHealth", UDim2.fromOffset(116, 24), UDim2.new(0, 16, 1, -152)
	health.BackgroundColor3, health.TextColor3 = Color3.fromRGB(23, 30, 41), Color3.fromRGB(161, 241, 173)
	health.Font, health.TextSize, health.BorderSizePixel = Enum.Font.GothamBold, 14, 0
	health.Parent = gui
	local dodge = health:Clone()
	dodge.Name, dodge.Size, dodge.Position = "DodgeStatus", UDim2.fromOffset(85, 24), UDim2.new(0, 136, 1, -152)
	dodge.Parent = gui
	local function refreshDodge()
		local readyAt = player:GetAttribute("DodgeReadyAt") :: number? or 0
		local remaining = readyAt - workspace:GetServerTimeNow()
		dodge.Text = if remaining > 0 then "Cooling down" else "Dodge ready"
		dodge.TextColor3 = if remaining > 0 then Color3.fromRGB(212, 185, 139) else health.TextColor3
		ContextActionService:SetTitle("FactoryDodge", if remaining > 0 then "Cooling" else "Dodge")
		if remaining > 0 then
			task.delay(remaining + 0.05, function()
				if gui.Parent and player:GetAttribute("DodgeReadyAt") == readyAt then
					dodge.Text, dodge.TextColor3 = "Dodge ready", health.TextColor3
					ContextActionService:SetTitle("FactoryDodge", "Dodge")
				end
			end)
		end
	end
	player:GetAttributeChangedSignal("DodgeReadyAt"):Connect(refreshDodge)
	refreshDodge()

	local healthChanged: RBXScriptConnection?
	local flash: Tween?
	local function attach(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 8)
		if player.Character ~= character or not humanoid or not humanoid:IsA("Humanoid") then return end
		if healthChanged then healthChanged:Disconnect() end
		local last = humanoid.Health
		local function show(value: number)
			health.Text = string.format("HP  %d / %d", math.ceil(value), humanoid.MaxHealth)
			if value < last then
				if flash then flash:Cancel() end
				tint.BackgroundTransparency = 0.79
				flash = TweenService:Create(tint, TweenInfo.new(0.33), { BackgroundTransparency = 1 })
				flash:Play()
			end
			last = value
		end
		show(last)
		healthChanged = humanoid.HealthChanged:Connect(show)
	end
	player.CharacterAdded:Connect(attach)
	if player.Character then task.spawn(attach, player.Character) end

	local combat = ReplicatedStorage:WaitForChild("FactoryCombat") :: RemoteEvent
	local numberAt = -math.huge
	combat.OnClientEvent:Connect(function(event, point, amount, critical)
		if playerGui:GetAttribute("Journey_damage") or event ~= "damageNumber" or typeof(point) ~= "Vector3" or typeof(amount) ~= "number"
			or amount <= 0 or os.clock() - numberAt < 0.07 then return end
		numberAt = os.clock()
		local anchor = Instance.new("Attachment")
		anchor.Parent, anchor.WorldPosition = workspace.Terrain, point + Vector3.yAxis * 1.4
		local board = Instance.new("BillboardGui")
		board.Size, board.MaxDistance, board.Adornee = UDim2.fromOffset(56, 25), 110, anchor
		board.Parent = anchor
		local text = Instance.new("TextLabel")
		text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		text.Text, text.Font, text.TextScaled = (if critical == true then "!" else "") .. tostring(math.round(amount)), Enum.Font.GothamBold, true
		text.TextColor3, text.TextStrokeTransparency = Color3.fromRGB(255, 219, 118), 0.3
		text.Parent = board
		TweenService:Create(board, TweenInfo.new(0.45), { StudsOffsetWorldSpace = Vector3.yAxis * 1.4 }):Play()
		TweenService:Create(text, TweenInfo.new(0.45), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		Debris:AddItem(anchor, 0.46)
	end)
end

return HUD

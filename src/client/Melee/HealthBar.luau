--!strict

local Config = require(script.Parent.PresentationConfig)

local HealthBar = {}

function HealthBar.connect(remote: RemoteEvent, playerGui: PlayerGui, tool: Tool)
	local bar = Instance.new("BillboardGui")
	bar.Name = "CreatureHealth"
	bar.Size = Config.HealthBarSize
	bar.MaxDistance = Config.HealthBarMaxDistance
	bar.Enabled = false
	bar.Parent = playerGui

	local background = Instance.new("Frame")
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Color3.fromRGB(38, 23, 26)
	background.BorderSizePixel = 0
	background.Parent = bar

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(111, 231, 137)
	fill.BorderSizePixel = 0
	fill.Parent = background

	local expired: thread? = nil
	local healthChanged: RBXScriptConnection? = nil
	local targetRemoved: RBXScriptConnection? = nil

	local function clear()
		if expired then
			task.cancel(expired)
			expired = nil
		end
		if healthChanged then
			healthChanged:Disconnect()
			healthChanged = nil
		end
		if targetRemoved then
			targetRemoved:Disconnect()
			targetRemoved = nil
		end
		bar.Enabled = false
		bar.Adornee = nil
	end

	local received = remote.OnClientEvent:Connect(function(target: BasePart?, health: number, maxHealth: number)
		clear()
		if not target or not target:IsDescendantOf(workspace) then
			return
		end

		local function update(value: number)
			fill.Size = UDim2.fromScale(math.clamp(value / maxHealth, 0, 1), 1)
		end

		update(health)
		bar.Adornee = target
		bar.StudsOffsetWorldSpace = Vector3.new(0, target.Size.Y / 2 + Config.HealthBarClearance, 0)
		bar.Enabled = true
		healthChanged = target:GetAttributeChangedSignal("Health"):Connect(function()
			local value = target:GetAttribute("Health")
			if typeof(value) == "number" then
				update(value)
			end
		end)
		targetRemoved = target.AncestryChanged:Connect(function()
			if not target:IsDescendantOf(workspace) then
				clear()
			end
		end)
		expired = task.delay(Config.HealthBarDuration, function()
			expired = nil
			clear()
		end)
	end)

	tool.Destroying:Connect(function()
		received:Disconnect()
		clear()
		bar:Destroy()
	end)
end

return HealthBar

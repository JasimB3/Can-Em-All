--!strict

local ProductionPanel = {}

function ProductionPanel.mount(gui: ScreenGui, player: Player)
	local panel = Instance.new("Frame")
	panel.Name = "ProductionRates"
	panel.AnchorPoint = Vector2.new(1, 1)
	panel.Position = UDim2.new(1, -16, 1, -18)
	panel.Size = UDim2.new(0.39, 0, 0, 82)
	panel.BackgroundColor3 = Color3.fromRGB(23, 30, 41)
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local limits = Instance.new("UISizeConstraint")
	limits.MaxSize = Vector2.new(174, 82)
	limits.Parent = panel
	local radius = Instance.new("UICorner")
	radius.CornerRadius = UDim.new(0, 8)
	radius.Parent = panel

	local fields = {
		{ key = "CollectionRate", title = "Resources", prefix = "" },
		{ key = "CanRate", title = "Cans", prefix = "" },
		{ key = "MoneyRate", title = "Money", prefix = "$" },
	}
	for i, field in fields do
		local label = Instance.new("TextLabel")
		label.Name = field.key
		label.Position = UDim2.fromOffset(10, 4 + (i - 1) * 24)
		label.Size = UDim2.new(1, -20, 0, 22)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.TextColor3 = Color3.fromRGB(183, 230, 255)
		label.TextSize = 14
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Parent = panel

		local attribute = "Production_" .. field.key
		local function update()
			local value = player:GetAttribute(attribute)
			label.Text = string.format("%s  %s%.1f/s", field.title, field.prefix, if typeof(value) == "number" then value else 0)
		end
		player:GetAttributeChangedSignal(attribute):Connect(update)
		update()
	end
end

return ProductionPanel

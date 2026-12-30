--!strict
local TweenService = game:GetService("TweenService")
local rgb = Color3.fromRGB
local Theme = {
	Background = rgb(16, 24, 39), Panel = rgb(29, 42, 61), Button = rgb(41, 59, 82),
	Ink = rgb(243, 237, 226), Muted = rgb(174, 190, 209),
	Accents = {
		Combat = rgb(244, 119, 119), Survival = rgb(109, 219, 149), Abilities = rgb(193, 149, 255),
		Vacuum = rgb(100, 199, 255), Creatures = rgb(174, 222, 118), Pets = rgb(244, 148, 200),
		Factory = rgb(255, 174, 98), Automation = rgb(73, 221, 207), Economy = rgb(248, 211, 106),
		Bosses = rgb(245, 143, 123), Expeditions = rgb(146, 156, 255), Research = rgb(114, 214, 191),
		Mutations = rgb(217, 127, 233), Prestige = rgb(248, 211, 106), Ascension = rgb(193, 149, 255),
		System = rgb(155, 178, 204),
	},
}
local function corner(element: GuiObject, radius: number)
	local shape = Instance.new("UICorner")
	shape.CornerRadius, shape.Parent = UDim.new(0, radius), element
end
function Theme.panel(element: GuiObject, accent: Color3?)
	corner(element, 12)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color, stroke.Transparency, stroke.Thickness, stroke.Parent = accent or Theme.Muted, 0.70, 1, element
end
function Theme.button(element: GuiButton)
	corner(element, 8)
	local scale = Instance.new("UIScale")
	scale.Parent = element
	element.MouseEnter:Connect(function()
		if element.Active then TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1.018 }):Play() end
	end)
	element.MouseLeave:Connect(function() TweenService:Create(scale, TweenInfo.new(0.12), { Scale = 1 }):Play() end)
	element.Activated:Connect(function()
		if not element.Active then return end
		scale.Scale = 0.97
		TweenService:Create(scale, TweenInfo.new(0.17), { Scale = 1 }):Play()
	end)
end
function Theme.card(parent: Instance, title: string, description: string, accent: Color3, height: number): Frame
	local card = Instance.new("Frame")
	card.Size, card.BackgroundColor3, card.Parent = UDim2.new(1, -6, 0, height), Theme.Button:Lerp(accent, 0.09), parent
	Theme.panel(card, accent)
	local heading = Instance.new("TextLabel")
	heading.Name = "Heading"
	heading.BackgroundTransparency, heading.TextColor3, heading.Font = 1, accent, Enum.Font.GothamBold
	heading.Text, heading.TextSize, heading.TextXAlignment = title, 16, Enum.TextXAlignment.Left
	heading.Size, heading.Position, heading.Parent = UDim2.new(1, -22, 0, 23), UDim2.fromOffset(11, 7), card
	local body = Instance.new("TextLabel")
	body.Name = "Description"
	body.BackgroundTransparency, body.TextColor3, body.Font = 1, Theme.Ink, Enum.Font.GothamMedium
	body.Text, body.TextSize, body.TextXAlignment, body.TextYAlignment = description, 13, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	body.TextWrapped = true
	body.Size, body.Position, body.Parent = UDim2.new(1, -22, 1, -34), UDim2.fromOffset(11, 31), card
	return card
end
function Theme.meter(parent: Instance, ratio: number, color: Color3): Frame
	local track = Instance.new("Frame")
	track.BackgroundColor3, track.BorderSizePixel, track.ClipsDescendants = Theme.Background, 0, true
	track.Size, track.Parent = UDim2.new(1, -20, 0, 5), parent
	corner(track, 4)
	local fill = Instance.new("Frame")
	fill.Name, fill.BackgroundColor3, fill.BorderSizePixel = "Fill", color, 0
	fill.Size, fill.Parent = UDim2.fromScale(math.clamp(ratio, 0, 1), 1), track
	corner(fill, 4)
	return track
end
return Theme

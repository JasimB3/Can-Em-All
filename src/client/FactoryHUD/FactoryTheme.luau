--!strict
local Theme = {}
Theme.Panel = Color3.fromRGB(24, 44, 63)
Theme.Button = Color3.fromRGB(47, 72, 102)
Theme.Ink = Color3.fromRGB(246, 233, 205)
local function corner(element: GuiObject, radius: number)
	local shape = Instance.new("UICorner")
	shape.CornerRadius, shape.Parent = UDim.new(0, radius), element
end
function Theme.panel(element: GuiObject)
	corner(element, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Transparency, stroke.Thickness, stroke.Parent = Color3.fromRGB(115, 154, 190), 0.62, 1, element
end
function Theme.button(element: GuiButton)
	corner(element, 7)
end
return Theme

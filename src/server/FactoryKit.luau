--!strict

local Paint = require(script.Parent.Config.FactoryEnvironment)
local Kit = {}

function Kit.part(parent: Instance, name: string, size: Vector3, frame: CFrame,
	color: Color3, solid: boolean, material: Enum.Material?, shape: Enum.PartType?): Part
	local item = Instance.new("Part")
	item.Name, item.Size, item.CFrame, item.Color = name, size, frame, color
	item.Material = material or Enum.Material.SmoothPlastic
	item.Shape = shape or Enum.PartType.Block
	item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	item.Anchored, item.CanCollide, item.CanTouch, item.CanQuery = true, solid, false, solid
	item.CastShadow = solid and (name == "Column" or name == "Door guide")
	item.Parent = parent
	return item
end

function Kit.bar(parent: Instance, name: string, a: Vector3, b: Vector3, thickness: number,
	color: Color3, solid: boolean, round: boolean?): Part
	local delta = b - a
	local up = if math.abs(delta.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	local frame = CFrame.lookAt((a + b) / 2, b, up) * CFrame.Angles(0, math.pi / 2, 0)
	return Kit.part(parent, name, Vector3.new(delta.Magnitude, thickness, thickness), frame, color,
		solid, nil, if round then Enum.PartType.Cylinder else nil)
end

-- Shared industrial details use a local X axis for pipe fittings and local -Z
-- as the visible face for wall-mounted components.
function Kit.fitting(parent: Instance, frame: CFrame, diameter: number, width: number)
	Kit.part(parent, "Pipe flange", Vector3.new(width, diameter, diameter), frame,
		Paint.Trim, false, Enum.Material.Metal, Enum.PartType.Cylinder)
end

function Kit.valve(parent: Instance, frame: CFrame, size: number)
	Kit.part(parent, "Valve neck", Vector3.new(0.35, 0.35, size * 0.55),
		frame * CFrame.new(0, 0, size * 0.23), Paint.Structure, false, Enum.Material.Metal)
	Kit.part(parent, "Valve wheel rim", Vector3.new(0.18, size, size),
		frame * CFrame.Angles(0, math.pi / 2, 0), Paint.Hazard, false, Enum.Material.Metal, Enum.PartType.Cylinder)
	Kit.part(parent, "Valve wheel center", Vector3.new(0.22, size * 0.65, size * 0.65),
		frame * CFrame.new(0, 0, -0.11) * CFrame.Angles(0, math.pi / 2, 0), Paint.Structure,
		false, Enum.Material.Metal, Enum.PartType.Cylinder)
	Kit.part(parent, "Valve wheel handle", Vector3.new(size * 0.82, 0.13, 0.14),
		frame * CFrame.new(0, 0, -0.24), Paint.Trim, false, Enum.Material.Metal)
end

function Kit.bracket(parent: Instance, frame: CFrame, size: number)
	Kit.part(parent, "Bracket wall plate", Vector3.new(0.28, size, 0.55), frame,
		Paint.Structure, false, Enum.Material.Metal)
	Kit.part(parent, "Bracket shelf", Vector3.new(size, 0.28, 0.55),
		frame * CFrame.new(size / 2 - 0.14, -size / 2 + 0.14, 0), Paint.Structure, false, Enum.Material.Metal)
end

function Kit.fastener(parent: Instance, frame: CFrame, size: number)
	Kit.part(parent, "Mounting bolt", Vector3.new(0.12, size, size),
		frame * CFrame.Angles(0, math.pi / 2, 0), Paint.Trim, false, Enum.Material.Metal, Enum.PartType.Cylinder)
end

function Kit.handle(parent: Instance, frame: CFrame, width: number)
	Kit.part(parent, "Equipment handle", Vector3.new(width, 0.14, 0.16), frame,
		Paint.Structure, false, Enum.Material.Metal)
	for _, side in { -1, 1 } do
		Kit.part(parent, "Handle mounting", Vector3.new(0.14, 0.14, 0.28),
			frame * CFrame.new(side * (width - 0.14) / 2, 0, 0.08), Paint.Structure, false, Enum.Material.Metal)
	end
end

-- Static display artwork is shared by consoles and gauges; no update loop is required.
function Kit.screen(parent: Instance, frame: CFrame, size: Vector3, content: string)
	local screen = Kit.part(parent, "Display screen", size, frame, Color3.fromRGB(25, 58, 65), false)
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face, gui.CanvasSize = "Display", Enum.NormalId.Front, Vector2.new(300, 180)
	gui.LightInfluence, gui.MaxDistance, gui.Parent = 0.3, 60, screen
	local text = Instance.new("TextLabel")
	text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	text.Text, text.TextColor3, text.TextScaled = content, Paint.Signal, true
	text.Font, text.Parent = Enum.Font.Code, gui
end

function Kit.controlPanel(parent: Instance, frame: CFrame, scale: number)
	Kit.part(parent, "Control bezel", Vector3.new(1.8 * scale, 1.4 * scale, 0.22), frame,
		Paint.Structure, false, Enum.Material.Metal)
	Kit.screen(parent, frame * CFrame.new(0, 0.23 * scale, -0.16), Vector3.new(1.35 * scale, 0.62 * scale, 0.1), "FLOW  84%\n▁▃▅▇▅▆")
	for _, side in { -1, 1 } do
		Kit.part(parent, "Control indicator", Vector3.new(0.28 * scale, 0.2 * scale, 0.1),
			frame * CFrame.new(side * 0.4 * scale, -0.4 * scale, -0.16),
			if side == -1 then Paint.Hazard else Paint.LowerWall, false)
	end
end

function Kit.wall(parent: Instance, base: CFrame, width: number, hasWindow: boolean)
	local function panel(name: string, w: number, a: number, b: number, color: Color3, x: number?)
		return Kit.part(parent, name, Vector3.new(w, b - a, Paint.WallDepth),
			base * CFrame.new(x or 0, (a + b) / 2, 0), color, true)
	end
	panel("Green wall panel", width, 0, 8.8, Paint.LowerWall)
	panel("Cream wall stripe", width, 8.8, 9.6, Paint.Trim)
	Kit.part(parent, "Raised dividing trim", Vector3.new(width, 0.8, 1.3), base * CFrame.new(0, 9.2, 0), Paint.Trim, false)
	for _, side in { -1, 1 } do
		for i = 1, math.max(1, math.floor(width / 11)) do
			local count = math.max(1, math.floor(width / 11))
			local x = -width / 2 + width * (i - 0.5) / count
			local panelWidth = width / count - 0.8
			local face = base * CFrame.new(x, 4.45, side * 0.56)
			Kit.part(parent, "Panel surround", Vector3.new(panelWidth, 6.6, 0.38), face, Color3.fromRGB(25, 111, 78), false)
			Kit.part(parent, "Raised wall inset", Vector3.new(panelWidth - 0.45, 6.1, 0.55), face, Color3.fromRGB(42, 158, 104), false)
		end
	end
	if hasWindow then
		panel("Upper window sill", width, 9.6, 12.1, Paint.UpperWall)
		panel("Window lintel", width, 17.2, Paint.WallHeight, Paint.UpperWall)
		local window = panel("Observation glazing", width - 1.6, 12.1, 17.2, Paint.Window)
		window.Transparency = 0.33
		panel("Window mullion", 0.32, 12.1, 17.2, Paint.Structure)
		for _, side in { -1, 1 } do
			Kit.part(parent, "Reinforced window sill", Vector3.new(width - 1.0, 0.36, 1.15),
				base * CFrame.new(0, 12.1, side * 0.15), Paint.Trim, false, Enum.Material.Metal)
		end
		for _, sign in { -1, 1 } do
			panel("Window jamb", 0.8, 12.1, 17.2, Paint.Structure, sign * (width - 0.8) / 2)
		end
	else
		panel("Orange wall panel", width, 9.6, Paint.WallHeight, Paint.UpperWall)
		for _, side in { -1, 1 } do
			local frame = base * CFrame.new(0, 15.4, side * 0.48)
			Kit.part(parent, "Upper wall reinforcement", Vector3.new(width - 1.2, 9.6, 0.25), frame, Color3.fromRGB(191, 113, 41), false)
			Kit.part(parent, "Upper wall inset", Vector3.new(width - 1.8, 8.9, 0.38), frame, Paint.UpperWall, false)
		end
	end
	Kit.part(parent, "Wall kickplate", Vector3.new(width, 1.0, 1.35),
		base * CFrame.new(0, 0.32, 0), Paint.Structure, false)
end

function Kit.pillar(parent: Instance, point: Vector3)
	Kit.part(parent, "Column", Vector3.new(2.0, Paint.WallHeight, 2.0),
		CFrame.new(point + Vector3.new(0, Paint.WallHeight / 2, 0)), Paint.Structure, true)
	for _, height in { 0.5, Paint.WallHeight - 0.5 } do
		Kit.part(parent, "Column plate", Vector3.new(2.7, 1.0, 2.7),
			CFrame.new(point + Vector3.new(0, height, 0)), Paint.Trim, true)
	end
	Kit.part(parent, "Column base plinth", Vector3.new(3.0, 0.22, 3.0),
		CFrame.new(point + Vector3.new(0, 0.11, 0)), Paint.Structure, false, Enum.Material.Metal)
	for _, height in { 2.0, Paint.WallHeight - 2.0 } do
		Kit.part(parent, "Column reinforcement", Vector3.new(2.45, 1.35, 2.45),
			CFrame.new(point + Vector3.new(0, height, 0)), Paint.Structure, false)
	end
end

function Kit.plate(parent: Instance, frame: CFrame, caption: string, width: number)
	local backing = Kit.part(parent, caption, Vector3.new(width, 1.65, 0.6), frame, Paint.Structure, false)
	for _, x in { -width / 2 + 0.5, width / 2 - 0.5 } do
		Kit.part(parent, "Sign mounting bracket", Vector3.new(0.35, 1.9, 0.45), frame * CFrame.new(x, 0, -0.4), Paint.Trim, false)
	end
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Instance.new("SurfaceGui")
		surface.Name, surface.Face = "Sign", side
		surface.CanvasSize, surface.LightInfluence = Vector2.new(600, 100), 0.4
		surface.MaxDistance = 125
		surface.Parent = backing
		local text = Instance.new("TextLabel")
		text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		text.Text, text.TextScaled, text.Font, text.TextColor3 = caption, true, Enum.Font.GothamBold, Paint.Trim
		text.Parent = surface
	end
end

function Kit.portal(parent: Instance, base: CFrame, width: number, caption: string)
	local radius = 2.15
	local spring = Paint.PortalHeight - radius
	for _, side in { -1, 1 } do
		local x = side * width / 2
		Kit.part(parent, "Door guide", Vector3.new(1.65, spring, 2.2),
			base * CFrame.new(x, spring / 2, 0), Paint.Structure, true)
		Kit.part(parent, "Door casing", Vector3.new(0.75, spring - 0.6, 2.3),
			base * CFrame.new(x, (spring - 0.6) / 2, 0), Paint.Trim, false)
		local previous = Vector3.new(x, spring, 0)
		for i = 1, 4 do
			local angle = i * math.pi / 8
			local p = Vector3.new(side * (width / 2 - radius + radius * math.cos(angle)),
				spring + radius * math.sin(angle), 0)
			Kit.bar(parent, "Rounded door shoulder", base:PointToWorldSpace(previous), base:PointToWorldSpace(p),
				0.9, Paint.Trim, false)
			previous = p
		end
		Kit.part(parent, "Door status lamp", Vector3.new(0.36, 2.0, 2.55),
			base * CFrame.new(x, 3.3, 0), Paint.Signal, false, Enum.Material.Neon)
	end
	for _, side in { -1, 1 } do
		Kit.part(parent, "Containment frame foot", Vector3.new(2.5, 1.6, 2.7),
			base * CFrame.new(side * width / 2, 0.8, 0), Paint.Hazard, false)
	end
	Kit.part(parent, "Retracted shutter", Vector3.new(width - radius * 2 + 0.8, 1.18, 1.55),
		base * CFrame.new(0, Paint.PortalHeight, 0), Paint.Structure, true)
	Kit.part(parent, "Door upper cladding", Vector3.new(width, Paint.WallHeight - Paint.PortalHeight - 0.6, Paint.WallDepth),
		base * CFrame.new(0, (Paint.WallHeight + Paint.PortalHeight + 0.6) / 2, 0), Paint.UpperWall, true)
	Kit.plate(parent, base * CFrame.new(0, Paint.PortalHeight + 1.75, 0.8), caption, width - 3)
	for _, side in { -1, 1 } do
		Kit.controlPanel(parent, base * CFrame.new(side * (width / 2 + 1.9), 4.2, 1.25), 0.6)
	end
	for _, side in { -1, 1 } do
		local x = side * (width / 2 + 1.25)
		Kit.part(parent, "Door motor housing", Vector3.new(1.2, 1.5, 1.4),
			base * CFrame.new(x, 12.1, 0.8), Paint.Structure, false, Enum.Material.Metal)
		Kit.part(parent, "Door motor panel", Vector3.new(0.8, 0.9, 0.2),
			base * CFrame.new(x, 12.1, 0.0), Paint.Trim, false)
		Kit.part(parent, "Door sliding track", Vector3.new(0.45, spring, 0.65), base * CFrame.new(x, spring / 2, 0.8), Paint.FactoryFloor, false)
		Kit.bar(parent, "Door actuator", base:PointToWorldSpace(Vector3.new(x, 5, 1.1)), base:PointToWorldSpace(Vector3.new(x, 9, 1.1)), 0.45, Paint.Trim, false, true)
		Kit.part(parent, "Door indicator green", Vector3.new(0.5, 0.5, 0.35), base * CFrame.new(x, 10.0, 1.4), Paint.LowerWall, false)
		Kit.part(parent, "Door indicator red", Vector3.new(0.5, 0.5, 0.35), base * CFrame.new(x, 9.35, 1.4), Color3.fromRGB(198, 76, 61), false)
	end
end

function Kit.hazard(parent: Instance, frame: CFrame, width: number)
	Kit.part(parent, "Hazard strip", Vector3.new(width, 0.018, 0.86), frame, Paint.Structure, false)
	for i = 1, math.floor(width / 3.1) do
		Kit.part(parent, "Safety yellow", Vector3.new(1.1, 0.018, 0.78),
			frame * CFrame.new(-width / 2 + 0.85 + (i - 1) * 3.1, 0.012, 0) * CFrame.Angles(0, math.rad(27), 0),
			Paint.Hazard, false)
	end
end

function Kit.vent(parent: Instance, frame: CFrame)
	Kit.part(parent, "Vent frame", Vector3.new(4.6, 2.1, 0.32), frame, Paint.Trim, false)
	Kit.part(parent, "Vent recess", Vector3.new(4.2, 1.72, 0.38), frame, Paint.FactoryFloor, false)
	for _, side in { -1, 1 } do
		Kit.fastener(parent, frame * CFrame.new(side * 2.05, 0.8, -0.24), 0.2)
	end
	for i = -1, 1 do
		Kit.part(parent, "Vent louver", Vector3.new(3.9, 0.18, 0.53),
			frame * CFrame.new(0, i * 0.47, 0) * CFrame.Angles(math.rad(17), 0, 0), Paint.Structure, false)
	end
end

function Kit.planter(parent: Instance, point: Vector3)
	Kit.part(parent, "Planter", Vector3.new(1.05, 1.84, 1.84),
		CFrame.new(point + Vector3.new(0, 0.525, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Paint.Trim, false, nil, Enum.PartType.Cylinder)
	Kit.part(parent, "Soil", Vector3.new(0.10, 1.63, 1.63),
		CFrame.new(point + Vector3.new(0, 1.07, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Paint.Soil, false, nil, Enum.PartType.Cylinder)
	for i = 1, 5 do
		local angle = i * math.tau / 5
		Kit.part(parent, "Plant leaf", Vector3.new(0.64, 1.3 + (i % 2) * 0.3, 0.33),
			CFrame.new(point + Vector3.new(math.cos(angle) * 0.40, 1.63, math.sin(angle) * 0.40))
				* CFrame.Angles(0, -angle, -0.57), if i % 2 == 0 then Paint.LeafLight else Paint.Foliage,
			false, nil, Enum.PartType.Ball)
	end
end

return Kit

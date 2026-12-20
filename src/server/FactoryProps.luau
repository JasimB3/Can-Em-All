--!strict

-- Static, non-querying set dressing. Positions are relative to the plot so the
-- same assemblies are built and removed with every player's factory.
local Paint = require(script.Parent.Config.FactoryEnvironment)
local Kit = require(script.Parent.FactoryKit)
local Props = {}
local steel = Color3.fromRGB(94, 111, 118)
local dark = Color3.fromRGB(38, 52, 58)
local cardboard = Color3.fromRGB(180, 129, 76)
local red = Color3.fromRGB(197, 74, 57)

local function box(parent: Instance, name: string, base: CFrame, size: Vector3, color: Color3): Part
	return Kit.part(parent, name, size, base, color, false)
end

local function cylinder(parent: Instance, name: string, frame: CFrame, length: number, diameter: number, color: Color3): Part
	return Kit.part(parent, name, Vector3.new(length, diameter, diameter), frame, color, false, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
end

local function rack(parent: Instance, frame: CFrame)
	for _, x in { -2.4, 2.4 } do
		for _, z in { -0.8, 0.8 } do
			box(parent, "Rack upright", frame * CFrame.new(x, 3, z), Vector3.new(0.3, 6, 0.3), Paint.Structure)
		end
	end
	Kit.bar(parent, "Rack diagonal brace", (frame * CFrame.new(-2.3, 0.5, 0.85)).Position,
		(frame * CFrame.new(2.3, 5.8, 0.85)).Position, 0.18, Paint.Structure, false)
	for _, y in { 0.5, 2.7, 4.9 } do
		box(parent, "Rack shelf", frame * CFrame.new(0, y, 0), Vector3.new(5, 0.25, 2), steel)
		for _, x in { -1.5, 0, 1.5 } do
			box(parent, "Packed product", frame * CFrame.new(x, y + 0.65, 0), Vector3.new(1.2, 1.05, 1.5), cardboard)
			box(parent, "Package band", frame * CFrame.new(x, y + 0.65, -0.77), Vector3.new(0.16, 1.05, 0.04), Paint.Trim)
		end
	end
end

local function control(parent: Instance, frame: CFrame, name: string)
	box(parent, name .. " pedestal", frame * CFrame.new(0, 1.1, 0), Vector3.new(2.8, 2.2, 1.5), Paint.Structure)
	box(parent, name .. " console", frame * CFrame.new(0, 2.3, 0), Vector3.new(3.2, 0.45, 1.9), steel)
	Kit.controlPanel(parent, frame * CFrame.new(0, 1.15, -0.78), 0.8)
	for _, x in { -0.9, 0, 0.9 } do
		box(parent, name .. " screen housing", frame * CFrame.new(x, 3.05, -0.55), Vector3.new(0.85, 1.1, 0.25), dark)
		Kit.screen(parent, frame * CFrame.new(x, 3.05, -0.7), Vector3.new(0.7, 0.9, 0.08), if x < 0 then "SLIME\n  ●\n98%" elseif x > 0 then "TEMP\n24.2\n▃▅▆" else "CANS\n 128\n▁▃▆")
		box(parent, name .. " button", frame * CFrame.new(x, 2.57, 0.35), Vector3.new(0.3, 0.09, 0.3), if x == 0 then red else Paint.Hazard)
	end
end

local function compressor(parent: Instance, frame: CFrame)
	box(parent, "Compressor base", frame * CFrame.new(0, 0.35, 0), Vector3.new(5.8, 0.7, 2.8), Paint.Structure)
	cylinder(parent, "Pressure vessel", frame * CFrame.new(0, 1.65, 0), 5, 2.25, Paint.Hazard)
	for _, x in { -2.15, 2.15 } do
		cylinder(parent, "Tank end cap", frame * CFrame.new(x, 1.65, 0), 0.3, 2.3, steel)
	end
	box(parent, "Compressor motor", frame * CFrame.new(-0.4, 3.05, 0), Vector3.new(2.5, 1.2, 1.5), dark)
	cylinder(parent, "Motor housing", frame * CFrame.new(-0.4, 3.1, 0), 2.6, 1.5, Paint.Structure)
	for _, x in { -1.1, -0.5, 0.1 } do
		cylinder(parent, "Motor cooling fin", frame * CFrame.new(x, 3.1, 0), 0.1, 1.65, steel)
	end
	box(parent, "Gauge stem", frame * CFrame.new(1.8, 3.15, 0), Vector3.new(0.2, 1, 0.2), steel)
	cylinder(parent, "Pressure gauge", frame * CFrame.new(1.8, 3.7, -0.15) * CFrame.Angles(0, math.pi / 2, 0), 0.2, 0.8, Paint.Trim)
	Kit.valve(parent, frame * CFrame.new(1.6, 1.65, -1.3), 0.85)
	Kit.fitting(parent, frame * CFrame.new(-1.9, 1.65, 0), 2.4, 0.22)
end

local function cabinet(parent: Instance, frame: CFrame)
	box(parent, "Transformer plinth", frame * CFrame.new(0, 0.3, 0), Vector3.new(4.2, 0.6, 2.5), Paint.Structure)
	box(parent, "Transformer cabinet", frame * CFrame.new(0, 3.3, 0), Vector3.new(3.8, 5.7, 2.1), steel)
	box(parent, "Transformer door", frame * CFrame.new(0, 3.3, -1.08), Vector3.new(3.4, 5.1, 0.18), Paint.Trim)
	box(parent, "Transformer display", frame * CFrame.new(0, 4.2, -1.2), Vector3.new(1.8, 0.75, 0.12), dark)
	for _, x in { -0.7, 0, 0.7 } do
		box(parent, "Transformer indicator", frame * CFrame.new(x, 3.3, -1.22), Vector3.new(0.25, 0.25, 0.12), if x == 0 then red else Paint.Signal)
	end
	box(parent, "Electrical warning", frame * CFrame.new(0, 2.25, -1.22), Vector3.new(0.7, 0.65, 0.12), Paint.Hazard)
	Kit.handle(parent, frame * CFrame.new(1.1, 3.0, -1.3), 0.65)
	for _, x in { -1.45, 1.45 } do
		Kit.fastener(parent, frame * CFrame.new(x, 5.5, -1.22), 0.22)
	end
end

local function workbench(parent: Instance, frame: CFrame)
	for _, x in { -2.3, 2.3 } do
		for _, z in { -0.7, 0.7 } do
			box(parent, "Workbench leg", frame * CFrame.new(x, 1.1, z), Vector3.new(0.3, 2.2, 0.3), Paint.Structure)
		end
	end
	box(parent, "Workbench top", frame * CFrame.new(0, 2.25, 0), Vector3.new(5.1, 0.35, 2), cardboard)
	for _, x in { -1.7, 1.2 } do
		Kit.bracket(parent, frame * CFrame.new(x, 1.8, 0.6), 0.65)
	end
	box(parent, "Workbench toolboard", frame * CFrame.new(0, 3.5, 0.8), Vector3.new(5, 2.3, 0.18), Paint.Structure)
	Kit.handle(parent, frame * CFrame.new(0, 1.55, -0.78), 1.0)
	box(parent, "Workbench drawer", frame * CFrame.new(0, 1.7, -0.35), Vector3.new(2.0, 0.65, 0.8), steel)
	for _, x in { -1.5, -0.7, 0.1, 0.9, 1.7 } do
		box(parent, "Hanging tool", frame * CFrame.new(x, 3.6, 0.68), Vector3.new(0.15, 1, 0.12), Paint.Trim)
	end
	cylinder(parent, "Spare bearing", frame * CFrame.new(1.2, 2.55, -0.2), 0.6, 0.6, steel)
end

local function wallFan(parent: Instance, frame: CFrame)
	box(parent, "Fan housing", frame, Vector3.new(4.4, 4.4, 0.6), Paint.Structure)
	cylinder(parent, "Fan shroud", frame * CFrame.new(0, 0, -0.4) * CFrame.Angles(0, math.pi / 2, 0), 0.3, 3.8, steel)
	cylinder(parent, "Fan dark interior", frame * CFrame.new(0, 0, -0.59) * CFrame.Angles(0, math.pi / 2, 0), 0.12, 3.2, dark)
	for _, a in { math.pi / 4, -math.pi / 4 } do
		box(parent, "Fan blade", frame * CFrame.new(0, 0, -0.65) * CFrame.Angles(0, 0, a), Vector3.new(2.8, 0.65, 0.08), steel)
	end
	for _, a in { 0, math.pi / 2 } do
		box(parent, "Fan protective grille", frame * CFrame.new(0, 0, -0.7) * CFrame.Angles(0, 0, a), Vector3.new(3.4, 0.17, 0.1), Paint.Trim)
	end
	cylinder(parent, "Fan hub", frame * CFrame.new(0, 0, -0.78) * CFrame.Angles(0, math.pi / 2, 0), 0.15, 0.65, Paint.Hazard)
end

function Props.build(parent: Instance, center: Vector3, side: number, back: number, front: number, halfZ: number)
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(center + Vector3.new(x, y, z))
	end
	-- Front wall storage, maintenance and utilities sit behind the machine lanes.
	rack(parent, at(32, 0, front - 2.1))
	workbench(parent, at(22, 0, front - 2))
	cabinet(parent, at(-34, 0, front - 1.6))
	compressor(parent, at(-20, 0, front - 2))
	control(parent, at(14, 0, front - 1.7), "Factory monitor")
	-- A compact observation station faces the containment field from the rear perimeter.
	control(parent, at(21, 0, back + 2.2) * CFrame.Angles(0, math.pi, 0), "Containment monitor")
	for _, x in { -33, 33 } do
		wallFan(parent, at(x, 18.7, back + 0.9) * CFrame.Angles(0, math.pi, 0))
	end
	for _, x in { -8, 17 } do
		box(parent, "Emergency station mounting", at(x, 4.5, back + 0.65), Vector3.new(1.3, 2, 0.4), Paint.Trim)
		cylinder(parent, "Emergency stop", at(x, 4.6, back + 0.95) * CFrame.Angles(0, math.pi / 2, 0), 0.35, 0.75, red)
	end
	-- A wall-side packing arm sits on its own service pedestal.
	local robot = at(-14, 0, front - 2.5)
	cylinder(parent, "Packing robot base", robot * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0, math.pi / 2), 0.8, 2.4, Paint.Structure)
	cylinder(parent, "Packing robot shoulder", robot * CFrame.new(0, 2.3, 0) * CFrame.Angles(0, 0, math.pi / 2), 3.0, 1.35, Paint.UpperWall)
	local shoulder = (robot * CFrame.new(0, 3.8, 0)).Position
	local elbow = (robot * CFrame.new(1.6, 5.1, 0)).Position
	local wrist = (robot * CFrame.new(3.0, 4.5, 0)).Position
	Kit.bar(parent, "Packing robot upper arm", shoulder, elbow, 0.8, Paint.UpperWall, false)
	Kit.bar(parent, "Packing robot forearm", elbow, wrist, 0.65, Paint.Structure, false)
	for _, joint in { shoulder, elbow, wrist } do
		Kit.part(parent, "Robot joint", Vector3.one * 0.95, CFrame.new(joint), steel, false, nil, Enum.PartType.Ball)
	end
	for _, z in { -0.45, 0.45 } do
		box(parent, "Robot gripper", robot * CFrame.new(3.2, 4.0, z), Vector3.new(0.35, 1, 0.25), dark)
	end
	-- Raised wall filtration equipment stays above the visitor route.
	local filter = at(side - 0.9, 9.5, back + 15)
	box(parent, "Filtration housing", filter, Vector3.new(1.4, 5, 4.5), Paint.Structure)
	box(parent, "Filtration inset", filter * CFrame.new(-0.8, 0, 0), Vector3.new(0.25, 4.4, 3.9), Paint.Trim)
	for _, y in { -1.4, -0.7, 0, 0.7, 1.4 } do
		box(parent, "Filter louver", filter * CFrame.new(-0.96, y, 0), Vector3.new(0.12, 0.16, 3.4), steel)
	end
	Kit.bar(parent, "Filtration duct riser", (filter * CFrame.new(0, 2.5, 0)).Position,
		at(side - 0.9, 18.3, back + 15).Position, 0.85, Paint.Structure, false, true)
	Kit.bar(parent, "Filtration supply connector", at(side - 0.9, 18.3, back + 15).Position,
		at(side - 2.4, 18.3, back + 15).Position, 0.85, Paint.Structure, false, true)
	Kit.part(parent, "Filtration supply elbow", Vector3.one * 0.9, at(side - 0.9, 18.3, back + 15), Paint.Structure, false, nil, Enum.PartType.Ball)
	local extinguisher = at(35.5, 2.3, front - 0.8)
	cylinder(parent, "Fire extinguisher body", extinguisher * CFrame.Angles(0, 0, math.pi / 2), 2.0, 0.85, red)
	box(parent, "Fire extinguisher handle", extinguisher * CFrame.new(0, 1.15, 0), Vector3.new(0.65, 0.25, 0.3), dark)
	box(parent, "Fire extinguisher label", extinguisher * CFrame.new(0, 0, -0.45), Vector3.new(0.5, 0.65, 0.08), Paint.Trim)
	local fan = at(0, 20.5, 0)
	box(parent, "Ceiling fan mount", at(0, 21.5, 0), Vector3.new(0.35, 1.0, 0.35), Paint.Structure)
	cylinder(parent, "Ceiling fan motor", fan * CFrame.Angles(0, 0, math.pi / 2), 1.1, 1.7, Paint.Structure)
	for _, angle in { 0, math.pi / 2, math.pi, 3 * math.pi / 2 } do
		box(parent, "Ceiling fan blade", fan * CFrame.Angles(0, angle, 0) * CFrame.new(2, -0.3, 0), Vector3.new(3.5, 0.15, 0.65), steel)
	end
	-- The selling pad remains the original gameplay object. Its gantry is above it.
	local sellX = -26 + 2.5 + 16 + 1.5
	local sellZ = halfZ + 9
	for _, x in { sellX - 3, sellX + 3 } do
		box(parent, "Dispatch gantry post", at(x, 4, sellZ + 2.7), Vector3.new(0.55, 8, 0.55), Paint.Structure)
		box(parent, "Dispatch foot", at(x, 0.2, sellZ + 2.7), Vector3.new(1, 0.4, 1), Paint.Hazard)
	end
	box(parent, "Dispatch platform surround", at(sellX + 0.2, 0.025, sellZ), Vector3.new(3.2, 0.05, 5.2), steel)
	box(parent, "Dispatch gantry beam", at(sellX, 8, sellZ + 2.7), Vector3.new(6.6, 0.6, 0.7), Paint.Structure)
	Kit.plate(parent, at(sellX, 9.1, sellZ + 2.7), "DISPATCH", 7)
	-- Dispatch staging: pallet and manual jack are tucked against the front wall.
	local staging = at(39, 0, front - 3)
	for _, x in { -1.2, 0, 1.2 } do
		box(parent, "Pallet runner", staging * CFrame.new(x, 0.18, 0), Vector3.new(0.28, 0.36, 2.4), cardboard)
	end
	box(parent, "Pallet deck", staging * CFrame.new(0, 0.42, 0), Vector3.new(3, 0.18, 2.6), cardboard)
	for _, x in { -0.7, 0.7 } do
		box(parent, "Shipping carton", staging * CFrame.new(x, 1.2, 0), Vector3.new(1.25, 1.4, 2.0), cardboard)
		box(parent, "Carton shipping label", staging * CFrame.new(x, 1.35, -1.02), Vector3.new(0.5, 0.45, 0.06), Paint.Trim)
	end
	local jack = at(38, 0, front - 7.2)
	for _, x in { -0.7, 0.7 } do
		box(parent, "Pallet jack fork", jack * CFrame.new(x, 0.18, 0), Vector3.new(0.35, 0.36, 2.6), Paint.Hazard)
		cylinder(parent, "Pallet jack wheel", jack * CFrame.new(x, 0.22, 1.15), 0.3, 0.45, dark)
	end
	box(parent, "Pallet jack crossbar", jack * CFrame.new(0, 0.38, 1.1), Vector3.new(1.8, 0.5, 0.45), Paint.Hazard)
	Kit.bar(parent, "Pallet jack handle", (jack * CFrame.new(0, 0.5, 1.1)).Position, (jack * CFrame.new(0, 2.1, 1.9)).Position, 0.22, dark, false, true)
	-- Wall equipment is paired with the adjacent maintenance station.
	for _, x in { 18, 25 } do
		box(parent, "Emergency cabinet", at(x, 4.6, front - 0.55), Vector3.new(1.4, 2.2, 0.75), Paint.Trim)
		box(parent, "Emergency cabinet inset", at(x, 4.6, front - 0.98), Vector3.new(1.05, 1.8, 0.15), red)
	end
	local hose = at(27.5, 4.6, front - 0.7) * CFrame.Angles(0, math.pi / 2, 0)
	cylinder(parent, "Hose reel drum", hose, 0.65, 1.9, dark)
	cylinder(parent, "Hose reel hub", hose * CFrame.new(0.4, 0, 0), 0.2, 0.65, Paint.Trim)
	-- The main entrance uses the same raised-shutter treatment as the side bays.
	box(parent, "Main entrance raised shutter", at(0, 10.1, front - 0.6), Vector3.new(15, 6, 0.5), steel)
	for y = 7.6, 12.6, 1 do
		box(parent, "Main entrance shutter slat", at(0, y, front - 0.9), Vector3.new(14.8, 0.12, 0.14), Paint.Structure)
	end
	-- Shutter assemblies frame the open side passages without closing visitor access.
	for _, sign in { -1, 1 } do
		local x = sign * side
		local z = halfZ + 10
		box(parent, "Loading bay hood", at(x + sign * 1.8, 13.4, z), Vector3.new(4.1, 0.8, 16), Paint.Structure)
		box(parent, "Raised loading shutter", at(x + sign * 0.7, 10.1, z), Vector3.new(0.5, 6.0, 15), steel)
		for y = 7.6, 12.6, 1 do
			box(parent, "Shutter slat", at(x + sign * 0.4, y, z), Vector3.new(0.14, 0.12, 14.8), Paint.Structure)
		end
		for _, edge in { -1, 1 } do
			box(parent, "Loading bay side return", at(x + sign * 1.8, 6.7, z + edge * 8), Vector3.new(4, 13.4, 0.5), Paint.Structure)
		end
	end
end

return Props

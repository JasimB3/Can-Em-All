--!strict

local Lighting = game:GetService("Lighting")
local Arena = require(script.Parent.Config.Arena)
local Automation = require(script.Parent.Config.Automation)
local Factory = require(script.Parent.Config.Factory)
local Paint = require(script.Parent.Config.FactoryEnvironment)
local Kit = require(script.Parent.FactoryKit)
local Props = require(script.Parent.FactoryProps)

local Environment = {}
local function group(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = name, parent
	return folder
end

local function wallRun(parent: Instance, a: Vector3, b: Vector3, windows: boolean)
	local span = (b - a).Magnitude
	if span < 0.1 then return end
	local count = math.ceil(span / Paint.MaxBayWidth)
	local along = (b - a).Unit
	local rotation = CFrame.fromMatrix(Vector3.zero, along, Vector3.yAxis)
	for i = 1, count do
		local center = a:Lerp(b, (i - 0.5) / count)
		Kit.wall(parent, CFrame.new(center) * rotation, span / count, windows and (i % 2 == 1))
		if i < count then Kit.pillar(parent, a:Lerp(b, i / count)) end
	end
end

local function ceiling(parent: Instance, center: Vector3, side: number, back: number, front: number)
	local cx, y, cz = center.X, center.Y + Paint.WallHeight, center.Z
	local middle, span = (front + back) / 2, front - back
	local halfSkylight = 9
	for _, sign in { -1, 1 } do
		local width = side - halfSkylight
		Kit.part(parent, "Roof panel", Vector3.new(width, 0.46, span),
			CFrame.new(cx + sign * (side + halfSkylight) / 2, y + 0.50, cz + middle), Paint.Trim, false)
		Kit.part(parent, "Skylight purlin", Vector3.new(0.82, 0.75, span),
			CFrame.new(cx + sign * halfSkylight, y + 0.18, cz + middle), Paint.Structure, false)
	end
	local bays = 5
	for i = 0, bays do
		local z = back + span * i / bays
		Kit.part(parent, "Overhead crossbeam", Vector3.new(side * 2, 1.2, 1.05),
			CFrame.new(cx, y - 0.42, cz + z), Paint.Structure, false)
		Kit.part(parent, "Crossbeam lower flange", Vector3.new(side * 2, 0.22, 1.65),
			CFrame.new(cx, y - 1.12, cz + z), Paint.Structure, false, Enum.Material.Metal)
		if i > 0 and i < bays then
			for _, sign in { -1, 1 } do
				local x = cx + sign * side * 0.46
				for _, offset in { -5, 5 } do
					Kit.part(parent, "Lamp mounting stem", Vector3.new(0.25, 0.7, 0.3),
						CFrame.new(x + offset, y - 0.95, cz + z), Paint.Structure, false)
				end
				Kit.part(parent, "Pendant channel", Vector3.new(12, 0.55, 1.52),
					CFrame.new(x, y - 1.25, cz + z), Paint.Structure, false)
				local lens = Kit.part(parent, "Warm light diffuser", Vector3.new(11.3, 0.16, 1.08),
					CFrame.new(x, y - 1.61, cz + z), Paint.Trim, false, Enum.Material.SmoothPlastic)
				-- Four shadow-free lights per hall, even when all eight plots are active.
				if i % 2 == 1 then
					local light = Instance.new("PointLight")
					light.Color, light.Range, light.Brightness, light.Shadows = Paint.Trim, 31, 0.35, false
					light.Parent = lens
				end
			end
		end
		if i < bays then
			local pane = Kit.part(parent, "Skylight", Vector3.new(halfSkylight * 2, 0.22, span / bays - 0.8),
				CFrame.new(cx, y + 0.6, cz + z + span / bays / 2), Paint.Window, false)
			pane.Transparency = 0.22
			if i % 2 == 0 then pane.Color = Paint.Trim; pane.Transparency = 0 end
		end
	end
end

local function pipeRun(parent: Instance, center: Vector3, side: number, back: number, front: number, sign: number)
	local x, y = sign * (side - 2.4), 18.3
	local diameter = 1.75
	local radius = 3.35
	local z = back + 6
	local previous = center + Vector3.new(x - sign * radius, y, z - radius)
	Kit.bar(parent, "Back wall pipe connection", center + Vector3.new(x - sign * radius, y, back), previous, diameter, Paint.Structure, false, true)
	for i = 1, 5 do
		local angle = -math.pi / 2 + i * math.pi / 10
		local point = center + Vector3.new(x - sign * radius + sign * radius * math.cos(angle),
			y, z + radius * math.sin(angle))
		Kit.bar(parent, "Curved supply pipe", previous, point, diameter, Paint.Structure, false, true)
		Kit.part(parent, "Pipe elbow joint", Vector3.one * diameter, CFrame.new(point),
			Paint.Structure, false, nil, Enum.PartType.Ball)
		previous = point
	end
	Kit.bar(parent, "Supply main", previous, center + Vector3.new(x, y, front), diameter, Paint.Structure, false, true)
	for _, fraction in { 0.10, 0.34, 0.58, 0.82 } do
		local at = z + (front - 5 - z) * fraction
		local p = center + Vector3.new(x, y, at)
		Kit.fitting(parent, CFrame.new(p) * CFrame.Angles(0, math.pi / 2, 0), diameter + 0.28, 0.64)
		Kit.part(parent, "Pipe mounting plate", Vector3.new(1.4, 0.3, 1.4), CFrame.new(p + Vector3.yAxis * (Paint.WallHeight - y)), Paint.Trim, false)
		Kit.bar(parent, "Ceiling pipe hanger", p + Vector3.yAxis * 0.85,
			p + Vector3.yAxis * (Paint.WallHeight - y), 0.22, Paint.Structure, false)
	end
end

local function observation(parent: Instance, center: Vector3, side: number, back: number, halfZ: number)
	local x = -side + 3.8
	local start, finish = back + 3.0, halfZ - 11
	local width, deckY = 4.6, 5
	local steps, run = 10, 1.0
	local ledge = center + Vector3.new(x, deckY, 0)
	local control = CFrame.new(center + Vector3.new(-side + 1.0, deckY + 1.25, start + 5))
	Kit.part(parent, "Observation control housing", Vector3.new(1.3, 2.2, 3.1), control, Paint.Structure, false)
	Kit.part(parent, "Observation display", Vector3.new(0.15, 1.0, 2.0), control * CFrame.new(0.7, 0.35, 0), Paint.Signal, false)
	for _, z in { -0.7, 0, 0.7 } do
		Kit.part(parent, "Observation control button", Vector3.new(0.16, 0.18, 0.22), control * CFrame.new(0.72, -0.55, z), Paint.Hazard, false)
	end
	for _, z in { start + 4, (start + finish) / 2, finish - 4 } do
		Kit.bar(parent, "Observation diagonal brace", center + Vector3.new(-side + 0.6, 1.0, z),
			center + Vector3.new(x + width / 2 - 0.2, deckY - 0.3, z), 0.45, Paint.Structure, false)
	end
	Kit.part(parent, "Observation catwalk", Vector3.new(width, 0.55, finish - start),
		CFrame.new(ledge + Vector3.new(0, -0.275, (start + finish) / 2)), Paint.FactoryFloor, true)
	Kit.part(parent, "Catwalk fascia", Vector3.new(0.22, 0.66, finish - start),
		CFrame.new(ledge + Vector3.new(width / 2, -0.29, (start + finish) / 2)), Paint.Trim, false)
	for i = 0, 3 do
		local z = start + (finish - start) * (i + 0.2) / 3.4
		local foot = center + Vector3.new(x - width / 2 + 0.45, 0, z)
		Kit.bar(parent, "Catwalk support", foot, foot + Vector3.yAxis * deckY, 0.55, Paint.Structure, true)
	end
	for i = 1, steps do
		local h = deckY * (steps - i + 1) / steps
		local z = finish + (i - 0.5) * run
		Kit.part(parent, "Wide stair tread", Vector3.new(width, h, run),
			CFrame.new(center + Vector3.new(x, h / 2, z)), Paint.Structure, true)
		Kit.part(parent, "Stair nosing", Vector3.new(width - 0.3, 0.045, 0.13),
			CFrame.new(center + Vector3.new(x, h + 0.0225, z + run / 2 - 0.09)), Paint.Hazard, false)
	end
	for _, sign in { -1, 1 } do
		local railX = x + sign * (width / 2 - 0.09)
		local top = center + Vector3.new(railX, deckY + 2.25, 0)
		Kit.bar(parent, "Safety handrail", top + Vector3.zAxis * start, top + Vector3.zAxis * finish,
			0.24, Paint.Hazard, true, true)
		Kit.bar(parent, "Stair rail", top + Vector3.zAxis * finish,
			center + Vector3.new(railX, 2.75, finish + steps * run), 0.24, Paint.Hazard, true, true)
		Kit.part(parent, "Catwalk guard infill", Vector3.new(0.16, 1.8, finish - start),
			CFrame.new(center + Vector3.new(railX, deckY + 1.16, (start + finish) / 2)), Paint.Structure, true).Transparency = 0.73
		for i = 1, 4 do
			local z = finish + i * steps * run / 4
			local h = deckY * (1 - i / 4)
			local post = center + Vector3.new(railX, h, z)
			Kit.bar(parent, "Stair rail post", post, post + Vector3.yAxis * 2.75, 0.22, Paint.Structure, false)
		end
		for i = 0, 4 do
			local z = start + i * (finish - start) / 4
			local post = center + Vector3.new(railX, deckY, z)
			Kit.bar(parent, "Rail post", post, post + Vector3.yAxis * 2.25, 0.22, Paint.Structure, true)
		end
	end
	for _, lift in { 1.05, 2.25 } do
		local far = center + Vector3.new(x, deckY + lift, start)
		Kit.bar(parent, "End guardrail", far - Vector3.xAxis * width / 2,
			far + Vector3.xAxis * width / 2, 0.24, Paint.Hazard, true, true)
	end
	Kit.plate(parent, CFrame.new(center + Vector3.new(-side + 0.8, deckY + 3.5, finish - 5)) * CFrame.Angles(0, math.pi / 2, 0),
		"OBSERVATION", 7)
end

function Environment.build(root: Instance, center: Vector3)
	local hall = Instance.new("Folder")
	hall.Name = "FactoryArchitecture"
	local shell, roof, decor = group(hall, "Wall bays"), group(hall, "Roof and services"), group(hall, "Floor markings and details")
	local halfX, halfZ = Arena.Size.X / 2, Arena.Size.Y / 2
	local side, back, front = halfX + Arena.SideMargin + 1, -halfZ - 6,
		halfZ + Automation.PlotStart + Automation.PlotSize.Z / 2 + 1
	local door = halfZ + 10
	local opening = Paint.PortalWidth
	local function p(x: number, z: number): Vector3 return center + Vector3.new(x, 0, z) end
	wallRun(shell, p(-side, back), p(side, back), true)
	wallRun(shell, p(-side, front), p(-opening / 2, front), false)
	wallRun(shell, p(opening / 2, front), p(side, front), false)
	Kit.portal(shell, CFrame.new(p(0, front)), opening, "SLIME WORKS")
	for _, sign in { -1, 1 } do
		local x = sign * side
		wallRun(shell, p(x, back), p(x, door - opening / 2), true)
		wallRun(shell, p(x, door + opening / 2), p(x, front), false)
		Kit.portal(shell, CFrame.new(p(x, door)) * CFrame.Angles(0, math.pi / 2, 0), opening, if sign < 0 then "PROCESSING 02" else "DISPATCH 03")
		Kit.pillar(shell, p(x, back))
		Kit.pillar(shell, p(x, front))
		pipeRun(roof, center, side, back, front, sign)
		Kit.vent(decor, CFrame.new(p(x - sign * 0.53, front - 8) + Vector3.yAxis * 11.2) * CFrame.Angles(0, math.pi / 2, 0))
		Kit.planter(decor, p(x - sign * 2.8, front - 3.4))
		Kit.part(decor, "Wall service tank", Vector3.new(3.0, 2.2, 2.2), CFrame.new(p(x - sign * 1.5, front - 5.7) + Vector3.yAxis * 1.5) * CFrame.Angles(0, 0, math.pi / 2), Paint.Structure, false, nil, Enum.PartType.Cylinder)
		Kit.planter(decor, p(sign * 11.6, front - 2.6))
		Kit.hazard(decor, CFrame.new(p(x, door) + Vector3.yAxis * 0.042) * CFrame.Angles(0, math.pi / 2, 0), opening - 2)
	end
	-- The back wall is a service spine, leaving the creature court open.
	local serviceZ = back + 0.9
	Kit.bar(decor, "Back wall service pipe", p(-side, serviceZ) + Vector3.yAxis * 11,
		p(side, serviceZ) + Vector3.yAxis * 11, 1.35, Paint.Structure, false, true)
	for _, x in { -side + 8, 0, side - 8 } do
		Kit.part(decor, "Pipe flange", Vector3.new(0.5, 1.8, 1.8), CFrame.new(p(x, serviceZ) + Vector3.yAxis * 11), Paint.Trim, false, nil, Enum.PartType.Cylinder)
	end
	for _, x in { -side + 7, side - 7 } do
		local panel = CFrame.new(p(x, serviceZ) + Vector3.yAxis * 5.1)
		Kit.part(decor, "Service panel frame", Vector3.new(5, 5.8, 0.65), panel, Paint.Structure, false)
		Kit.part(decor, "Service panel door", Vector3.new(4.4, 5.2, 0.85), panel, Paint.Trim, false)
		Kit.vent(decor, panel * CFrame.new(0, 0.6, 0.65))
		Kit.part(decor, "Service warning", Vector3.new(1.0, 0.8, 1.0), panel * CFrame.new(0, -1.5, 0), Paint.Hazard, false)
	end
	-- A paired containment service bay is mounted entirely outside the creature field.
	for _, x in { -31, -16, 31 } do
		local tank = p(x, back + 2.35)
		Kit.part(decor, "Containment plinth", Vector3.new(5, 0.6, 4.1), CFrame.new(tank + Vector3.yAxis * 0.3), Paint.Structure, false)
		local vessel = Kit.part(decor, "Containment vessel", Vector3.new(6.4, 3.2, 3.2), CFrame.new(tank + Vector3.yAxis * 3.8) * CFrame.Angles(0, 0, math.pi / 2), Paint.Window, false, nil, Enum.PartType.Cylinder)
		vessel.Transparency = 0.68
		local liquid = Kit.part(decor, "Slime viewing chamber", Vector3.new(4.0, 2.65, 2.65), CFrame.new(tank + Vector3.yAxis * 4.0) * CFrame.Angles(0, 0, math.pi / 2), Paint.LowerWall, false, nil, Enum.PartType.Cylinder)
		liquid.Transparency = 0.22
		for _, y in { 2.0, 6.0 } do
			Kit.part(decor, "Vessel retaining collar", Vector3.new(0.5, 3.4, 3.4), CFrame.new(tank + Vector3.yAxis * y) * CFrame.Angles(0, 0, math.pi / 2), Paint.Structure, false, nil, Enum.PartType.Cylinder)
		end
		-- Caps, ribs and static bubbles are separate from the translucent shell.
		for _, y in { 0.85, 6.9 } do
			Kit.part(decor, "Containment end housing", Vector3.new(0.8, 3.8, 3.8),
				CFrame.new(tank + Vector3.yAxis * y) * CFrame.Angles(0, 0, math.pi / 2), Paint.Structure, false, Enum.Material.Metal, Enum.PartType.Cylinder)
		end
		for _, dx in { -1.25, 1.25 } do
			Kit.part(decor, "Containment glass support", Vector3.new(0.28, 5.8, 0.35),
				CFrame.new(tank + Vector3.new(dx, 3.9, 1.25)), Paint.Structure, false, Enum.Material.Metal)
		end
		for i = 1, 4 do
			local bubble = Kit.part(decor, "Slime bubble", Vector3.one * (0.24 + i * 0.04),
				CFrame.new(tank + Vector3.new((i % 2 - 0.5) * 0.8, 2.2 + i * 0.8, 0.85)),
				Paint.Trim, false, nil, Enum.PartType.Ball)
			bubble.Transparency = 0.25
		end
		Kit.screen(decor, CFrame.new(tank + Vector3.new(0, 1.0, 2.0)) * CFrame.Angles(0, math.pi, 0),
			Vector3.new(1.35, 0.55, 0.12), "TANK /  84%")
		Kit.controlPanel(decor, CFrame.new(tank + Vector3.new(1.8, 3.0, 1.2)) * CFrame.Angles(0, math.pi, 0), 0.52)
		local elbow = tank + Vector3.yAxis * 11
		Kit.bar(decor, "Tank feed riser", tank + Vector3.yAxis * 7, elbow, 0.8, Paint.Structure, false, true)
		Kit.part(decor, "Tank feed elbow", Vector3.one * 0.8, CFrame.new(elbow), Paint.Structure, false, nil, Enum.PartType.Ball)
		Kit.bar(decor, "Tank feed connection", elbow, p(x, serviceZ) + Vector3.yAxis * 11, 0.8, Paint.Structure, false, true)
		Kit.valve(decor, CFrame.new(tank + Vector3.new(0, 8.4, 0.7)) * CFrame.Angles(0, math.pi, 0), 1.1)
		Kit.fitting(decor, CFrame.new(tank + Vector3.new(0, 7.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), 1.2, 0.35)
		local gauge = CFrame.new(tank + Vector3.new(1.5, 5.1, 1.35)) * CFrame.Angles(0, math.pi, 0)
		Kit.part(decor, "Tank pressure gauge", Vector3.new(0.35, 1.2, 1.2), gauge * CFrame.Angles(0, math.pi / 2, 0), Paint.Trim, false, nil, Enum.PartType.Cylinder)
		Kit.screen(decor, gauge * CFrame.new(0, 0, -0.22), Vector3.new(0.8, 0.8, 0.08), "0 | 8\n  /\n  4")
	end
	Kit.plate(decor, CFrame.new(p(8, back + 0.95) + Vector3.yAxis * 5.2), "KEEP SLIME CONTAINED", 5.5)
	-- Ceiling service racks terminate at the front and rear walls.
	for _, x in { -20, 20 } do
		Kit.part(roof, "Cable tray", Vector3.new(2.2, 0.35, front - back), CFrame.new(p(x, (front + back) / 2) + Vector3.yAxis * 19.2), Paint.Structure, false)
		for _, offset in { -0.6, 0, 0.6 } do
			Kit.bar(roof, "Cable bundle", p(x + offset, back) + Vector3.yAxis * 19.0, p(x + offset, front) + Vector3.yAxis * 19.0, 0.16, Paint.FactoryFloor, false, true)
		end
	end
	-- Service walk drainage and access plates sit flush with the existing floor.
	for _, sign in { -1, 1 } do
		local x = sign * (halfX + 1.7)
		Kit.part(decor, "Service drainage channel", Vector3.new(0.85, 0.025, Arena.Size.Y - 3), CFrame.new(p(x, 0) + Vector3.yAxis * 0.035), Paint.FactoryFloor, false)
		for z = -20, 20, 5 do
			Kit.part(decor, "Drain crossbar", Vector3.new(0.72, 0.02, 0.15), CFrame.new(p(x, z) + Vector3.yAxis * 0.06), Paint.Trim, false)
		end
		local hatch = CFrame.new(p(sign * (halfX + 3.2), 21) + Vector3.yAxis * 0.035)
		Kit.part(decor, "Maintenance hatch surround", Vector3.new(2.5, 0.025, 2.5), hatch, Paint.Structure, false)
		Kit.part(decor, "Maintenance hatch cover", Vector3.new(2.2, 0.03, 2.2), hatch * CFrame.new(0, 0.02, 0), Paint.FactoryFloor, false)
	end
	-- High wall bays keep ventilation and direction markers clear of the glazing.
	Kit.vent(decor, CFrame.new(p(-11, back + 0.8) + Vector3.yAxis * 19))
	Kit.plate(decor, CFrame.new(p(-11, back + 0.95) + Vector3.yAxis * 15.7), "CONTAINMENT 01", 10)
	-- Upper-wall service vents add depth without occupying any machine footprint.
	for _, x in { -16, 16 } do
		Kit.vent(decor, CFrame.new(p(x, front - 0.75) + Vector3.yAxis * 18.5))
	end
	Props.build(group(hall, "Production and dispatch equipment"), center, side, back, front, halfZ)
	ceiling(roof, center, side, back, front)
	observation(group(hall, "Observation walk"), center, side, back, halfZ)

	-- Thin color fields sit on the original walkable floor. Seams and markings
	-- do not participate in casts, creature motion, or player collision.
	Kit.part(decor, "Cream sorting court", Vector3.new(Arena.Size.X, 0.024, Arena.Size.Y),
		CFrame.new(center + Vector3.yAxis * 0.013), Paint.ArenaFloor, false)
	for i = 1, 8 do
		Kit.part(decor, "Floor panel joint", Vector3.new(0.042, 0.012, Arena.Size.Y - 0.6),
			CFrame.new(p(-halfX + Arena.Size.X * i / 9, 0) + Vector3.yAxis * 0.028), Paint.Seam, false)
	end
	for i = 1, 5 do
		Kit.part(decor, "Floor panel joint", Vector3.new(Arena.Size.X - 0.6, 0.012, 0.041),
			CFrame.new(p(0, -halfZ + Arena.Size.Y * i / 6) + Vector3.yAxis * 0.028), Paint.Seam, false)
	end
	-- Boundary markings remain visual-only and leave the combat floor clear.
	for _, sign in { -1, 1 } do
		Kit.hazard(decor, CFrame.new(p(0, sign * (halfZ - 0.5)) + Vector3.yAxis * 0.042), Arena.Size.X - 2)
		Kit.hazard(decor, CFrame.new(p(sign * (halfX - 0.5), 0) + Vector3.yAxis * 0.042) * CFrame.Angles(0, math.pi / 2, 0), Arena.Size.Y - 2)
		local x = sign * (side - 1.1)
		for _, z in { back + 9, front - 12 } do
			local base = CFrame.new(p(x, z) + Vector3.yAxis * 4.3) * CFrame.Angles(0, math.pi / 2, 0)
			Kit.part(decor, "Electrical cabinet", Vector3.new(2.3, 3.3, 0.65), base, Paint.Structure, false)
			Kit.part(decor, "Cabinet door", Vector3.new(1.95, 2.9, 0.75), base, Paint.Trim, false)
			Kit.part(decor, "Warning marker", Vector3.new(0.8, 0.8, 0.82), base, Paint.Hazard, false)
		end
		-- Suspended ductwork is kept above all player and machinery traffic.
		Kit.part(roof, "Ventilation duct", Vector3.new(2.5, 1.4, front - back - 14), CFrame.new(p(sign * (side - 6), (front + back) / 2) + Vector3.yAxis * 20), Paint.Trim, false)
	end
	Kit.hazard(decor, CFrame.new(p(0, front - 0.8) + Vector3.yAxis * 0.035), opening - 2)
	Kit.hazard(decor, CFrame.new(p(Factory.MachineOffset.X, halfZ + Factory.MachineOffset.Y - 3.5)
		+ Vector3.yAxis * 0.038), 7.6)
	Kit.plate(decor, CFrame.new(p(11.2, back + 0.9) + Vector3.yAxis * 19.0), "SLIME SORTING", 14)
	hall.Parent = root
end

function Environment.light()
	Lighting.ClockTime = 13.4
	Lighting.Brightness = 1.5
	Lighting.Ambient = Color3.fromRGB(120, 124, 130)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 155, 158)
	Lighting.ExposureCompensation = -0.12
	Lighting.GlobalShadows = true
end

return Environment

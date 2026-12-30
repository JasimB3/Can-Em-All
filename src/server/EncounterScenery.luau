--!strict
local Biomes = require(game:GetService("ReplicatedStorage").FactoryShared.BiomeCatalog)
local Art = require(script.Parent.EncounterArt)
local rgb = Color3.fromRGB
local cream = rgb(238, 233, 215)
local steel = rgb(74, 93, 116)
local dark = rgb(29, 37, 55)

local Scenery = {}
local titles = {
	factory = "SORTING ANNEX", frozen = "GLACIER RELAY", volcanic = "BASALT FOUNDRY",
	mutant = "BIOCONTAINMENT LAB", orbital = "ORBITAL ARRAY",
}
local roomNames: { [string]: { string } } = {
	factory = { "INTAKE", "SORTING", "PRESSURE TEST" },
	frozen = { "CRYO INTAKE", "GLACIER LOCK", "REFRIGERATION CORE" },
	volcanic = { "ORE INTAKE", "MOLTEN CHANNEL", "SMELTER CORE" },
	mutant = { "QUARANTINE", "CULTURE ARRAY", "RESEARCH VAULT" },
	orbital = { "DOCKING RING", "GRAVITY RELAY", "REACTOR CORE" },
}

local function sign(parent: Instance, text: string, frame: CFrame, accent: Color3): TextLabel
	local plate = Art.part(parent, "Sector sign", Vector3.new(22, 2.4, 0.42), frame, dark)
	local ui = Instance.new("SurfaceGui")
	ui.Face, ui.PixelsPerStud, ui.LightInfluence, ui.Parent = Enum.NormalId.Back, 36, 0.22, plate
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.Font, label.TextColor3, label.TextScaled = Enum.Font.GothamBold, accent:Lerp(cream, 0.42), true
	label.Text, label.Parent = text, ui
	return label
end

local function outpost(parent: Instance, biome: string, mount: CFrame, accent: Color3, side: number)
	local function part(name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?, material: Enum.Material?)
		return Art.part(parent, name, size, mount * offset, color, shape, material)
	end
	if biome == "frozen" or biome == "crystal" then
		part("Extraction skid", Vector3.new(11, 0.65, 5), CFrame.new(0, 0.32, 0), steel)
		for index = 1, 5 do
			local height = 3 + (index * 7 % 5) * 0.8
			local x = (index - 3) * 1.8
			part("Mineral shard", Vector3.new(1.5, height, 1.5),
				CFrame.new(x, height / 2 + 0.35, (index % 2 - 0.5) * 2) * CFrame.Angles(0.16, index * 0.69, -x * 0.068),
				accent:Lerp(cream, index % 3 * 0.19), nil, Enum.Material.Glass)
		end
		part("Cryo hazard lamp", Vector3.new(9.4, 0.16, 0.24), CFrame.new(0, 0.65, 2.5), accent, nil, Enum.Material.Neon)
	elseif biome == "mutant" then
		part("Tank deck", Vector3.new(11, 0.63, 5), CFrame.new(0, 0.31, 0), steel)
		for index = -1, 1 do
			local x = index * 3.35
			local height = if index == 0 then 6.3 else 4.6
			Art.drum(parent, "Culture glass", mount * CFrame.new(x, height / 2 + 0.65, 0), 2.8, height, accent, Enum.Material.Glass).Transparency = 0.35
			Art.drum(parent, "Culture fluid", mount * CFrame.new(x, height * 0.29 + 0.65, 0), 2.42, height * 0.58, accent:Lerp(dark, 0.24))
			for _, y in { 0.77, height + 0.58 } do
				Art.drum(parent, "Reinforced collar", mount * CFrame.new(x, y, 0), 3.12, 0.57, dark, Enum.Material.Metal)
			end
			for _, post in { -1, 1 } do
				part("Tank strut", Vector3.new(0.16, height - 0.35, 0.20), CFrame.new(x + post * 1.35, height / 2 + 0.6, 0.68), steel)
			end
		end
	elseif biome == "volcanic" then
		part("Furnace plinth", Vector3.new(12, 0.7, 5), CFrame.new(0, 0.35, 0), steel)
		for index = -1, 1 do
			local x = index * 3.85
			local height = 4.3 + (1 - math.abs(index)) * 2.6
			Art.drum(parent, "Smelter vessel", mount * CFrame.new(x, height / 2 + 0.7, 0), 3.5, height, dark, Enum.Material.Metal)
			for _, y in { 1.25, height - 0.15 } do
				Art.drum(parent, "Smelter flange", mount * CFrame.new(x, y, 0), 3.85, 0.4, steel)
			end
			for slat = -1, 1 do
				part("Furnace slit", Vector3.new(0.22, height * 0.45, 0.22), CFrame.new(x + slat * 0.53, height / 2 + 0.65, 1.73), accent, nil, Enum.Material.Neon)
			end
		end
	elseif biome == "orbital" then
		part("Gimbal pedestal", Vector3.new(11, 0.7, 5), CFrame.new(0, 0.35, 0), steel)
		local gimbal = mount * CFrame.new(0, 4.8, 0) * CFrame.Angles(0, side * 0.22, 0)
		for i = 1, 12 do
			local a, b = i * math.pi / 6, (i + 1) * math.pi / 6
			local p = gimbal * Vector3.new(math.sin(a) * 3.95, math.cos(a) * 3.95, 0)
			local q = gimbal * Vector3.new(math.sin(b) * 3.95, math.cos(b) * 3.95, 0)
			Art.bar(parent, "Transponder rim", p, q, 0.42, if i % 3 == 0 then accent else steel)
		end
		for index = -1, 1 do
			part("Field coil", Vector3.new(1.9, 2.8, 1.5), CFrame.new(index * 1.6, 4.65, 0) * CFrame.Angles(0, 0, index * 0.3), accent,
				Enum.PartType.Ball, if index == 0 then Enum.Material.Neon else Enum.Material.Glass)
		end
	else
		part("Sorter base", Vector3.new(12, 0.7, 5), CFrame.new(0, 0.35, 0), steel)
		for index = -1, 1 do
			local x = index * 3.6
			part("Sorting hopper", Vector3.new(3.25, 3.1, 3.25), CFrame.new(x, 2.7, 0), index == 0 and accent or dark)
			part("Hopper foot", Vector3.new(2.22, 1.18, 2.6), CFrame.new(x, 1.22, 0), steel)
			part("Inspection opening", Vector3.new(2.42, 0.9, 0.23), CFrame.new(x, 3.11, 1.65), dark)
			part("Ready light", Vector3.new(1.7, 0.16, 0.22), CFrame.new(x, 2.3, 1.68), cream, nil, Enum.Material.Neon)
			part("Hopper rim", Vector3.new(3.6, 0.36, 3.48), CFrame.new(x, 4.25, 0), steel)
		end
	end
end

function Scenery.build(parent: Folder, center: Vector3, halfX: number, halfZ: number, biome: string, bossName: string?, accentOverride: Color3?, themeOverride: string?): TextLabel
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Encounter Scenery", parent
	local theme = themeOverride or biome
	local base = Biomes.ById[biome] or Biomes.ById.factory
	local accent = accentOverride or base.accent
	local frame = CFrame.new(center)
	for x = -2, 2 do
		for z = -2, 2 do
			local tint = base.floor:Lerp(if (x + z) % 2 == 0 then base.frame else cream, 0.11)
			Art.part(folder, "Walkable deck finish", Vector3.new(halfX * 0.4 - 0.11, 0.028, halfZ * 0.4 - 0.11),
				frame * CFrame.new(x * halfX * 0.4, 0.005, z * halfZ * 0.4), tint)
		end
	end
	for i = 1, 24 do
		local a, b = i * math.pi / 12, (i + 1) * math.pi / 12
		local function radial(angle: number): Vector3
			return center + Vector3.new(math.sin(angle) * 11.5, 0.026, math.cos(angle) * 11.5)
		end
		Art.bar(folder, "Loading circle inset", radial(a), radial(b), 0.14, base.frame:Lerp(base.floor, 0.45), 0.012)
	end
	for _, side in { -1, 1 } do
		local row = frame * CFrame.Angles(0, side * -math.pi / 2, 0) * CFrame.new(0, 0, -halfX - 4.3)
		Art.part(folder, "Exterior service deck", Vector3.new(halfZ * 2 + 12, 0.7, 7), row * CFrame.new(0, -0.35, 0), base.frame)
		for _, station in { -1, 1 } do
			outpost(folder, theme, row * CFrame.new(station * halfZ * 0.52, 0, 0), accent, side)
		end
		local sill = frame * CFrame.new(0, 0, side * (halfZ + 0.57))
		Art.part(folder, "Perimeter rail cap", Vector3.new(halfX * 2, 0.25, 0.65), sill * CFrame.new(0, 3.62, 0), base.frame)
		for _, post in { -2, -1, 1, 2 } do
			local mount = sill * CFrame.new(post * halfX * 0.43, 0, 0)
			Art.part(folder, "Bulkhead pilaster", Vector3.new(1.05, 8.4, 1.95), mount * CFrame.new(0, 4.2, 0), base.frame)
			Art.part(folder, "Bulkhead strip light", Vector3.new(0.27, 3.6, 0.15), mount * CFrame.new(0, 5.6, -side * 1.03), accent, nil, Enum.Material.Neon)
		end
	end
	-- A rear backdrop gives the rooms a distinct skyline from the entry point.
	local rear = frame * CFrame.new(0, 0, -halfZ - 7)
	if theme == "orbital" then
		for side = -1, 1, 2 do
			local p = rear * CFrame.new(side * halfX * 0.73, 0, 0) * CFrame.Angles(0, side * 0.22, 0)
			for row = 1, 3 do
				Art.part(folder, "Solar array", Vector3.new(7.2, 2.45, 0.38), p * CFrame.new(0, row * 2.8 + 4, 0), rgb(59, 88, 148), nil, Enum.Material.Glass)
				Art.part(folder, "Solar busbar", Vector3.new(7.5, 0.15, 0.45), p * CFrame.new(0, row * 2.8 + 4, 0.16), accent)
			end
			Art.part(folder, "Array spine", Vector3.new(0.62, 12.5, 0.66), p * CFrame.new(0, 6.3, -0.32), steel)
		end
	elseif theme == "volcanic" then
		for _, side in { -1, 1 } do
			local stack = rear * CFrame.new(side * halfX * 0.68, 0, 0)
			Art.drum(folder, "Smelter stack", stack * CFrame.new(0, 6.5, 0), 4.4, 13, dark, Enum.Material.Metal)
			for _, y in { 6.4, 11.4, 13.2 } do
				Art.drum(folder, "Stack cooling band", stack * CFrame.new(0, y, 0), 4.8, 0.62, accent)
			end
			Art.part(folder, "Heat exchanger", Vector3.new(7.2, 2.7, 2), stack * CFrame.new(0, 8.8, -0.18), steel, nil, Enum.Material.Metal)
		end
	elseif theme == "frozen" or theme == "crystal" then
		for _, side in { -1, 1 } do
			for index = 1, 4 do
				local h = 5.1 + (index * 3 % 4) * 1.9
				local shard = rear * CFrame.new(side * (halfX * 0.49 + index * 2.2), h / 2, index % 2 - 1)
				Art.part(folder, "Glacial outcrop", Vector3.new(3.1, h, 4.4), shard * CFrame.Angles(0.18, index, side * 0.22),
					base.frame:Lerp(accent, 0.48 + index * 0.05), nil, Enum.Material.Glass)
			end
		end
	else
		for _, side in { -1, 1 } do
			local panel = rear * CFrame.new(side * halfX * 0.69, 8.1, 0)
			Art.part(folder, "Screening tower", Vector3.new(10, 9.4, 3), panel, base.frame, nil, Enum.Material.Metal)
			for grille = 0, 4 do
				Art.part(folder, "Tower ventilation slot", Vector3.new(7.75, 0.27, 0.25), panel * CFrame.new(0, 1.6 - grille * 0.66, 1.55), dark)
			end
			Art.part(folder, "Tower status glass", Vector3.new(7, 0.52, 0.32), panel * CFrame.new(0, 2.9, 1.6), accent, nil, Enum.Material.Neon)
		end
	end
	local far = frame * CFrame.new(0, 0, -halfZ - 3)
	Art.part(folder, "Control gallery fascia", Vector3.new(27, 8.8, 2.4), far * CFrame.new(0, 4.4, 0), base.frame)
	Art.part(folder, "Control gallery inset", Vector3.new(22, 2.3, 0.36), far * CFrame.new(0, 4.37, 1.22), steel)
	for i = -2, 2 do
		Art.part(folder, "Gallery window", Vector3.new(3.6, 1.46, 0.16), far * CFrame.new(i * 4.24, 4.4, 1.46), accent:Lerp(dark, 0.45), nil, Enum.Material.Glass)
	end
	return sign(folder, bossName or titles[biome], far * CFrame.new(0, 7.05, 1.46), accent)
end

function Scenery.gate(parent: Folder, facility: Biomes.Facility): Model
	local gate = Instance.new("Model")
	gate.Name = "Expedition Beacon"
	for _, side in { -1, 1 } do
		Art.part(gate, "Checkpoint column", Vector3.new(0.82, 5.7, 1.1), CFrame.new(side * 3.54, -0.02, 0), facility.frame)
		Art.part(gate, "Checkpoint light", Vector3.new(0.26, 4.2, 0.14), CFrame.new(side * 3.54, 0.05, 0.6), facility.accent, nil, Enum.Material.Neon)
		Art.part(gate, "Checkpoint boot", Vector3.new(1.25, 0.42, 1.4), CFrame.new(side * 3.54, -2.3, 0), steel)
	end
	Art.part(gate, "Checkpoint bridge", Vector3.new(7.94, 0.7, 1.1), CFrame.new(0, 2.57, 0), facility.frame)
	local label = sign(gate, "CHECKPOINT", CFrame.new(0, 2.62, 0.63), facility.accent)
	label.Name = "BeaconCaption"
	local plate = label.Parent and label.Parent.Parent
	if plate and plate:IsA("Part") then plate.Size = Vector3.new(5.8, 0.7, 0.18) end
	gate.WorldPivot = CFrame.identity
	-- Keep the beacon built so a room change only moves and re-enables it.
	gate.Parent = parent
	return gate
end

function Scenery.placeGate(gate: Model, point: Vector3, enabled: boolean, extraction: boolean)
	gate:PivotTo(CFrame.new(point + (if enabled then Vector3.zero else -Vector3.yAxis * 30)))
	local label = gate:FindFirstChild("BeaconCaption", true)
	if label and label:IsA("TextLabel") then label.Text = if extraction then "EXTRACTION" else "CHECKPOINT" end
end

function Scenery.checkpoint(label: TextLabel, biome: string, index: number, objective: string)
	local rooms = roomNames[biome] or roomNames.factory
	label.Text = string.format("%02d  %s  /  %s", index, rooms[(index - 1) % #rooms + 1], string.upper(objective))
end

return Scenery

--!strict
local Art = require(script.Parent.EncounterArt)
local Sources = require(script.Parent.SourcedVisuals)
local rgb = Color3.fromRGB
local ink = rgb(31, 36, 51)
local white = rgb(242, 245, 239)
local gold = rgb(255, 189, 53)

local accessories: { [string]: { string | Color3 } } = {
	common = { "crest", rgb(141, 230, 91) }, fast = { "fins", rgb(112, 235, 255) },
	heavy = { "shell", rgb(73, 49, 127) }, rare = { "angel", rgb(255, 213, 95) },
	giant = { "brow", rgb(114, 58, 45) }, golden = { "crown", gold },
	frozen_1 = { "crest", white }, frozen_2 = { "spike", rgb(155, 246, 255) },
	frozen_3 = { "mask", rgb(151, 199, 227) }, frozen_4 = { "shell", rgb(66, 131, 187) },
	frozen_5 = { "spires", rgb(173, 242, 255) },
	volcanic_1 = { "crest", rgb(255, 203, 86) }, volcanic_2 = { "fins", rgb(241, 100, 57) },
	volcanic_3 = { "vents", rgb(255, 171, 45) }, volcanic_4 = { "shell", rgb(67, 55, 63) },
	volcanic_5 = { "horns", rgb(255, 123, 45) },
	mutant_1 = { "buds", rgb(192, 255, 99) }, mutant_2 = { "fins", rgb(214, 145, 255) },
	mutant_3 = { "mask", rgb(109, 81, 152) }, mutant_4 = { "medic", rgb(253, 156, 192) },
	mutant_5 = { "horns", rgb(136, 219, 73) },
	orbital_1 = { "orbit", rgb(141, 241, 249) }, orbital_2 = { "fins", rgb(182, 182, 255) },
	orbital_3 = { "spike", rgb(247, 148, 255) }, orbital_4 = { "mask", rgb(93, 95, 175) },
	orbital_5 = { "orbit", rgb(208, 148, 255) },
}
local bosses: { [string]: { string | Color3 } } = {
	slimeking = { "crown", gold }, crystal = { "spires", rgb(246, 159, 255) },
	toxic = { "vats", rgb(211, 255, 82) }, golden = { "halo", gold },
	frozen = { "glacier", rgb(164, 246, 255) }, magma = { "forge", rgb(255, 137, 32) },
	mutant = { "bloom", rgb(205, 127, 250) }, cosmic = { "leviathan", rgb(150, 179, 255) },
}

local CreatureArt = {}

local function weld(parent: BasePart, part: BasePart)
	part.Anchored, part.Massless = false, true
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1, joint.Parent = parent, part, part
end

function CreatureArt.mount(root: Part, id: string, color: Color3, shiny: boolean, bossId: string?, guardian: boolean?)
	local style = if bossId then bosses[bossId] else accessories[id]
	local kind, accent = style[1] :: string, style[2] :: Color3
	local imported = if bossId then Sources.attach("Boss_" .. bossId, root, root.Size, CFrame.identity, color, Enum.Material.SmoothPlastic, true)
		else Sources.attach("SourcedCreature", root, root.Size, CFrame.Angles(0, math.pi / 2, 0),
			color, if shiny then Enum.Material.Metal else Enum.Material.SmoothPlastic)
	local body: BasePart
	local scale = root.Size
	root.Transparency = 1
	if imported then
		body = imported
		-- The player's original starter models already have finished silhouettes.
		if bossId or imported:GetAttribute("CustomCreatureArt") then return end
	else
		local silhouette = if kind == "shell" or kind == "brow" then Vector3.new(1, 0.91, 1)
			elseif kind == "fins" then Vector3.new(0.90, 0.95, 1)
			elseif kind == "spires" or kind == "vats" then Vector3.new(0.94, 1, 0.92) else Vector3.one
		local size = scale * silhouette
		body = Art.part(root, "SourcedCreature", size, root.CFrame * CFrame.new(0, (size.Y - scale.Y) * 0.5, 0),
			color, Enum.PartType.Ball,
			if shiny then Enum.Material.Metal else Enum.Material.SmoothPlastic)
		weld(root, body)
	end

	local function detail(name: string, size: Vector3, offset: Vector3, tint: Color3, shape: Enum.PartType?, tilt: CFrame?, material: Enum.Material?)
		local item = Art.part(body, name, size * scale, root.CFrame * CFrame.new(offset * scale) * (tilt or CFrame.identity), tint, shape, material)
		item:SetAttribute("SlimeDetail", true)
		weld(body, item)
		return item
	end
	local function gem(size: Vector3, offset: Vector3, tint: Color3, roll: number?)
		return detail("Faceted crystal", size, offset, tint, nil, CFrame.Angles(0, math.pi / 4, roll or math.pi / 5), Enum.Material.Glass)
	end
	if not imported then
		for _, side in { -1, 1 } do
			detail("SlimeEye", Vector3.new(0.18, 0.23, 0.10), Vector3.new(side * 0.186, 0.081, -0.445), ink, Enum.PartType.Ball)
			detail("Eye shine", Vector3.new(0.054, 0.06, 0.026), Vector3.new(side * 0.186 - 0.028, 0.117, -0.493), white, Enum.PartType.Ball)
		end
	end
	if kind == "crest" then
		detail("Jelly crest", Vector3.new(0.27, 0.21, 0.31), Vector3.new(0, 0.41, 0.05), accent, Enum.PartType.Ball, CFrame.Angles(-0.37, 0, 0))
	elseif kind == "shell" or kind == "mask" then
		for _, side in { -1, 1 } do
			detail("Shoulder plate", Vector3.new(0.27, 0.32, 0.53), Vector3.new(side * 0.39, 0.10, 0.04), accent, nil, CFrame.Angles(0, side * 0.20, -side * 0.42))
		end
	elseif kind == "angel" or kind == "fins" then
		for _, side in { -1, 1 } do
			detail("Swept fin", Vector3.new(0.34, 0.36, 0.13), Vector3.new(side * 0.44, 0.12, 0.11), if kind == "angel" then white else accent,
				Enum.PartType.Ball, CFrame.Angles(0, 0, -side * 0.7))
		end
		if kind == "angel" then gem(Vector3.one * 0.19, Vector3.new(0, 0.59, 0), accent) end
	elseif kind == "spike" or kind == "spires" or kind == "glacier" then
		local count = if kind == "spike" then 1 elseif bossId then 5 else 3
		for i = 1, count do
			local spread = i - (count + 1) / 2
			gem(Vector3.new(0.13, 0.36 - math.abs(spread) * 0.05, 0.15),
				Vector3.new(spread * 0.15, 0.44 - math.abs(spread) * 0.07, 0.1), accent, -spread * 0.34)
		end
	elseif kind == "orbit" or kind == "leviathan" then
		local count = if bossId then 12 else 6
		local ring = CFrame.Angles(0.26, 0, 0.35)
		for i = 1, count do
			local a, b = i * math.pi * 2 / count, (i + 1) * math.pi * 2 / count
			local function radial(angle: number): Vector3
				return ring * Vector3.new(0.61 * math.cos(angle), 0.05, 0.57 * math.sin(angle))
			end
			local from, to = radial(a), radial(b)
			local delta = to - from
			detail("Orbital ribbon", Vector3.new(0.037, 0.045, delta.Magnitude), (from + to) * 0.5,
				accent:Lerp(white, (i % 3) * 0.2), nil, CFrame.lookAlong(Vector3.zero, delta), Enum.Material.Neon)
		end
		if bossId then
			for _, side in { -1, 1 } do
				gem(Vector3.one * 0.16, Vector3.new(side * 0.62, side * 0.16, 0.04), accent)
			end
		end
	elseif kind == "crown" or kind == "halo" then
		detail("Crown circlet", Vector3.new(0.11, 0.48, 0.48), Vector3.new(0, 0.46, 0), accent, Enum.PartType.Cylinder,
			CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Metal)
		for i = 1, if bossId then 7 else 3 do
			local angle = i * math.pi * 2 / (if bossId then 7 else 3)
			gem(Vector3.new(0.08, 0.13, 0.08), Vector3.new(math.cos(angle) * 0.20, 0.56, math.sin(angle) * 0.20), if kind == "halo" then white else accent)
		end
	else
		-- Rounded side pods distinguish organic growths, vents and orbital lobes.
		local hardware = kind == "vats" or kind == "forge"
		for _, side in { -1, 1 } do
			local tilt = CFrame.Angles(0, 0, side * 0.27)
			detail(kind, Vector3.new(0.27, if bossId then 0.55 else 0.29, 0.22),
				Vector3.new(side * 0.41, if kind == "brow" then 0.19 else 0.28, 0.08),
				accent, Enum.PartType.Ball, tilt, if hardware then Enum.Material.Neon else Enum.Material.SmoothPlastic)
			if bossId or kind == "vents" or kind == "medic" or kind == "orbit" then
				gem(Vector3.one * (if bossId then 0.18 else 0.13), Vector3.new(side * 0.54, 0.11, -0.13), white)
			end
		end
	end

	if bossId or guardian then
		local palette = accent:Lerp(ink, 0.69)
		for _, side in { -1, 1 } do
			local tilt = CFrame.Angles(0, side * 0.22, -side * 0.28)
			detail("Armored pauldron", Vector3.new(0.25, 0.27, 0.45), Vector3.new(side * 0.45, 0.04, -0.03), palette, nil, tilt, Enum.Material.Metal)
			detail("Pauldron inlay", Vector3.new(0.115, 0.12, 0.09), Vector3.new(side * 0.45, 0.08, -0.26), accent, Enum.PartType.Ball, tilt)
		end
		detail("Chest shield", Vector3.new(0.23, 0.22, 0.085), Vector3.new(0, -0.16, -0.454), palette, nil, CFrame.Angles(0, 0, math.pi / 4))
		gem(Vector3.one * 0.088, Vector3.new(0, -0.16, -0.50), accent)
	end
end

return CreatureArt

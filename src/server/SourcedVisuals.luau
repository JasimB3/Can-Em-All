--!strict

local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local VacuumConfig = require(game:GetService("ReplicatedStorage").FactoryShared.VacuumConfig)
local Presentation = require(game:GetService("ReplicatedStorage").FactoryShared.PresentationAssets)
local Product = require(game:GetService("ReplicatedStorage").FactoryShared.ProductVariants)
local SourcedVisuals = {}
local reported: { [string]: boolean } = {}
local creatureTemplates: { [string]: string } = {
	common = "SlimeCommon", fast = "SlimeFast", heavy = "SlimeHeavy", rare = "SlimeRare",
}
local recoloredTools: { [string]: string } = {
	SourcedMachineGun = "SourcedMachineGunRecolor",
	SourcedRocketLauncher = "SourcedRocketLauncherRecolor",
	SourcedLaserCannon = "SourcedLaserCannonRecolor",
	SourcedHandVacuum = "SourcedHandVacuumRecolor",
}

local function report(name: string, problem: string?)
	if not RunService:IsStudio() or reported[name] then return end
	reported[name] = true
	if problem then
		warn("[SourcedVisuals] " .. name .. ": " .. problem .. " Using placeholder.")
	else
		print("[SourcedVisuals] Loaded " .. name)
	end
end

local function findMesh(name: string): (MeshPart?, string?)
	local folder = ServerStorage:FindFirstChild("ManualAssets")
	if not folder then return nil, "ServerStorage.ManualAssets is missing." end

	local template = folder:FindFirstChild(name) or folder:FindFirstChild(name .. ".fbx")
	if not template then return nil, "Import this asset into ServerStorage.ManualAssets." end
	local mesh: MeshPart? = nil
	if template:IsA("MeshPart") then
		mesh = template
	elseif template:IsA("Model") or template:IsA("Folder") then
		for _, child in template:GetDescendants() do
			if child:IsA("MeshPart") then
				if mesh then return nil, "The imported wrapper contains multiple MeshParts. Expected one." end
				mesh = child
			end
		end
	end
	if not mesh then return nil, "Expected a MeshPart or an imported model containing one MeshPart." end
	if not mesh.Archivable then return nil, "Enable Archivable on the MeshPart." end
	if mesh.MeshId == "" then return nil, "The MeshPart has no mesh asset ID." end
	return mesh, nil
end

local function weldTo(root: BasePart, visual: BasePart)
	visual.Anchored = false
	visual.Massless = true
	visual.CanCollide = false
	visual.CanTouch = false
	visual.CanQuery = false
	visual.CastShadow = false

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = visual
	weld.Parent = visual
	visual.Parent = root
end

function SourcedVisuals.attach(name: string, root: BasePart, size: Vector3, offset: CFrame,
	color: Color3, material: Enum.Material, preservePaint: boolean?): MeshPart?
	local variant = root:GetAttribute("Variant")
	local customName = if name == "SourcedCreature" and typeof(variant) == "string" then creatureTemplates[variant] else nil
	local custom = if customName then findMesh(customName) else nil
	local template, problem = custom, nil :: string?
	if not template then template, problem = findMesh(name) end
	if custom then
		preservePaint = true
		local fit = size / custom.Size
		size = custom.Size * math.min(fit.X, fit.Y, fit.Z)
		offset *= CFrame.new(0, -(root.Size.Y - size.Y) / 2, 0)
	end
	if not template then
		report(name, problem)
		return nil
	end

	local visual = template:Clone()
	visual.Name = name
	if custom then visual:SetAttribute("CustomCreatureArt", true) end
	local surface: SurfaceAppearance? = nil
	for _, child in visual:GetChildren() do
		if child:IsA("Attachment") and child.Name == "MuzzleReference" then
			-- An author can calibrate an imported variant without moving its mesh or grip.
			child:ClearAllChildren()
			child.Position *= size / template.Size
		elseif (preservePaint or name == "SourcedCreature") and child:IsA("SurfaceAppearance")
			and child.ColorMapContent ~= Content.none and not surface then
			child:ClearAllChildren()
			child.Color = if preservePaint then Color3.new(1, 1, 1) else color
			surface = child
		else
			child:Destroy()
		end
	end
	if not surface then
		if custom or string.match(name, "^Boss_") then
			-- Keep the imported texture on the authored creature.
		elseif preservePaint then
			local palette = if string.match(name, "^SlimeSoda") then name .. "Label"
				elseif string.match(name, "Recolor$") then "RecoloredToolPalette" else "ToolPalette"
			visual.TextureID = Presentation.id(palette) or visual.TextureID
		else
			visual.TextureID = ""
		end
	end
	visual.Size = size
	visual.CFrame = root.CFrame * offset
	visual.Color = if surface or (preservePaint and visual.TextureID ~= "") then Color3.new(1, 1, 1) else color
	visual.Material = material
	visual.Transparency = 0
	weldTo(root, visual)
	if name == "SourcedCreature" and not surface and not custom then
		-- The legacy TextureID atlas can override the category tint. Replace its
		-- dark face markings at their measured mesh coordinates in this case.
		for _, side in { -1, 1 } do
			local eye = Instance.new("Part")
			eye.Name = "SlimeEye"
			eye.Shape = Enum.PartType.Ball
			eye.Size = size * Vector3.new(0.245, 0.325, 0.25)
			eye.CFrame = visual.CFrame * CFrame.new(size * Vector3.new(0.175, 0.265, side * 0.215))
			eye.Color = Color3.fromRGB(19, 25, 32)
			eye.Material = Enum.Material.SmoothPlastic
			weldTo(visual, eye)
		end
	end
	report(if custom then customName :: string else name)
	return visual
end

local canTemplates: { [string]: string } = {
	common = "SlimeSodaCommon", fast = "SlimeSodaFast", heavy = "SlimeSodaHeavy",
	rare = "SlimeSodaRare", giant = "SlimeSodaGiant", golden = "SlimeSodaGolden",
}

function SourcedVisuals.attachCan(root: BasePart, offset: CFrame, variant: string?): MeshPart?
	local id = variant or "common"
	local label = canTemplates[Product.base(id)]
	local mesh = if label and findMesh(label) then SourcedVisuals.attach(label, root, root.Size, offset, root.Color, Enum.Material.Metal, true)
		else SourcedVisuals.attach("SourcedCan", root, root.Size, offset, root.Color, Enum.Material.Metal)
	if Product.isShiny(id) then
		local highlight = Instance.new("Highlight")
		highlight.Name, highlight.Adornee = "ShinyFinish", root
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.FillColor, highlight.FillTransparency = Color3.fromRGB(255, 214, 111), 0.8
		highlight.OutlineColor, highlight.OutlineTransparency = Color3.fromRGB(255, 239, 170), 0.34
		highlight.Parent = root
	end
	return mesh
end

function SourcedVisuals.attachTool(name: string, handle: BasePart, size: Vector3, offset: CFrame,
	color: Color3): MeshPart?
	local recolorName = recoloredTools[name]
	if recolorName and findMesh(recolorName) then
		return SourcedVisuals.attach(recolorName, handle, size, offset, color, Enum.Material.SmoothPlastic, true)
	end
	local paintedName = name .. "Painted"
	if findMesh(paintedName) then
		return SourcedVisuals.attach(paintedName, handle, size, offset, color, Enum.Material.SmoothPlastic, true)
	end
	return SourcedVisuals.attach(name, handle, size, offset, color, Enum.Material.SmoothPlastic)
end

function SourcedVisuals.replace(name: string, root: BasePart, material: Enum.Material)
	if SourcedVisuals.attach(name, root, root.Size, CFrame.identity, root.Color, material) then
		root.Transparency = 1
	end
end

function SourcedVisuals.installPetTemplate()
	local storage = game:GetService("ReplicatedStorage")
	if storage:FindFirstChild("FactoryPetBody") then return end
	local source = findMesh("SourcedCreature")
	if not source then return end
	local template = source:Clone()
	template:ClearAllChildren()
	template.Name, template.TextureID = "FactoryPetBody", ""
	template.LocalTransparencyModifier = 0
	template.Parent = storage
end

function SourcedVisuals.installVacuum()
	local tool = game:GetService("StarterPack"):FindFirstChild("Vacuum")
	local handle = tool and tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then return end
	local oldParts = handle:GetDescendants()
	local size = Vector3.new(0.75, 0.55, 1.70)
	local offset = VacuumConfig.NozzleOffset + Vector3.new(0, 0, size.Z / 2)
	if SourcedVisuals.attachTool("SourcedHandVacuum", handle, size, CFrame.new(offset),
		Color3.fromRGB(28, 166, 145)) then
		handle.Transparency = 1
		for _, part in oldParts do
			if part:IsA("BasePart") then part.Transparency = 1 end
		end
	end
end

return SourcedVisuals

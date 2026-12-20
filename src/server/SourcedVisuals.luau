--!strict

local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local VacuumConfig = require(game:GetService("ReplicatedStorage").FactoryShared.VacuumConfig)
local SourcedVisuals = {}
local reported: { [string]: boolean } = {}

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
	color: Color3, material: Enum.Material): MeshPart?
	local template, problem = findMesh(name)
	if not template then
		report(name, problem)
		return nil
	end

	local visual = template:Clone()
	visual.Name = name
	local surface: SurfaceAppearance? = nil
	for _, child in visual:GetChildren() do
		if name == "SourcedCreature" and child:IsA("SurfaceAppearance")
			and child.ColorMapContent ~= Content.none and not surface then
			child:ClearAllChildren()
			child.Color = color
			surface = child
		else
			child:Destroy()
		end
	end
	if not surface then visual.TextureID = "" end
	visual.Size = size
	visual.CFrame = root.CFrame * offset
	visual.Color = if surface then Color3.new(1, 1, 1) else color
	visual.Material = material
	visual.Transparency = 0
	weldTo(root, visual)
	if name == "SourcedCreature" and not surface then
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
	report(name)
	return visual
end

function SourcedVisuals.replace(name: string, root: BasePart, material: Enum.Material)
	if SourcedVisuals.attach(name, root, root.Size, CFrame.identity, root.Color, material) then
		root.Transparency = 1
	end
end

function SourcedVisuals.installVacuum()
	local tool = game:GetService("StarterPack"):FindFirstChild("Vacuum")
	local handle = tool and tool:FindFirstChild("Handle")
	if not handle or not handle:IsA("BasePart") then return end
	local oldParts = handle:GetDescendants()
	local size = Vector3.new(0.56, 0.40, 1.26)
	local offset = VacuumConfig.NozzleOffset + Vector3.new(0, 0, size.Z / 2)
	if SourcedVisuals.attach("SourcedHandVacuum", handle, size, CFrame.new(offset),
		Color3.fromRGB(28, 166, 145), Enum.Material.SmoothPlastic) then
		handle.Transparency = 1
		for _, part in oldParts do
			if part:IsA("BasePart") then part.Transparency = 1 end
		end
	end
end

return SourcedVisuals

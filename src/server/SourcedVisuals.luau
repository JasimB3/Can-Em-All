--!strict

local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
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

function SourcedVisuals.attach(name: string, root: BasePart, size: Vector3, offset: CFrame,
	color: Color3, material: Enum.Material): boolean
	local template, problem = findMesh(name)
	if not template then
		report(name, problem)
		return false
	end

	local visual = template:Clone()
	visual.Name = name
	for _, child in visual:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:ClearAllChildren()
		else
			child:Destroy()
		end
	end
	visual.Size = size
	visual.CFrame = root.CFrame * offset
	visual.Color = color
	visual.Material = material
	visual.Transparency = 0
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
	report(name)
	return true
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
	if SourcedVisuals.attach("SourcedHandVacuum", handle, Vector3.new(0.7, 0.5, 1.4),
		CFrame.new(0, 0.3, -0.15), Color3.fromRGB(51, 126, 142), Enum.Material.SmoothPlastic) then
		handle.Transparency = 1
		for _, part in oldParts do
			if part:IsA("BasePart") then part.Transparency = 1 end
		end
	end
end

return SourcedVisuals

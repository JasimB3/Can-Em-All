--!strict

local ServerStorage = game:GetService("ServerStorage")
local SourcedVisuals = {}

function SourcedVisuals.attach(name: string, root: BasePart, size: Vector3, offset: CFrame,
	color: Color3, material: Enum.Material): boolean
	local folder = ServerStorage:FindFirstChild("ManualAssets")
	local template = folder and folder:FindFirstChild(name)
	if not template or not template:IsA("MeshPart") or not template.Archivable then
		return false
	end

	local visual = template:Clone()
	visual:ClearAllChildren()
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

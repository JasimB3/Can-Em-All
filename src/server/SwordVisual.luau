--!strict
local ServerStorage = game:GetService("ServerStorage")
local StarterPack = game:GetService("StarterPack")

local SwordVisual = {}

function SwordVisual.install()
	local folder = ServerStorage:FindFirstChild("ManualAssets")
	local template = folder and folder:FindFirstChild("SwordVisual")
	local tool = StarterPack:FindFirstChild("Sword")
	local handle = tool and tool:FindFirstChild("Handle")
	if not template or not template:IsA("Model") or not tool or not tool:IsA("Tool")
		or not handle or not handle:IsA("BasePart") then
		warn("[SwordVisual] Import Sword.fbx as SwordVisual in ServerStorage.ManualAssets; keeping the existing sword.")
		return
	end
	local visual = template:Clone()
	if not visual then warn("[SwordVisual] The imported model must be Archivable."); return end
	local _, bounds = visual:GetBoundingBox()
	local length = math.max(bounds.X, bounds.Y, bounds.Z)
	if length <= 0 then visual:Destroy(); warn("[SwordVisual] Imported model has no visible geometry."); return end
	visual:ScaleTo(visual:GetScale() * 3.5 / length)
	visual:PivotTo(handle.CFrame * CFrame.new(0, -0.35, 0))
	local count = 0
	for _, part in visual:GetDescendants() do
		if part:IsA("BasePart") then
			count += 1
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.Massless = false, false, false, false, true
			local lower = string.lower(part.Name)
			local grip = string.find(lower, "handle") or string.find(lower, "gripwrap")
			part.Color = if grip then Color3.fromRGB(25, 25, 28) else Color3.fromRGB(193, 199, 205)
			part.Material = if grip then Enum.Material.SmoothPlastic else Enum.Material.Metal
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = handle, part, part
		end
	end
	if count == 0 then visual:Destroy(); warn("[SwordVisual] Imported model contains no parts."); return end
	for _, part in handle:GetDescendants() do
		if part:IsA("BasePart") then part.Transparency = 1 end
	end
	handle.Transparency = 1
	visual.Name = "SwordVisual"
	visual.Parent = tool
end

return SwordVisual

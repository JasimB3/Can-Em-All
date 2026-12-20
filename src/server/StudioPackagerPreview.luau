--!strict

local ServerStorage = game:GetService("ServerStorage")

local Preview = {}
local warned = false

local function style(part: BasePart)
	local name = string.lower(part.Name)
	part.Material = Enum.Material.Metal
	if string.find(name, "hopper") or string.find(name, "chamber") or string.find(name, "throat") then
		part.Color = Color3.fromRGB(190, 69, 24)
	elseif string.find(name, "leg") or string.find(name, "brace") or string.find(name, "plate")
		or string.find(name, "rim") or string.find(name, "chute") or string.find(name, "mount") then
		part.Color = Color3.fromRGB(25, 102, 86)
	elseif string.find(name, "motor") or string.find(name, "roller") or string.find(name, "door")
		or string.find(name, "bolt") then
		part.Color = Color3.fromRGB(55, 60, 66)
	end
end

function Preview.attach(parent: Model, floor: Vector3): boolean
	if parent:FindFirstChild("CF05_Industrial_Processor_Hopper") then
		return false
	end
	local folder = ServerStorage:FindFirstChild("ManualAssets")
	local template = (folder and folder:FindFirstChild("CF05_Industrial_Processor_Hopper"))
		or ServerStorage:FindFirstChild("CF05_Industrial_Processor_Hopper")
	if not template or not template:IsA("Model") or not template.Archivable
		or not template:FindFirstChildWhichIsA("BasePart", true) then
		if not warned then
			warned = true
			warn("[CF05] Add CF05_Industrial_Processor_Hopper to ServerStorage.ManualAssets to enable the imported processor visual.")
		end
		return false
	end
	local visual = template:Clone()
	visual.Name = "CF05_Industrial_Processor_Hopper"
	for _, item in visual:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			if not item:IsA("MeshPart") or (item.TextureID == "" and not item:FindFirstChildOfClass("SurfaceAppearance")) then
				style(item)
			end
		end
	end
	-- Blender exports this asset with Z-up coordinates. Roblox gameplay uses
	-- Y-up, so rotate the imported assembly around X before placing its floor
	-- origin. This keeps the +X discharge direction aligned with the belt.
	visual:PivotTo(CFrame.new(floor) * CFrame.Angles(-math.pi / 2, 0, 0))
	visual.Parent = parent
	print("[CF05] Processor hopper visual attached to " .. parent:GetFullName())
	return true
end

return Preview

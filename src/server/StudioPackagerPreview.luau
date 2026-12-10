--!strict

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Preview = {}
local warned = false

function Preview.attach(parent: Model, floor: Vector3): boolean
	if not RunService:IsStudio() or parent:FindFirstChild("CF05_Industrial_Processor_Hopper") then
		return false
	end
	local folder = ServerStorage:FindFirstChild("ManualAssets")
	local template = (folder and folder:FindFirstChild("CF05_Industrial_Processor_Hopper"))
		or ServerStorage:FindFirstChild("CF05_Industrial_Processor_Hopper")
	if not template or not template:IsA("Model") then
		if not warned then
			warned = true
			warn("[CF05] Add CF05_Industrial_Processor_Hopper to ServerStorage.ManualAssets to enable the Studio processor visual.")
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
		end
	end
	visual:PivotTo(CFrame.new(floor))
	visual.Parent = parent
	print("[CF05] Processor hopper visual attached to " .. parent:GetFullName())
	return true
end

return Preview

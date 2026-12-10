-- Paste into Studio's SERVER Command Bar during Play. Keep this outside Rojo.
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

assert(RunService:IsStudio() and RunService:IsServer() and RunService:IsRunning(), "Run from the Studio server Command Bar during Play")
local manualAssets = ServerStorage:FindFirstChild("ManualAssets")
local template = (manualAssets and manualAssets:FindFirstChild("CF04_Conveyor"))
	or ServerStorage:FindFirstChild("CF04_Conveyor")
assert(template and template:IsA("Model"), "Place the model at ServerStorage.ManualAssets.CF04_Conveyor")
local factories = Workspace:FindFirstChild("Factories")
assert(factories, "Wait until your factory has loaded")

local beltName = "Moving_Belt_Rubber"
local overlayName = "CF04_VisualPreview"

local function fitPreview(placeholder: BasePart, visual: Model)
	local belt = visual:FindFirstChild(beltName, true)
	assert(belt and belt:IsA("MeshPart"), "Expected the separate Moving_Belt_Rubber MeshPart")
	assert(belt.Size.X > belt.Size.Z and belt.Size.Z > belt.Size.Y,
		"Reimport with World Forward = Front and World Up = Top. Belt length must be X and height Y.")

	local reference = belt.CFrame
	local floorY = math.huge
	local components = {}
	for _, item in visual:GetDescendants() do
		if item:IsA("MeshPart") then
			local fromBelt = reference:ToObjectSpace(item.CFrame)
			assert(fromBelt.XVector.X > 0.999 and fromBelt.YVector.Y > 0.999 and fromBelt.ZVector.Z > 0.999,
				"Imported parts must share the belt's axis orientation")
			floorY = math.min(floorY, fromBelt.Position.Y - item.Size.Y / 2)
			table.insert(components, { part = item, fromBelt = fromBelt, pivot = item.PivotOffset })
		end
	end
	assert(#components == 16, "Expected 16 separate MeshParts. Turn Merge Meshes off and reimport.")

	local deckY = belt.Size.Y / 2
	local scale = Vector3.new(
		placeholder.Size.X / belt.Size.X,
		placeholder.Size.Y / (deckY - floorY),
		placeholder.Size.Z / belt.Size.Z
	)
	local target = placeholder.CFrame * CFrame.new(0, placeholder.Size.Y / 2 - deckY * scale.Y, 0)

	for _, entry in components do
		local part = entry.part
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Size *= scale
		part.CFrame = target * CFrame.new(entry.fromBelt.Position * scale) * entry.fromBelt.Rotation
		part.PivotOffset = CFrame.new(entry.pivot.Position * scale) * entry.pivot.Rotation
	end

	visual.PrimaryPart = nil
	visual.WorldPivot = placeholder.CFrame * CFrame.new(0, -placeholder.Size.Y / 2, 0)
	visual.Name = overlayName
end

local count = 0
for _, item in factories:GetDescendants() do
	local line = item.Parent
	if item:IsA("BasePart") and item.Name == "Conveyor" and line and line:IsA("Model")
		and (line.Name == "ProcessingLine" or line.Name == "AutomaticProcessingLine")
		and not item:FindFirstChild(overlayName) then
		local visual = template:Clone()
		fitPreview(item, visual)
		visual.Parent = item
		item.Transparency = 1
		count += 1
	end
end

print(string.format("CF04 Studio preview attached to %d conveyor(s). Stop Play to discard the preview.", count))

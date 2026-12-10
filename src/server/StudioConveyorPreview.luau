--!strict

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Preview = {}
local warnedMissing = false
local beltName = "Moving_Belt_Rubber"
local overlayName = "CF04_VisualPreview"

local function fitPreview(placeholder: BasePart, visual: Model)
	local belt = visual:FindFirstChild(beltName, true)
	assert(belt and belt:IsA("MeshPart"), "Expected the separate Moving_Belt_Rubber MeshPart")
	assert(belt.Size.X > belt.Size.Z and belt.Size.Z > belt.Size.Y,
		"Reimport with World Forward = Front and World Up = Top. Belt length must be X and height Y.")

	local reference = belt.CFrame
	local floorY = math.huge
	local components: { { part: MeshPart, fromBelt: CFrame, pivot: CFrame } } = {}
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


function Preview.attach(placeholder: BasePart): boolean
	if not RunService:IsStudio() or placeholder:FindFirstChild(overlayName) then
		return false
	end

	local folder = ServerStorage:FindFirstChild("ManualAssets")
	local template = (folder and folder:FindFirstChild("CF04_Conveyor"))
		or ServerStorage:FindFirstChild("CF04_Conveyor")
	if not template or not template:IsA("Model") then
		if not warnedMissing then
			warnedMissing = true
			warn("[CF04] Add the CF04_Conveyor model to ServerStorage.ManualAssets to enable the Studio preview.")
		end
		return false
	end

	local visual = template:Clone()
	if not visual then
		warn("[CF04] Enable Archivable on the CF04_Conveyor model.")
		return false
	end
	local ok, problem = pcall(fitPreview, placeholder, visual)
	if not ok then
		visual:Destroy()
		warn("[CF04] Could not fit the conveyor preview: " .. tostring(problem))
		return false
	end

	visual.Parent = placeholder
	placeholder.Transparency = 1
	print("[CF04] Studio preview attached to " .. placeholder:GetFullName())
	return true
end

return Preview

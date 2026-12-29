--!strict
local Patterns = require(script.Parent.CombatPatterns)
local Effects = {}

function Effects.create(parent: Instance, id: string, zone: Patterns.Zone, color: Color3): Model
	local cue = Instance.new("Model")
	cue.Name = id
	local templateRoot = game:GetService("ServerStorage"):FindFirstChild("CombatVisuals")
	local template = templateRoot and (templateRoot:FindFirstChild(id) or templateRoot:FindFirstChild(zone.shape))
	local count = if zone.shape == "ring" then 24 elseif zone.shape == "star" and not template then 5 else 1
	for _ = 1, count do
		local piece = if template and template:IsA("BasePart") then template:Clone() else Instance.new("Part")
		piece.Name = "Indicator"
		if template then
			piece:SetAttribute("CustomShape", true)
			for _, child in piece:GetDescendants() do
				if child:IsA("LuaSourceContainer") then child:Destroy() end
			end
		end
		piece.Anchored, piece.CanCollide, piece.CanTouch, piece.CanQuery, piece.CastShadow = true, false, false, false, false
		piece.Material, piece.Color = Enum.Material.Neon, color
		if not template or not piece:FindFirstChild("EffectOrigin") then
			local attachment = Instance.new("Attachment")
			attachment.Name, attachment.Parent = "EffectOrigin", piece
		end
		piece.Parent = cue
	end
	cue.Parent = parent
	return cue
end

function Effects.pose(cue: Model, zone: Patterns.Zone, age: number, active: boolean, color: Color3)
	local p, angle, size = Patterns.pose(zone, age)
	for i, child in cue:GetChildren() do
		if not child:IsA("BasePart") then continue end
		child.Transparency = if active then 0.23 else 0.60
		child.Color = if active then color:Lerp(Color3.new(1, 1, 1), 0.30) else color
		if zone.shape == "ring" then
			local theta = (i - 1) * math.pi / 12
			local normal = Vector3.new(math.cos(theta), 0, math.sin(theta))
			child.Size = Vector3.new(math.max(0.25, size * 0.263), 0.08, zone.b * 2)
			child.CFrame = CFrame.lookAlong(p + normal * size, normal)
		elseif zone.shape == "box" or zone.shape == "beam" then
			child.Size = Vector3.new(zone.b * 2, 0.08, size)
			child.CFrame = CFrame.lookAlong(p, Vector3.new(math.cos(angle), 0, math.sin(angle)))
		elseif zone.shape == "star" and active and #cue:GetChildren() == 5 then
			local theta = (i - 1) * 2 * math.pi / 5 + age * 4
			local ray = Vector3.new(math.cos(theta), 0, math.sin(theta))
			child.Size = Vector3.new(size * 0.55, 0.26, size)
			child.CFrame = CFrame.lookAlong(p + Vector3.yAxis * 1.3 + ray * size * 0.42, ray)
		elseif not active and (zone.shape == "orb" or zone.shape == "star" or zone.shape == "tracking") then
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local length = zone.speed * zone.life
			local height = Vector3.yAxis * ((i - 1) * 0.002)
			child.Size = Vector3.new(size * 2, 0.065, length)
			child.CFrame = CFrame.lookAlong(p + direction * length / 2 + height, direction)
		elseif (zone.shape == "orb" or zone.shape == "star" or zone.shape == "tracking" or zone.shape == "orbit") and active then
			if child:IsA("Part") and not child:GetAttribute("CustomShape") then child.Shape = Enum.PartType.Ball end
			child.Size, child.CFrame = Vector3.one * (2 * size), CFrame.new(p + Vector3.yAxis * 1.3)
		else
			if child:IsA("Part") then child.Shape = Enum.PartType.Cylinder end
			child.Size, child.CFrame = Vector3.new(0.07, size * 2, size * 2), CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
end

return Effects

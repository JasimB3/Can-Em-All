--!strict
local Patterns = require(script.Parent.CombatPatterns)
local Shared = game:GetService("ReplicatedStorage")
local Palette = require(Shared.FactoryShared.EncounterEffectPalette)
local Tags = game:GetService("CollectionService")
local Effects = {}

local styles: { [string]: { tint: Color3 } } = Palette.Styles

function Effects.create(parent: Instance, id: string, zone: Patterns.Zone, color: Color3): Model
	local cue = Instance.new("Model")
	cue.Name = id
	local style = Palette.style(id)
	cue:SetAttribute("EncounterEffectStyle", style)
	cue:SetAttribute("EffectPoint", zone.point)
	cue:SetAttribute("EffectSize", zone.a)
	cue:SetAttribute("EffectShape", zone.shape)
	local templateRoot = game:GetService("ServerStorage"):FindFirstChild("CombatVisuals")
	local custom = templateRoot and (templateRoot:FindFirstChild(id) or templateRoot:FindFirstChild(zone.shape))
	local template = if custom and custom:IsA("BasePart") then custom else nil
	local count = if zone.shape == "ring" then 24 elseif zone.shape == "star" and not template then 5 else 1
	for index = 1, count do
		local piece = if template and template:IsA("BasePart") then template:Clone() else Instance.new("Part")
		piece.Name = "Indicator"
		if template then
			piece:SetAttribute("CustomShape", true)
			for _, child in piece:GetDescendants() do
				if child:IsA("LuaSourceContainer") then child:Destroy() end
			end
		end
		piece:SetAttribute("IndicatorIndex", index)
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
	local style = cue:GetAttribute("EncounterEffectStyle") :: string
	local projectile = zone.shape == "orb" or zone.shape == "star" or zone.shape == "tracking" or zone.shape == "orbit"
	local descendants = cue:GetChildren()
	if active and not cue:GetAttribute("EffectActive") then
		cue:SetAttribute("EffectActive", true)
		cue:SetAttribute("EffectPoint", if zone.shape == "ring" then p + Vector3.xAxis * size else p)
		Tags:AddTag(cue, "EncounterEffectActive")
	end
	for _, child in descendants do
		if not child:IsA("BasePart") then continue end
		local i = child:GetAttribute("IndicatorIndex") :: number
		child.Transparency = if active then (if projectile then 0.04 else 0.28) else 0.64
		child.Color = if active then color:Lerp(styles[style].tint, 0.68) else color:Lerp(styles[style].tint, 0.24)
		if zone.shape == "ring" then
			local theta = (i - 1) * math.pi / 12
			local normal = Vector3.new(math.cos(theta), 0, math.sin(theta))
			child.Size = Vector3.new(math.max(0.25, size * 0.267), if active then 0.16 else 0.08, zone.b * 2)
			child.CFrame = CFrame.lookAlong(p + normal * size, normal)
		elseif zone.shape == "box" or zone.shape == "beam" then
			child.Size = Vector3.new(zone.b * 2, if active and zone.shape == "beam" then 0.44 else 0.08, size)
			child.CFrame = CFrame.lookAlong(p, Vector3.new(math.cos(angle), 0, math.sin(angle)))
		elseif zone.shape == "star" and active and #descendants == 5 then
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
		elseif projectile and active then
			local faceted = style == "frost" or style == "crystal" or style == "gold"
			if child:IsA("Part") and not child:GetAttribute("CustomShape") then
				child.Shape = if faceted then Enum.PartType.Block else Enum.PartType.Ball
			end
			local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
			child.Size = if faceted then Vector3.new(size, size, size * 1.85) else Vector3.one * (2 * size)
			child.CFrame = CFrame.lookAlong(p + Vector3.yAxis * 1.3, direction) * CFrame.Angles(0, 0, age * 6)
		else
			if child:IsA("Part") and not child:GetAttribute("CustomShape") then child.Shape = Enum.PartType.Cylinder end
			child.Size, child.CFrame = Vector3.new(0.07, size * 2, size * 2), CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
end

return Effects

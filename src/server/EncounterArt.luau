--!strict
-- Decorative geometry shared by creature silhouettes and encounter scenery.
local Art = {}

function Art.part(parent: Instance, name: string, size: Vector3, frame: CFrame, color: Color3,
	shape: Enum.PartType?, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = name, size, frame, color
	part.Shape, part.Material = shape or Enum.PartType.Block, material or Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Parent = parent
	return part
end

function Art.bar(parent: Instance, name: string, a: Vector3, b: Vector3, width: number, color: Color3, height: number?): Part
	return Art.part(parent, name, Vector3.new(width, height or width, (b - a).Magnitude),
		CFrame.lookAt((a + b) / 2, b), color)
end

function Art.drum(parent: Instance, name: string, frame: CFrame, diameter: number, height: number, color: Color3, material: Enum.Material?): Part
	return Art.part(parent, name, Vector3.new(height, diameter, diameter),
		frame * CFrame.Angles(0, 0, math.pi / 2), color, Enum.PartType.Cylinder, material)
end

return Art

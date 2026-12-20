--!strict

local Paint = require(script.Parent.FactoryEnvironment)

return table.freeze({
	-- Y is the surface of the floor.
	Center = Vector3.new(0, 0, 0),
	Size = Vector2.new(72, 52),
	BorderWidth = 0.6,
	SideMargin = 8,
	EntranceDepth = 16,
	FloorThickness = 2,
	FloorColor = Paint.FactoryFloor,
	BorderColor = Paint.Structure,
	PlayerSpawnSize = Vector3.new(6, 1, 6),
	PlayerSpawnOffset = 8,
	CoverSize = Vector3.new(9, 5, 2),
	CoverOffset = Vector2.new(10, 0),
	CoverColor = Paint.Structure,
})

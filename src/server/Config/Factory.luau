--!strict

return table.freeze({
	-- Offset in X and Z from the middle of the arena entrance.
	MachineOffset = Vector2.new(-26, 9),
	MachineSize = Vector3.new(5, 4, 5),
	MachineColor = Color3.fromRGB(217, 142, 61),
	DepositOffset = Vector3.new(0, 2, 2.65),
	DepositRange = 9,
	DepositCooldown = 0.25,
	QueueCapacity = 120,
	CansPerSecond = 2,
	ConveyorSize = Vector3.new(16, 1.2, 3.5),
	ConveyorSpeed = 7,
	CanSpacing = 1.5,
	CanSize = Vector3.new(1.05, 1.05, 1.05),
	CanColor = Color3.fromRGB(195, 223, 239),
	SellZoneSize = Vector3.new(3, 0.2, 4),
	MoneyPerCan = 5,

	UnitsPerCreature = 1,
	ResourceSize = Vector3.new(0.9, 0.65, 0.9),
	ResourceColor = Color3.fromRGB(97, 216, 255),
	ResourceCellSize = 2,

	UpdateInterval = 1 / 20,
	MaxUpdateDelta = 0.15,
})

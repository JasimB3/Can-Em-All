--!strict

return table.freeze({
	-- Offset in X and Z from the middle of the arena entrance.
	MachineOffset = Vector2.new(-26, 9),
	MachineSize = Vector3.new(5, 4, 5),
	MachineColor = Color3.fromRGB(217, 142, 61),
	-- Packager silhouette: the gameplay block stays unchanged while these parts
	-- provide a readable hopper, frame, chute, and drive assembly.
	HopperSize = Vector3.new(6.4, 2.2, 5.8),
	HopperColor = Color3.fromRGB(128, 76, 35),
	FrameColor = Color3.fromRGB(42, 91, 74),
	ChuteColor = Color3.fromRGB(58, 125, 96),
	MotorColor = Color3.fromRGB(48, 52, 58),
	-- The hopper is seated directly on the processor body (4 studs tall).
	PackagerFrameHeight = 5.15,
	PackagerLegThickness = 0.28,
	PackagerPanelThickness = 0.22,
	PackagerChuteLength = 2.2,
	DepositOffset = Vector3.new(0, 2, 2.65),
	HopperDepositOffset = Vector3.new(0, 4.35, 3.05),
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
	ShinyChance = 1,
	ShinySaleMultiplier = 3,

	UnitsPerCreature = 1,
	ResourceSize = Vector3.new(0.9, 0.65, 0.9),
	ResourceColor = Color3.fromRGB(97, 216, 255),
	ResourceCellSize = 2,

	UpdateInterval = 1 / 20,
	MaxUpdateDelta = 0.15,
})

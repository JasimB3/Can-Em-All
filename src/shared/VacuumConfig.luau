--!strict

return table.freeze({
	ToolName = "Vacuum",
	Range = 12,
	SuctionSpeed = 28,
	CollectionsPerSecond = 6,
	StorageCapacity = 24,
	HoldRefreshInterval = 0.25,
	HoldTimeout = 0.8,
	MinRefreshInterval = 0.12,
	NozzleOffset = Vector3.new(0, 0.47, -0.85),
	MaxHandleDistance = 6,
})

-- Run from the Studio Command Bar in Edit mode with the imported meshes selected.
local RunService = game:GetService("RunService")
local Selection = game:GetService("Selection")
local folder = game:GetService("ServerStorage"):FindFirstChild("ManualAssets")
assert(RunService:IsStudio() and not RunService:IsRunning(), "Stop Play before installing meshes.")
assert(folder and folder:IsA("Folder"), "Sync Rojo so ServerStorage.ManualAssets exists.")

local expected = {
	SourcedCan = true, SourcedCover = true, SourcedCreature = true,
	SourcedFieldVacuum = true, SourcedFloorTile = true, SourcedHandVacuum = true,
	SourcedLaserCannon = true, SourcedMachineGun = true, SourcedMetalBat = true,
	SourcedParcel = true, SourcedResource = true, SourcedRocketLauncher = true,
	SourcedShotgun = true, SourcedTransportRail = true, SourcedTurret = true,
}
local installed = 0
local function install(item)
	if not item:IsA("MeshPart") or not expected[item.Name] or folder:FindFirstChild(item.Name) then
		return
	end
	local mesh = item:Clone()
	if not mesh then return end
	mesh:ClearAllChildren()
	mesh.Anchored = true
	mesh.Parent = folder
	installed += 1
end

for _, item in Selection:Get() do
	install(item)
	for _, child in item:GetDescendants() do install(child) end
end
print(string.format("Installed %d sourced meshes. Original imports and existing templates were retained.", installed))
for name in expected do
	if not folder:FindFirstChild(name) then warn("Missing sourced template " .. name) end
end

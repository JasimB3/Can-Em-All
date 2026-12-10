-- Optional rerun from Studio's Server Command Bar during Play.
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

assert(RunService:IsStudio() and RunService:IsServer() and RunService:IsRunning(), "Run from the Studio server Command Bar during Play")
local preview = require(ServerScriptService.FactoryServer.StudioConveyorPreview)
local factories = assert(Workspace:FindFirstChild("Factories"), "Wait until your factory has loaded")

for _, item in factories:GetDescendants() do
	local line = item.Parent
	if item:IsA("BasePart") and item.Name == "Conveyor" and line and line:IsA("Model")
		and (line.Name == "ProcessingLine" or line.Name == "AutomaticProcessingLine") then
		preview.attach(item)
	end
end

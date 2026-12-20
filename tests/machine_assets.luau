local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local folder = {}
local templates = {}
function folder:FindFirstChild(name) return templates[name] end
local storage = {}
function storage:FindFirstChild(name)
	return if name == "ManualAssets" then folder else nil
end
local function load(name)
	local script = assert(loadstring(fs.readFile("src/server/" .. name .. ".luau"), name))
	setfenv(script, setmetatable({
		game = { GetService = function(_, service) assert(service == "ServerStorage"); return storage end },
		Vector3 = rb.Vector3, CFrame = rb.CFrame, Color3 = rb.Color3, Enum = rb.Enum,
	}, { __index = getfenv() }))
	return script()
end

local conveyor = load("StudioConveyorPreview")
local packager = load("StudioPackagerPreview")
local target = { Name = "Conveyor", Size = rb.Vector3.new(16, 1.2, 3.5), CFrame = rb.CFrame.new(0, 0.6, 0) }
function target:FindFirstChild() return nil end
function target:GetFullName() return "Test.Conveyor" end
assert(not conveyor.attach(target) and target.Transparency == nil)
local clone = { entries = {} }
function clone:FindFirstChild(name) return self.belt end
function clone:GetDescendants() return self.entries end
function clone:Destroy() self.destroyed = true end
local function mesh(name, size, position)
	return { Name = name, Size = size, CFrame = rb.CFrame.new(position), PivotOffset = rb.CFrame.identity,
		IsA = function(_, class) return class == "MeshPart" or class == "BasePart" end,
		FindFirstChildOfClass = function() return nil end, TextureID = "" }
end
clone.belt = mesh("Moving_Belt_Rubber", rb.Vector3.new(8, 0.2, 2), rb.Vector3.new(0, 1.65, 0))
table.insert(clone.entries, clone.belt)
for _ = 1, 15 do table.insert(clone.entries, mesh("Roller", rb.Vector3.new(1, 1, 1), rb.Vector3.new(0, 0.5, 0))) end
templates.CF04_Conveyor = { IsA = function(_, class) return class == "Model" end, Clone = function() return clone end }
assert(conveyor.attach(target) and clone.Parent == target and target.Transparency == 1)
assert(math.abs(clone.belt.Size.X - target.Size.X) < 1e-5)
assert(math.abs(clone.belt.CFrame.Position.Y + clone.belt.Size.Y / 2 - 1.2) < 1e-5)
assert(not clone.belt.CanCollide and not clone.belt.CanQuery)

local holder = {}
function holder:FindFirstChild() return nil end
function holder:GetFullName() return "Test.Processor" end
assert(not packager.attach(holder, rb.Vector3.zero))
local frame
local shell = mesh("Hopper", rb.Vector3.one, rb.Vector3.zero)
shell.TextureID = "rbxassetid://123"
local imported = {
	GetDescendants = function() return { shell } end,
	PivotTo = function(_, placement) frame = placement end,
}
local source = { Archivable = true, IsA = function(_, class) return class == "Model" end,
	FindFirstChildWhichIsA = function() return shell end, Clone = function() return imported end }
templates.CF05_Industrial_Processor_Hopper = source
local floor = rb.Vector3.new(25, 0, 4)
assert(packager.attach(holder, floor) and imported.Parent == holder)
assert((frame.Position - floor).Magnitude < 1e-5 and (frame.RightVector - rb.Vector3.xAxis).Magnitude < 1e-5)
assert(shell.Anchored and not shell.CanCollide and shell.TextureID == "rbxassetid://123" and shell.Color == nil)
print("Machine assets passed: import lookup without Studio, geometry fallback, conveyor deck alignment and processor pivot/texture preservation")

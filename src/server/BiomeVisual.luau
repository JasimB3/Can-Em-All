--!strict

local Biomes = require(game:GetService("ReplicatedStorage").FactoryShared.BiomeCatalog)
local Paint = require(script.Parent.Config.FactoryEnvironment)
local Kit = require(script.Parent.FactoryKit)

local Visual = {}
export type Scene = { root: Folder, center: Vector3, terminal: BasePart, colors: { [BasePart]: Color3 }, accents: Folder? }

function Visual.mount(root: Folder, center: Vector3, player: Player, remote: RemoteEvent): Scene
	local terminal = Kit.part(root, "Facility Terminal", Vector3.new(3.8, 4.8, 1.5),
		CFrame.new(center + Vector3.new(26, 2.4, 35)), Paint.Structure, true)
	Kit.controlPanel(root, terminal.CFrame * CFrame.new(0, 1, 0.85), 1.15)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText = "Open facility console", "Travel and Research"
	prompt.MaxActivationDistance, prompt.Parent = 10, terminal
	prompt.Triggered:Connect(function(visitor)
		if visitor == player then remote:FireClient(visitor, "Open") end
	end)

	local colors: { [BasePart]: Color3 } = {}
	local hall = root:FindFirstChild("FactoryArchitecture")
	if hall then
		for _, item in hall:GetDescendants() do
			if item:IsA("BasePart") and (item.Color == Paint.LowerWall or item.Color == Paint.UpperWall
				or item.Color == Paint.Structure or item.Color == Paint.ArenaFloor) then
				colors[item] = item.Color
			end
		end
	end
	return { root = root, center = center, terminal = terminal, colors = colors }
end

function Visual.apply(scene: Scene, id: string)
	local facility = Biomes.ById[id]
	for part, original in scene.colors do
		local color = if original == Paint.LowerWall then facility.accent:Lerp(facility.frame, 0.22)
			elseif original == Paint.UpperWall then facility.accent:Lerp(facility.floor, 0.28)
			elseif original == Paint.ArenaFloor then facility.floor else facility.frame
		part.Color = if id == "factory" then original else color
	end
	if scene.accents then scene.accents:Destroy(); scene.accents = nil end
	if id == "factory" then return end
	local pieces = Instance.new("Folder")
	pieces.Name, pieces.Parent = facility.equipment, scene.root
	scene.accents = pieces
	for _, edge in { -1, 1 } do
		local frame = CFrame.new(scene.center + Vector3.new(edge * 41, 2.6, -11))
		Kit.part(pieces, "Equipment pedestal", Vector3.new(2.3, 5.2, 3.8), frame, facility.frame, false, Enum.Material.Metal)
		Kit.part(pieces, facility.equipment .. " cell", Vector3.new(1.08, 3.9, 2.4), frame * CFrame.new(-edge * 0.9, 0.35, 0),
			facility.accent, false, if id == "frozen" then Enum.Material.Ice else Enum.Material.Neon)
		for _, height in { -0.8, 1.3 } do
			Kit.part(pieces, "Retaining frame", Vector3.new(2.55, 0.22, 3.95), frame * CFrame.new(0, height, 0), facility.frame, false)
		end
	end
	Kit.plate(pieces, CFrame.new(scene.center + Vector3.new(2, 8, 60)), facility.name, 15)
end

return Visual

--!strict

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Catalog = require(game:GetService("ReplicatedStorage").FactoryShared.PetCatalog)
local Models = require(script.Parent.PetModels)

type Entry = { keys: string, models: { Model } }
local Followers = {}

function Followers.start(gui: PlayerGui)
	local localPlayer = Players.LocalPlayer
	local entries: { [Player]: Entry } = {}
	local container = Instance.new("Folder")
	container.Name, container.Parent = "LocalFactoryPets", workspace

	local function clear(player: Player)
		local entry = entries[player]
		if not entry then return end
		for _, model in entry.models do model:Destroy() end
		entries[player] = nil
	end

	Players.PlayerRemoving:Connect(clear)
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < 1 / 24 then return end
		local camera = workspace.CurrentCamera
		if not camera then elapsed = 0; return end
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local health = character and character:FindFirstChildOfClass("Humanoid")
			local keys = player:GetAttribute("EquippedPets")
			if not root or not root:IsA("BasePart") or not health or health.Health <= 0
				or typeof(keys) ~= "string" or keys == "" or (root.Position - camera.CFrame.Position).Magnitude > 85
				or (player ~= localPlayer and (gui:GetAttribute("HideOtherPets") or gui:GetAttribute("Journey_pets"))) then
				clear(player)
				continue
			end
			local entry = entries[player]
			if not entry or entry.keys ~= keys then
				clear(player)
				entry = { keys = keys, models = {} }
				for _, key in keys:split(",") do
					local tier, rarity, level = Catalog.decode(key)
					if tier and rarity and level then table.insert(entry.models, Models.pet(tier, rarity, level)) end
				end
				entries[player] = entry
			end
			for slot, model in entry.models do
				local target = root.CFrame * CFrame.new((slot - (#entry.models + 1) / 2) * 1.65,
					-1.48 + math.sin(now * 4.8 + slot) * 0.20, 3.2 + (slot % 2) * 0.5)
				local frame = model:GetPivot()
				model:PivotTo(if model.Parent == nil or (frame.Position - target.Position).Magnitude > 18 then target
					else frame:Lerp(target, 1 - math.exp(-10 * elapsed)))
				if not model.Parent then model.Parent = container end
			end
		end
		elapsed = 0
	end)
end

return Followers

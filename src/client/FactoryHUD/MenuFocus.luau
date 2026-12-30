--!strict

local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local menuFlags = { "FactorySkillTreeOpen", "FactoryCollectionOpen", "FactoryPrestigeOpen", "FactoryPetsOpen", "FactoryEncountersOpen", "FactoryJourneyOpen", "FactoryInventoryOpen" }

local MenuFocus = {}

function MenuFocus.open(playerGui: Instance, flag: string)
	playerGui:SetAttribute(flag, true)
	for _, other in menuFlags do
		if other ~= flag and playerGui:GetAttribute(other) then
			playerGui:SetAttribute(other, false)
		end
	end
end

function MenuFocus.bindClose(playerGui: PlayerGui)
	ContextActionService:BindActionAtPriority("FactoryClosePanel", function(_, state)
		if state == Enum.UserInputState.Begin and not UserInputService:GetFocusedTextBox() then
			for _, flag in menuFlags do
				if playerGui:GetAttribute(flag) then
					playerGui:SetAttribute(flag, false)
					return Enum.ContextActionResult.Sink
				end
			end
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)

	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape and not UserInputService:GetFocusedTextBox() then
			for _, flag in menuFlags do
				if playerGui:GetAttribute(flag) then
					playerGui:SetAttribute(flag, false)
					break
				end
			end
		end
	end)
end

return MenuFocus

--!strict

local menuFlags = { "FactorySkillTreeOpen", "FactoryCollectionOpen", "FactoryPrestigeOpen" }

local MenuFocus = {}

function MenuFocus.open(playerGui: Instance, flag: string)
	playerGui:SetAttribute(flag, true)
	for _, other in menuFlags do
		if other ~= flag and playerGui:GetAttribute(other) then
			playerGui:SetAttribute(other, false)
		end
	end
end

return MenuFocus

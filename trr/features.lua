local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

local Features = {}

Features.State = {
	AutoRun = false,
	Noclip = false,
	Fullbright = false,
	Speedhack = false,
	SpeedValue = 16,
	InfiniteStamina = false,
	NoFallDamage = false,

	ESP = false,
	ESPTeamCheck = false,
	ShowNames = false,
	ShowHealth = false,
	ShowDistance = false,
	OutlineGlow = false,
	ShowSkeleton = false,
	ScrapESP = false,
	SupplyboxESP = false,

	ShowRake = false,
}

local State = Features.State
local Connections = {}
local ESPObjects = {}
local LocationESP = {}
local ScrapESPObjects = {}
local SupplyboxESPObjects = {}
local RakeESP = nil

local SavedLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	FogStart = Lighting.FogStart,
	FogColor = Lighting.FogColor,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
}

local SavedEffects = {}

local function captureEffects()
	for _, desc in ipairs(Lighting:GetDescendants()) do
		if SavedEffects[desc] == nil then
			if desc:IsA("Atmosphere") then
				SavedEffects[desc] = {
					kind = "Atmosphere",
					Density = desc.Density,
					Haze = desc.Haze,
					Glare = desc.Glare,
				}
			elseif desc:IsA("BlurEffect") or desc:IsA("SunRaysEffect") or desc:IsA("DepthOfFieldEffect") then
				SavedEffects[desc] = {
					kind = "ToggleEffect",
					Enabled = desc.Enabled,
				}
			elseif desc:IsA("ColorCorrectionEffect") then
				SavedEffects[desc] = {
					kind = "ColorCorrection",
					Enabled = desc.Enabled,
					Brightness = desc.Brightness,
					Contrast = desc.Contrast,
				}
			end
		end
	end
end

captureEffects()

local function getCharacter()
	return LocalPlayer and LocalPlayer.Character
end

local function getHumanoid(char)
	char = char or getCharacter()
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot(char)
	char = char or getCharacter()
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

local function clearFolderESP(tbl)
	for key, item in pairs(tbl) do
		if type(item) == "table" then
			for _, obj in ipairs(item) do
				if typeof(obj) == "Instance" and obj.Parent then
					obj:Destroy()
				end
			end
		elseif typeof(item) == "Instance" and item.Parent then
			item:Destroy()
		end
		tbl[key] = nil
	end
end

local function createBillboardESP(adornPart, labelText, color3)
	if not adornPart or not adornPart:IsA("BasePart") then
		return nil
	end

	local existing = adornPart:FindFirstChild("GuideScripts_ESP_Gui")
	if existing then
		existing:Destroy()
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GuideScripts_ESP_Gui"
	billboard.Adornee = adornPart
	billboard.Size = UDim2.new(0, 140, 0, 36)
	billboard.StudsOffset = Vector3.new(0, 2.5, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = adornPart

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, 0, 1, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = labelText
	textLabel.TextColor3 = color3 or Color3.fromRGB(255, 255, 255)
	textLabel.TextStrokeTransparency = 0.25
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextSize = 12
	textLabel.Parent = billboard

	return billboard
end

local function ensureHighlight(model, fillColor, outlineColor)
	if not model or not model:IsA("Model") then
		return nil
	end
	local existing = model:FindFirstChild("GuideScripts_Highlight")
	if existing then
		existing:Destroy()
	end

	local hl = Instance.new("Highlight")
	hl.Name = "GuideScripts_Highlight"
	hl.Adornee = model
	hl.FillColor = fillColor or Color3.fromRGB(255, 80, 80)
	hl.OutlineColor = outlineColor or Color3.fromRGB(255, 255, 255)
	hl.FillTransparency = 0.65
	hl.OutlineTransparency = 0
	hl.Parent = model
	return hl
end

local function applyFullbrightNow()
	captureEffects()
	Lighting.Brightness = 1.6
	Lighting.ClockTime = 14
	Lighting.FogStart = 100000
	Lighting.FogEnd = 100000
	Lighting.GlobalShadows = false
	Lighting.Ambient = Color3.fromRGB(140, 140, 140)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 140)

	for desc in pairs(SavedEffects) do
		if desc and desc.Parent then
			if desc:IsA("Atmosphere") then
				desc.Density = 0
				desc.Haze = 0
				desc.Glare = 0
			elseif desc:IsA("BlurEffect") or desc:IsA("SunRaysEffect") or desc:IsA("DepthOfFieldEffect") then
				desc.Enabled = false
			elseif desc:IsA("ColorCorrectionEffect") then
				desc.Brightness = 0
				desc.Contrast = 0
			end
		end
	end
end

local function restoreLightingNow()
	Lighting.Brightness = SavedLighting.Brightness
	Lighting.ClockTime = SavedLighting.ClockTime
	Lighting.FogStart = SavedLighting.FogStart
	Lighting.FogEnd = SavedLighting.FogEnd
	Lighting.FogColor = SavedLighting.FogColor
	Lighting.GlobalShadows = SavedLighting.GlobalShadows
	Lighting.Ambient = SavedLighting.Ambient
	Lighting.OutdoorAmbient = SavedLighting.OutdoorAmbient

	for desc, info in pairs(SavedEffects) do
		if desc and desc.Parent then
			if info.kind == "Atmosphere" then
				desc.Density = info.Density
				desc.Haze = info.Haze
				desc.Glare = info.Glare
			elseif info.kind == "ToggleEffect" then
				desc.Enabled = info.Enabled
			elseif info.kind == "ColorCorrection" then
				desc.Enabled = info.Enabled
				desc.Brightness = info.Brightness
				desc.Contrast = info.Contrast
			end
		end
	end
end

local function applyStaminaBypass()
	local char = getCharacter()
	for _, container in ipairs({ LocalPlayer, char }) do
		if container then
			for _, desc in ipairs(container:GetDescendants()) do
				if desc:IsA("NumberValue") or desc:IsA("IntValue") then
					local n = string.lower(desc.Name)
					if string.find(n, "stamina", 1, true) or string.find(n, "energy", 1, true) or string.find(n, "sprint", 1, true) then
						if string.find(n, "max", 1, true) then
							desc.Value = math.max(desc.Value, 100)
						else
							desc.Value = 100
						end
					end
				elseif desc:IsA("RemoteEvent") or desc:IsA("BindableEvent") then
					if string.find(string.lower(desc.Name), "stamina", 1, true) then
						desc:Destroy()
					end
				end
			end
		end
	end
end

local function applyNoFallDamage()
	local char = getCharacter()
	local hum = getHumanoid(char)
	if hum then
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	end
	if char then
		for _, desc in ipairs(char:GetDescendants()) do
			if desc:IsA("RemoteEvent") or desc:IsA("BindableEvent") then
				local n = string.lower(desc.Name)
				if string.find(n, "fall", 1, true) or string.find(n, "damage", 1, true) then
					desc:Destroy()
				end
			end
		end
	end
end

-- ===== Player Features =====

function Features.SetAutoRun(enabled)
	State.AutoRun = not not enabled
end

function Features.SetNoclip(enabled)
	State.Noclip = not not enabled
	local char = getCharacter()
	if not State.Noclip and char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				part.CanCollide = true
			end
		end
	end
end

function Features.SetFullbright(enabled)
	State.Fullbright = not not enabled
	if State.Fullbright then
		applyFullbrightNow()
	else
		restoreLightingNow()
	end
end

function Features.SetSpeedhack(enabled)
	State.Speedhack = not not enabled
	local hum = getHumanoid()
	if hum and not State.Speedhack then
		hum.WalkSpeed = 16
	end
end

function Features.SetSpeedValue(value)
	local num = tonumber(value) or 16
	if num < 0 then
		num = 0
	elseif num > 1000 then
		num = 1000
	end
	State.SpeedValue = num
	if State.Speedhack then
		local hum = getHumanoid()
		if hum then
			hum.WalkSpeed = State.SpeedValue
		end
	end
end

-- ===== Visuals Features =====

local function clearPlayerESPFor(plr)
	local entry = ESPObjects[plr]
	if entry then
		if entry.Gui and entry.Gui.Parent then
			entry.Gui:Destroy()
		end
		if entry.Highlight and entry.Highlight.Parent then
			entry.Highlight:Destroy()
		end
		ESPObjects[plr] = nil
	end
end

local function updatePlayerESP()
	for plr in pairs(ESPObjects) do
		if not plr.Parent or not State.ESP then
			clearPlayerESPFor(plr)
		end
	end

	if not State.ESP then
		return
	end

	local myRoot = getRoot()

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local skipTeam = State.ESPTeamCheck and LocalPlayer.Team and plr.Team and (LocalPlayer.Team == plr.Team)
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))

			if skipTeam or not char or not hum or not root or hum.Health <= 0 then
				clearPlayerESPFor(plr)
			else
				local entry = ESPObjects[plr]
				if not entry then
					entry = {}
					ESPObjects[plr] = entry
				end

				local parts = {}
				if State.ShowNames then
					table.insert(parts, plr.DisplayName or plr.Name)
				end
				if State.ShowHealth then
					table.insert(parts, "HP: " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth))
				end
				if State.ShowDistance and myRoot then
					local dist = math.floor((root.Position - myRoot.Position).Magnitude)
					table.insert(parts, dist .. "m")
				end

				if #parts > 0 then
					if not entry.Gui or not entry.Gui.Parent then
						entry.Gui = createBillboardESP(root, table.concat(parts, " | "), Color3.fromRGB(255, 215, 90))
					else
						local lbl = entry.Gui:FindFirstChildOfClass("TextLabel")
						if lbl then
							lbl.Text = table.concat(parts, " | ")
						end
					end
				elseif entry.Gui and entry.Gui.Parent then
					entry.Gui:Destroy()
					entry.Gui = nil
				end

				if State.OutlineGlow then
					if not entry.Highlight or not entry.Highlight.Parent then
						entry.Highlight = ensureHighlight(char, Color3.fromRGB(255, 190, 50), Color3.fromRGB(255, 255, 255))
					end
				elseif entry.Highlight and entry.Highlight.Parent then
					entry.Highlight:Destroy()
					entry.Highlight = nil
				end
			end
		end
	end
end

local function matchesAnyKeyword(nameLower, keywords)
	for _, kw in ipairs(keywords) do
		if string.find(nameLower, kw, 1, true) then
			return true
		end
	end
	return false
end

local function refreshItemESP(targetTable, keywords, color3)
	clearFolderESP(targetTable)

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") or obj:IsA("Model") then
			local nameLower = string.lower(obj.Name)
			if matchesAnyKeyword(nameLower, keywords) then
				local part = obj:IsA("BasePart") and obj or (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart"))
				if part then
					local gui = createBillboardESP(part, obj.Name, color3)
					if gui then
						table.insert(targetTable, gui)
					end
				end
			end
		end
	end
end

function Features.SetScrapESP(enabled)
	State.ScrapESP = not not enabled
	if State.ScrapESP then
		refreshItemESP(ScrapESPObjects, { "scrap", "metal", "part" }, Color3.fromRGB(120, 220, 255))
	else
		clearFolderESP(ScrapESPObjects)
	end
end

function Features.SetSupplyboxESP(enabled)
	State.SupplyboxESP = not not enabled
	if State.SupplyboxESP then
		refreshItemESP(SupplyboxESPObjects, { "supply", "box", "crate", "ammo", "med", "flare", "battery" }, Color3.fromRGB(120, 255, 150))
	else
		clearFolderESP(SupplyboxESPObjects)
	end
end

-- ===== Locations ESP =====

function Features.SetLocationESP(folderName, enabled, labelText)
	if LocationESP[folderName] then
		if typeof(LocationESP[folderName]) == "Instance" and LocationESP[folderName].Parent then
			LocationESP[folderName]:Destroy()
		end
		LocationESP[folderName] = nil
	end

	if not enabled then
		return
	end

	local target = Workspace:FindFirstChild(folderName, true)
	if not target then
		for _, child in ipairs(Workspace:GetDescendants()) do
			if string.lower(child.Name) == string.lower(folderName) then
				target = child
				break
			end
		end
	end

	if target then
		local part = target:IsA("BasePart") and target or (target:IsA("Model") and (target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart")) or target:FindFirstChildWhichIsA("BasePart", true))
		if part then
			LocationESP[folderName] = createBillboardESP(part, labelText or folderName, Color3.fromRGB(180, 140, 255))
		end
	end
end

-- ===== Rake ESP =====

local function findRakeModel()
	for _, obj in ipairs(Workspace:GetChildren()) do
		if string.find(string.lower(obj.Name), "rake", 1, true) and (obj:IsA("Model") or obj:IsA("BasePart")) then
			return obj
		end
	end
	return nil
end

function Features.SetShowRake(enabled)
	State.ShowRake = not not enabled
	if not State.ShowRake then
		if RakeESP then
			if RakeESP.Gui and RakeESP.Gui.Parent then
				RakeESP.Gui:Destroy()
			end
			if RakeESP.Highlight and RakeESP.Highlight.Parent then
				RakeESP.Highlight:Destroy()
			end
			RakeESP = nil
		end
		return
	end

	local rake = findRakeModel()
	if rake then
		local part = rake:IsA("BasePart") and rake or (rake.PrimaryPart or rake:FindFirstChildWhichIsA("BasePart"))
		local gui = part and createBillboardESP(part, "THE RAKE", Color3.fromRGB(255, 55, 55))
		local hl = rake:IsA("Model") and ensureHighlight(rake, Color3.fromRGB(255, 40, 40), Color3.fromRGB(255, 90, 90)) or nil
		RakeESP = { Gui = gui, Highlight = hl }
	end
end

-- ===== Experimental =====

function Features.DeleteStaminaEvent()
	State.InfiniteStamina = true
	applyStaminaBypass()
end

function Features.DeleteFallDamageEvent()
	State.NoFallDamage = true
	applyNoFallDamage()
end

-- ===== Runtime Loop & Cleanup =====

table.insert(Connections, RunService.Stepped:Connect(function(_, dt)
	local char = getCharacter()
	local hum = getHumanoid(char)
	local root = getRoot(char)

	if State.Fullbright then
		applyFullbrightNow()
	end

	if State.Noclip and char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				part.CanCollide = false
			end
		end
	end

	if hum then
		local targetSpeed = nil
		if State.Speedhack then
			targetSpeed = State.SpeedValue
		elseif State.AutoRun then
			targetSpeed = 28
		end

		if targetSpeed then
			hum.WalkSpeed = targetSpeed
		end

		if State.AutoRun and root and hum.MoveDirection.Magnitude < 0.05 then
			root.CFrame = root.CFrame + (root.CFrame.LookVector * (targetSpeed or 28) * (dt or 0.016))
		end
	end

	if State.InfiniteStamina then
		applyStaminaBypass()
	end

	if State.NoFallDamage then
		applyNoFallDamage()
	end
end))

table.insert(Connections, RunService.Heartbeat:Connect(function()
	if State.ESP then
		updatePlayerESP()
	end
	if State.ShowRake then
		local rake = findRakeModel()
		if rake then
			local part = rake:IsA("BasePart") and rake or (rake.PrimaryPart or rake:FindFirstChildWhichIsA("BasePart"))
			if part and (not RakeESP or not RakeESP.Gui or not RakeESP.Gui.Parent) then
				Features.SetShowRake(true)
			end
		end
	end
end))

function Features.Cleanup()
	State.AutoRun = false
	State.Noclip = false
	State.Fullbright = false
	State.Speedhack = false
	State.InfiniteStamina = false
	State.NoFallDamage = false
	State.ESP = false
	State.ScrapESP = false
	State.SupplyboxESP = false
	State.ShowRake = false

	for _, conn in ipairs(Connections) do
		if conn and conn.Disconnect then
			conn:Disconnect()
		end
	end
	table.clear(Connections)

	for plr in pairs(ESPObjects) do
		clearPlayerESPFor(plr)
	end
	clearFolderESP(LocationESP)
	clearFolderESP(ScrapESPObjects)
	clearFolderESP(SupplyboxESPObjects)

	if RakeESP then
		if RakeESP.Gui and RakeESP.Gui.Parent then
			RakeESP.Gui:Destroy()
		end
		if RakeESP.Highlight and RakeESP.Highlight.Parent then
			RakeESP.Highlight:Destroy()
		end
		RakeESP = nil
	end

	restoreLightingNow()

	local hum = getHumanoid()
	if hum then
		hum.WalkSpeed = 16
	end
end

return Features

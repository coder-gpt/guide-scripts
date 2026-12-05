local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local SurislamFeatures = {}

local STAMINA_SPEED = 24

SurislamFeatures.State = {
	AutoRun = false,
	Noclip = false,
	Fullbright = false,
	Speedhack = false,
	SpeedValue = 16,
	ESP = false,
	ESPTeamCheck = false,
	ShowNames = false,
	ShowHealth = false,
	ShowDistance = false,
	OutlineGlow = false,
	ShowSkeleton = false,
	ScrapESP = false,
	SupplyboxESP = false,
	FlaregunESP = false,
	ShowRake = false,
}

local State = SurislamFeatures.State
local Connections = {
	Noclip = nil,
	FullbrightLighting = nil,
	StaminaChar = nil,
	StaminaWalkSpeed = nil,
	ScrapChildAdded = nil,
	ScrapChildRemoved = nil,
	ScrapLoop = nil,
	SupplyboxChildAdded = nil,
	SupplyboxChildRemoved = nil,
	SupplyboxLoop = nil,
	FlaregunAdded = nil,
	FlaregunRemoved = nil,
	FlaregunLoop = nil,
}
local ClipFlag = false

local espFolder = Instance.new("Folder")
espFolder.Name = "GuideScripts_RakeESP"
espFolder.Parent = workspace

local function isSameTeam(plr)
	if player.Team and plr.Team then
		return player.Team == plr.Team
	end
	return false
end

local function Message(title, text, duration)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = duration or 4,
		})
	end)
end

local function getObjectAdornee(obj)
	if not obj then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj
	end
	if obj:IsA("Model") then
		if obj.PrimaryPart then
			return obj.PrimaryPart
		end
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function getObjectPosition(obj)
	if not obj then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.Position
	end
	if obj:IsA("Model") then
		local ok, pos = pcall(function()
			return obj:GetPivot().Position
		end)
		if ok and pos then
			return pos
		end
	end
	local part = getObjectAdornee(obj)
	return part and part.Position or nil
end

local function deleteEventsByName(eventNames)
	local targetSet = {}
	for _, name in ipairs(eventNames) do
		targetSet[name] = true
	end

	local deletedCount = 0
	local containers = {
		game:GetService("ReplicatedStorage"),
		workspace,
		player,
		player:FindFirstChildOfClass("PlayerScripts"),
		player:FindFirstChildOfClass("Backpack"),
	}

	for _, container in ipairs(containers) do
		if container then
			for _, desc in ipairs(container:GetDescendants()) do
				if targetSet[desc.Name] then
					local ok = pcall(function()
						desc:Destroy()
					end)
					if ok then
						deletedCount = deletedCount + 1
					end
				end
			end
		end
	end

	return deletedCount
end

-- ===== Speed & Auto-Run =====

local function getActiveWalkSpeed()
	if State.Speedhack then
		return State.SpeedValue
	end
	if State.AutoRun then
		return STAMINA_SPEED
	end
	return 16
end

local function applySpeed()
	if player.Character then
		local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local target = getActiveWalkSpeed()
			if humanoid.WalkSpeed ~= target then
				humanoid.WalkSpeed = target
			end
		end
	end
end

local function bindStaminaHumanoid(hum)
	if Connections.StaminaWalkSpeed then
		Connections.StaminaWalkSpeed:Disconnect()
		Connections.StaminaWalkSpeed = nil
	end
	if not hum then
		return
	end
	applySpeed()
	Connections.StaminaWalkSpeed = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if State.AutoRun or State.Speedhack then
			local target = getActiveWalkSpeed()
			if hum.WalkSpeed ~= target then
				hum.WalkSpeed = target
			end
		end
	end)
end

local function onStaminaCharacter(character)
	local hum = character:WaitForChild("Humanoid", 10)
	if hum and State.AutoRun then
		bindStaminaHumanoid(hum)
	end
end

function SurislamFeatures.SetAutoRun(enabled)
	State.AutoRun = enabled
	if enabled then
		if player.Character then
			local hum = player.Character:FindFirstChild("Humanoid") or player.Character:WaitForChild("Humanoid", 10)
			if hum then
				bindStaminaHumanoid(hum)
			end
		end
		if not Connections.StaminaChar then
			Connections.StaminaChar = player.CharacterAdded:Connect(onStaminaCharacter)
		end
	else
		if Connections.StaminaWalkSpeed then
			Connections.StaminaWalkSpeed:Disconnect()
			Connections.StaminaWalkSpeed = nil
		end
		if Connections.StaminaChar then
			Connections.StaminaChar:Disconnect()
			Connections.StaminaChar = nil
		end
		applySpeed()
	end
end

function SurislamFeatures.SetSpeedValue(val)
	local num = tonumber(val)
	if num then
		State.SpeedValue = math.clamp(num, 0, 1000)
		applySpeed()
	end
end

function SurislamFeatures.SetSpeedhack(enabled)
	State.Speedhack = enabled
	applySpeed()
end

-- ===== Experimental =====

function SurislamFeatures.DeleteStaminaEvent()
	local removed = deleteEventsByName({ "SprintEvent", "GSTMNA" })
	if removed > 0 then
		Message("Experimental", "Deleted SprintEvent / GSTMNA (" .. tostring(removed) .. ")", 3)
	else
		Message("Experimental", "SprintEvent / GSTMNA not found", 3)
	end
end

function SurislamFeatures.DeleteFallDamageEvent()
	local removed = deleteEventsByName({ "FD_Event" })
	if removed > 0 then
		Message("Experimental", "Deleted FD_Event (" .. tostring(removed) .. ")", 3)
	else
		Message("Experimental", "FD_Event not found", 3)
	end
end

-- ===== Noclip & Fullbright =====

local function startNoclip()
	if Connections.Noclip then
		Connections.Noclip:Disconnect()
		Connections.Noclip = nil
	end
	ClipFlag = false
	Connections.Noclip = RunService.Stepped:Connect(function()
		if not ClipFlag and player.Character then
			for _, v in ipairs(player.Character:GetDescendants()) do
				if v:IsA("BasePart") and v.CanCollide then
					v.CanCollide = false
				end
			end
		end
		task.wait(0.1)
	end)
end

local function stopNoclip()
	if Connections.Noclip then
		Connections.Noclip:Disconnect()
		Connections.Noclip = nil
	end
	ClipFlag = true
	if player.Character then
		for _, v in ipairs(player.Character:GetDescendants()) do
			if v:IsA("BasePart") then
				v.CanCollide = true
			end
		end
	end
end

function SurislamFeatures.SetNoclip(enabled)
	State.Noclip = enabled
	if enabled then
		startNoclip()
	else
		stopNoclip()
	end
end

local savedLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	FogStart = Lighting.FogStart,
	GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
}
local disabledAtmospheres = {}

local function applyFullbrightValues()
	Lighting.Brightness = 2
	Lighting.ClockTime = 14
	Lighting.FogStart = 100000
	Lighting.FogEnd = 100000
	Lighting.GlobalShadows = false
	Lighting.Ambient = Color3.fromRGB(255, 255, 255)
	Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)

	for _, obj in ipairs(Lighting:GetDescendants()) do
		if obj:IsA("Atmosphere") then
			if disabledAtmospheres[obj] == nil then
				disabledAtmospheres[obj] = obj.Density
			end
			obj.Density = 0
		end
	end
end

local function startFullbright()
	savedLighting = {
		Brightness = Lighting.Brightness,
		ClockTime = Lighting.ClockTime,
		FogEnd = Lighting.FogEnd,
		FogStart = Lighting.FogStart,
		GlobalShadows = Lighting.GlobalShadows,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
	}
	applyFullbrightValues()

	if Connections.FullbrightLighting then
		Connections.FullbrightLighting:Disconnect()
	end
	Connections.FullbrightLighting = RunService.RenderStepped:Connect(function()
		if State.Fullbright then
			applyFullbrightValues()
		end
	end)
end

local function stopFullbright()
	if Connections.FullbrightLighting then
		Connections.FullbrightLighting:Disconnect()
		Connections.FullbrightLighting = nil
	end

	Lighting.Brightness = savedLighting.Brightness
	Lighting.ClockTime = savedLighting.ClockTime
	Lighting.FogStart = savedLighting.FogStart
	Lighting.FogEnd = savedLighting.FogEnd
	Lighting.GlobalShadows = savedLighting.GlobalShadows
	Lighting.Ambient = savedLighting.Ambient
	Lighting.OutdoorAmbient = savedLighting.OutdoorAmbient

	for atm, origDensity in pairs(disabledAtmospheres) do
		if atm and atm.Parent then
			pcall(function()
				atm.Density = origDensity
			end)
		end
	end
	table.clear(disabledAtmospheres)
end

function SurislamFeatures.SetFullbright(enabled)
	State.Fullbright = enabled
	if enabled then
		startFullbright()
	else
		stopFullbright()
	end
end

player.CharacterAdded:Connect(function(char)
	local hum = char:WaitForChild("Humanoid", 5)
	task.wait(0.1)
	applySpeed()
	if State.AutoRun and hum then
		bindStaminaHumanoid(hum)
	end
end)

task.spawn(function()
	while task.wait(0.25) do
		if player.Character then
			local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				local target = getActiveWalkSpeed()
				if humanoid.WalkSpeed ~= target then
					humanoid.WalkSpeed = target
				end
			end
		end
	end
end)

-- ===== Scrap ESP (With Level 1-5 Tag & Trailing Number Removal) =====

local scrapEspCache = {}

local function startsWithScrapCaseInsensitive(name)
	if type(name) ~= "string" then
		return false
	end
	local prefix = string.sub(name, 1, 5)
	return prefix == "Scrap" or prefix == "scrap"
end

local function parseScrapLevelAndName(rawName)
	if type(rawName) ~= "string" then
		return "Scrap", nil
	end
	local trimmed = rawName:match("^%s*(.-)%s*$") or rawName
	local baseName, levelDigit = trimmed:match("^(.-)%s*([1-5])$")
	if levelDigit then
		local cleanBase = (baseName or ""):match("^%s*(.-)%s*$")
		if cleanBase == "" then
			cleanBase = "Scrap"
		end
		return cleanBase, tonumber(levelDigit)
	end
	return trimmed, nil
end

local function resolveScrapInfo(obj, parentContainer)
	local cleanName, level = parseScrapLevelAndName(obj and obj.Name or "")
	if not level and parentContainer and parentContainer ~= obj then
		local _, parentLevel = parseScrapLevelAndName(parentContainer.Name)
		if parentLevel then
			level = parentLevel
		end
	end
	if not level and obj then
		for _, desc in ipairs(obj:GetDescendants()) do
			local _, descLevel = parseScrapLevelAndName(desc.Name)
			if descLevel then
				level = descLevel
				break
			end
		end
	end
	return cleanName, level
end

local function findMatchingScrapChild(container)
	if not container then
		return nil
	end
	for _, desc in ipairs(container:GetDescendants()) do
		if startsWithScrapCaseInsensitive(desc.Name) then
			return desc
		end
	end
	return nil
end

local function removeScrapESPForObj(obj)
	local entry = scrapEspCache[obj]
	if not entry then
		return
	end
	if entry.highlight then
		pcall(function()
			entry.highlight:Destroy()
		end)
	end
	if entry.billboard then
		pcall(function()
			entry.billboard:Destroy()
		end)
	end
	scrapEspCache[obj] = nil
end

local function clearAllScrapESP()
	for obj in pairs(scrapEspCache) do
		removeScrapESPForObj(obj)
	end
	table.clear(scrapEspCache)
end

local function createScrapESPForObj(targetObj, displayName, level)
	if not targetObj then
		return
	end
	local adornee = getObjectAdornee(targetObj)
	if not adornee then
		return
	end

	if scrapEspCache[targetObj] then
		scrapEspCache[targetObj].displayName = displayName
		scrapEspCache[targetObj].level = level
		return
	end

	local title = displayName or targetObj.Name

	local highlight = Instance.new("Highlight")
	highlight.Name = "GuideScriptsScrapHL_" .. title
	highlight.Adornee = targetObj
	highlight.FillColor = Color3.fromRGB(255, 200, 40)
	highlight.FillTransparency = 0.75
	highlight.OutlineColor = Color3.fromRGB(255, 220, 60)
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = espFolder

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GuideScriptsScrapBB_" .. title
	billboard.Adornee = adornee
	billboard.Size = UDim2.new(0, 190, 0, 52)
	billboard.StudsOffset = Vector3.new(0, 2.8, 0)
	billboard.AlwaysOnTop = true
	billboard.ResetOnSpawn = false
	billboard.Parent = espFolder

	local levelLabel = Instance.new("TextLabel")
	levelLabel.Name = "LevelTag"
	levelLabel.Size = UDim2.new(1, 0, 0.45, 0)
	levelLabel.Position = UDim2.new(0, 0, 0, 0)
	levelLabel.BackgroundTransparency = 1
	levelLabel.Text = level and ("Level " .. tostring(level)) or ""
	levelLabel.Visible = level ~= nil
	levelLabel.TextColor3 = Color3.fromRGB(255, 165, 30)
	levelLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	levelLabel.TextStrokeTransparency = 0.2
	levelLabel.TextSize = 14
	levelLabel.Font = Enum.Font.GothamBold
	levelLabel.Parent = billboard

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameTag"
	nameLabel.Size = UDim2.new(1, 0, 0.55, 0)
	nameLabel.Position = UDim2.new(0, 0, 0.45, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = title
	nameLabel.TextColor3 = Color3.fromRGB(255, 220, 60)
	nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.TextSize = 15
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.Parent = billboard

	scrapEspCache[targetObj] = {
		highlight = highlight,
		billboard = billboard,
		levelLabel = levelLabel,
		nameLabel = nameLabel,
		displayName = title,
		level = level,
	}
end

local function getScrapSpawnsFolder()
	local filterFolder = workspace:FindFirstChild("Filter")
	if not filterFolder then
		return nil
	end
	return filterFolder:FindFirstChild("ScrapSpawns")
end

local function collectScrapTargets(spawnsFolder)
	local directMatches = {}
	for _, child in ipairs(spawnsFolder:GetChildren()) do
		if startsWithScrapCaseInsensitive(child.Name) then
			local cleanName, level = resolveScrapInfo(child, spawnsFolder)
			table.insert(directMatches, {
				target = child,
				displayName = cleanName,
				level = level,
			})
		end
	end

	if #directMatches > 0 then
		return directMatches
	end

	local childMatches = {}
	for _, item in ipairs(spawnsFolder:GetChildren()) do
		local matchingChild = findMatchingScrapChild(item)
		if matchingChild then
			local cleanName, level = resolveScrapInfo(matchingChild, item)
			table.insert(childMatches, {
				target = matchingChild,
				displayName = cleanName,
				level = level,
			})
		end
	end
	return childMatches
end

local function refreshScrapESP()
	local spawnsFolder = getScrapSpawnsFolder()
	if not spawnsFolder then
		clearAllScrapESP()
		return
	end

	local matches = collectScrapTargets(spawnsFolder)
	local activeSet = {}

	for _, entry in ipairs(matches) do
		activeSet[entry.target] = true
		createScrapESPForObj(entry.target, entry.displayName, entry.level)
	end

	for obj in pairs(scrapEspCache) do
		if not activeSet[obj] or not obj.Parent then
			removeScrapESPForObj(obj)
		end
	end

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	for obj, espData in pairs(scrapEspCache) do
		if espData.levelLabel and espData.levelLabel.Parent then
			if espData.level then
				espData.levelLabel.Text = "Level " .. tostring(espData.level)
				espData.levelLabel.Visible = true
			else
				espData.levelLabel.Visible = false
			end
		end
		if espData.nameLabel and espData.nameLabel.Parent then
			local pos = getObjectPosition(obj)
			if root and pos then
				local dist = math.floor((pos - root.Position).Magnitude + 0.5)
				espData.nameLabel.Text = string.format("%s [%dm]", espData.displayName, dist)
			else
				espData.nameLabel.Text = espData.displayName
			end
		end
	end
end

local function startScrapESP()
	local spawnsFolder = getScrapSpawnsFolder()
	if not spawnsFolder then
		Message("Scrap ESP", "workspace.Filter.ScrapSpawns not found", 3)
	end

	refreshScrapESP()

	if Connections.ScrapChildAdded then
		Connections.ScrapChildAdded:Disconnect()
	end
	if Connections.ScrapChildRemoved then
		Connections.ScrapChildRemoved:Disconnect()
	end
	if Connections.ScrapLoop then
		Connections.ScrapLoop:Disconnect()
	end

	local function bindFolder(folder)
		if not folder then
			return
		end
		Connections.ScrapChildAdded = folder.DescendantAdded:Connect(function(desc)
			if State.ScrapESP and startsWithScrapCaseInsensitive(desc.Name) then
				task.wait(0.05)
				refreshScrapESP()
			end
		end)
		Connections.ScrapChildRemoved = folder.ChildRemoved:Connect(function()
			if State.ScrapESP then
				task.wait(0.05)
				refreshScrapESP()
			end
		end)
	end

	bindFolder(spawnsFolder)

	local acc = 0
	Connections.ScrapLoop = RunService.Heartbeat:Connect(function(dt)
		if not State.ScrapESP then
			return
		end
		acc = acc + dt
		if acc >= 0.25 then
			acc = 0
			local currentFolder = getScrapSpawnsFolder()
			if currentFolder ~= spawnsFolder then
				spawnsFolder = currentFolder
				if Connections.ScrapChildAdded then
					Connections.ScrapChildAdded:Disconnect()
					Connections.ScrapChildAdded = nil
				end
				if Connections.ScrapChildRemoved then
					Connections.ScrapChildRemoved:Disconnect()
					Connections.ScrapChildRemoved = nil
				end
				bindFolder(spawnsFolder)
			end
			refreshScrapESP()
		end
	end)
end

local function stopScrapESP()
	if Connections.ScrapChildAdded then
		Connections.ScrapChildAdded:Disconnect()
		Connections.ScrapChildAdded = nil
	end
	if Connections.ScrapChildRemoved then
		Connections.ScrapChildRemoved:Disconnect()
		Connections.ScrapChildRemoved = nil
	end
	if Connections.ScrapLoop then
		Connections.ScrapLoop:Disconnect()
		Connections.ScrapLoop = nil
	end
	clearAllScrapESP()
end

function SurislamFeatures.SetScrapESP(enabled)
	State.ScrapESP = enabled
	if enabled then
		startScrapESP()
	else
		stopScrapESP()
	end
end

-- ===== Supplybox ESP =====

local supplyboxEspCache = {}

local function getSupplyCratesFolder()
	local debrisFolder = workspace:FindFirstChild("Debris")
	if not debrisFolder then
		return nil
	end
	return debrisFolder:FindFirstChild("SupplyCrates")
end

local function removeSupplyboxESPForObj(obj)
	local entry = supplyboxEspCache[obj]
	if not entry then
		return
	end
	if entry.highlight then
		pcall(function()
			entry.highlight:Destroy()
		end)
	end
	if entry.billboard then
		pcall(function()
			entry.billboard:Destroy()
		end)
	end
	supplyboxEspCache[obj] = nil
end

local function clearAllSupplyboxESP()
	for obj in pairs(supplyboxEspCache) do
		removeSupplyboxESPForObj(obj)
	end
	table.clear(supplyboxEspCache)
end

local function createSupplyboxESPForObj(obj)
	if not obj or obj.Name ~= "box" or supplyboxEspCache[obj] then
		return
	end
	local adornee = getObjectAdornee(obj)
	if not adornee then
		return
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "GuideScriptsSupplyboxHL"
	highlight.Adornee = obj
	highlight.FillColor = Color3.fromRGB(60, 180, 255)
	highlight.FillTransparency = 0.75
	highlight.OutlineColor = Color3.fromRGB(90, 200, 255)
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = espFolder

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GuideScriptsSupplyboxBB"
	billboard.Adornee = adornee
	billboard.Size = UDim2.new(0, 180, 0, 40)
	billboard.StudsOffset = Vector3.new(0, 2.5, 0)
	billboard.AlwaysOnTop = true
	billboard.ResetOnSpawn = false
	billboard.Parent = espFolder

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = "box"
	label.TextColor3 = Color3.fromRGB(90, 200, 255)
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.TextStrokeTransparency = 0.2
	label.TextSize = 15
	label.Font = Enum.Font.GothamBold
	label.Parent = billboard

	supplyboxEspCache[obj] = {
		highlight = highlight,
		billboard = billboard,
		label = label,
	}
end

local function refreshSupplyboxESP()
	local cratesFolder = getSupplyCratesFolder()
	if not cratesFolder then
		clearAllSupplyboxESP()
		return
	end

	local activeSet = {}
	for _, desc in ipairs(cratesFolder:GetDescendants()) do
		if desc.Name == "box" then
			activeSet[desc] = true
			createSupplyboxESPForObj(desc)
		end
	end

	for obj in pairs(supplyboxEspCache) do
		if not activeSet[obj] or not obj.Parent then
			removeSupplyboxESPForObj(obj)
		end
	end

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	for obj, entry in pairs(supplyboxEspCache) do
		if entry.label and entry.label.Parent then
			local pos = getObjectPosition(obj)
			if root and pos then
				local dist = math.floor((pos - root.Position).Magnitude + 0.5)
				entry.label.Text = string.format("box [%dm]", dist)
			else
				entry.label.Text = "box"
			end
		end
	end
end

local function startSupplyboxESP()
	local cratesFolder = getSupplyCratesFolder()
	if not cratesFolder then
		Message("Supplybox ESP", "workspace.Debris.SupplyCrates not found", 3)
	end

	refreshSupplyboxESP()

	if Connections.SupplyboxChildAdded then
		Connections.SupplyboxChildAdded:Disconnect()
	end
	if Connections.SupplyboxChildRemoved then
		Connections.SupplyboxChildRemoved:Disconnect()
	end
	if Connections.SupplyboxLoop then
		Connections.SupplyboxLoop:Disconnect()
	end

	local function bindFolder(folder)
		if not folder then
			return
		end
		Connections.SupplyboxChildAdded = folder.DescendantAdded:Connect(function(desc)
			if State.SupplyboxESP and desc.Name == "box" then
				task.wait(0.05)
				createSupplyboxESPForObj(desc)
			end
		end)
		Connections.SupplyboxChildRemoved = folder.ChildRemoved:Connect(function()
			if State.SupplyboxESP then
				task.wait(0.05)
				refreshSupplyboxESP()
			end
		end)
	end

	bindFolder(cratesFolder)

	local acc = 0
	Connections.SupplyboxLoop = RunService.Heartbeat:Connect(function(dt)
		if not State.SupplyboxESP then
			return
		end
		acc = acc + dt
		if acc >= 0.25 then
			acc = 0
			local currentFolder = getSupplyCratesFolder()
			if currentFolder ~= cratesFolder then
				cratesFolder = currentFolder
				if Connections.SupplyboxChildAdded then
					Connections.SupplyboxChildAdded:Disconnect()
					Connections.SupplyboxChildAdded = nil
				end
				if Connections.SupplyboxChildRemoved then
					Connections.SupplyboxChildRemoved:Disconnect()
					Connections.SupplyboxChildRemoved = nil
				end
				bindFolder(cratesFolder)
			end
			refreshSupplyboxESP()
		end
	end)
end

local function stopSupplyboxESP()
	if Connections.SupplyboxChildAdded then
		Connections.SupplyboxChildAdded:Disconnect()
		Connections.SupplyboxChildAdded = nil
	end
	if Connections.SupplyboxChildRemoved then
		Connections.SupplyboxChildRemoved:Disconnect()
		Connections.SupplyboxChildRemoved = nil
	end
	if Connections.SupplyboxLoop then
		Connections.SupplyboxLoop:Disconnect()
		Connections.SupplyboxLoop = nil
	end
	clearAllSupplyboxESP()
end

function SurislamFeatures.SetSupplyboxESP(enabled)
	State.SupplyboxESP = enabled
	if enabled then
		startSupplyboxESP()
	else
		stopSupplyboxESP()
	end
end

-- ===== Flaregun ESP (Cyan, All Casing & Word-Separator Variations of FlareGunPickUp) =====

local flaregunEspCache = {}
local FLAREGUN_COLOR = Color3.fromRGB(0, 225, 255)

local FLAREGUN_NAME_SET = {}
do
	local parts = {
		{ "Flare", "flare" },
		{ "Gun", "gun" },
		{ "Pick", "pick" },
		{ "Up", "up" },
	}
	local seps = { "", "_", "-", " " }

	local function buildCombos(idx, current)
		if idx > #parts then
			FLAREGUN_NAME_SET[current] = true
			return
		end
		for _, casing in ipairs(parts[idx]) do
			if idx == 1 then
				buildCombos(idx + 1, casing)
			else
				for _, sep in ipairs(seps) do
					buildCombos(idx + 1, current .. sep .. casing)
				end
			end
		end
	end

	buildCombos(1, "")
end

local function isFlaregunNameMatch(name)
	if type(name) ~= "string" then
		return false
	end
	local trimmed = name:match("^%s*(.-)%s*$") or ""
	if FLAREGUN_NAME_SET[trimmed] then
		return true
	end
	-- Also catch any normalized match like "flaregunpickup" or "flare_gun_pickup" with extra numbers/spaces
	local compactLower = string.lower(string.gsub(trimmed, "[%s_%-]", ""))
	if compactLower == "flaregunpickup" or string.sub(compactLower, 1, 5) == "flare" then
		if compactLower == "flaregunpickup" then
			return true
		end
	end
	return false
end

local function isFlaregunTarget(obj)
	if not obj or obj == espFolder then
		return false
	end
	if not (obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Tool")) then
		return false
	end
	if not isFlaregunNameMatch(obj.Name) then
		return false
	end
	local parent = obj.Parent
	while parent and parent ~= workspace do
		if (parent:IsA("Model") or parent:IsA("BasePart") or parent:IsA("Tool")) and isFlaregunNameMatch(parent.Name) then
			return false
		end
		parent = parent.Parent
	end
	return true
end

local function removeFlaregunESPForObj(obj)
	local entry = flaregunEspCache[obj]
	if not entry then
		return
	end
	if entry.highlight then
		pcall(function()
			entry.highlight:Destroy()
		end)
	end
	if entry.billboard then
		pcall(function()
			entry.billboard:Destroy()
		end)
	end
	flaregunEspCache[obj] = nil
end

local function clearAllFlaregunESP()
	for obj in pairs(flaregunEspCache) do
		removeFlaregunESPForObj(obj)
	end
	table.clear(flaregunEspCache)
end

local function createFlaregunESPForObj(obj)
	if not obj or flaregunEspCache[obj] then
		return
	end
	local adornee = getObjectAdornee(obj)
	if not adornee then
		return
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "GuideScriptsFlareHL_" .. obj.Name
	highlight.Adornee = obj
	highlight.FillColor = FLAREGUN_COLOR
	highlight.FillTransparency = 0.65
	highlight.OutlineColor = FLAREGUN_COLOR
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = espFolder

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GuideScriptsFlareBB_" .. obj.Name
	billboard.Adornee = adornee
	billboard.Size = UDim2.new(0, 190, 0, 42)
	billboard.StudsOffset = Vector3.new(0, 2.5, 0)
	billboard.AlwaysOnTop = true
	billboard.ResetOnSpawn = false
	billboard.Parent = espFolder

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = obj.Name
	label.TextColor3 = FLAREGUN_COLOR
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.TextStrokeTransparency = 0.2
	label.TextSize = 15
	label.Font = Enum.Font.GothamBold
	label.Parent = billboard

	flaregunEspCache[obj] = {
		highlight = highlight,
		billboard = billboard,
		label = label,
		baseName = obj.Name,
	}
end

local function refreshFlaregunESP()
	local activeSet = {}
	for _, desc in ipairs(workspace:GetDescendants()) do
		if isFlaregunTarget(desc) then
			activeSet[desc] = true
			createFlaregunESPForObj(desc)
		end
	end

	for obj in pairs(flaregunEspCache) do
		if not activeSet[obj] or not obj.Parent then
			removeFlaregunESPForObj(obj)
		end
	end

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	for obj, entry in pairs(flaregunEspCache) do
		if entry.label and entry.label.Parent then
			local pos = getObjectPosition(obj)
			if root and pos then
				local dist = math.floor((pos - root.Position).Magnitude + 0.5)
				entry.label.Text = string.format("%s [%dm]", entry.baseName, dist)
			else
				entry.label.Text = entry.baseName
			end
		end
	end
end

local function startFlaregunESP()
	refreshFlaregunESP()

	if Connections.FlaregunAdded then
		Connections.FlaregunAdded:Disconnect()
	end
	if Connections.FlaregunRemoved then
		Connections.FlaregunRemoved:Disconnect()
	end
	if Connections.FlaregunLoop then
		Connections.FlaregunLoop:Disconnect()
	end

	Connections.FlaregunAdded = workspace.DescendantAdded:Connect(function(desc)
		if State.FlaregunESP and isFlaregunNameMatch(desc.Name) and (desc:IsA("Model") or desc:IsA("BasePart") or desc:IsA("Tool")) then
			task.wait(0.05)
			refreshFlaregunESP()
		end
	end)

	Connections.FlaregunRemoved = workspace.DescendantRemoving:Connect(function(desc)
		if State.FlaregunESP and flaregunEspCache[desc] then
			removeFlaregunESPForObj(desc)
		end
	end)

	local acc = 0
	Connections.FlaregunLoop = RunService.Heartbeat:Connect(function(dt)
		if not State.FlaregunESP then
			return
		end
		acc = acc + dt
		if acc >= 0.35 then
			acc = 0
			refreshFlaregunESP()
		end
	end)
end

local function stopFlaregunESP()
	if Connections.FlaregunAdded then
		Connections.FlaregunAdded:Disconnect()
		Connections.FlaregunAdded = nil
	end
	if Connections.FlaregunRemoved then
		Connections.FlaregunRemoved:Disconnect()
		Connections.FlaregunRemoved = nil
	end
	if Connections.FlaregunLoop then
		Connections.FlaregunLoop:Disconnect()
		Connections.FlaregunLoop = nil
	end
	clearAllFlaregunESP()
end

function SurislamFeatures.SetFlaregunESP(enabled)
	State.FlaregunESP = enabled
	if enabled then
		startFlaregunESP()
	else
		stopFlaregunESP()
	end
end

-- ===== Locations ESP =====

local locationHighlights = {}
local locationBillboards = {}
local locationAnchors = {}

local function GetMapFolder()
	return workspace:FindFirstChild("Map")
end

local function GetLocationFolder(folderName)
	local map = GetMapFolder()
	if not map then
		return nil
	end
	return map:FindFirstChild(folderName)
end

local function GetLocationCenter(folder)
	if folder:IsA("Model") and folder.PrimaryPart then
		return folder.PrimaryPart.Position
	end
	local parts = {}
	for _, d in ipairs(folder:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	if #parts == 0 then
		return nil
	end
	local sum = Vector3.new(0, 0, 0)
	for _, p in ipairs(parts) do
		sum = sum + p.Position
	end
	return sum / #parts
end

local function CreateLocationBillboard(folderName, labelText, adorneePart)
	local bb = Instance.new("BillboardGui")
	bb.Name = "GuideScriptsLoc_" .. folderName
	bb.Size = UDim2.new(0, 220, 0, 40)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.AlwaysOnTop = true
	bb.ResetOnSpawn = false
	bb.Parent = espFolder

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(255, 50, 50)
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextStrokeTransparency = 0.2
	lbl.TextSize = 18
	lbl.Font = Enum.Font.GothamBold
	lbl.Parent = bb
	bb.Adornee = adorneePart

	locationBillboards[folderName] = bb
end

local function DisableLocation(folderName)
	if locationHighlights[folderName] then
		locationHighlights[folderName]:Destroy()
		locationHighlights[folderName] = nil
	end
	if locationBillboards[folderName] then
		locationBillboards[folderName]:Destroy()
		locationBillboards[folderName] = nil
	end
	if locationAnchors[folderName] then
		locationAnchors[folderName]:Destroy()
		locationAnchors[folderName] = nil
	end
end

local function EnableLocation(folderName, labelText)
	local folder = GetLocationFolder(folderName)
	if not folder then
		Message("Location", folderName .. " not found in Workspace.Map", 3)
		return
	end

	DisableLocation(folderName)

	local hl = Instance.new("Highlight")
	hl.Name = "GuideScriptsLocHL_" .. folderName
	hl.Adornee = folder
	hl.FillTransparency = 1
	hl.OutlineColor = Color3.fromRGB(255, 50, 50)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = espFolder
	locationHighlights[folderName] = hl

	local center = GetLocationCenter(folder)
	if center then
		local anchor = Instance.new("Part")
		anchor.Name = "GuideScriptsLocAnchor_" .. folderName
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.CFrame = CFrame.new(center)
		anchor.Parent = espFolder
		locationAnchors[folderName] = anchor
		CreateLocationBillboard(folderName, labelText, anchor)
	elseif folder:IsA("Model") and folder.PrimaryPart then
		CreateLocationBillboard(folderName, labelText, folder.PrimaryPart)
	end
end

function SurislamFeatures.SetLocationESP(folderName, enabled, labelText)
	if enabled then
		EnableLocation(folderName, labelText or folderName)
	else
		DisableLocation(folderName)
	end
end

function SurislamFeatures.DisableAllLocations()
	for name in pairs(locationHighlights) do
		DisableLocation(name)
	end
	for name in pairs(locationBillboards) do
		DisableLocation(name)
	end
	for name in pairs(locationAnchors) do
		DisableLocation(name)
	end
end

-- ===== Rake ESP =====

local RAKE_TARGET_NAME = "Rake"
local RAKE_OUTLINE_COLOR = Color3.new(1, 1, 1)
local RAKE_TEXT_COLOR = Color3.new(1, 1, 1)
local RAKE_TEXT_SIZE = 16
local RAKE_UPDATE_RATE = 0.1

local rakeEspCache = {}
local rakeConnection = nil
local rakeAccumulator = 0

local function createRakeESP(model)
	if not model or not model:IsA("Model") or rakeEspCache[model] then
		return
	end

	local highlight = Instance.new("Highlight")
	highlight.Name = "RakeESP_Highlight"
	highlight.Adornee = model
	highlight.FillTransparency = 1
	highlight.OutlineColor = RAKE_OUTLINE_COLOR
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = model

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "RakeESP_Label"
	billboard.Adornee = model
	billboard.Size = UDim2.new(0, 200, 0, 60)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = math.huge
	billboard.Parent = model

	local container = Instance.new("Frame")
	container.Name = "Container"
	container.Size = UDim2.new(1, 0, 1, 0)
	container.BackgroundTransparency = 1
	container.Parent = billboard

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
	nameLabel.Position = UDim2.new(0, 0, 0, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = "Rake"
	nameLabel.TextColor3 = RAKE_TEXT_COLOR
	nameLabel.TextStrokeTransparency = 0
	nameLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
	nameLabel.TextSize = RAKE_TEXT_SIZE
	nameLabel.Font = Enum.Font.SourceSansBold
	nameLabel.Parent = container

	local distLabel = Instance.new("TextLabel")
	distLabel.Name = "DistLabel"
	distLabel.Size = UDim2.new(1, 0, 0.5, 0)
	distLabel.Position = UDim2.new(0, 0, 0.5, 0)
	distLabel.BackgroundTransparency = 1
	distLabel.Text = "0 studs"
	distLabel.TextColor3 = RAKE_TEXT_COLOR
	distLabel.TextStrokeTransparency = 0
	distLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
	distLabel.TextSize = RAKE_TEXT_SIZE
	distLabel.Font = Enum.Font.SourceSansBold
	distLabel.Parent = container

	rakeEspCache[model] = {
		highlight = highlight,
		billboard = billboard,
		distLabel = distLabel,
	}

	model.AncestryChanged:Connect(function(_, parent)
		if not parent and rakeEspCache[model] then
			if rakeEspCache[model].highlight then
				rakeEspCache[model].highlight:Destroy()
			end
			if rakeEspCache[model].billboard then
				rakeEspCache[model].billboard:Destroy()
			end
			rakeEspCache[model] = nil
		end
	end)
end

local function scanForRake()
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") and obj.Name == RAKE_TARGET_NAME then
			createRakeESP(obj)
		end
	end
end

local function getRakeModelPosition(model)
	local ok, pos = pcall(function()
		return model:GetPivot().Position
	end)
	if ok and pos then
		return pos
	end
	local primary = model.PrimaryPart
	if primary then
		return primary.Position
	end
	local anyPart = model:FindFirstChildWhichIsA("BasePart", true)
	if anyPart then
		return anyPart.Position
	end
	return nil
end

local function clearAllRakeESP()
	for model, data in pairs(rakeEspCache) do
		if data.highlight then
			pcall(function()
				data.highlight:Destroy()
			end)
		end
		if data.billboard then
			pcall(function()
				data.billboard:Destroy()
			end)
		end
		rakeEspCache[model] = nil
	end
	rakeEspCache = {}
end

local function startRakeESP()
	if rakeConnection then
		return
	end
	rakeAccumulator = 0
	rakeConnection = RunService.Heartbeat:Connect(function(dt)
		if not State.ShowRake then
			return
		end
		rakeAccumulator = rakeAccumulator + dt
		if rakeAccumulator >= RAKE_UPDATE_RATE then
			rakeAccumulator = 0
			scanForRake()
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local myPos = root.Position
				for model, data in pairs(rakeEspCache) do
					if data.distLabel and data.distLabel.Parent then
						local pos = getRakeModelPosition(model)
						if pos then
							local dist = (pos - myPos).Magnitude
							data.distLabel.Text = string.format("%d studs", math.floor(dist + 0.5))
						end
					end
				end
			end
		end
	end)
end

local function stopRakeESP()
	if rakeConnection then
		rakeConnection:Disconnect()
		rakeConnection = nil
	end
	clearAllRakeESP()
end

function SurislamFeatures.SetShowRake(enabled)
	State.ShowRake = enabled
	if enabled then
		startRakeESP()
	else
		stopRakeESP()
	end
end

-- ===== Player ESP & Skeleton =====

local hasDrawing = false
pcall(function()
	local test = Drawing.new("Circle")
	test:Remove()
	hasDrawing = true
end)

local espLabels = {}
local outlineHighlights = {}
local skeletonDrawings = {}

local SKELETON_CONNECTIONS = {
	{ "Head", "UpperTorso" },
	{ "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" },
	{ "LeftUpperArm", "LeftLowerArm" },
	{ "UpperTorso", "RightUpperArm" },
	{ "RightUpperArm", "RightLowerArm" },
	{ "LowerTorso", "LeftUpperLeg" },
	{ "LeftUpperLeg", "LeftLowerLeg" },
	{ "LowerTorso", "RightUpperLeg" },
	{ "RightUpperLeg", "RightLowerLeg" },
}

local function CreateESP(plr)
	local esp = Instance.new("BillboardGui")
	esp.Name = plr.Name
	esp.Parent = espFolder
	esp.Size = UDim2.new(0, 250, 0, 50)
	esp.StudsOffset = Vector3.new(0, 2.5, 0)
	esp.AlwaysOnTop = true
	esp.Enabled = false
	esp.ResetOnSpawn = false

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Parent = esp
	nameLabel.BackgroundTransparency = 1
	nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
	nameLabel.Position = UDim2.new(0, 0, 0, -2)
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLabel.TextSize = 16
	nameLabel.ZIndex = 2

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Parent = esp
	infoLabel.BackgroundTransparency = 1
	infoLabel.Position = UDim2.new(0, 0, 0.5, 2)
	infoLabel.Size = UDim2.new(1, 0, 0.5, 0)
	infoLabel.Font = Enum.Font.GothamBold
	infoLabel.TextColor3 = Color3.fromRGB(255, 50, 50)
	infoLabel.TextStrokeTransparency = 0.2
	infoLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	infoLabel.TextSize = 14
	infoLabel.ZIndex = 2

	local highlight = Instance.new("Highlight")
	highlight.Name = plr.Name .. "Outline"
	highlight.Parent = espFolder
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color3.fromRGB(255, 50, 50)
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Enabled = false

	table.insert(outlineHighlights, { plr = plr, highlight = highlight })
	table.insert(espLabels, { plr = plr, gui = esp, name = nameLabel, info = infoLabel })
end

local function clearSkeletonForPlayer(plr)
	local drawings = skeletonDrawings[plr]
	if drawings then
		for _, d in ipairs(drawings) do
			pcall(function()
				d.Visible = false
				d:Remove()
			end)
		end
		skeletonDrawings[plr] = nil
	end
end

local function clearAllSkeletons()
	for plr in pairs(skeletonDrawings) do
		clearSkeletonForPlayer(plr)
	end
end

local function drawSkeletonForPlayer(plr)
	if not hasDrawing then
		return
	end
	clearSkeletonForPlayer(plr)
	if not plr.Character then
		return
	end

	local drawings = {}
	for _, conn in ipairs(SKELETON_CONNECTIONS) do
		local part1 = plr.Character:FindFirstChild(conn[1])
		local part2 = plr.Character:FindFirstChild(conn[2])
		if part1 and part2 then
			local pos1, on1 = camera:WorldToViewportPoint(part1.Position)
			local pos2, on2 = camera:WorldToViewportPoint(part2.Position)
			if on1 and on2 then
				local ok, line = pcall(function()
					local l = Drawing.new("Line")
					l.From = Vector2.new(pos1.X, pos1.Y)
					l.To = Vector2.new(pos2.X, pos2.Y)
					l.Thickness = 2
					l.Color = Color3.fromRGB(255, 50, 50)
					l.Transparency = 0.8
					l.Visible = true
					return l
				end)
				if ok and line then
					table.insert(drawings, line)
				end
			end
		end
	end

	local head = plr.Character:FindFirstChild("Head")
	if head then
		local hp, on = camera:WorldToViewportPoint(head.Position)
		if on then
			local ok, circle = pcall(function()
				local c = Drawing.new("Circle")
				c.Position = Vector2.new(hp.X, hp.Y - 15)
				c.Radius = 10
				c.Thickness = 2
				c.Color = Color3.fromRGB(255, 50, 50)
				c.Filled = false
				c.NumSides = 16
				c.Visible = true
				return c
			end)
			if ok and circle then
				table.insert(drawings, circle)
			end
		end
	end

	skeletonDrawings[plr] = drawings
end

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= player then
		CreateESP(plr)
	end
end

Players.PlayerAdded:Connect(function(plr)
	if plr ~= player then
		CreateESP(plr)
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	if skeletonDrawings[plr] then
		clearSkeletonForPlayer(plr)
	end
	for i, data in ipairs(espLabels) do
		if data.plr == plr then
			data.gui:Destroy()
			table.remove(espLabels, i)
			break
		end
	end
	for i, data in ipairs(outlineHighlights) do
		if data.plr == plr then
			data.highlight:Destroy()
			table.remove(outlineHighlights, i)
			break
		end
	end
end)

local skeletonUpdateCounter = 0
local SKELETON_UPDATE_RATE = 3

RunService.RenderStepped:Connect(function()
	skeletonUpdateCounter = skeletonUpdateCounter + 1
	local shouldUpdate = skeletonUpdateCounter >= SKELETON_UPDATE_RATE

	for _, data in ipairs(espLabels) do
		local plr = data.plr
		local gui = data.gui
		local isTeam = State.ESPTeamCheck and isSameTeam(plr)

		if plr and plr.Character and plr.Character:FindFirstChild("Head") and plr.Character:FindFirstChildOfClass("Humanoid") and not isTeam then
			local head = plr.Character.Head
			local humanoid = plr.Character.Humanoid
			gui.Adornee = head

			if State.ESP then
				local showAny = false
				local infoText = ""

				if State.ShowNames then
					data.name.Text = plr.Name
					data.name.Visible = true
					showAny = true
				else
					data.name.Visible = false
				end

				if State.ShowHealth then
					infoText = math.floor(humanoid.Health) .. " HP"
				end

				if State.ShowDistance then
					if infoText ~= "" then
						infoText = infoText .. " | "
					end
					infoText = infoText .. math.floor((head.Position - camera.CFrame.Position).Magnitude) .. "m"
				end

				data.info.Text = infoText
				data.info.Visible = infoText ~= ""
				if infoText ~= "" then
					showAny = true
				end

				gui.Enabled = showAny
			else
				gui.Enabled = false
			end

			for _, o in ipairs(outlineHighlights) do
				if o.plr == plr then
					if State.ESP and State.OutlineGlow and not isTeam then
						o.highlight.Adornee = plr.Character
						o.highlight.Enabled = true
					else
						o.highlight.Enabled = false
					end
				end
			end

			if State.ESP and State.ShowSkeleton and not isTeam then
				if shouldUpdate then
					drawSkeletonForPlayer(plr)
				end
			elseif skeletonDrawings[plr] then
				clearSkeletonForPlayer(plr)
			end
		else
			gui.Enabled = false
			for _, o in ipairs(outlineHighlights) do
				if o.plr == plr then
					o.highlight.Enabled = false
				end
			end
			if skeletonDrawings[plr] then
				clearSkeletonForPlayer(plr)
			end
		end
	end

	if shouldUpdate then
		skeletonUpdateCounter = 0
	end

	if not State.ESP or not State.ShowSkeleton then
		clearAllSkeletons()
	end
end)

function SurislamFeatures.Cleanup()
	State.AutoRun = false
	State.Noclip = false
	State.Fullbright = false
	State.Speedhack = false
	State.ESP = false
	State.ShowSkeleton = false
	State.ScrapESP = false
	State.SupplyboxESP = false
	State.FlaregunESP = false
	State.ShowRake = false
	if Connections.StaminaWalkSpeed then
		Connections.StaminaWalkSpeed:Disconnect()
		Connections.StaminaWalkSpeed = nil
	end
	if Connections.StaminaChar then
		Connections.StaminaChar:Disconnect()
		Connections.StaminaChar = nil
	end
	stopNoclip()
	stopFullbright()
	stopScrapESP()
	stopSupplyboxESP()
	stopFlaregunESP()
	stopRakeESP()
	clearAllSkeletons()
	SurislamFeatures.DisableAllLocations()
	applySpeed()
	espFolder:Destroy()
end

return SurislamFeatures

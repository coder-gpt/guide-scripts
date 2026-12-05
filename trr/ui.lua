local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
	Name = "Guide-Scripts | The Rake Remastered",
	Icon = 0,
	LoadingTitle = "Guide-Scripts | The Rake Remastered",
	LoadingSubtitle = "by Guide-Scripts",
	ShowText = "Rayfield",
	Theme = "Default",
	ToggleUIKeybind = "K",
	DisableRayfieldPrompts = false,
	DisableBuildWarnings = false,
	ConfigurationSaving = {
		Enabled = false,
		FolderName = "GuideScripts",
		FileName = "TheRakeRemasteredConfig",
	},
	KeySystem = false,
	KeySettings = {
		Title = "Guide-Scripts | Key System",
		Subtitle = "The Rake Remastered",
		Note = "Get your key at: https://guidescripts-key-system.free.je/?i=1",
		FileName = "GuideScripts_RakeKey",
		SaveKey = true,
		GrabKeyFromSite = false,
		Key = { "A862H92" },
	},
})

local suffix = "?v=" .. tostring(os.clock())
local FEATURES_URL = "https://raw.githubusercontent.com/coder-gpt/guide-scripts/refs/heads/main/trr/features.lua" .. suffix
local VERSION_URL = "https://raw.githubusercontent.com/coder-gpt/guide-scripts/refs/heads/main/trr/version.txt" .. suffix

local Features = {}
local okFeat, loadedFeat = pcall(function()
	local src = game:HttpGet(FEATURES_URL)
	return loadstring(src)()
end)
if okFeat and type(loadedFeat) == "table" then
	Features = loadedFeat
end
Features.State = Features.State or {}
local State = Features.State

local function callFeat(name, ...)
	local fn = Features[name]
	if type(fn) == "function" then
		return fn(...)
	end
end

local function fetchVersion()
	local ok, res = pcall(function()
		return game:HttpGet(VERSION_URL)
	end)
	if ok and type(res) == "string" then
		local trimmed = res:match("^%s*(.-)%s*$")
		if trimmed ~= "" then
			return trimmed
		end
	end
	return "Unknown"
end

-- ===== Player Tab =====

local PlayerTab = Window:CreateTab("Player", "user")
PlayerTab:CreateSection("Player")

PlayerTab:CreateToggle({
	Name = "Auto-Run",
	CurrentValue = false,
	Flag = "AutoRun",
	Callback = function(Value)
		callFeat("SetAutoRun", Value)
	end,
})

PlayerTab:CreateToggle({
	Name = "Noclip",
	CurrentValue = false,
	Flag = "Noclip",
	Callback = function(Value)
		callFeat("SetNoclip", Value)
	end,
})

PlayerTab:CreateToggle({
	Name = "Fullbright",
	CurrentValue = false,
	Flag = "Fullbright",
	Callback = function(Value)
		callFeat("SetFullbright", Value)
	end,
})

PlayerTab:CreateToggle({
	Name = "Speedhack",
	CurrentValue = false,
	Flag = "Speedhack",
	Callback = function(Value)
		callFeat("SetSpeedhack", Value)
	end,
})

PlayerTab:CreateSlider({
	Name = "Speed Value",
	Range = { 0, 1000 },
	Increment = 1,
	Suffix = "studs",
	CurrentValue = 16,
	Flag = "SpeedValue",
	Callback = function(Value)
		callFeat("SetSpeedValue", Value)
	end,
})

-- ===== Visuals Tab =====

local VisualsTab = Window:CreateTab("Visuals", "eye")
VisualsTab:CreateSection("Visuals")

VisualsTab:CreateToggle({
	Name = "ESP Enabled",
	CurrentValue = false,
	Flag = "ESPEnabled",
	Callback = function(Value)
		State.ESP = Value
	end,
})

VisualsTab:CreateToggle({
	Name = "ESP Team Check",
	CurrentValue = false,
	Flag = "ESPTeamCheck",
	Callback = function(Value)
		State.ESPTeamCheck = Value
	end,
})

VisualsTab:CreateToggle({
	Name = "Show Names",
	CurrentValue = false,
	Flag = "ShowNames",
	Callback = function(Value)
		State.ShowNames = Value
	end,
})

VisualsTab:CreateToggle({
	Name = "Show Health",
	CurrentValue = false,
	Flag = "ShowHealth",
	Callback = function(Value)
		State.ShowHealth = Value
	end,
})

VisualsTab:CreateToggle({
	Name = "Show Distance",
	CurrentValue = false,
	Flag = "ShowDistance",
	Callback = function(Value)
		State.ShowDistance = Value
	end,
})

VisualsTab:CreateToggle({
	Name = "Outline Glow",
	CurrentValue = false,
	Flag = "OutlineGlow",
	Callback = function(Value)
		State.OutlineGlow = Value
	end,
})

VisualsTab:CreateToggle({
	Name = "Show Skeleton",
	CurrentValue = false,
	Flag = "ShowSkeleton",
	Callback = function(Value)
		State.ShowSkeleton = Value
	end,
})

VisualsTab:CreateToggle({
	Name = "Scrap ESP",
	CurrentValue = false,
	Flag = "ScrapESP",
	Callback = function(Value)
		callFeat("SetScrapESP", Value)
	end,
})

VisualsTab:CreateToggle({
	Name = "Supplybox ESP",
	CurrentValue = false,
	Flag = "SupplyboxESP",
	Callback = function(Value)
		callFeat("SetSupplyboxESP", Value)
	end,
})

-- ===== Locations Tab =====

local LocationsTab = Window:CreateTab("Locations", "map-pin")
LocationsTab:CreateSection("Locations")

local LOCATION_NAMES = {
	{ key = "Show BaseCamp", folder = "BaseCamp", label = "BaseCamp" },
	{ key = "Show ObservationTower", folder = "ObservationTower", label = "ObservationTower" },
	{ key = "Show PowerStation", folder = "PowerStation", label = "PowerStation" },
	{ key = "Show SafeHouse", folder = "SafeHouse", label = "SafeHouse" },
}

for _, loc in ipairs(LOCATION_NAMES) do
	LocationsTab:CreateToggle({
		Name = loc.key,
		CurrentValue = false,
		Flag = "Loc_" .. loc.folder,
		Callback = function(Value)
			callFeat("SetLocationESP", loc.folder, Value, loc.label)
		end,
	})
end

-- ===== Rake Tab =====

local RakeTab = Window:CreateTab("Rake", "siren")
RakeTab:CreateSection("Rake")

RakeTab:CreateToggle({
	Name = "Show Rake",
	CurrentValue = false,
	Flag = "ShowRake",
	Callback = function(Value)
		callFeat("SetShowRake", Value)
	end,
})

RakeTab:CreateButton({
	Name = "Destroy UI & Cleanup",
	Callback = function()
		callFeat("Cleanup")
		Rayfield:Destroy()
	end,
})

-- ===== Experimental Tab =====

local ExperimentalTab = Window:CreateTab("Experimental", "flask-conical")
ExperimentalTab:CreateSection("Experimental")

ExperimentalTab:CreateButton({
	Name = "Infinite Stamina",
	Callback = function()
		callFeat("DeleteStaminaEvent")
	end,
})

ExperimentalTab:CreateButton({
	Name = "No Fall Damage",
	Callback = function()
		callFeat("DeleteFallDamageEvent")
	end,
})

-- ===== Info Tab =====

local InfoTab = Window:CreateTab("Info", "info")
InfoTab:CreateSection("Info")

InfoTab:CreateLabel("Creator: WildDer")
InfoTab:CreateLabel("Version: " .. fetchVersion())

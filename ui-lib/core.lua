--// MyLib - Rayfield-style UI library (Luau, no fancy syntax)
--// Features: loading screen (title + subtitle), key system, config folder (custom name),
--// notifications, tabs, sections, labels, buttons, toggles, sliders, dropdowns (single/multi),
--// X + minimize buttons, draggable window, toggle-visibility key, mobile floating button.

local Library = {}

local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

--// Edit Library.Theme BEFORE calling CreateWindow to recolor everything
local Theme = {
	Background = Color3.fromRGB(22, 22, 28),
	Topbar = Color3.fromRGB(30, 30, 38),
	Element = Color3.fromRGB(38, 38, 48),
	ElementHover = Color3.fromRGB(50, 50, 63),
	Accent = Color3.fromRGB(88, 101, 242),
	Text = Color3.fromRGB(240, 240, 245),
	SubText = Color3.fromRGB(150, 150, 168),
	Off = Color3.fromRGB(70, 70, 86),
	Stroke = Color3.fromRGB(62, 62, 78),
	Danger = Color3.fromRGB(235, 87, 87),
	Success = Color3.fromRGB(70, 200, 130),
}
Library.Theme = Theme

--------------------------------------------------------------------------------
-- helpers
--------------------------------------------------------------------------------

local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do
		obj[k] = v
	end
	obj.Parent = parent
	return obj
end

local function corner(obj, r)
	return new("UICorner", {CornerRadius = UDim.new(0, r or 6)}, obj)
end

local function tween(obj, props, t, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function fire(cb, ...)
	if type(cb) ~= "function" then
		return
	end
	local args = {...}
	local n = select("#", ...)
	task.spawn(function()
		local ok, err = pcall(cb, unpack(args, 1, n))
		if not ok then
			warn("[MyLib] callback error: " .. tostring(err))
		end
	end)
end

local function round(n, inc)
	inc = inc or 1
	local r = math.floor(n / inc + 0.5) * inc
	local dec = 0
	local s = tostring(inc)
	local p = s:find("%.")
	if p then
		dec = #s - p
	end
	local m = 10 ^ dec
	return math.floor(r * m + 0.5) / m
end

local function getGuiParent()
	local ok, ui = pcall(function()
		return gethui and gethui()
	end)
	if ok and ui then
		return ui
	end
	local ok2, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok2 and core then
		local t = Instance.new("ScreenGui")
		local canParent = pcall(function()
			t.Parent = core
		end)
		t:Destroy()
		if canParent then
			return core
		end
	end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(handle, target)
	local dragging = false
	local startPos, startInput
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startInput = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
				startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

local function fadeOut(root, t)
	local info = TweenInfo.new(t or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, o in ipairs(list) do
		local goal = nil
		if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
			goal = {TextTransparency = 1, BackgroundTransparency = 1}
		elseif o:IsA("Frame") or o:IsA("ScrollingFrame") then
			goal = {BackgroundTransparency = 1}
		elseif o:IsA("UIStroke") then
			goal = {Transparency = 1}
		end
		if goal then
			TweenService:Create(o, info, goal):Play()
		end
	end
end

--// file system (executor only). Everything is guarded so it works without it.
local function hasFS()
	return type(writefile) == "function" and type(readfile) == "function"
		and type(isfolder) == "function" and type(makefolder) == "function"
		and type(isfile) == "function"
end

local function ensureFolder(path)
	if not hasFS() then
		return
	end
	local built = ""
	for part in string.gmatch(path, "[^/]+") do
		built = (built == "") and part or (built .. "/" .. part)
		pcall(function()
			if not isfolder(built) then
				makefolder(built)
			end
		end)
	end
end

--------------------------------------------------------------------------------
-- notifications
--------------------------------------------------------------------------------

local notifyGui = nil
local notifyHolder = nil

local function ensureNotify()
	if notifyGui and notifyGui.Parent then
		return
	end
	notifyGui = new("ScreenGui", {
		Name = "MyLibNotify",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
	}, getGuiParent())
	notifyHolder = new("Frame", {
		Size = UDim2.new(0, 280, 1, -20),
		Position = UDim2.new(1, -290, 0, 10),
		BackgroundTransparency = 1,
	}, notifyGui)
	new("UIListLayout", {
		Padding = UDim.new(0, 8),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, notifyHolder)
end

--// Library:Notify({Title = "", Content = "", Duration = 4, Type = "Info"/"Success"/"Error"})
function Library:Notify(cfg)
	ensureNotify()
	cfg = cfg or {}
	local duration = cfg.Duration or 4
	local color = Theme.Accent
	if cfg.Type == "Success" then
		color = Theme.Success
	elseif cfg.Type == "Error" then
		color = Theme.Danger
	end

	local wrap = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
	}, notifyHolder)

	local card = new("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(1, 40, 0, 0),
		BackgroundColor3 = Theme.Background,
		ClipsDescendants = true,
	}, wrap)
	corner(card, 8)
	new("UIStroke", {Color = Theme.Stroke, Thickness = 1}, card)

	local accent = new("Frame", {
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, card)

	new("TextLabel", {
		Size = UDim2.new(1, -24, 0, 18),
		Position = UDim2.new(0, 14, 0, 8),
		BackgroundTransparency = 1,
		Text = cfg.Title or "Notification",
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	new("TextLabel", {
		Size = UDim2.new(1, -24, 0, 30),
		Position = UDim2.new(0, 14, 0, 28),
		BackgroundTransparency = 1,
		Text = cfg.Content or "",
		TextColor3 = Theme.SubText,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, card)

	local barBg = new("Frame", {
		Size = UDim2.new(1, 0, 0, 3),
		Position = UDim2.new(0, 0, 1, -3),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
	}, card)
	local bar = new("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, barBg)

	tween(wrap, {Size = UDim2.new(1, 0, 0, 66)}, 0.25)
	tween(card, {Position = UDim2.new(0, 0, 0, 0)}, 0.35, Enum.EasingStyle.Back)
	tween(bar, {Size = UDim2.new(0, 0, 1, 0)}, duration, Enum.EasingStyle.Linear)

	task.delay(duration, function()
		if not wrap.Parent then
			return
		end
		tween(card, {Position = UDim2.new(1, 40, 0, 0)}, 0.3)
		task.wait(0.3)
		tween(wrap, {Size = UDim2.new(1, 0, 0, 0)}, 0.2)
		task.wait(0.2)
		wrap:Destroy()
	end)
end

--------------------------------------------------------------------------------
-- window
--------------------------------------------------------------------------------

--[[
CreateWindow config:
	Name            = "My Hub"            window title
	Subtitle        = "v1.0"              small text next to the title (optional)
	LoadingTitle    = "My Hub"            title on the loading screen
	LoadingSubtitle = "by me"             subtitle on the loading screen
	LoadingTime     = 1.8                 seconds the loading bar takes
	ConfigFolder    = "MyHub"             folder name (you choose it). Nested works: "MyHub/Configs"
	ConfigName      = "default"           file name used by SaveConfig/LoadConfig
	ConfigSaving    = true                auto-save elements that have a Flag
	ToggleKey       = Enum.KeyCode.RightShift
	KeySystem       = false
	KeySettings     = {
		Title = "Key System", Subtitle = "Enter your key", Note = "Join our discord",
		Key = {"abc", "def"}, SaveKey = true, KeyLink = "https://..." (copied on 'Get Key')
	}
]]
function Library:CreateWindow(cfg)
	cfg = cfg or {}
	local Window = {Flags = {}, Options = {}}
	local title = cfg.Name or "My Hub"
	local folder = cfg.ConfigFolder or "MyHub"
	local configName = cfg.ConfigName or "default"
	local configSaving = cfg.ConfigSaving ~= false
	local toggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift
	local connections = {}
	local loadingConfig = false
	local saveQueued = false

	ensureFolder(folder)

	local parent = getGuiParent()
	local guiName = "MyLibUI_" .. folder
	local old = parent:FindFirstChild(guiName)
	if old then
		old:Destroy()
	end
	local gui = new("ScreenGui", {
		Name = guiName,
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
	}, parent)

	------------------------------------------------------------------ loading
	do
		local lf = new("Frame", {
			Size = UDim2.new(0, 340, 0, 150),
			Position = UDim2.new(0.5, -170, 0.5, -75),
			BackgroundColor3 = Theme.Background,
		}, gui)
		corner(lf, 10)
		new("UIStroke", {Color = Theme.Stroke, Thickness = 1}, lf)

		new("TextLabel", {
			Size = UDim2.new(1, -30, 0, 30),
			Position = UDim2.new(0, 15, 0, 26),
			BackgroundTransparency = 1,
			Text = cfg.LoadingTitle or title,
			TextColor3 = Theme.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 22,
		}, lf)
		new("TextLabel", {
			Size = UDim2.new(1, -30, 0, 20),
			Position = UDim2.new(0, 15, 0, 60),
			BackgroundTransparency = 1,
			Text = cfg.LoadingSubtitle or "Loading...",
			TextColor3 = Theme.SubText,
			Font = Enum.Font.Gotham,
			TextSize = 13,
		}, lf)

		local barBg = new("Frame", {
			Size = UDim2.new(1, -60, 0, 6),
			Position = UDim2.new(0, 30, 0, 112),
			BackgroundColor3 = Theme.Element,
		}, lf)
		corner(barBg, 3)
		local fill = new("Frame", {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = Theme.Accent,
		}, barBg)
		corner(fill, 3)

		local tw = tween(fill, {Size = UDim2.new(1, 0, 1, 0)}, cfg.LoadingTime or 1.8, Enum.EasingStyle.Sine)
		tw.Completed:Wait()
		task.wait(0.15)
		fadeOut(lf, 0.35)
		task.wait(0.4)
		lf:Destroy()
	end

	------------------------------------------------------------------ key system
	local function runKeySystem()
		local ks = cfg.KeySettings
		if not cfg.KeySystem or not ks then
			return true
		end
		local keys = ks.Key or {}
		if type(keys) == "string" then
			keys = {keys}
		end
		local function valid(k)
			for _, v in ipairs(keys) do
				if v == k then
					return true
				end
			end
			return false
		end

		local keyFile = folder .. "/key.txt"
		if ks.SaveKey ~= false and hasFS() and isfile(keyFile) then
			local ok, saved = pcall(readfile, keyFile)
			if ok and valid(saved) then
				return true
			end
		end

		local passed = false
		local closed = false

		local kf = new("Frame", {
			Size = UDim2.new(0, 340, 0, 220),
			Position = UDim2.new(0.5, -170, 0.5, -110),
			BackgroundColor3 = Theme.Background,
		}, gui)
		corner(kf, 10)
		new("UIStroke", {Color = Theme.Stroke, Thickness = 1}, kf)

		new("TextLabel", {
			Size = UDim2.new(1, -50, 0, 26),
			Position = UDim2.new(0, 16, 0, 14),
			BackgroundTransparency = 1,
			Text = ks.Title or "Key System",
			TextColor3 = Theme.Text,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, kf)
		new("TextLabel", {
			Size = UDim2.new(1, -32, 0, 18),
			Position = UDim2.new(0, 16, 0, 42),
			BackgroundTransparency = 1,
			Text = ks.Subtitle or "Enter your key to continue",
			TextColor3 = Theme.SubText,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, kf)

		local xb = new("TextButton", {
			Size = UDim2.new(0, 26, 0, 26),
			Position = UDim2.new(1, -34, 0, 8),
			BackgroundColor3 = Theme.Danger,
			BackgroundTransparency = 1,
			Text = "X",
			TextColor3 = Theme.SubText,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			AutoButtonColor = false,
		}, kf)
		corner(xb, 6)
		xb.MouseEnter:Connect(function()
			tween(xb, {BackgroundTransparency = 0}, 0.12)
			xb.TextColor3 = Color3.new(1, 1, 1)
		end)
		xb.MouseLeave:Connect(function()
			tween(xb, {BackgroundTransparency = 1}, 0.12)
			xb.TextColor3 = Theme.SubText
		end)
		xb.MouseButton1Click:Connect(function()
			closed = true
		end)

		local box = new("TextBox", {
			Size = UDim2.new(1, -32, 0, 36),
			Position = UDim2.new(0, 16, 0, 72),
			BackgroundColor3 = Theme.Element,
			Text = "",
			PlaceholderText = "Enter key...",
			PlaceholderColor3 = Theme.SubText,
			TextColor3 = Theme.Text,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			ClearTextOnFocus = false,
		}, kf)
		corner(box, 6)
		local boxStroke = new("UIStroke", {Color = Theme.Stroke, Thickness = 1}, box)

		new("TextLabel", {
			Size = UDim2.new(1, -32, 0, 30),
			Position = UDim2.new(0, 16, 0, 114),
			BackgroundTransparency = 1,
			Text = ks.Note or "",
			TextColor3 = Theme.SubText,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
		}, kf)

		local hasLink = ks.KeyLink ~= nil
		local submit = new("TextButton", {
			Size = hasLink and UDim2.new(0.5, -22, 0, 34) or UDim2.new(1, -32, 0, 34),
			Position = UDim2.new(0, 16, 1, -50),
			BackgroundColor3 = Theme.Accent,
			Text = "Submit",
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			AutoButtonColor = false,
		}, kf)
		corner(submit, 6)

		if hasLink then
			local getKey = new("TextButton", {
				Size = UDim2.new(0.5, -22, 0, 34),
				Position = UDim2.new(0.5, 6, 1, -50),
				BackgroundColor3 = Theme.Element,
				Text = "Get Key",
				TextColor3 = Theme.Text,
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				AutoButtonColor = false,
			}, kf)
			corner(getKey, 6)
			getKey.MouseButton1Click:Connect(function()
				if type(setclipboard) == "function" then
					setclipboard(ks.KeyLink)
					Library:Notify({Title = "Link copied", Content = "The key link is in your clipboard.", Type = "Success"})
				else
					Library:Notify({Title = "Key link", Content = tostring(ks.KeyLink), Duration = 8})
				end
			end)
		end

		local function trySubmit()
			if valid(box.Text) then
				if ks.SaveKey ~= false and hasFS() then
					pcall(writefile, keyFile, box.Text)
				end
				passed = true
			else
				boxStroke.Color = Theme.Danger
				tween(boxStroke, {Color = Theme.Stroke}, 0.8)
				Library:Notify({Title = "Invalid key", Content = "That key is not correct.", Type = "Error"})
			end
		end
		submit.MouseButton1Click:Connect(trySubmit)
		box.FocusLost:Connect(function(enter)
			if enter then
				trySubmit()
			end
		end)

		repeat
			task.wait(0.1)
		until passed or closed

		fadeOut(kf, 0.3)
		task.wait(0.35)
		kf:Destroy()
		return passed
	end

	if not runKeySystem() then
		gui:Destroy()
		-- key window was closed: stop the calling script here
		while true do
			task.wait(9e9)
		end
	end

	------------------------------------------------------------------ main window
	local FULL = UDim2.new(0, 460, 0, 300)
	local MINI = UDim2.new(0, 460, 0, 34)

	local main = new("Frame", {
		Size = UDim2.new(0, 430, 0, 280),
		Position = UDim2.new(0.5, -230, 0.5, -150),
		BackgroundColor3 = Theme.Background,
		ClipsDescendants = true,
	}, gui)
	corner(main, 10)
	new("UIStroke", {Color = Theme.Stroke, Thickness = 1}, main)
	tween(main, {Size = FULL}, 0.4, Enum.EasingStyle.Back)

	local top = new("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = Theme.Topbar,
		BorderSizePixel = 0,
	}, main)
	new("TextLabel", {
		Size = UDim2.new(0, 200, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundTransparency = 1,
		Text = title,
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, top)
	if cfg.Subtitle then
		new("TextLabel", {
			Size = UDim2.new(0, 150, 1, 0),
			Position = UDim2.new(0, 12 + math.min(#title * 8, 190), 0, 1),
			BackgroundTransparency = 1,
			Text = cfg.Subtitle,
			TextColor3 = Theme.SubText,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, top)
	end
	new("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
	}, top)
	makeDraggable(top, main)

	local function ctrlButton(text, xOff)
		local b = new("TextButton", {
			Size = UDim2.new(0, 26, 0, 26),
			Position = UDim2.new(1, xOff, 0, 4),
			BackgroundColor3 = Theme.ElementHover,
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = Theme.SubText,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			AutoButtonColor = false,
		}, top)
		corner(b, 6)
		return b
	end

	local closeBtn = ctrlButton("X", -32)
	local minBtn = ctrlButton("_", -62)

	closeBtn.MouseEnter:Connect(function()
		closeBtn.BackgroundColor3 = Theme.Danger
		tween(closeBtn, {BackgroundTransparency = 0}, 0.12)
		closeBtn.TextColor3 = Color3.new(1, 1, 1)
	end)
	closeBtn.MouseLeave:Connect(function()
		tween(closeBtn, {BackgroundTransparency = 1}, 0.12)
		closeBtn.TextColor3 = Theme.SubText
	end)
	minBtn.MouseEnter:Connect(function()
		tween(minBtn, {BackgroundTransparency = 0}, 0.12)
		minBtn.TextColor3 = Theme.Text
	end)
	minBtn.MouseLeave:Connect(function()
		tween(minBtn, {BackgroundTransparency = 1}, 0.12)
		minBtn.TextColor3 = Theme.SubText
	end)

	local minimized = false
	minBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		tween(main, {Size = minimized and MINI or FULL}, 0.25)
	end)

	function Window:Destroy()
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		gui:Destroy()
	end
	closeBtn.MouseButton1Click:Connect(function()
		Window:Destroy()
	end)

	function Window:SetVisible(v)
		main.Visible = v
	end

	table.insert(connections, UIS.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == toggleKey then
			main.Visible = not main.Visible
		end
	end))

	-- floating button for touch-only devices
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		local fb = new("TextButton", {
			Size = UDim2.new(0, 42, 0, 42),
			Position = UDim2.new(0, 12, 0.5, -21),
			BackgroundColor3 = Theme.Accent,
			Text = "UI",
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			AutoButtonColor = false,
		}, gui)
		corner(fb, 21)
		fb.MouseButton1Click:Connect(function()
			main.Visible = not main.Visible
		end)
	end

	-- body
	local body = new("Frame", {
		Size = UDim2.new(1, 0, 1, -34),
		Position = UDim2.new(0, 0, 0, 34),
		BackgroundTransparency = 1,
	}, main)

	local tabBar = new("ScrollingFrame", {
		Size = UDim2.new(0, 112, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, body)
	new("UIListLayout", {Padding = UDim.new(0, 4)}, tabBar)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 4),
	}, tabBar)

	new("Frame", {
		Size = UDim2.new(0, 1, 1, 0),
		Position = UDim2.new(0, 112, 0, 0),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
	}, body)

	local pages = new("Frame", {
		Size = UDim2.new(1, -124, 1, -12),
		Position = UDim2.new(0, 118, 0, 6),
		BackgroundTransparency = 1,
	}, body)

	------------------------------------------------------------------ config
	function Window:SaveConfig(name)
		if not hasFS() then
			return false
		end
		name = name or configName
		local ok, enc = pcall(function()
			return HttpService:JSONEncode(Window.Flags)
		end)
		if not ok then
			return false
		end
		ensureFolder(folder)
		return pcall(writefile, folder .. "/" .. name .. ".json", enc)
	end

	function Window:LoadConfig(name)
		if not hasFS() then
			return false
		end
		name = name or configName
		local path = folder .. "/" .. name .. ".json"
		if not isfile(path) then
			return false
		end
		local ok, data = pcall(function()
			return HttpService:JSONDecode(readfile(path))
		end)
		if not ok or type(data) ~= "table" then
			return false
		end
		loadingConfig = true
		for flag, value in pairs(data) do
			local setter = Window.Options[flag]
			if setter then
				pcall(setter, value)
			end
		end
		loadingConfig = false
		return true
	end

	function Window:GetConfigs()
		local out = {}
		if hasFS() and type(listfiles) == "function" then
			local ok, files = pcall(listfiles, folder)
			if ok then
				for _, f in ipairs(files) do
					local n = tostring(f):match("([^/\\]+)%.json$")
					if n then
						table.insert(out, n)
					end
				end
			end
		end
		return out
	end

	local function queueSave()
		if not configSaving or loadingConfig or saveQueued then
			return
		end
		saveQueued = true
		task.delay(1, function()
			saveQueued = false
			Window:SaveConfig()
		end)
	end

	local function register(flag, setter)
		if flag then
			Window.Options[flag] = setter
		end
	end

	function Window:Notify(c)
		Library:Notify(c)
	end

	------------------------------------------------------------------ tabs
	local tabs = {}

	local function baseElement(page, height)
		local f = new("Frame", {
			Size = UDim2.new(1, -8, 0, height),
			BackgroundColor3 = Theme.Element,
			ClipsDescendants = true,
		}, page)
		corner(f, 6)
		new("UIStroke", {
			Color = Theme.Stroke, Thickness = 1, Transparency = 0.5,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}, f)
		return f
	end

	local function hoverable(frame, button)
		button.MouseEnter:Connect(function()
			tween(frame, {BackgroundColor3 = Theme.ElementHover}, 0.12)
		end)
		button.MouseLeave:Connect(function()
			tween(frame, {BackgroundColor3 = Theme.Element}, 0.12)
		end)
	end

	local function nameLabel(parentObj, text, width)
		return new("TextLabel", {
			Size = width or UDim2.new(1, -24, 1, 0),
			Position = UDim2.new(0, 12, 0, 0),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = Theme.Text,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, parentObj)
	end

	function Window:CreateTab(name)
		local Tab = {}

		local btn = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundColor3 = Theme.Element,
			BackgroundTransparency = 1,
			Text = name,
			TextColor3 = Theme.SubText,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
		}, tabBar)
		corner(btn, 6)
		new("UIPadding", {PaddingLeft = UDim.new(0, 14)}, btn)
		local indicator = new("Frame", {
			Size = UDim2.new(0, 3, 0, 16),
			Position = UDim2.new(0, -10, 0.5, -8),
			BackgroundColor3 = Theme.Accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}, btn)
		corner(indicator, 2)

		local page = new("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.Stroke,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
		}, pages)
		new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, page)
		new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 4)}, page)

		local entry = {btn = btn, page = page, indicator = indicator}
		table.insert(tabs, entry)

		local function select()
			for _, t in ipairs(tabs) do
				local on = (t == entry)
				t.page.Visible = on
				tween(t.btn, {BackgroundTransparency = on and 0 or 1}, 0.15)
				tween(t.indicator, {BackgroundTransparency = on and 0 or 1}, 0.15)
				t.btn.TextColor3 = on and Theme.Text or Theme.SubText
			end
		end
		btn.MouseButton1Click:Connect(select)
		if #tabs == 1 then
			select()
		end

		-------------------------------------------------------- section / label
		function Tab:CreateSection(text)
			local l = new("TextLabel", {
				Size = UDim2.new(1, -8, 0, 22),
				BackgroundTransparency = 1,
				Text = string.upper(text),
				TextColor3 = Theme.SubText,
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
			}, page)
			new("UIPadding", {PaddingLeft = UDim.new(0, 4)}, l)
		end

		function Tab:CreateLabel(text)
			local f = baseElement(page, 30)
			local l = nameLabel(f, text)
			l.TextColor3 = Theme.SubText
			local obj = {}
			function obj:Set(t)
				l.Text = t
			end
			return obj
		end

		-------------------------------------------------------- button
		function Tab:CreateButton(o)
			local f = baseElement(page, 34)
			nameLabel(f, o.Name or "Button")
			local b = new("TextButton", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
			}, f)
			hoverable(f, b)
			b.MouseButton1Click:Connect(function()
				f.BackgroundColor3 = Theme.Accent
				tween(f, {BackgroundColor3 = Theme.ElementHover}, 0.35)
				fire(o.Callback)
			end)
			local obj = {}
			function obj:SetText(t)
				f:FindFirstChildOfClass("TextLabel").Text = t
			end
			return obj
		end

		-------------------------------------------------------- toggle
		function Tab:CreateToggle(o)
			local state = (o.Default or o.CurrentValue) and true or false
			local f = baseElement(page, 34)
			nameLabel(f, o.Name or "Toggle")

			local track = new("Frame", {
				Size = UDim2.new(0, 40, 0, 20),
				Position = UDim2.new(1, -52, 0.5, -10),
				BackgroundColor3 = state and Theme.Accent or Theme.Off,
			}, f)
			corner(track, 10)
			local knob = new("Frame", {
				Size = UDim2.new(0, 14, 0, 14),
				Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
				BackgroundColor3 = Color3.new(1, 1, 1),
			}, track)
			corner(knob, 7)

			local b = new("TextButton", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
			}, f)
			hoverable(f, b)

			local obj = {}
			local function apply(v, notify)
				state = v and true or false
				tween(track, {BackgroundColor3 = state and Theme.Accent or Theme.Off}, 0.2)
				tween(knob, {Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)},
					0.2, Enum.EasingStyle.Back)
				if o.Flag then
					Window.Flags[o.Flag] = state
				end
				if notify then
					fire(o.Callback, state)
					if o.Flag then
						queueSave()
					end
				end
			end
			function obj:Set(v)
				apply(v, true)
			end
			function obj:Get()
				return state
			end
			b.MouseButton1Click:Connect(function()
				apply(not state, true)
			end)
			if o.Flag then
				Window.Flags[o.Flag] = state
			end
			register(o.Flag, function(v)
				obj:Set(v)
			end)
			return obj
		end

		-------------------------------------------------------- slider
		function Tab:CreateSlider(o)
			local range = o.Range or {o.Min or 0, o.Max or 100}
			local min, max = range[1], range[2]
			local inc = o.Increment or 1
			local suffix = o.Suffix or ""
			local value = math.clamp(round(o.Default or o.CurrentValue or min, inc), min, max)

			local f = baseElement(page, 50)
			local nl = nameLabel(f, o.Name or "Slider", UDim2.new(0.6, -12, 0, 28))
			local vl = new("TextLabel", {
				Size = UDim2.new(0.4, -12, 0, 28),
				Position = UDim2.new(0.6, 0, 0, 0),
				BackgroundTransparency = 1,
				Text = tostring(value) .. suffix,
				TextColor3 = Theme.SubText,
				Font = Enum.Font.Gotham,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Right,
			}, f)

			local track = new("Frame", {
				Size = UDim2.new(1, -24, 0, 6),
				Position = UDim2.new(0, 12, 0, 34),
				BackgroundColor3 = Theme.Off,
			}, f)
			corner(track, 3)
			local fill = new("Frame", {
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundColor3 = Theme.Accent,
			}, track)
			corner(fill, 3)
			new("Frame", {
				Size = UDim2.new(0, 12, 0, 12),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(1, 0, 0.5, 0),
				BackgroundColor3 = Color3.new(1, 1, 1),
			}, fill)
			corner(fill:FindFirstChildOfClass("Frame"), 6)

			local hit = new("Frame", {
				Size = UDim2.new(1, -24, 0, 24),
				Position = UDim2.new(0, 12, 0, 25),
				BackgroundTransparency = 1,
			}, f)

			local function render()
				local frac = 0
				if max > min then
					frac = (value - min) / (max - min)
				end
				fill.Size = UDim2.new(frac, 0, 1, 0)
				vl.Text = tostring(value) .. suffix
			end
			render()

			local obj = {}
			local function setValue(v, notify)
				v = math.clamp(round(v, inc), min, max)
				local changed = (v ~= value)
				value = v
				render()
				if o.Flag then
					Window.Flags[o.Flag] = value
				end
				if notify and changed then
					fire(o.Callback, value)
					if o.Flag then
						queueSave()
					end
				end
			end
			function obj:Set(v)
				setValue(v, true)
			end
			function obj:Get()
				return value
			end

			local dragging = false
			local function fromInput(pos)
				local rel = math.clamp((pos.X - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
				setValue(min + (max - min) * rel, true)
			end
			hit.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					page.ScrollingEnabled = false
					fromInput(input.Position)
					input.Changed:Connect(function()
						if input.UserInputState == Enum.UserInputState.End then
							dragging = false
							page.ScrollingEnabled = true
						end
					end)
				end
			end)
			table.insert(connections, UIS.InputChanged:Connect(function(input)
				if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
					fromInput(input.Position)
				end
			end))

			if o.Flag then
				Window.Flags[o.Flag] = value
			end
			register(o.Flag, function(v)
				obj:Set(v)
			end)
			return obj
		end

		-------------------------------------------------------- dropdown
		function Tab:CreateDropdown(o)
			local multi = o.Multi or o.MultipleOptions or false
			local options = o.Options or {}
			local selected = {}
			local isOpen = false
			local buttons = {}

			local f = baseElement(page, 34)
			local head = new("TextButton", {
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
			}, f)
			nameLabel(head, o.Name or "Dropdown", UDim2.new(0.5, -12, 1, 0))
			local current = new("TextLabel", {
				Size = UDim2.new(0.5, -34, 1, 0),
				Position = UDim2.new(0.5, 0, 0, 0),
				BackgroundTransparency = 1,
				Text = "None",
				TextColor3 = Theme.SubText,
				Font = Enum.Font.Gotham,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, head)
			local arrow = new("TextLabel", {
				Size = UDim2.new(0, 20, 1, 0),
				Position = UDim2.new(1, -26, 0, 0),
				BackgroundTransparency = 1,
				Text = ">",
				TextColor3 = Theme.SubText,
				Font = Enum.Font.GothamBold,
				TextSize = 14,
			}, head)

			local list = new("ScrollingFrame", {
				Size = UDim2.new(1, -16, 0, 0),
				Position = UDim2.new(0, 8, 0, 38),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 2,
				CanvasSize = UDim2.new(0, 0, 0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
			}, f)
			new("UIListLayout", {Padding = UDim.new(0, 3)}, list)

			local function listHeight()
				return math.min(#options, 5) * 27
			end

			local function setOpen(state)
				isOpen = state
				local h = listHeight()
				list.Size = UDim2.new(1, -16, 0, h)
				tween(f, {Size = UDim2.new(1, -8, 0, state and (34 + 4 + h + 6) or 34)}, 0.22)
				tween(arrow, {Rotation = state and 90 or 0}, 0.2)
			end

			local function getList()
				local out = {}
				for _, opt in ipairs(options) do
					if selected[opt] then
						table.insert(out, opt)
					end
				end
				return out
			end

			local function refreshVisual()
				local l = getList()
				if multi then
					current.Text = (#l > 0) and table.concat(l, ", ") or "None"
				else
					current.Text = l[1] and tostring(l[1]) or "None"
				end
				for opt, b in pairs(buttons) do
					local on = selected[opt]
					tween(b, {BackgroundColor3 = on and Theme.Accent or Theme.Background}, 0.15)
					b.TextColor3 = on and Color3.new(1, 1, 1) or Theme.SubText
				end
			end

			local function commit(notify)
				refreshVisual()
				local val
				if multi then
					val = getList()
				else
					val = getList()[1]
				end
				if o.Flag then
					Window.Flags[o.Flag] = val
				end
				if notify then
					fire(o.Callback, val)
					if o.Flag then
						queueSave()
					end
				end
			end

			local function build()
				for _, b in pairs(buttons) do
					b:Destroy()
				end
				buttons = {}
				for _, opt in ipairs(options) do
					local b = new("TextButton", {
						Size = UDim2.new(1, -4, 0, 24),
						BackgroundColor3 = Theme.Background,
						Text = tostring(opt),
						TextColor3 = Theme.SubText,
						Font = Enum.Font.Gotham,
						TextSize = 12,
						AutoButtonColor = false,
					}, list)
					corner(b, 5)
					buttons[opt] = b
					b.MouseButton1Click:Connect(function()
						if multi then
							selected[opt] = (not selected[opt]) or nil
						else
							selected = {}
							selected[opt] = true
							setOpen(false)
						end
						commit(true)
					end)
				end
			end

			head.MouseButton1Click:Connect(function()
				setOpen(not isOpen)
			end)
			hoverable(f, head)

			-- defaults
			local def = o.Default or o.CurrentOption
			if type(def) == "table" then
				for _, v in ipairs(def) do
					selected[v] = true
					if not multi then
						break
					end
				end
			elseif def ~= nil then
				selected[def] = true
			end
			build()
			commit(false)

			local obj = {}
			function obj:Set(v)
				selected = {}
				if type(v) == "table" then
					for _, x in ipairs(v) do
						selected[x] = true
						if not multi then
							break
						end
					end
				elseif v ~= nil then
					selected[v] = true
				end
				commit(true)
			end
			function obj:Get()
				if multi then
					return getList()
				end
				return getList()[1]
			end
			function obj:Refresh(newOptions)
				options = newOptions or {}
				local keep = {}
				for _, opt in ipairs(options) do
					if selected[opt] then
						keep[opt] = true
					end
				end
				selected = keep
				build()
				commit(false)
				if isOpen then
					setOpen(true)
				end
			end
			register(o.Flag, function(v)
				obj:Set(v)
			end)
			return obj
		end

		return Tab
	end

	return Window
end

return Library

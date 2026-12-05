local Library = {}

local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")

local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	return obj
end

local function makeDraggable(handle, target)
	local dragging, startPos, startInput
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

function Library:CreateWindow(cfg)
	local Window = {}
	local gui = new("ScreenGui", {Name = "MyLib", ResetOnSpawn = false},
		Players.LocalPlayer:WaitForChild("PlayerGui"))

	local main = new("Frame", {
		Size = UDim2.new(0, 420, 0, 280),
		Position = UDim2.new(0.5, -210, 0.5, -140),
		BackgroundColor3 = Color3.fromRGB(25, 25, 30),
	}, gui)
	new("UICorner", {CornerRadius = UDim.new(0, 8)}, main)

	local top = new("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Color3.fromRGB(35, 35, 42),
	}, main)
	new("UICorner", {CornerRadius = UDim.new(0, 8)}, top)
	new("TextLabel", {
		Size = UDim2.new(1, -10, 1, 0), Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1, Text = cfg.Name or "Window",
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold,
		TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
	}, top)
	makeDraggable(top, main)

	local tabBar = new("Frame", {
		Size = UDim2.new(0, 100, 1, -30), Position = UDim2.new(0, 0, 0, 30),
		BackgroundTransparency = 1,
	}, main)
	new("UIListLayout", {Padding = UDim.new(0, 4)}, tabBar)

	local pages = new("Frame", {
		Size = UDim2.new(1, -110, 1, -40), Position = UDim2.new(0, 105, 0, 35),
		BackgroundTransparency = 1,
	}, main)

	local allPages = {}

	function Window:CreateTab(name)
		local Tab = {}
		local btn = new("TextButton", {
			Size = UDim2.new(1, -8, 0, 28), BackgroundColor3 = Color3.fromRGB(40, 40, 48),
			Text = name, TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.Gotham, TextSize = 13,
		}, tabBar)
		new("UICorner", {CornerRadius = UDim.new(0, 6)}, btn)

		local page = new("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			ScrollBarThickness = 3, Visible = false,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, pages)
		new("UIListLayout", {Padding = UDim.new(0, 6)}, page)
		table.insert(allPages, page)

		btn.MouseButton1Click:Connect(function()
			for _, p in ipairs(allPages) do p.Visible = false end
			page.Visible = true
		end)
		if #allPages == 1 then page.Visible = true end

		function Tab:CreateButton(o)
			local b = new("TextButton", {
				Size = UDim2.new(1, -6, 0, 32), BackgroundColor3 = Color3.fromRGB(45, 45, 54),
				Text = o.Name, TextColor3 = Color3.new(1, 1, 1),
				Font = Enum.Font.Gotham, TextSize = 13,
			}, page)
			new("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
			b.MouseButton1Click:Connect(function()
				if o.Callback then o.Callback() end
			end)
		end

		function Tab:CreateToggle(o)
			local state = o.Default or false
			local b = new("TextButton", {
				Size = UDim2.new(1, -6, 0, 32), BackgroundColor3 = Color3.fromRGB(45, 45, 54),
				Text = o.Name, TextColor3 = Color3.new(1, 1, 1),
				Font = Enum.Font.Gotham, TextSize = 13,
			}, page)
			new("UICorner", {CornerRadius = UDim.new(0, 6)}, b)
			local dot = new("Frame", {
				Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(1, -26, 0.5, -9),
				BackgroundColor3 = state and Color3.fromRGB(0, 200, 120) or Color3.fromRGB(90, 90, 100),
			}, b)
			new("UICorner", {CornerRadius = UDim.new(1, 0)}, dot)
			b.MouseButton1Click:Connect(function()
				state = not state
				TweenService:Create(dot, TweenInfo.new(0.15), {
					BackgroundColor3 = state and Color3.fromRGB(0, 200, 120) or Color3.fromRGB(90, 90, 100)
				}):Play()
				if o.Callback then o.Callback(state) end
			end)
		end

		return Tab
	end

	return Window
end

return Library

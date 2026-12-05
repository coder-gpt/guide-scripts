local UI_URL = "https://raw.githubusercontent.com/coder-gpt/guide-scripts/refs/heads/main/trr/ui.lua?v=" .. tostring(os.clock())

local function loadUI()
	local okGet, body = pcall(function()
		return game:HttpGet(UI_URL)
	end)

	if not okGet or type(body) ~= "string" or body == "" then
		warn("[Guide-Scripts Loader] Failed to fetch ui.lua from GitHub.")
		return
	end

	local trimmed = body:match("^%s*(.-)%s*$")
	if trimmed:sub(1, 1) == "<" or trimmed:lower():sub(1, 9) == "<!doctype" then
		warn("[Guide-Scripts Loader] Unexpected HTML response received instead of Lua.")
		return
	end

	local fn, loadErr = loadstring(body)
	if not fn then
		warn("[Guide-Scripts Loader] Syntax/load error in ui.lua: " .. tostring(loadErr))
		return
	end

	local okRun, runErr = pcall(fn)
	if not okRun then
		warn("[Guide-Scripts Loader] Runtime error while running ui.lua: " .. tostring(runErr))
	end
end

loadUI()

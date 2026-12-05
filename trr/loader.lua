local UI_URL = "https://guidescripts-key-system.free.je/ui.php?game=trr"

local function loadUI()
	local okGet, body = pcall(function()
		return game:HttpGet(UI_URL)
	end)

	if not okGet or type(body) ~= "string" or body == "" then
		warn("[Guide-Scripts Loader] Failed to fetch ui.lua from server.")
		return
	end

	-- Catch cases where a host returns an HTML challenge/error page instead of Lua
	local trimmed = body:match("^%s*(.-)%s*$")
	if trimmed:sub(1, 1) == "<" or trimmed:lower():sub(1, 9) == "<!doctype" then
		warn("[Guide-Scripts Loader] Server returned HTML instead of Lua (possible anti-bot/challenge page).")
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

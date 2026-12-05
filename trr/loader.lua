local UI_URL = "https://raw.githubusercontent.com/coder-gpt/guide-scripts/refs/heads/main/trr/ui.lua?v=" .. tostring(os.clock())

warn("[Guide-Scripts Loader] Fetching ui.lua...")
local body = game:HttpGet(UI_URL)
assert(type(body) == "string" and #body > 0, "[Guide-Scripts Loader] Fetched ui.lua was empty.")

warn("[Guide-Scripts Loader] Compiling and starting ui.lua...")
local fn = loadstring(body)
assert(type(fn) == "function", "[Guide-Scripts Loader] Failed to compile ui.lua.")
fn()

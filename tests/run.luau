-- BALL HUNT — Lune test runner.
-- Run with: powershell -ExecutionPolicy Bypass -File scripts/test.ps1
-- (or: tools\bin\lune.exe run tests/run)
--
-- 1. Compiles every .luau source file with Luau to catch syntax errors.
-- 2. Runs the pure-logic specs (Config, MatchSim, BotBrain, full bot matches).

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local T = {}

function T.ok(cond, msg)
	if not cond then
		error(msg or "expected a truthy value", 2)
	end
end

function T.equal(actual, expected, msg)
	if actual ~= expected then
		error(string.format("%s\n    expected: %s\n    actual:   %s", msg or "values differ", tostring(expected), tostring(actual)), 2)
	end
end

function T.near(actual, expected, tol, msg)
	tol = tol or 1e-6
	if type(actual) ~= "number" or actual ~= actual then
		error(string.format("%s\n    expected: %s ± %s\n    actual:   %s", msg or "numbers differ", tostring(expected), tostring(tol), tostring(actual)), 2)
	end
	if math.abs(actual - expected) > tol then
		error(string.format("%s\n    expected: %s ± %s\n    actual:   %s", msg or "numbers differ", tostring(expected), tostring(tol), tostring(actual)), 2)
	end
end

function T.isNil(value, msg)
	if value ~= nil then
		error(string.format("%s\n    expected nil, got %s", msg or "expected nil", tostring(value)), 2)
	end
end

function T.notNil(value, msg)
	if value == nil then
		error(msg or "expected a non-nil value", 2)
	end
	return value
end

function T.contains(list, value, msg)
	for _, item in ipairs(list) do
		if item == value then
			return
		end
	end
	error(string.format("%s\n    %s not found in list", msg or "value missing", tostring(value)), 2)
end

local passed = 0
local failures = {}

local function record(name, ok, err)
	if ok then
		passed += 1
		print(string.format("  PASS  %s", name))
	else
		table.insert(failures, { name = name, err = tostring(err) })
		print(string.format("  FAIL  %s\n        %s", name, tostring(err):gsub("\n", "\n        ")))
	end
end

local function collectFiles(dir, ext, out)
	for _, name in ipairs(fs.readDir(dir)) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			collectFiles(path, ext, out)
		elseif string.sub(name, -#ext) == ext then
			table.insert(out, path)
		end
	end
	return out
end

print("== Syntax compile (Luau via @lune/luau) ==")
local files = {}
collectFiles("src", ".luau", files)
if fs.isDir("viewer/src") then
	collectFiles("viewer/src", ".luau", files)
end
table.sort(files)
for _, path in ipairs(files) do
	local source = fs.readFile(path)
	local ok, err = pcall(luau.compile, source)
	record("compile " .. path, ok, err)
end

-- Roblox enum members cannot be resolved outside Studio, so the Lune runner
-- keeps an allow-list of every Enum.<Type>.<Item> the source is allowed to use.
-- Catches typos such as Enum.Material.Smooth (the real member is SmoothPlastic)
-- that Luau's syntax compile accepts and Studio only rejects at runtime.
local ENUM_ALLOW = {
	ApplyStrokeMode = { Contextual = true },
	CameraType = { Scriptable = true },
	CoreGuiType = { All = true, Backpack = true, PlayerList = true },
	EasingDirection = { In = true, Out = true },
	EasingStyle = { Quad = true },
	Font = { FredokaOne = true, GothamBlack = true, GothamBold = true, GothamMedium = true },
	KeyCode = {
		A = true, D = true, Down = true, E = true, Five = true, Four = true,
		Left = true, One = true, Right = true, S = true, Space = true,
		Three = true, Two = true, Up = true, W = true,
	},
	Material = { ForceField = true, Neon = true, SmoothPlastic = true },
	NormalId = { Back = true, Front = true, Left = true, Right = true },
	PartType = { Ball = true, Block = true, Cylinder = true },
	RaycastFilterType = { Exclude = true },
	ResamplerMode = { Pixelated = true },
	ScaleType = { Fit = true, Stretch = true },
	SurfaceGuiSizingMode = { FixedSize = true, PixelsPerStud = true },
	SurfaceType = { Smooth = true },
	TextXAlignment = { Center = true, Left = true, Right = true },
	TextYAlignment = { Center = true, Top = true },
	UserInputType = { Keyboard = true, MouseButton1 = true, MouseButton2 = true, MouseMovement = true, Touch = true },
	ZIndexBehavior = { Sibling = true },
}

print("\n== Roblox enum member check ==")
for _, path in ipairs(files) do
	local source = fs.readFile(path)
	local ok = true
	local detail = nil
	for enumType, item in string.gmatch(source, "Enum%.(%w+)%.(%w+)") do
		local allowed = ENUM_ALLOW[enumType]
		if not allowed or not allowed[item] then
			ok = false
			detail = string.format("%s: Enum.%s.%s is not in the runner allow-list", path, enumType, item)
			break
		end
	end
	record("enums " .. path, ok, detail)
end

print("\n== Logic specs ==")
local suites = {
	require("./spec_config"),
	require("./spec_world"),
	require("./spec_sprites"),
	require("./spec_animator"),
	require("./spec_matchmaking"),
	require("./spec_simulation"),
	require("./spec_rules"),
	require("./spec_kick"),
	require("./spec_goal_reset"),
	require("./spec_bots"),
}

for _, suite in ipairs(suites) do
	print(string.format("\n[%s]", suite.name))
	for _, case in ipairs(suite.tests) do
		local ok, err = xpcall(function()
			case[2](T)
		end, function(e)
			return tostring(e)
		end)
		record(case[1], ok, err)
	end
end

print(string.format("\n%d passed, %d failed", passed, #failures))
if #failures > 0 then
	print("Failures:")
	for _, f in ipairs(failures) do
		print(string.format("  - %s: %s", f.name, f.err))
	end
	process.exit(1)
end

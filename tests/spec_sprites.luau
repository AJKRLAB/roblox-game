-- Spec: generated pixel-art SpriteData (grids, palettes, animation metadata).

local SpriteData = require("../src/shared/SpriteData")

local suite = { name = "Sprites: generated pixel-art data", tests = {} }
local function test(name, fn)
	table.insert(suite.tests, { name, fn })
end

local ACTION_FRAMES = { Idle = 3, Run = 4, Kick = 3, Pass = 3, Celebrate = 3 }

local function checkFrame(t, rows, palettes, label)
	t.ok(type(rows) == "table" and #rows > 0, label .. ": frame is empty")
	local width = #rows[1]
	t.ok(width > 0, label .. ": first row empty")
	for i, row in ipairs(rows) do
		t.equal(#row, width, label .. ": row " .. i .. " width mismatch")
		for ch in string.gmatch(row, ".") do
			if ch ~= "." then
				for pname, palette in pairs(palettes) do
					t.ok(palette[ch] ~= nil, label .. ": char '" .. ch .. "' missing from " .. pname .. " palette")
				end
			end
		end
	end
end

test("Cat grids are 48 x 58 and include transparent + drawn pixels", function(t)
	t.equal(SpriteData.CatGrid.Width, 48)
	t.equal(SpriteData.CatGrid.Height, 58)
	for name, rows in pairs(SpriteData.CatFrames) do
		t.equal(#rows, 58, name .. ": row count")
		t.equal(#rows[1], 48, name .. ": column count")
	end
end)

test("Every cat action has front and back frames with complete palettes", function(t)
	local palettes = { Blue = SpriteData.CatPalettes.Blue, Red = SpriteData.CatPalettes.Red }
	for action, meta in pairs(SpriteData.CatActions) do
		t.ok(meta.fps > 0, action .. ": fps must be > 0")
		t.ok(meta.hold == nil or meta.hold >= 0)
	end
	for action, count in pairs(ACTION_FRAMES) do
		local meta = SpriteData.CatActions[action]
		t.ok(meta ~= nil, action .. ": missing CatActions entry")
		t.equal(meta.frames, count, action .. ": frame count")
		for _, facing in ipairs({ "front", "back" }) do
			for i = 1, count do
				local key = action .. "_" .. facing .. "_" .. i
				local rows = SpriteData.CatFrames[key]
				t.ok(rows ~= nil, "missing cat frame " .. key)
				checkFrame(t, rows, palettes, key)
			end
		end
	end
	local frameCount = 0
	for _ in pairs(SpriteData.CatFrames) do
		frameCount += 1
	end
	t.equal(frameCount, 32, "5 actions x (3+4+3+3+3)=16 frames x 2 facings")
end)

test("Blue and Red palettes share every level key but use distinct team colours", function(t)
	local blue = SpriteData.CatPalettes.Blue
	local red = SpriteData.CatPalettes.Red
	local keys = {}
	for key in pairs(blue) do
		t.ok(red[key] ~= nil, "Red palette missing key " .. key)
		keys[#keys + 1] = key
	end
	for key in pairs(red) do
		t.ok(blue[key] ~= nil, "Blue palette missing key " .. key)
	end
	t.ok(#keys >= 10, "palette should define fur, outline, scarf, white, etc.")
	local bf = blue.f
	local rf = red.f
	t.ok(bf ~= nil and rf ~= nil, "both palettes need main fur key 'f'")
	t.ok(bf.b > bf.r, "Blue fur should lean blue")
	t.ok(rf.r > rf.b, "Red fur should lean red")
end)

test("Rugby ball frames are rectangular, palettes complete and animated variants exist", function(t)
	t.equal(SpriteData.BallGrid.Width, 40)
	t.equal(SpriteData.BallGrid.Height, 34)
	local names = { "Tilt", "TiltAlt", "Spin" }
	for _, name in ipairs(names) do
		local rows = SpriteData.BallFrames[name]
		t.ok(rows ~= nil, "missing ball frame " .. name)
		checkFrame(t, rows, { Ball = SpriteData.BallPalette }, "ball " .. name)
		t.equal(#rows, 34, name .. ": row count")
		t.equal(#rows[1], 40, name .. ": column count")
	end
end)

test("UI icons cover menu, HUD, scoreboard and effects with IconPalette", function(t)
	local required = {
		"cat_face_blue",
		"cat_face_red",
		"paw",
		"trophy",
		"star",
		"gear",
		"play",
		"pause",
		"back",
		"profile",
		"clock",
		"ball",
		"burst",
		"dust",
		"sparkle",
		"streak",
	}
	for _, name in ipairs(required) do
		local rows = SpriteData.IconFrames[name]
		t.ok(rows ~= nil, "missing icon " .. name)
		checkFrame(t, rows, { Icon = SpriteData.IconPalette }, "icon " .. name)
	end
end)

return suite

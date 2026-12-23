--!strict
-- BALL HUNT — Roblox-side palette, fonts and team presentation.

local Theme = {}

Theme.Colors = {
	Navy = Color3.fromRGB(10, 22, 46),
	DeepNavy = Color3.fromRGB(6, 14, 32),
	PanelNavy = Color3.fromRGB(18, 36, 70),
	Ink = Color3.fromRGB(24, 34, 56),
	White = Color3.fromRGB(255, 252, 243),
	Cream = Color3.fromRGB(255, 244, 220),
	Gold = Color3.fromRGB(255, 201, 64),
	GoldDeep = Color3.fromRGB(224, 146, 28),
	Lime = Color3.fromRGB(142, 232, 86),
	Green = Color3.fromRGB(74, 190, 72),
	GreenDark = Color3.fromRGB(31, 111, 58),
	Warning = Color3.fromRGB(196, 38, 42),
	WarningDark = Color3.fromRGB(120, 19, 25),
	Pink = Color3.fromRGB(255, 153, 205),
	PinkLight = Color3.fromRGB(255, 197, 227),
	PinkDeep = Color3.fromRGB(229, 94, 165),
	Shadow = Color3.fromRGB(3, 9, 20),
}

Theme.Team = {
	Blue = {
		DisplayName = "BLUE TEAM",
		Subtitle = "BALL KEEPERS",
		Short = "BLUE",
		Main = Color3.fromRGB(40, 112, 255),
		Light = Color3.fromRGB(99, 181, 255),
		Dark = Color3.fromRGB(17, 55, 143),
		Glow = Color3.fromRGB(79, 198, 255),
		UI = Color3.fromRGB(22, 91, 224),
		UIDark = Color3.fromRGB(10, 48, 132),
		Scarf = Color3.fromRGB(64, 207, 255),
	},
	Red = {
		DisplayName = "RED TEAM",
		Subtitle = "HUNTERS",
		Short = "RED",
		Main = Color3.fromRGB(255, 96, 84),
		Light = Color3.fromRGB(255, 166, 122),
		Dark = Color3.fromRGB(152, 36, 40),
		Glow = Color3.fromRGB(255, 128, 103),
		UI = Color3.fromRGB(218, 52, 58),
		UIDark = Color3.fromRGB(122, 20, 30),
		Scarf = Color3.fromRGB(226, 54, 64),
	},
}

Theme.Fonts = {
	Display = Enum.Font.FredokaOne,
	Heading = Enum.Font.GothamBlack,
	Bold = Enum.Font.GothamBold,
	Body = Enum.Font.GothamMedium,
}

-- Original top-down pixel-cat grids. 23 columns x 21 rows. The cat's body is
-- centred on column 8; columns 17..22 hold the curling tail. Rows run from the
-- front (top, local -Z) to the back (bottom, local +Z), so the big-eared head
-- and scarf read clearly under the overhead camera.
-- Key: . transparent | o outline | f fur | w cream | s scarf | h scarf highlight
--      c tail | p pink | k eye/mouth ink
Theme.CatRows = {
	"...oo.......oo.........",
	"..oppo.....oppo........",
	".oppppo...oppppo.......",
	".ofppfffffffppfo.......",
	".offfffffffffffo.......",
	".offwkfffffkwffo.......",
	".offwwwpppwwwffo.......",
	".offffwwkwwffffo.......",
	".offfffwwwfffffo.......",
	".offsshhhhhssffo.......",
	".offsssssssssffo.......",
	"..offfffffffffooo......",
	"..offfwwwwwfffccco.....",
	"..offffwwwwwffcccco....",
	"..offffwwwffffoccccoo..",
	"..offfffffffffooocccco.",
	"...offfffffffo...occco.",
	"....oofffffoo.....occo.",
	".................occco.",
	"................occco..",
	".................occo..",
}

Theme.CatCenterColumn = 8
Theme.CatFootprintStuds = 4.6

Theme.CatPalettes = {
	Blue = {
		o = Color3.fromRGB(16, 31, 68),
		f = Color3.fromRGB(61, 142, 255),
		w = Color3.fromRGB(255, 247, 233),
		s = Color3.fromRGB(35, 105, 226),
		h = Color3.fromRGB(98, 214, 255),
		c = Color3.fromRGB(110, 190, 255),
		p = Color3.fromRGB(255, 155, 180),
		k = Color3.fromRGB(17, 28, 55),
	},
	Red = {
		o = Color3.fromRGB(84, 31, 34),
		f = Color3.fromRGB(255, 112, 78),
		w = Color3.fromRGB(255, 247, 233),
		s = Color3.fromRGB(207, 45, 56),
		h = Color3.fromRGB(255, 142, 124),
		c = Color3.fromRGB(255, 163, 118),
		p = Color3.fromRGB(255, 166, 178),
		k = Color3.fromRGB(56, 22, 28),
	},
}

return Theme

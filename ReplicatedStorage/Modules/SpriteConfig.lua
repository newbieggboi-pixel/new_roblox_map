--!strict
--[[
	ReplicatedStorage/Modules/SpriteConfig.lua
	4x5 Transparent Pixel Art Sprite & VFX Sheet Configuration (1024x683 · Cell Size 205x171)
	- Character Sheet 1 (rbxassetid://113250646769148): Row 0 Itadori, Row 1 Sukuna, Row 2 Sasuke, Row 3 Killua
	- VFX Sheet 1       (rbxassetid://93238577646060):  Row 0 Red Cursed, Row 1 Green Wind/Cleave, Row 2 Purple Chidori, Row 3 Blue Water/Lightning
	- Character Sheet 2 (rbxassetid://119851729079542): Row 0 Lelouch, Row 1 Kizaru, Row 2 Goku SSJ3, Row 3 Vegeta
	- VFX Sheet 2       (rbxassetid://88026585436597):  Row 0 Dark Purple Geass, Row 1 Sacred Light, Row 2 SSJ Golden Dragon, Row 3 Galick Gun / Purple Crystal
	- Columns: 0 = Idle, 1 = Charge, 2 = Basic Attack, 3 = Signature Ultimate, 4 = Dash
]]

export type FacingDirection = "right" | "left"
export type FrameStateName = "IDLE" | "CHARGE" | "WINDUP" | "ATTACK" | "STRIKE" | "ULTIMATE" | "FOLLOW_THROUGH" | "DASH"

export type CharacterSkillProfile =
	"Itadori"
	| "Sukuna"
	| "Sasuke"
	| "Killua"
	| "Lelouch"
	| "Kizaru"
	| "GokuSSJ3"
	| "Vegeta"

export type HeroSpriteInfo = {
	Profile: CharacterSkillProfile,
	CharacterSheet: string,
	VfxSheet: string,
	Row: number,
	VfxRow: number,
	AccentColor: Color3,
	SecondaryColor: Color3,
}

local SpriteConfig = {}

SpriteConfig.CharacterSheets = {
	Sheet1 = "rbxassetid://113250646769148", -- Row 0: Itadori, Row 1: Sukuna, Row 2: Sasuke, Row 3: Killua
	Sheet2 = "rbxassetid://119851729079542", -- Row 0: Lelouch, Row 1: Kizaru, Row 2: Goku SSJ3, Row 3: Vegeta
}

SpriteConfig.VfxSheets = {
	Sheet1 = "rbxassetid://93238577646060", -- Row 0: Red Cursed, Row 1: Green Wind, Row 2: Purple Chidori, Row 3: Blue Water/Lightning
	Sheet2 = "rbxassetid://88026585436597", -- Row 0: Dark Purple Geass, Row 1: Sacred Light, Row 2: SSJ Golden Dragon, Row 3: Galick Gun / Purple Crystal
}

SpriteConfig.MasterSheetId = SpriteConfig.CharacterSheets.Sheet1

SpriteConfig.SheetWidth = 1024
SpriteConfig.SheetHeight = 683
SpriteConfig.StartX = 0
SpriteConfig.StartY = 0
SpriteConfig.CellWidth = 205
SpriteConfig.CellHeight = 171
SpriteConfig.TotalRows = 4
SpriteConfig.TotalCols = 5

SpriteConfig.Columns = {
	IDLE = 0,
	CHARGE = 1,
	WINDUP = 1,
	ATTACK = 2,
	STRIKE = 2,
	ULTIMATE = 3,
	FOLLOW_THROUGH = 3,
	DASH = 4,
}

local PROFILES: { [CharacterSkillProfile]: HeroSpriteInfo } = {
	Itadori = {
		Profile = "Itadori",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet1,
		VfxSheet = SpriteConfig.VfxSheets.Sheet1,
		Row = 0,
		VfxRow = 0,
		AccentColor = Color3.fromRGB(239, 68, 68),
		SecondaryColor = Color3.fromRGB(15, 10, 22),
	},
	Sukuna = {
		Profile = "Sukuna",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet1,
		VfxSheet = SpriteConfig.VfxSheets.Sheet1,
		Row = 1,
		VfxRow = 1,
		AccentColor = Color3.fromRGB(220, 38, 38),
		SecondaryColor = Color3.fromRGB(52, 211, 153),
	},
	Sasuke = {
		Profile = "Sasuke",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet1,
		VfxSheet = SpriteConfig.VfxSheets.Sheet1,
		Row = 2,
		VfxRow = 2,
		AccentColor = Color3.fromRGB(168, 85, 247),
		SecondaryColor = Color3.fromRGB(56, 189, 248),
	},
	Killua = {
		Profile = "Killua",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet1,
		VfxSheet = SpriteConfig.VfxSheets.Sheet1,
		Row = 3,
		VfxRow = 3,
		AccentColor = Color3.fromRGB(56, 189, 248),
		SecondaryColor = Color3.fromRGB(224, 242, 254),
	},
	Lelouch = {
		Profile = "Lelouch",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet2,
		VfxSheet = SpriteConfig.VfxSheets.Sheet2,
		Row = 0,
		VfxRow = 0,
		AccentColor = Color3.fromRGB(147, 51, 234),
		SecondaryColor = Color3.fromRGB(244, 63, 94),
	},
	Kizaru = {
		Profile = "Kizaru",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet2,
		VfxSheet = SpriteConfig.VfxSheets.Sheet2,
		Row = 1,
		VfxRow = 1,
		AccentColor = Color3.fromRGB(250, 204, 21),
		SecondaryColor = Color3.fromRGB(254, 249, 195),
	},
	GokuSSJ3 = {
		Profile = "GokuSSJ3",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet2,
		VfxSheet = SpriteConfig.VfxSheets.Sheet2,
		Row = 2,
		VfxRow = 2,
		AccentColor = Color3.fromRGB(245, 158, 11),
		SecondaryColor = Color3.fromRGB(254, 240, 138),
	},
	Vegeta = {
		Profile = "Vegeta",
		CharacterSheet = SpriteConfig.CharacterSheets.Sheet2,
		VfxSheet = SpriteConfig.VfxSheets.Sheet2,
		Row = 3,
		VfxRow = 3,
		AccentColor = Color3.fromRGB(192, 132, 252),
		SecondaryColor = Color3.fromRGB(233, 213, 255),
	},
}

SpriteConfig.Profiles = PROFILES

SpriteConfig.HeroSprites = {
	Itadori = PROFILES.Itadori,
	ItadoriYuji = PROFILES.Itadori,
	Sukuna = PROFILES.Sukuna,
	RyomenSukuna = PROFILES.Sukuna,
	Sasuke = PROFILES.Sasuke,
	UchihaSasuke = PROFILES.Sasuke,
	Killua = PROFILES.Killua,
	KilluaZoldyck = PROFILES.Killua,
	Lelouch = PROFILES.Lelouch,
	LelouchViBritannia = PROFILES.Lelouch,
	Kizaru = PROFILES.Kizaru,
	Borsalino = PROFILES.Kizaru,
	GokuSSJ3 = PROFILES.GokuSSJ3,
	Goku = PROFILES.GokuSSJ3,
	Vegeta = PROFILES.Vegeta,

	FireDragonFighter = PROFILES.Itadori,
	StrawHatFighter = PROFILES.Itadori,
	ChainsawDevil = PROFILES.Sukuna,
	OneEyedGhoul = PROFILES.Sukuna,
	FlameHashira = PROFILES.Sukuna,
	ShadowAvenger = PROFILES.Sas
	

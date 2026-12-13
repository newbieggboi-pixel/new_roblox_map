--!strict
--[[
	ReplicatedStorage/Modules/SpriteConfig.lua
	Zero-Bleed 2D Sprite Configuration (4-Sheet 16-Character Roster + Legacy 2-Sheet Compatibility)
	- Roster Sheet 1 (121451152733839, 4x5): Sazuke, Tanjiri, Zenitso, Goju
	- Roster Sheet 2 (132148869649405, 4x5): Narito, Goko, Kenpach, Goni
	- Roster Sheet 3 (90448315235831,  4x5): Makimi, Megumim, Ayanokoju, Kaneko
	- Roster Sheet 4 (102616935462542, 4x5): Ichigu, Cido, Frierem, Himmek
	- Columns: 0 = Idle, 1 = Attack/Strike, 2 = Charge/Windup, 3 = Skill/Ultimate, 4 = Dash
]]

export type FacingDirection = "right" | "left"
export type FrameStateName = "IDLE" | "CHARGE" | "WINDUP" | "ATTACK" | "STRIKE" | "ULTIMATE" | "FOLLOW_THROUGH" | "DASH"

export type CharacterSkillProfile =
	"Rimuru"
	| "Gohan"
	| "Ichigo"
	| "SungJinWoo"
	| "Shizue"
	| "Kenpachi"
	| "Sazuke"
	| "Tanjiri"
	| "Zenitso"
	| "Goju"
	| "Narito"
	| "Goko"
	| "Kenpach"
	| "Goni"
	| "Makimi"
	| "Megumim"
	| "Ayanokoju"
	| "Kaneko"
	| "Ichigu"
	| "Cido"
	| "Frierem"
	| "Himmek"

export type CharacterFrameMap = {
	Idle: number,
	Attack: number,
	Charge: number,
	Skill: number,
	Dash: number,
}

export type CharacterSheetEntry = {
	TextureId: string,
	Row: number,
	Rows: number,
	Columns: number,
	Frames: CharacterFrameMap,
}

export type HeroSpriteInfo = {
	Profile: CharacterSkillProfile,
	CharacterSheet: string,
	VfxSheet: string,
	Row: number,
	VfxRow: number,
	TotalRows: number,
	CellWidth: number,
	CellHeight: number,
	AccentColor: Color3,
	SecondaryColor: Color3,
}

export type MultiSheetConfig = {
	SkillType: string,
	Sheets: {
		Base: string,
		Combat: string,
		Charge: string,
		Cast: string,
		VFX: string,
	},
	CellSize: Vector2,
	Rows: number?,
	Columns: number?,
}

local SpriteConfig = {}

-- Battle & Arena Background Image
SpriteConfig.Background = "rbxassetid://102474304732796"

-- Multi-Sheet Character Configurations (5 dedicated 2-row sheets per character)
local SASUKE_MULTI_SHEET: MultiSheetConfig = {
	SkillType = "Projectile", -- ยืนอยู่กับที่ เปลี่ยนแอนิเมชัน แล้วยิงโปรเจกไทล์
	Sheets = {
		Base   = "rbxassetid://114333827981632", -- แถว 1: ยืนปกติ | แถว 2: รูปหน้า UI
		Combat = "rbxassetid://97273356320442",  -- แถว 1: พุ่ง | แถว 2: โจมตีปกติ
		Charge = "rbxassetid://88686562884267",  -- แถว 1: เตรียมสกิล 1 | แถว 2: เตรียมสกิล 2
		Cast   = "rbxassetid://127042815597961", -- แถว 1: ปล่อยสกิล 1 | แถว 2: ท่ายิงโปรเจกไทล์
		VFX    = "rbxassetid://109990354564327", -- แถว 1: โปรเจกไทล์ | แถว 2: แรงระเบิด
	},
	-- ขนาด 1 ช่อง (ปรับความกว้างตามขนาดรูปจริง เช่น 512 หรือ 682)
	CellSize = Vector2.new(512, 512),
	Rows = 2,
	Columns = 1,
}

SpriteConfig.Sasuke = SASUKE_MULTI_SHEET
SpriteConfig.MultiSheetCharacters = {
	Sasuke = SASUKE_MULTI_SHEET,
	Sazuke = SASUKE_MULTI_SHEET,
	UchihaSasuke = SASUKE_MULTI_SHEET,
} :: { [string]: MultiSheetConfig }

-- 4-Sheet 16-Character Roster Image Asset IDs (4 rows x 5 cols = 20 frames per sheet)
local ROSTER_SHEET_1_ID = "rbxassetid://121451152733839" -- Sazuke, Tanjiri, Zenitso, Goju
local ROSTER_SHEET_2_ID = "rbxassetid://132148869649405" -- Narito, Goko, Kenpach, Goni
local ROSTER_SHEET_3_ID = "rbxassetid://90448315235831"  -- Makimi, Megumim, Ayanokoju, Kaneko
local ROSTER_SHEET_4_ID = "rbxassetid://102616935462542" -- Ichigu, Cido, Frierem, Himmek

-- Legacy 2-Sheet Active Roster Compatibility IDs
local SHEET_1_ID = "rbxassetid://116947461263300" -- 1024x683 (4x5)
local SHEET_2_ID = "rbxassetid://112753166105112" -- 1024x576 (2x5)

-- ค่าสำรอง (Fallback) กรณีตัวละครใดไม่ได้ระบุ TextureId แยกไว้
SpriteConfig.TextureId = ROSTER_SHEET_1_ID

-- ขนาดตารางมาตรฐาน 4 แถว × 5 คอลัมน์ (รวม 20 เฟรมต่อแผ่น)
SpriteConfig.Rows = 4
SpriteConfig.TotalRows = 4
SpriteConfig.TotalCols = 5

-- ป้องกันขอบหยักหรือภาพเบลอแตกตอนแสดงผลบนหน้าจอมือถือ
SpriteConfig.ResampleMode = Enum.ResamplerMode.Default

SpriteConfig.CharacterSheets = {
	Sheet1 = SHEET_1_ID,
	Sheet2 = SHEET_2_ID,
	Roster1 = ROSTER_SHEET_1_ID,
	Roster2 = ROSTER_SHEET_2_ID,
	Roster3 = ROSTER_SHEET_3_ID,
	Roster4 = ROSTER_SHEET_4_ID,
}

SpriteConfig.VfxSheets = {
	Sheet1 = "rbxassetid://93238577646060", -- 1024x683 (4x5)
	Sheet2 = "rbxassetid://88026585436597", -- 1024x683 (4x5)
}

SpriteConfig.MasterSheetId = SHEET_1_ID

SpriteConfig.SheetWidth = 1024
SpriteConfig.SheetHeight = 683
SpriteConfig.StartX = 0
SpriteConfig.StartY = 0
SpriteConfig.CellWidth = 1024 / 5
SpriteConfig.CellHeight = 683 / 4
SpriteConfig.Sheet2Height = 576
SpriteConfig.Sheet2Rows = 2
SpriteConfig.Sheet2CellWidth = 1024 / 5
SpriteConfig.Sheet2CellHeight = 576 / 2

-- Updated Column Order: 0 = Idle, 1 = Attack/Strike, 2 = Charge/Windup, 3 = Skill/Ultimate, 4 = Dash
SpriteConfig.Columns = {
	IDLE = 0,
	ATTACK = 1,
	STRIKE = 1,
	CHARGE = 2,
	WINDUP = 2,
	ULTIMATE = 3,
	SKILL = 3,
	FOLLOW_THROUGH = 3,
	DASH = 4,
}

-- ดัชนีเฟรมต่อแถว: Row 1 = 1..5 | Row 2 = 6..10 | Row 3 = 11..15 | Row 4 = 16..20
SpriteConfig.Characters = {
	-- ชุดที่ 1: Sazuke (Multi-Sheet Sasuke Base: rbxassetid://114333827981632)
	["Sazuke"] = {
		TextureId = SASUKE_MULTI_SHEET.Sheets.Base,
		Row = 1,
		Rows = 2,
		Columns = 1,
		Frames = {
			Idle = 1,
			Attack = 1,
			Charge = 1,
			Skill = 1,
			Dash = 1,
		},
	},
	["Tanjiri"] = {
		TextureId = ROSTER_SHEET_1_ID,
		Row = 2,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 6,
			Attack = 7,
			Charge = 8,
			Skill = 9,
			Dash = 10,
		},
	},
	["Zenitso"] = {
		TextureId = ROSTER_SHEET_1_ID,
		Row = 3,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 11,
			Attack = 12,
			Charge = 13,
			Skill = 14,
			Dash = 15,
		},
	},
	["Goju"] = {
		TextureId = ROSTER_SHEET_1_ID,
		Row = 4,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 16,
			Attack = 17,
			Charge = 18,
			Skill = 19,
			Dash = 20,
		},
	},

	-- ชุดที่ 2: Narito (Row 1 Updated: rbxassetid://129685441104733)
	["Narito"] = {
		TextureId = "rbxassetid://129685441104733",
		Row = 1,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 1,
			Attack = 2,
			Charge = 3,
			Skill = 4,
			Dash = 5,
		},
	},
	["Goko"] = {
		TextureId = ROSTER_SHEET_2_ID,
		Row = 2,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 6,
			Attack = 7,
			Charge = 8,
			Skill = 9,
			Dash = 10,
		},
	},
	["Kenpach"] = {
		TextureId = ROSTER_SHEET_2_ID,
		Row = 3,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 11,
			Attack = 12,
			Charge = 13,
			Skill = 14,
			Dash = 15,
		},
	},
	["Goni"] = {
		TextureId = ROSTER_SHEET_2_ID,
		Row = 4,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 16,
			Attack = 17,
			Charge = 18,
			Skill = 19,
			Dash = 20,
		},
	},

	-- ชุดที่ 3: Makimi (Row 1 Updated: rbxassetid://114603781056829)
	["Makimi"] = {
		TextureId = "rbxassetid://114603781056829",
		Row = 1,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 1,
			Attack = 2,
			Charge = 3,
			Skill = 4,
			Dash = 5,
		},
	},
	["Megumim"] = {
		TextureId = ROSTER_SHEET_3_ID,
		Row = 2,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 6,
			Attack = 7,
			Charge = 8,
			Skill = 9,
			Dash = 10,
		},
	},
	["Ayanokoju"] = {
		TextureId = ROSTER_SHEET_3_ID,
		Row = 3,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 11,
			Attack = 12,
			Charge = 13,
			Skill = 14,
			Dash = 15,
		},
	},
	["Kaneko"] = {
		TextureId = ROSTER_SHEET_3_ID,
		Row = 4,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 16,
			Attack = 17,
			Charge = 18,
			Skill = 19,
			Dash = 20,
		},
	},

	-- ชุดที่ 4: Ichigu / Ichigo (Row 1 Updated: rbxassetid://86375117096243)
	["Ichigu"] = {
		TextureId = "rbxassetid://86375117096243",
		Row = 1,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 1,
			Attack = 2,
			Charge = 3,
			Skill = 4,
			Dash = 5,
		},
	},
	["Ichigo"] = {
		TextureId = "rbxassetid://86375117096243",
		Row = 1,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 1,
			Attack = 2,
			Charge = 3,
			Skill = 4,
			Dash = 5,
		},
	},
	["Cido"] = {
		TextureId = ROSTER_SHEET_4_ID,
		Row = 2,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 6,
			Attack = 7,
			Charge = 8,
			Skill = 9,
			Dash = 10,
		},
	},
	["Frierem"] = {
		TextureId = ROSTER_SHEET_4_ID,
		Row = 3,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 11,
			Attack = 12,
			Charge = 13,
			Skill = 14,
			Dash = 15,
		},
	},
	["Himmek"] = {
		TextureId = ROSTER_SHEET_4_ID,
		Row = 4,
		Rows = 4,
		Columns = 5,
		Frames = {
			Idle = 16,
			Attack = 17,
			Charge = 18,
			Skill = 19,
			Dash = 20,
		},
	},
} :: { [string]: CharacterSheetEntry }

local PROFILES: { [CharacterSkillProfile]: HeroSpriteInfo } = {
	Rimuru = {
		Profile = "Rimuru",
		CharacterSheet = SHEET_1_ID,
		VfxSheet = SpriteConfig.VfxSheets.Sheet1,
		Row = 0,
		VfxRow = 3,
		TotalRows = 4,
		CellWidth = 1024 / 5,
		CellHeight = 683 / 4,
		AccentColor = Color3.fromRGB(56, 189, 248),
		SecondaryColor = Color3.fromRGB(224, 242, 254),
	},
	Gohan = {
		Profile = "Gohan",
		CharacterSheet = SHEET_1_ID,
		VfxSheet = SpriteConfig.VfxSheets.Sheet2,
		Row = 1,
		VfxRow = 2,
		TotalRows = 4,
		CellWidth = 1024 / 5,
		CellHeight = 683 / 4,
		AccentColor = Color3.fromRGB(250, 204, 21),
		SecondaryColor = Color3.fromRGB(254, 249, 195),
	},
	Ichigo = {
		Profile = "Ichigo",
		CharacterSheet = SHEET_1_ID,
		VfxSheet = SpriteConfig.VfxSheets.Sheet2,
		Row = 2,
		VfxRow = 0,
		TotalRows = 4,
		CellWidth = 1024 / 5,
		CellHeight = 683 / 4,
		AccentColor = Color3.fromRGB(168, 85, 247),
		SecondaryColor = Color3.fromRGB(244, 63, 94),
	},
	SungJinWoo = {
		Profile = "SungJinWoo",
		CharacterSheet = SHEET_1_ID,
		VfxSheet = SpriteConfig.VfxSheets.Sheet2,
		Row = 3,
		VfxRow = 3,
		TotalRows = 4,
		CellWidth = 1024 / 5,
		CellHeight = 683 / 4,
		AccentColor = Color3.fromRGB(147, 51, 234),
		SecondaryColor = Color3.fromRGB(192, 132, 252),
	},
	Shizue = {
		Profile = "Shizue",
		CharacterSheet = SHEET_2_ID,
		VfxSheet = SpriteConfig.VfxSheets.Sheet1,
		Row = 0,
		VfxRow = 0,
		TotalRows = 2,
		CellWidth = 1024 / 5,
		CellHeight = 576 / 2,
		AccentColor = Color3.fromRGB(249, 115, 22),
		SecondaryColor = Color3.fromRGB(254, 215, 170),
	},
	Kenpachi = {
		Profile = "Kenpachi",
		CharacterSheet = SHEET_2_ID,
		VfxSheet = SpriteConfig.VfxSheets.Sheet1,
		Row = 1,
		VfxRow = 1,
		TotalRows = 2,
		CellWidth = 1024 / 5,
		CellHeight = 576 / 2,
		AccentColor = Color3.fromRGB(239, 68, 68),
		SecondaryColor = Color3.fromRGB(253, 224, 71),
	},
}

-- Auto-register all 16 new 4x5 roster characters into PROFILES for full UIBuilder & BattleVisualizer support
local ROSTER_COLORS: { [string]: { Accent: Color3, Secondary: Color3, VfxSheet: string, VfxRow: number } } = {
	Sazuke = { Accent = Color3.fromRGB(129, 140, 248), Secondary = Color3.fromRGB(199, 210, 254), VfxSheet = SASUKE_MULTI_SHEET.Sheets.VFX, VfxRow = 0 },
	Tanjiri = { Accent = Color3.fromRGB(56, 189, 248), Secondary = Color3.fromRGB(249, 115, 22), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 0 },
	Zenitso = { Accent = Color3.fromRGB(250, 204, 21), Secondary = Color3.fromRGB(254, 249, 195), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 2 },
	Goju = { Accent = Color3.fromRGB(168, 85, 247), Secondary = Color3.fromRGB(96, 165, 250), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 3 },
	Narito = { Accent = Color3.fromRGB(251, 146, 60), Secondary = Color3.fromRGB(254, 240, 138), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 0 },
	Goko = { Accent = Color3.fromRGB(250, 204, 21), Secondary = Color3.fromRGB(56, 189, 248), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 2 },
	Kenpach = { Accent = Color3.fromRGB(239, 68, 68), Secondary = Color3.fromRGB(253, 224, 71), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 1 },
	Goni = { Accent = Color3.fromRGB(34, 197, 94), Secondary = Color3.fromRGB(250, 204, 21), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 1 },
	Makimi = { Accent = Color3.fromRGB(244, 63, 94), Secondary = Color3.fromRGB(254, 205, 211), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 0 },
	Megumim = { Accent = Color3.fromRGB(239, 68, 68), Secondary = Color3.fromRGB(251, 146, 60), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 0 },
	Ayanokoju = { Accent = Color3.fromRGB(148, 163, 184), Secondary = Color3.fromRGB(226, 232, 240), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 3 },
	Kaneko = { Accent = Color3.fromRGB(220, 38, 38), Secondary = Color3.fromRGB(147, 51, 234), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 0 },
	Ichigo = { Accent = Color3.fromRGB(168, 85, 247), Secondary = Color3.fromRGB(244, 63, 94), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 0 },
	Ichigu = { Accent = Color3.fromRGB(168, 85, 247), Secondary = Color3.fromRGB(244, 63, 94), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 0 },
	Cido = { Accent = Color3.fromRGB(168, 85, 247), Secondary = Color3.fromRGB(216, 180, 254), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 3 },
	Frierem = { Accent = Color3.fromRGB(96, 165, 250), Secondary = Color3.fromRGB(224, 242, 254), VfxSheet = SpriteConfig.VfxSheets.Sheet1, VfxRow = 3 },
	Himmek = { Accent = Color3.fromRGB(56, 189, 248), Secondary = Color3.fromRGB(253, 224, 71), VfxSheet = SpriteConfig.VfxSheets.Sheet2, VfxRow = 2 },
}

for charName, entry in pairs(SpriteConfig.Characters) do
	local palette = ROSTER_COLORS[charName]
	PROFILES[charName :: CharacterSkillProfile] = {
		Profile = charName :: CharacterSkillProfile,
		CharacterSheet = entry.TextureId,
		VfxSheet = palette and palette.VfxSheet or SpriteConfig.VfxSheets.Sheet1,
		Row = math.max(0, (entry.Row or 1) - 1),
		VfxRow = palette and palette.VfxRow or 0,
		TotalRows = entry.Rows or SpriteConfig.Rows,
		CellWidth = 1024 / (entry.Columns or SpriteConfig.TotalCols),
		CellHeight = 683 / (entry.Rows or SpriteConfig.Rows),
		AccentColor = palette and palette.Accent or Color3.fromRGB(129, 140, 248),
		SecondaryColor = palette and palette.Secondary or Color3.fromRGB(224, 242, 254),
	}
end

SpriteConfig.Profiles = PROFILES

SpriteConfig.HeroSprites = {
	-- 6 Legacy Active Custom-Sprite Heroes
	Rimuru = PROFILES.Rimuru,
	Gohan = PROFILES.Gohan,
	Ichigo = PROFILES.Ichigo,
	SungJinWoo = PROFILES.SungJinWoo,
	Shizue = PROFILES.Shizue,
	Kenpachi = PROFILES.Kenpachi,

	-- 16 New 4-Sheet Roster Characters
	Sazuke = PROFILES.Sazuke,
	Tanjiri = PROFILES.Tanjiri,
	Zenitso = PROFILES.Zenitso,
	Goju = PROFILES.Goju,
	Narito = PROFILES.Narito,
	Goko = PROFILES.Goko,
	Kenpach = PROFILES.Kenpach,
	Goni = PROFILES.Goni,
	Makimi = PROFILES.Makimi,
	Megumim = PROFILES.Megumim,
	Ayanokoju = PROFILES.Ayanokoju,
	Kaneko = PROFILES.Kaneko,
	Ichigu = PROFILES.Ichigu,
	Cido = PROFILES.Cido,
	Frierem = PROFILES.Frierem,
	Himmek = PROFILES.Himmek,

	-- Legacy ID Aliases
	SlimeMonarch = PROFILES.Rimuru,
	GreenSparkHero = PROFILES.Rimuru,
	GoldenWarrior = PROFILES.Gohan,
	ShadowAvenger = PROFILES.Gohan,
	GodspeedAssassin = PROFILES.Gohan,
	BlackSwordsman = PROFILES.Ichigo,
	OneEyedGhoul = PROFILES.Kaneko,
	ShadowMonarch = PROFILES.SungJinWoo,
	FireDragonFighter = PROFILES.Shizue,
	FlameDragonFighter = PROFILES.Shizue,
	StrawHatFighter = PROFILES.Shizue,
	FlameHashira = PROFILES.Shizue,
	BlindfoldedSorcerer = PROFILES.Goju,
	ChainsawDevil = PROFILES.Kenpachi,
	ThreeBladeSwordsman = PROFILES.Kenpachi,
	AntiMagicKnight = PROFILES.Kenpachi,

	-- Direct Name Fallbacks
	Itadori = PROFILES.Shizue,
	ItadoriYuji = PROFILES.Shizue,
	Sukuna = PROFILES.Kenpachi,
	RyomenSukuna = PROFILES.Kenpachi,
	Sasuke = PROFILES.Sazuke,
	UchihaSasuke = PROFILES.Sazuke,
	Tanjiro = PROFILES.Tanjiri,
	Zenitsu = PROFILES.Zenitso,
	Gojo = PROFILES.Goju,
	Naruto = PROFILES.Narito,
	Goku = PROFILES.Goko,
	GokuSSJ3 = PROFILES.Goko,
	Gon = PROFILES.Goni,
	Makima = PROFILES.Makimi,
	Megumin = PROFILES.Megumim,
	Ayanokouji = PROFILES.Ayanokoju,
	Kaneki = PROFILES.Kaneko,
	Cid = PROFILES.Cido,
	Frieren = PROFILES.Frierem,
	Himmel = PROFILES.Himmek,
	Killua = PROFILES.Rimuru,
	KilluaZoldyck = PROFILES.Rimuru,
	Lelouch = PROFILES.SungJinWoo,
	LelouchViBritannia = PROFILES.SungJinWoo,
	Kizaru = PROFILES.Gohan,
	Borsalino = PROFILES.Gohan,
	Vegeta = PROFILES.Kenpachi,
} :: { [string]: HeroSpriteInfo }

SpriteConfig.HeroRows = {} :: { [string]: number }
for heroId, info in pairs(SpriteConfig.HeroSprites) do
	SpriteConfig.HeroRows[heroId] = info.Row
end

function SpriteConfig.GetSheetMetrics(sheetId: string?): (number, number, number)
	if sheetId == SHEET_2_ID then
		return SpriteConfig.Sheet2Rows, SpriteConfig.Sheet2CellWidth, SpriteConfig.Sheet2CellHeight
	end
	return SpriteConfig.TotalRows, SpriteConfig.CellWidth, SpriteConfig.CellHeight
end

function SpriteConfig.GetHeroSpriteInfo(heroId: string?, fallbackRow: number?, fallbackSheet: string?): HeroSpriteInfo
	if heroId and SpriteConfig.HeroSprites[heroId] then
		return SpriteConfig.HeroSprites[heroId]
	end
	if fallbackSheet == SHEET_2_ID then
		local row2 = math.floor(math.max(0, fallbackRow or 0)) % SpriteConfig.Sheet2Rows
		local order2: { CharacterSkillProfile } = { "Shizue", "Kenpachi" }
		return PROFILES[order2[row2 + 1] or "Shizue"]
	end
	if fallbackSheet == ROSTER_SHEET_1_ID then
		local r = math.floor(math.max(0, fallbackRow or 0)) % 4
		local ord: { CharacterSkillProfile } = { "Sazuke", "Tanjiri", "Zenitso", "Goju" }
		return PROFILES[ord[r + 1] or "Sazuke"]
	elseif fallbackSheet == ROSTER_SHEET_2_ID then
		local r = math.floor(math.max(0, fallbackRow or 0)) % 4
		local ord: { CharacterSkillProfile } = { "Narito", "Goko", "Kenpach", "Goni" }
		return PROFILES[ord[r + 1] or "Narito"]
	elseif fallbackSheet == ROSTER_SHEET_3_ID then
		local r = math.floor(math.max(0, fallbackRow or 0)) % 4
		local ord: { CharacterSkillProfile } = { "Makimi", "Megumim", "Ayanokoju", "Kaneko" }
		return PROFILES[ord[r + 1] or "Makimi"]
	elseif fallbackSheet == ROSTER_SHEET_4_ID then
		local r = math.floor(math.max(0, fallbackRow or 0)) % 4
		local ord: { CharacterSkillProfile } = { "Ichigu", "Cido", "Frierem", "Himmek" }
		return PROFILES[ord[r + 1] or "Ichigu"]
	end
	local row1 = math.floor(math.max(0, fallbackRow or 0)) % SpriteConfig.TotalRows
	local order1: { CharacterSkillProfile } = { "Rimuru", "Gohan", "Ichigo", "SungJinWoo" }
	return PROFILES[order1[row1 + 1] or "Rimuru"]
end

-- Zero-Bleed Inner Inset (8px horizontal, 6px vertical) to prevent neighbor cell bleed
function SpriteConfig.GetFrameRect(
	row: number,
	col: number,
	facing: FacingDirection?,
	totalRows: number?,
	cellW: number?,
	cellH: number?
): (Vector2, Vector2)
	local rows = math.max(1, totalRows or SpriteConfig.TotalRows)
	local cw = cellW or SpriteConfig.CellWidth
	local ch = cellH or SpriteConfig.CellHeight
	local clampedRow = math.floor(math.max(0, row)) % rows
	local clampedCol = math.clamp(math.floor(col), 0, SpriteConfig.TotalCols - 1)
	local insetX = 8
	local insetY = 6
	local innerW = math.max(1, cw - (insetX * 2))
	local innerH = math.max(1, ch - (insetY * 2))
	local offsetX = SpriteConfig.StartX + (clampedCol * cw) + insetX
	local offsetY = SpriteConfig.StartY + (clampedRow * ch) + insetY

	if facing == "left" then
		return Vector2.new(offsetX + innerW, offsetY), Vector2.new(-innerW, innerH)
	end
	return Vector2.new(offsetX, offsetY), Vector2.new(innerW, innerH)
end

function SpriteConfig.ApplyToImageLabel(
	imageLabel: ImageLabel,
	row: number,
	col: number,
	facing: FacingDirection?,
	sheetId: string?
)
	local resolvedSheet = sheetId or SpriteConfig.MasterSheetId
	local rows, cw, ch = SpriteConfig.GetSheetMetrics(resolvedSheet)
	local rectOffset, rectSize = SpriteConfig.GetFrameRect(row, col, facing, rows, cw, ch)
	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	imageLabel.Image = resolvedSheet
	imageLabel.ResampleMode = SpriteConfig.ResampleMode
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end

function SpriteConfig.ApplyHeroFrame(imageLabel: ImageLabel, heroId: string, col: number?, facing: FacingDirection?)
	local info = SpriteConfig.GetHeroSpriteInfo(heroId)
	local rectOffset, rectSize = SpriteConfig.GetFrameRect(
		info.Row,
		col or SpriteConfig.Columns.IDLE,
		facing or "right",
		info.TotalRows,
		info.CellWidth,
		info.CellHeight
	)
	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	imageLabel.Image = info.CharacterSheet
	imageLabel.ResampleMode = SpriteConfig.ResampleMode
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end

function SpriteConfig.GetMultiSheetConfig(characterName: string?): MultiSheetConfig?
	if not characterName then return nil end
	return SpriteConfig.MultiSheetCharacters[characterName]
end

-- ฟังก์ชันช่วยสลับรูปและเลือกแถว (row = 1 คือบน, row = 2 คือล่าง)
function SpriteConfig.SetSprite(
	imageLabel: ImageLabel,
	assetId: string,
	row: number,
	cellSize: Vector2,
	facing: FacingDirection?
)
	local safeRow = math.max(1, math.floor(row))
	local size = cellSize or Vector2.new(512, 512)
	local offY = (safeRow - 1) * size.Y
	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	if imageLabel.Image ~= assetId then
		imageLabel.Image = assetId
	end
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	if facing == "left" then
		imageLabel.ImageRectSize = Vector2.new(-size.X, size.Y)
		imageLabel.ImageRectOffset = Vector2.new(size.X, offY)
	else
		imageLabel.ImageRectSize = size
		imageLabel.ImageRectOffset = Vector2.new(0, offY)
	end
end

function SpriteConfig.GetMultiSheetColumnCount(sheetId: string, cellSize: Vector2?, rowsOverride: number?, colsOverride: number?): number
	if colsOverride and colsOverride >= 1 then
		return math.floor(colsOverride)
	end
	return 1
end

function SpriteConfig.ApplyMultiSheetCell(
	imageLabel: ImageLabel,
	sheetId: string,
	rowZeroBased: number,
	colZeroBased: number,
	cellSize: Vector2?,
	facing: FacingDirection?,
	rowsOverride: number?,
	colsOverride: number?
)
	local rows = math.max(1, rowsOverride or 2)
	local cols = math.max(1, colsOverride or 1)
	local r = math.floor(math.max(0, rowZeroBased)) % rows
	local c = math.floor(math.max(0, colZeroBased)) % cols
	local size = cellSize or Vector2.new(512, 512)

	if cols <= 1 then
		SpriteConfig.SetSprite(imageLabel, sheetId, r + 1, size, facing)
		return
	end

	local offX = c * size.X
	local offY = r * size.Y
	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	if imageLabel.Image ~= sheetId then
		imageLabel.Image = sheetId
	end
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	if facing == "left" then
		imageLabel.ImageRectSize = Vector2.new(-size.X, size.Y)
		imageLabel.ImageRectOffset = Vector2.new(offX + size.X, offY)
	else
		imageLabel.ImageRectSize = size
		imageLabel.ImageRectOffset = Vector2.new(offX, offY)
	end
end

function SpriteConfig.ApplyVfxFrame(
	imageLabel: ImageLabel,
	vfxSheetId: string,
	vfxRow: number,
	col: number,
	facing: FacingDirection?
)
	local rectOffset, rectSize = SpriteConfig.GetFrameRect(vfxRow, col, facing, 4, 1024 / 5, 683 / 4)
	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	imageLabel.Image = vfxSheetId
	imageLabel.ResampleMode = SpriteConfig.ResampleMode
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end

return SpriteConfig

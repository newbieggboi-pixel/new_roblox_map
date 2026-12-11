--!strict
--[[
	ReplicatedStorage/Modules/SpriteConfig.lua
	Zero-Bleed 2-Sheet Pixel/2D Sprite Configuration
	- Sheet 1 (1024x683, 4 rows x 5 cols): Row 0 Rimuru, Row 1 Gohan, Row 2 Ichigo, Row 3 SungJinWoo
	- Sheet 2 (1024x576, 2 rows x 5 cols): Row 0 Shizue, Row 1 Kenpachi
	- Columns: 0 = Idle, 1 = Attack/Strike, 2 = Charge/Windup, 3 = Ultimate, 4 = Dash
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

local SpriteConfig = {}

-- Sheet 1 (1024x683, 4x5): Row 0 Rimuru, Row 1 Gohan, Row 2 Ichigo, Row 3 SungJinWoo
local SHEET_1_ID = "rbxassetid://116947461263300" -- 1024x683 (4x5)
-- Sheet 2 (1024x576, 2x5): Row 0 Shizue, Row 1 Kenpachi
-- NOTE: If Shizue/Kenpachi appear blank in Studio, paste the Roblox IMAGE Asset ID (not Decal ID) here:
local SHEET_2_ID = "rbxassetid://112753166105112" -- 1024x576 (2x5)

SpriteConfig.CharacterSheets = {
	Sheet1 = SHEET_1_ID,
	Sheet2 = SHEET_2_ID,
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
SpriteConfig.TotalRows = 4
SpriteConfig.TotalCols = 5

-- Updated Column Order: 0 = Idle, 1 = Attack/Strike, 2 = Charge/Windup, 3 = Ultimate, 4 = Dash
SpriteConfig.Columns = {
	IDLE = 0,
	ATTACK = 1,
	STRIKE = 1,
	CHARGE = 2,
	WINDUP = 2,
	ULTIMATE = 3,
	FOLLOW_THROUGH = 3,
	DASH = 4,
}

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

SpriteConfig.Profiles = PROFILES

SpriteConfig.HeroSprites = {
	-- 6 Active Custom-Sprite Heroes
	Rimuru = PROFILES.Rimuru,
	Gohan = PROFILES.Gohan,
	Ichigo = PROFILES.Ichigo,
	SungJinWoo = PROFILES.SungJinWoo,
	Shizue = PROFILES.Shizue,
	Kenpachi = PROFILES.Kenpachi,

	-- Legacy ID Aliases
	SlimeMonarch = PROFILES.Rimuru,
	GreenSparkHero = PROFILES.Rimuru,
	GoldenWarrior = PROFILES.Gohan,
	ShadowAvenger = PROFILES.Gohan,
	GodspeedAssassin = PROFILES.Gohan,
	BlackSwordsman = PROFILES.Ichigo,
	OneEyedGhoul = PROFILES.Ichigo,
	ShadowMonarch = PROFILES.SungJinWoo,
	FireDragonFighter = PROFILES.Shizue,
	FlameDragonFighter = PROFILES.Shizue,
	StrawHatFighter = PROFILES.Shizue,
	FlameHashira = PROFILES.Shizue,
	BlindfoldedSorcerer = PROFILES.Kenpachi,
	ChainsawDevil = PROFILES.Kenpachi,
	ThreeBladeSwordsman = PROFILES.Kenpachi,
	AntiMagicKnight = PROFILES.Kenpachi,

	-- Direct Name Fallbacks
	Itadori = PROFILES.Shizue,
	ItadoriYuji = PROFILES.Shizue,
	Sukuna = PROFILES.Kenpachi,
	RyomenSukuna = PROFILES.Kenpachi,
	Sasuke = PROFILES.Ichigo,
	UchihaSasuke = PROFILES.Ichigo,
	Killua = PROFILES.Rimuru,
	KilluaZoldyck = PROFILES.Rimuru,
	Lelouch = PROFILES.SungJinWoo,
	LelouchViBritannia = PROFILES.SungJinWoo,
	Kizaru = PROFILES.Gohan,
	Borsalino = PROFILES.Gohan,
	GokuSSJ3 = PROFILES.Gohan,
	Goku = PROFILES.Gohan,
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
	imageLabel.ResampleMode = Enum.ResamplerMode.Default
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
	imageLabel.ResampleMode = Enum.ResamplerMode.Default
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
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
	imageLabel.ResampleMode = Enum.ResamplerMode.Default
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end

return SpriteConfig

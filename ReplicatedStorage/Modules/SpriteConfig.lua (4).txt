--!strict
--[[
	ReplicatedStorage/Modules/SpriteConfig.lua
	4x5 Pixel Art Sprite & VFX Sheet Configuration (1536x1024 · Cell Size 307x256)
	- Character Sheet 1 (rbxassetid://132408375932846): Row 0 Itadori, Row 1 Sukuna, Row 2 Sasuke, Row 3 Killua
	- VFX Sheet 1       (rbxassetid://130353461805912): Row 0 Red Cursed, Row 1 Green Wind/Cleave, Row 2 Purple Chidori, Row 3 Blue Water/Lightning
	- Character Sheet 2 (rbxassetid://131208394857211): Row 0 Lelouch, Row 1 Kizaru, Row 2 Goku SSJ3, Row 3 Vegeta
	- VFX Sheet 2       (rbxassetid://133108425916023): Row 0 Dark Purple Geass, Row 1 Sacred Light, Row 2 SSJ Golden Dragon, Row 3 Galick Gun / Purple Crystal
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

-- 1536x1024 Multi-Sheet Asset IDs (4 Rows x 5 Columns)
SpriteConfig.CharacterSheets = {
	Sheet1 = "rbxassetid://132408375932846", -- Row 0: Itadori, Row 1: Sukuna, Row 2: Sasuke, Row 3: Killua
	Sheet2 = "rbxassetid://131208394857211", -- Row 0: Lelouch, Row 1: Kizaru, Row 2: Goku SSJ3, Row 3: Vegeta
}

SpriteConfig.VfxSheets = {
	Sheet1 = "rbxassetid://130353461805912", -- Row 0: Red Cursed, Row 1: Green Wind, Row 2: Purple Chidori, Row 3: Blue Water/Lightning
	Sheet2 = "rbxassetid://133108425916023", -- Row 0: Dark Purple Geass, Row 1: Sacred Light, Row 2: SSJ Golden Dragon, Row 3: Galick Gun / Purple Crystal
}

-- Backward-compatible alias defaulting to Character Sheet 1
SpriteConfig.MasterSheetId = SpriteConfig.CharacterSheets.Sheet1

-- Grid Metrics (1536x1024 · 4 rows x 5 columns · Cell Size X = 307, Y = 256)
SpriteConfig.SheetWidth = 1536
SpriteConfig.SheetHeight = 1024
SpriteConfig.StartX = 0
SpriteConfig.StartY = 0
SpriteConfig.CellWidth = 307
SpriteConfig.CellHeight = 256
SpriteConfig.TotalRows = 4
SpriteConfig.TotalCols = 5

-- Columns: 0 = Idle, 1 = Charge, 2 = Basic Attack, 3 = Signature Ultimate, 4 = Dash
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

-- Map both direct anime character IDs and game HeroConfig IDs to their exact Sheet + Row + VFX Row
SpriteConfig.HeroSprites = {
	-- Direct 8 Character IDs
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

	-- Game HeroConfig Roster Mapping
	FireDragonFighter = PROFILES.Itadori,
	StrawHatFighter = PROFILES.Itadori,
	ChainsawDevil = PROFILES.Sukuna,
	OneEyedGhoul = PROFILES.Sukuna,
	FlameHashira = PROFILES.Sukuna,
	ShadowAvenger = PROFILES.Sasuke,
	BlackSwordsman = PROFILES.Sasuke,
	GodspeedAssassin = PROFILES.Killua,
	GreenSparkHero = PROFILES.Killua,
	SlimeMonarch = PROFILES.Killua,
	ShadowMonarch = PROFILES.Lelouch,
	BlindfoldedSorcerer = PROFILES.Lelouch,
	ThreeBladeSwordsman = PROFILES.Kizaru,
	GoldenWarrior = PROFILES.GokuSSJ3,
	AntiMagicKnight = PROFILES.Vegeta,
} :: { [string]: HeroSpriteInfo }

-- Row lookup table kept in sync for legacy modules (HeroConfig / UIBuilder)
SpriteConfig.HeroRows = {} :: { [string]: number }
for heroId, info in pairs(SpriteConfig.HeroSprites) do
	SpriteConfig.HeroRows[heroId] = info.Row
end

function SpriteConfig.GetHeroSpriteInfo(heroId: string?, fallbackRow: number?, fallbackSheet: string?): HeroSpriteInfo
	if heroId and SpriteConfig.HeroSprites[heroId] then
		return SpriteConfig.HeroSprites[heroId]
	end
	local row = math.floor(math.max(0, fallbackRow or 0)) % SpriteConfig.TotalRows
	local useSheet2 = (fallbackSheet == SpriteConfig.CharacterSheets.Sheet2)
	if useSheet2 then
		local order: { CharacterSkillProfile } = { "Lelouch", "Kizaru", "GokuSSJ3", "Vegeta" }
		return PROFILES[order[row + 1] or "Lelouch"]
	end
	local order1: { CharacterSkillProfile } = { "Itadori", "Sukuna", "Sasuke", "Killua" }
	return PROFILES[order1[row + 1] or "Itadori"]
end

-- Compute ImageRectOffset and ImageRectSize for (row, col) on 4x5 (307x256) grid with 3px inner inset
function SpriteConfig.GetFrameRect(row: number, col: number, facing: FacingDirection?): (Vector2, Vector2)
	local clampedRow = math.floor(math.max(0, row)) % SpriteConfig.TotalRows
	local clampedCol = math.clamp(math.floor(col), 0, SpriteConfig.TotalCols - 1)
	local inset = 3
	local innerWidth = SpriteConfig.CellWidth - (inset * 2)
	local offsetX = SpriteConfig.StartX + (clampedCol * SpriteConfig.CellWidth) + inset
	local offsetY = SpriteConfig.StartY + (clampedRow * SpriteConfig.CellHeight)

	if facing == "left" then
		return Vector2.new(offsetX + innerWidth, offsetY), Vector2.new(-innerWidth, SpriteConfig.CellHeight)
	end
	return Vector2.new(offsetX, offsetY), Vector2.new(innerWidth, SpriteConfig.CellHeight)
end

-- Apply a sliced 307x256 character frame with transparent background
function SpriteConfig.ApplyToImageLabel(
	imageLabel: ImageLabel,
	row: number,
	col: number,
	facing: FacingDirection?,
	sheetId: string?
)
	local rectOffset, rectSize = SpriteConfig.GetFrameRect(row, col, facing)
	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	imageLabel.Image = sheetId or SpriteConfig.MasterSheetId
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end

-- Resolve sheet + row directly from heroId
function SpriteConfig.ApplyHeroFrame(imageLabel: ImageLabel, heroId: string, col: number?, facing: FacingDirection?)
	local info = SpriteConfig.GetHeroSpriteInfo(heroId)
	SpriteConfig.ApplyToImageLabel(imageLabel, info.Row, col or SpriteConfig.Columns.IDLE, facing or "right", info.CharacterSheet)
end

-- Apply a sliced 307x256 VFX frame from VFX Sheet 1 or VFX Sheet 2 with transparent background
function SpriteConfig.ApplyVfxFrame(
	imageLabel: ImageLabel,
	vfxSheetId: string,
	vfxRow: number,
	col: number,
	facing: FacingDirection?
)
	local rectOffset, rectSize = SpriteConfig.GetFrameRect(vfxRow, col, facing)
	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	imageLabel.Image = vfxSheetId
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end

return SpriteConfig

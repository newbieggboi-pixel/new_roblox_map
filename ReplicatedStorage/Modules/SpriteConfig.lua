--!strict
--[[
	ReplicatedStorage/Modules/SpriteConfig.lua
	ตั้งค่า Master Sprite Sheet ขนาด 15 แถว x 5 คอลัมน์ (ImageRectOffset / ImageRectSize)
	- Asset ID: rbxassetid://76534252804516
	- แถว (Row 0 - 14): ฮีโร่หลักทั้ง 15 ตัว
	- คอลัมน์ (Col 0 - 4): IDLE (0), WINDUP (1), STRIKE (2), FOLLOW_THROUGH (3), DASH (4)
	- หันซ้ายสำหรับศัตรู: ใช้ ImageRectSize.X เป็นค่าลบ (-Width) และ offsetX + Width
]]

export type FacingDirection = "right" | "left"
export type FrameStateName = "IDLE" | "WINDUP" | "STRIKE" | "FOLLOW_THROUGH" | "DASH"

local SpriteConfig = {}

-- รหัสภาพ Master Sprite Sheet (15 ฮีโร่ x 5 เฟรม) บน Roblox Creator Hub
SpriteConfig.MasterSheetId = "rbxassetid://76534252804516"

-- พิกัดการตัดเฟรมสำหรับ Roblox (ข้ามระยะข้อความฝั่งซ้าย ~23%)
SpriteConfig.StartX = 185
SpriteConfig.StartY = 8
SpriteConfig.CellWidth = 115
SpriteConfig.CellHeight = 67
SpriteConfig.TotalRows = 15

-- เปิด SmartColumnBands = true หากต้องการตัดคอลัมน์แบบไม่ตัดขอบอาวุธ/พลัง (Col 2 STRIKE กว้างพิเศษ)
SpriteConfig.UseSmartColumns = false
SpriteConfig.SmartColumnBands = {
	[0] = { X = 154, Width = 90 },  -- Col 0: IDLE
	[1] = { X = 244, Width = 87 },  -- Col 1: WINDUP
	[2] = { X = 331, Width = 185 }, -- Col 2: STRIKE (กว้างรองรับมังกร/ลำแสงในภาพ)
	[3] = { X = 518, Width = 100 }, -- Col 3: FOLLOW_THROUGH
	[4] = { X = 620, Width = 132 }, -- Col 4: DASH
}

SpriteConfig.Columns = {
	IDLE = 0,
	WINDUP = 1,
	STRIKE = 2,
	FOLLOW_THROUGH = 3,
	DASH = 4,
}

SpriteConfig.HeroRows = {
	FireDragonFighter = 0,
	GreenSparkHero = 1,
	ShadowAvenger = 2,
	ShadowMonarch = 3,
	ChainsawDevil = 4,
	GodspeedAssassin = 5,
	BlackSwordsman = 6,
	SlimeMonarch = 7,
	AntiMagicKnight = 8,
	OneEyedGhoul = 9,
	GoldenWarrior = 10,
	BlindfoldedSorcerer = 11,
	StrawHatFighter = 12,
	ThreeBladeSwordsman = 13,
	FlameHashira = 14,
}

-- คำนวณ ImageRectOffset และ ImageRectSize สำหรับ (row, col) พร้อมรองรับการกลับด้านซ้าย-ขวา
function SpriteConfig.GetFrameRect(row: number, col: number, facing: FacingDirection?): (Vector2, Vector2)
	local clampedRow = math.clamp(math.floor(row), 0, SpriteConfig.TotalRows - 1)
	local clampedCol = math.clamp(math.floor(col), 0, 4)
	local offsetX = SpriteConfig.StartX + (clampedCol * SpriteConfig.CellWidth)
	local frameWidth = SpriteConfig.CellWidth

	if SpriteConfig.UseSmartColumns then
		local band = SpriteConfig.SmartColumnBands[clampedCol]
		if band then
			offsetX = band.X
			frameWidth = band.Width
		end
	end

	local offsetY = SpriteConfig.StartY + (clampedRow * SpriteConfig.CellHeight)

	if facing == "left" then
		-- กลับด้านแนวนอนสำหรับศัตรูที่หันซ้ายเข้าหาทีมผู้เล่น
		return Vector2.new(offsetX + frameWidth, offsetY), Vector2.new(-frameWidth, SpriteConfig.CellHeight)
	end

	return Vector2.new(offsetX, offsetY), Vector2.new(frameWidth, SpriteConfig.CellHeight)
end

-- นำเฟรมที่ตัดแล้วไปแสดงบน ImageLabel พร้อมเปิด ResamplerMode.Pixelated ให้ภาพพิกเซลคมชัด
function SpriteConfig.ApplyToImageLabel(imageLabel: ImageLabel, row: number, col: number, facing: FacingDirection?)
	local rectOffset, rectSize = SpriteConfig.GetFrameRect(row, col, facing)
	imageLabel.Image = SpriteConfig.MasterSheetId
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end

return SpriteConfig

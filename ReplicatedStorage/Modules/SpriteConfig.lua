--!strict
--[[
	ReplicatedStorage/Modules/SpriteConfig.lua
	ตั้งค่า Master Sprite Sheet แบบพื้นหลังโปร่งใสขนาด 1024x1024 (ตาราง 4x4 ช่อง ช่องละ 256x256 พิกเซล)
	- Asset ID: rbxassetid://123024748093506
	- Row 0 (Y = 0   — Flame Mage / Natsu):       X=0 (Idle), X=256 (Flame Charge), X=512 (Fire Punch), X=768 (Flame Burst)
	- Row 1 (Y = 256 — Super Saiyan / Goku):     X=0 (Idle), X=256 (Aura Charge), X=512 (Blue Energy Beam), X=768 (Golden Aura Burst)
	- Row 2 (Y = 512 — Dual Swordsman / Kirito): X=0 (Idle), X=256 (Purple Slash), X=512 (Cross Blue Wave), X=768 (Arc Slash)
	- Row 3 (Y = 768 — Water Swordsman / Tanjiro): X=0 (Idle), X=256 (Water Wheel Slash), X=512 (Water Dragon Strike), X=768 (Water Dash)
	- หันซ้ายสำหรับศัตรู: ใช้ ImageRectSize.X เป็นค่าลบ (-256) และ offsetX + 256
]]
export type FacingDirection = "right" | "left"
export type FrameStateName = "IDLE" | "WINDUP" | "STRIKE" | "FOLLOW_THROUGH" | "DASH"
local SpriteConfig = {}
-- รหัสภาพ Master Sprite Sheet แบบพื้นหลังโปร่งใส (1024x1024 · ตาราง 4x4)
SpriteConfig.MasterSheetId = "rbxassetid://123024748093506"
-- พิกัดตัดเฟรมพอดีช่อง 256x256 บนแผ่น 1024x1024 (4 แถว x 4 คอลัมน์)
SpriteConfig.StartX = 0
SpriteConfig.StartY = 0
SpriteConfig.CellWidth = 256
SpriteConfig.CellHeight = 256
SpriteConfig.TotalRows = 4
SpriteConfig.TotalCols = 4
SpriteConfig.Columns = {
	IDLE = 0,
	WINDUP = 1,
	STRIKE = 2,
	FOLLOW_THROUGH = 3,
	DASH = 3,
}
-- จัดวางฮีโร่ทั้ง 15 ตัวลงใน 4 แถวหลัก (Flame Mage = 0, Super Saiyan = 1, Dual Swordsman = 2, Water Swordsman = 3)
SpriteConfig.HeroRows = {
	FireDragonFighter = 0,
	ChainsawDevil = 0,
	StrawHatFighter = 0,
	FlameHashira = 0,
	GoldenWarrior = 1,
	GreenSparkHero = 1,
	GodspeedAssassin = 1,
	ShadowAvenger = 1,
	BlackSwordsman = 2,
	ShadowMonarch = 2,
	BlindfoldedSorcerer = 2,
	OneEyedGhoul = 2,
	SlimeMonarch = 3,
	ThreeBladeSwordsman = 3,
	AntiMagicKnight = 3,
}
-- คำนวณ ImageRectOffset และ ImageRectSize สำหรับ (row, col) บนตาราง 4x4 (256x256)
function SpriteConfig.GetFrameRect(row: number, col: number, facing: FacingDirection?): (Vector2, Vector2)
	local clampedRow = math.floor(math.max(0, row)) % SpriteConfig.TotalRows
	local clampedCol = math.clamp(math.floor(col), 0, SpriteConfig.TotalCols - 1)
	local offsetX = SpriteConfig.StartX + (clampedCol * SpriteConfig.CellWidth)
	local offsetY = SpriteConfig.StartY + (clampedRow * SpriteConfig.CellHeight)
	if facing == "left" then
		-- กลับด้านแนวนอนสำหรับศัตรูที่หันซ้ายเข้าหาทีมผู้เล่น
		return Vector2.new(offsetX + SpriteConfig.CellWidth, offsetY), Vector2.new(-SpriteConfig.CellWidth, SpriteConfig.CellHeight)
	end
	return Vector2.new(offsetX, offsetY), Vector2.new(SpriteConfig.CellWidth, SpriteConfig.CellHeight)
end
-- นำเฟรมที่ตัดแล้วไปแสดงบน ImageLabel พร้อมตั้ง ScaleType.Fit และ ResamplerMode.Pixelated
function SpriteConfig.ApplyToImageLabel(imageLabel: ImageLabel, row: number, col: number, facing: FacingDirection?)
	local rectOffset, rectSize = SpriteConfig.GetFrameRect(row, col, facing)
	imageLabel.Image = SpriteConfig.MasterSheetId
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	imageLabel.ScaleType = Enum.ScaleType.Fit
	imageLabel.ImageRectOffset = rectOffset
	imageLabel.ImageRectSize = rectSize
end
return SpriteConfig

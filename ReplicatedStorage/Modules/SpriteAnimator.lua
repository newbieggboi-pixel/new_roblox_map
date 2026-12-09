--!strict
--[[
	ReplicatedStorage/Modules/SpriteAnimator.lua
	ตัวควบคุมแอนิเมชันจาก Master Sprite Sheet 15x5 สำหรับตัวละครและกรอบรูปพอร์ตเทรตทุกชิ้น
	รองรับสถานะครบวงจร:
	- IDLE / DASH_BACK / VICTORY -> Col 0 (หายใจนุ่มนวลยึดฐานเท้าแบบไม่พร้อมเพรียง)
	- WINDUP -> Col 1 (ชาร์จ / เตรียมปล่อยพลัง)
	- STRIKE -> Col 2 (ปล่อยการโจมตี / ท่าไม้ตายเต็มรูปแบบ)
	- FOLLOW_THROUGH -> Col 3 (จังหวะสะท้อนหลังปล่อยพลังพร้อมควัน/สะเก็ดไฟ)
	- DASH_IN -> Col 4 (ท่าพุ่งความเร็วสูง!)
	หมายเหตุ: Update(dt) จะไม่รีเซ็ต State หรือ ImageRectOffset กลับเป็น IDLE ขณะอยู่ในท่าโจมตีเด็ดขาด
]]

local SpriteConfig = require(script.Parent:WaitForChild("SpriteConfig"))

export type AnimState = "IDLE" | "WINDUP" | "DASH_IN" | "STRIKE" | "FOLLOW_THROUGH" | "DASH_BACK" | "VICTORY"
export type FacingDirection = SpriteConfig.FacingDirection

local SpriteAnimator = {}
SpriteAnimator.__index = SpriteAnimator

export type SpriteAnimatorType = {
	ImageLabel: ImageLabel,
	Row: number,
	Facing: FacingDirection,
	State: AnimState,
	BaseSize: UDim2,
	BaseYOffset: number,
	PhaseOffset: number,
	Elapsed: number,
	BusyElapsed: number,
	Playing: boolean,
	SetRow: (self: SpriteAnimatorType, row: number) -> (),
	SetFacing: (self: SpriteAnimatorType, facing: FacingDirection) -> (),
	SetState: (self: SpriteAnimatorType, state: AnimState) -> (),
	PlayOneShot: (self: SpriteAnimatorType, state: AnimState, duration: number, onComplete: (() -> ())?) -> (),
	Update: (self: SpriteAnimatorType, dt: number) -> (),
	Stop: (self: SpriteAnimatorType) -> (),
}

-- แปลงสถานะตัวละครเป็นคอลัมน์จริงใน 15x5 Master Sprite Sheet
local function stateToColumn(state: AnimState): number
	if state == "WINDUP" then
		return SpriteConfig.Columns.WINDUP -- Col 1
	elseif state == "STRIKE" then
		return SpriteConfig.Columns.STRIKE -- Col 2
	elseif state == "FOLLOW_THROUGH" then
		return SpriteConfig.Columns.FOLLOW_THROUGH -- Col 3
	elseif state == "DASH_IN" then
		return SpriteConfig.Columns.DASH -- Col 4
	end
	return SpriteConfig.Columns.IDLE -- Col 0 (IDLE / DASH_BACK / VICTORY)
end

-- ใช้สำหรับตั้งค่ากรอบพอร์ตเทรต (Squad Bar / ทำเนียบฮีโร่ / คัตซีนสกิล) พร้อมเปิด Pixelated
function SpriteAnimator.ApplyPortrait(imageLabel: ImageLabel, heroId: string, col: number?, facing: FacingDirection?)
	local row = SpriteConfig.HeroRows[heroId] or 0
	local frameCol = (col ~= nil) and col or SpriteConfig.Columns.IDLE
	SpriteConfig.ApplyToImageLabel(imageLabel, row, frameCol, facing or "right")
end

function SpriteAnimator.new(imageLabel: ImageLabel, row: number, facing: FacingDirection?): SpriteAnimatorType
	local resolvedFacing: FacingDirection = facing or "right"
	local self = setmetatable({
		ImageLabel = imageLabel,
		Row = math.clamp(math.floor(row), 0, SpriteConfig.TotalRows - 1),
		Facing = resolvedFacing,
		State = "IDLE" :: AnimState,
		BaseSize = imageLabel.Size,
		BaseYOffset = imageLabel.Position.Y.Offset,
		PhaseOffset = math.random() * math.pi * 2,
		Elapsed = 0,
		BusyElapsed = 0,
		Playing = true,
	}, SpriteAnimator) :: any

	SpriteConfig.ApplyToImageLabel(imageLabel, self.Row, SpriteConfig.Columns.IDLE, resolvedFacing)
	return self
end

function SpriteAnimator:SetRow(row: number)
	self.Row = math.clamp(math.floor(row), 0, SpriteConfig.TotalRows - 1)
	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(self.State), self.Facing)
end

function SpriteAnimator:SetFacing(facing: FacingDirection)
	self.Facing = facing
	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(self.State), self.Facing)
end

function SpriteAnimator:SetState(state: AnimState)
	self.State = state
	self.Elapsed = 0
	if state == "IDLE" or state == "VICTORY" then
		self.BusyElapsed = 0
	end
	self.Playing = true

	self.ImageLabel.Size = self.BaseSize

	if state == "IDLE" or state == "DASH_BACK" or state == "VICTORY" then
		self.ImageLabel.Rotation = 0
	elseif state == "WINDUP" then
		self.ImageLabel.Rotation = (self.Facing == "right") and -4 or 4
	elseif state == "DASH_IN" then
		self.ImageLabel.Rotation = (self.Facing == "right") and 5 or -5
	elseif state == "STRIKE" then
		self.ImageLabel.Rotation = (self.Facing == "right") and 3 or -3
	elseif state == "FOLLOW_THROUGH" then
		self.ImageLabel.Rotation = (self.Facing == "right") and -2 or 2
	end

	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(state), self.Facing)
end

function SpriteAnimator:PlayOneShot(state: AnimState, duration: number, onComplete: (() -> ())?)
	self:SetState(state)
	task.delay(duration, function()
		if not self.Playing or not self.ImageLabel.Parent then
			return
		end
		if self.State == state then
			self:SetState("IDLE")
		end
		if onComplete then
			onComplete()
		end
	end)
end

-- หายใจยืดหดแนวตั้งยึดฐานเท้า (scaleY) เฉพาะตอน IDLE และกระโดดฉลองตอน VICTORY โดยไม่ทับเฟรมท่าโจมตี
function SpriteAnimator:Update(dt: number)
	if not self.Playing or not self.ImageLabel.Parent then
		return
	end
	self.Elapsed += dt
	local pos = self.ImageLabel.Position
	if self.State == "IDLE" then
		self.BusyElapsed = 0
		local breath = math.sin((self.Elapsed * 3.8) + self.PhaseOffset)
		local extraH = math.round(breath * 3)
		self.ImageLabel.Size = UDim2.new(
			self.BaseSize.X.Scale,
			self.BaseSize.X.Offset,
			self.BaseSize.Y.Scale,
			self.BaseSize.Y.Offset + extraH
		)
		self.ImageLabel.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, self.BaseYOffset - extraH)
	elseif self.State == "VICTORY" then
		self.BusyElapsed = 0
		self.ImageLabel.Size = self.BaseSize
		local hop = -math.round(math.abs(math.sin(self.Elapsed * 8.0)) * 6)
		self.ImageLabel.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, self.BaseYOffset + hop)
	else
		self.BusyElapsed += dt
		-- ขณะ WINDUP / DASH_IN / STRIKE / FOLLOW_THROUGH / DASH_BACK ห้ามรีเซ็ต State หรือคอลัมน์เฟรม!
		self.ImageLabel.Size = self.BaseSize
		self.ImageLabel.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, self.BaseYOffset)
	end
end

function SpriteAnimator:Stop()
	self.Playing = false
end

return SpriteAnimator

--!strict
--[[
	ReplicatedStorage/Modules/SpriteAnimator.lua
	5-Column 2D Sprite Animator supporting:
	- Direct 1-based frame/action rendering via SpriteAnimator.ApplyFrame & SpriteAnimator.ApplyAction
	  for all 4-Sheet 16-Character Roster entries in SpriteConfig.Characters
	- OOP battle animation controller via SpriteAnimator.new (:SetState, :PlaySequence, :PlayOneShot, :Update)
	  - IDLE / VICTORY -> Col 0 (Idle)
	  - ATTACK / STRIKE -> Col 1 (Attack)
	  - CHARGE / WINDUP -> Col 2 (Charge)
	  - ULTIMATE / FOLLOW_THROUGH -> Col 3 (Skill / Ultimate)
	  - DASH / DASH_IN / DASH_BACK -> Col 4 (Dash)
]]

local SpriteConfig = require(script.Parent:WaitForChild("SpriteConfig"))

export type AnimState =
	"IDLE"
	| "CHARGE"
	| "WINDUP"
	| "ATTACK"
	| "STRIKE"
	| "ULTIMATE"
	| "FOLLOW_THROUGH"
	| "DASH"
	| "DASH_IN"
	| "DASH_BACK"
	| "VICTORY"

export type FacingDirection = SpriteConfig.FacingDirection

local SpriteAnimator = {}
SpriteAnimator.__index = SpriteAnimator

export type SpriteAnimatorType = {
	ImageLabel: ImageLabel,
	CharacterName: string?,
	SheetId: string,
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
	SetSheet: (self: SpriteAnimatorType, sheetId: string) -> (),
	SetFacing: (self: SpriteAnimatorType, facing: FacingDirection) -> (),
	SetState: (self: SpriteAnimatorType, state: AnimState) -> (),
	PlaySequence: (self: SpriteAnimatorType, steps: { { State: AnimState, Duration: number } }, onComplete: (() -> ())?) -> (),
	PlayOneShot: (self: SpriteAnimatorType, state: AnimState, duration: number, onComplete: (() -> ())?) -> (),
	Update: (self: SpriteAnimatorType, dt: number) -> (),
	Stop: (self: SpriteAnimatorType) -> (),
}

local function getCharData(characterName: string): SpriteConfig.CharacterSheetEntry?
	local characters = SpriteConfig.Characters
	local charData = characters and characters[characterName] or nil
	if not charData then
		warn("[SpriteAnimator] ไม่พบตัวละครใน SpriteConfig.Characters: " .. tostring(characterName))
		return nil
	end
	return charData
end

local function getSheetDimensions(charData: SpriteConfig.CharacterSheetEntry): (number, number)
	local rows = math.max(1, tonumber(charData.Rows or SpriteConfig.Rows) or 4)
	local columns = math.max(1, tonumber(charData.Columns or SpriteConfig.TotalCols) or 5)
	return rows, columns
end

-- คำนวณ ImageRectSize และ ImageRectOffset แบบปัดลงให้ตรงพิกัดช่อง ไม่ให้ขอบข้างเคียงติดมา
function SpriteAnimator.ApplyFrame(
	imageLabel: ImageLabel,
	characterName: string,
	frameIndex: number,
	sheetWidth: number?,
	sheetHeight: number?,
	facing: FacingDirection?
): boolean
	if not imageLabel or not imageLabel:IsA("ImageLabel") then
		return false
	end

	local charData = getCharData(characterName)
	if not charData then
		return false
	end

	local rows, columns = getSheetDimensions(charData)
	local totalFrames = rows * columns
	local safeFrame = math.clamp(math.floor(tonumber(frameIndex) or 1), 1, totalFrames)

	-- กำหนด TextureId ของตัวละครนั้น ๆ ก่อน แล้วค่อย fallback ไปที่ SpriteConfig.TextureId
	local textureId = charData.TextureId or SpriteConfig.TextureId
	if imageLabel.Image ~= textureId then
		imageLabel.Image = textureId
	end

	if SpriteConfig.ResampleMode then
		imageLabel.ResampleMode = SpriteConfig.ResampleMode
	end

	-- ใช้ขนาดแผ่นจริงถ้าส่งมา มิฉะนั้นใช้ขนาดอ้างอิงจาก SpriteConfig (1024x683) หรือหารลงตัวตามคอลัมน์/แถว
	local imgW = (sheetWidth and sheetWidth > 0) and sheetWidth or (SpriteConfig.SheetWidth or (columns * 128))
	local imgH = (sheetHeight and sheetHeight > 0) and sheetHeight or (SpriteConfig.SheetHeight or (rows * 128))

	local cellW = math.floor(imgW / columns)
	local cellH = math.floor(imgH / rows)

	local zeroBased = safeFrame - 1
	local colIndex = zeroBased % columns -- 0 .. (columns - 1)
	local rowIndex = math.floor(zeroBased / columns) -- 0 .. (rows - 1)

	local insetX = 6
	local insetY = 4
	local innerW = math.max(1, cellW - (insetX * 2))
	local innerH = math.max(1, cellH - (insetY * 2))
	local offsetX = math.floor(colIndex * cellW) + insetX
	local offsetY = math.floor(rowIndex * cellH) + insetY

	imageLabel.BackgroundTransparency = 1
	imageLabel.BorderSizePixel = 0
	imageLabel.ScaleType = Enum.ScaleType.Fit
	if facing == "left" then
		imageLabel.ImageRectOffset = Vector2.new(offsetX + innerW, offsetY)
		imageLabel.ImageRectSize = Vector2.new(-innerW, innerH)
	else
		imageLabel.ImageRectOffset = Vector2.new(offsetX, offsetY)
		imageLabel.ImageRectSize = Vector2.new(innerW, innerH)
	end

	return true
end

-- ช่วยเรียกเฟรมตามชื่อท่าใน Frames เช่น "Idle", "Attack", "Charge", "Skill", "Dash"
function SpriteAnimator.ApplyAction(
	imageLabel: ImageLabel,
	characterName: string,
	actionName: string,
	sheetWidth: number?,
	sheetHeight: number?,
	facing: FacingDirection?
): boolean
	local charData = getCharData(characterName)
	if not charData or not charData.Frames then
		return false
	end

	local framesMap = charData.Frames :: { [string]: number }
	local frameIndex = framesMap[actionName] or charData.Frames.Idle or 1
	return SpriteAnimator.ApplyFrame(imageLabel, characterName, frameIndex, sheetWidth, sheetHeight, facing)
end

local function stateToColumn(state: AnimState): number
	if state == "ATTACK" or state == "STRIKE" then
		return SpriteConfig.Columns.ATTACK -- Col 1
	elseif state == "CHARGE" or state == "WINDUP" then
		return SpriteConfig.Columns.CHARGE -- Col 2
	elseif state == "ULTIMATE" or state == "FOLLOW_THROUGH" then
		return SpriteConfig.Columns.ULTIMATE -- Col 3
	elseif state == "DASH" or state == "DASH_IN" or state == "DASH_BACK" then
		return SpriteConfig.Columns.DASH -- Col 4
	end
	return SpriteConfig.Columns.IDLE -- Col 0
end

local function stateToActionName(state: AnimState): string
	if state == "ATTACK" or state == "STRIKE" then
		return "Attack"
	elseif state == "CHARGE" or state == "WINDUP" then
		return "Charge"
	elseif state == "ULTIMATE" or state == "FOLLOW_THROUGH" then
		return "Skill"
	elseif state == "DASH" or state == "DASH_IN" or state == "DASH_BACK" then
		return "Dash"
	end
	return "Idle"
end

local function getSheetMaxRows(sheetId: string): number
	if SpriteConfig.GetSheetMetrics then
		local rows = SpriteConfig.GetSheetMetrics(sheetId)
		return rows
	end
	return (sheetId == SpriteConfig.CharacterSheets.Sheet2) and 2 or SpriteConfig.TotalRows
end

function SpriteAnimator.ApplyPortrait(imageLabel: ImageLabel, heroId: string, col: number?, facing: FacingDirection?)
	if SpriteConfig.Characters and SpriteConfig.Characters[heroId] then
		local actionName = "Idle"
		if col == SpriteConfig.Columns.ATTACK then
			actionName = "Attack"
		elseif col == SpriteConfig.Columns.CHARGE then
			actionName = "Charge"
		elseif col == SpriteConfig.Columns.ULTIMATE then
			actionName = "Skill"
		elseif col == SpriteConfig.Columns.DASH then
			actionName = "Dash"
		end
		if SpriteAnimator.ApplyAction(imageLabel, heroId, actionName, SpriteConfig.SheetWidth, SpriteConfig.SheetHeight, facing or "right") then
			return
		end
	end
	SpriteConfig.ApplyHeroFrame(imageLabel, heroId, col or SpriteConfig.Columns.IDLE, facing or "right")
end

local function applyAnimatorPose(self: any, state: AnimState)
	if self.CharacterName and SpriteConfig.Characters and SpriteConfig.Characters[self.CharacterName] then
		if SpriteAnimator.ApplyAction(self.ImageLabel, self.CharacterName, stateToActionName(state), SpriteConfig.SheetWidth, SpriteConfig.SheetHeight, self.Facing) then
			return
		end
	end
	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(state), self.Facing, self.SheetId)
end

function SpriteAnimator.new(
	imageLabel: ImageLabel,
	row: number,
	facing: FacingDirection?,
	sheetId: string?,
	characterName: string?
): SpriteAnimatorType
	local resolvedFacing: FacingDirection = facing or "right"
	local resolvedChar: string? = (characterName and SpriteConfig.Characters and SpriteConfig.Characters[characterName]) and characterName or nil
	local resolvedSheet = sheetId or (resolvedChar and SpriteConfig.Characters[resolvedChar].TextureId) or SpriteConfig.MasterSheetId
	local maxRows = getSheetMaxRows(resolvedSheet)
	local resolvedRow = math.floor(math.max(0, row)) % math.max(1, maxRows)
	imageLabel.BackgroundTransparency = 1
	imageLabel.ResampleMode = SpriteConfig.ResampleMode or Enum.ResamplerMode.Default
	local self = setmetatable({
		ImageLabel = imageLabel,
		CharacterName = resolvedChar,
		SheetId = resolvedSheet,
		Row = resolvedRow,
		Facing = resolvedFacing,
		State = "IDLE" :: AnimState,
		BaseSize = imageLabel.Size,
		BaseYOffset = imageLabel.Position.Y.Offset,
		PhaseOffset = math.random() * math.pi * 2,
		Elapsed = 0,
		BusyElapsed = 0,
		Playing = true,
	}, SpriteAnimator) :: any

	applyAnimatorPose(self, "IDLE")
	return self
end

function SpriteAnimator:SetRow(row: number)
	local maxRows = getSheetMaxRows(self.SheetId)
	self.Row = math.floor(math.max(0, row)) % math.max(1, maxRows)
	applyAnimatorPose(self, self.State)
end

function SpriteAnimator:SetSheet(sheetId: string)
	self.SheetId = sheetId
	local maxRows = getSheetMaxRows(sheetId)
	self.Row = self.Row % math.max(1, maxRows)
	applyAnimatorPose(self, self.State)
end

function SpriteAnimator:SetFacing(facing: FacingDirection)
	self.Facing = facing
	applyAnimatorPose(self, self.State)
end

function SpriteAnimator:SetState(state: AnimState)
	self.State = state
	self.Elapsed = 0
	if state == "IDLE" or state == "VICTORY" then
		self.BusyElapsed = 0
	end
	self.Playing = true

	self.ImageLabel.BackgroundTransparency = 1
	self.ImageLabel.Size = self.BaseSize

	if state == "IDLE" or state == "VICTORY" then
		self.ImageLabel.Rotation = 0
	elseif state == "CHARGE" or state == "WINDUP" then
		self.ImageLabel.Rotation = (self.Facing == "right") and -4 or 4
	elseif state == "DASH" or state == "DASH_IN" then
		self.ImageLabel.Rotation = (self.Facing == "right") and 6 or -6
	elseif state == "DASH_BACK" then
		self.ImageLabel.Rotation = (self.Facing == "right") and -5 or 5
	elseif state == "ATTACK" or state == "STRIKE" then
		self.ImageLabel.Rotation = (self.Facing == "right") and 3 or -3
	elseif state == "ULTIMATE" or state == "FOLLOW_THROUGH" then
		self.ImageLabel.Rotation = (self.Facing == "right") and -2 or 2
	end

	applyAnimatorPose(self, state)
end

function SpriteAnimator:PlaySequence(steps: { { State: AnimState, Duration: number } }, onComplete: (() -> ())?)
	task.spawn(function()
		for _, step in ipairs(steps) do
			if not self.Playing or not self.ImageLabel.Parent then return end
			self:SetState(step.State)
			task.wait(math.max(0.02, step.Duration))
		end
		if self.Playing and self.ImageLabel.Parent and self.State ~= "VICTORY" then
			self:SetState("IDLE")
		end
		if onComplete then onComplete() end
	end)
end

function SpriteAnimator:PlayOneShot(state: AnimState, duration: number, onComplete: (() -> ())?)
	self:SetState(state)
	task.delay(duration, function()
		if not self.Playing or not self.ImageLabel.Parent then return end
		if self.State == state then
			self:SetState("IDLE")
		end
		if onComplete then onComplete() end
	end)
end

function SpriteAnimator:Update(dt: number)
	if not self.Playing or not self.ImageLabel.Parent then return end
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
		self.ImageLabel.Size = self.BaseSize
		self.ImageLabel.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, self.BaseYOffset)
	end
end

function SpriteAnimator:Stop()
	self.Playing = false
end

return SpriteAnimator

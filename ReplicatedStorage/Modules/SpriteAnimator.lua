--!strict
--[[
	ReplicatedStorage/Modules/SpriteAnimator.lua
	5-Column 2D Pixel Sprite Animator (1536x1024 · 4x5 grid · 307x256 cells)
	- IDLE / VICTORY -> Col 0 (Idle)
	- CHARGE / WINDUP -> Col 1 (Charge)
	- ATTACK / STRIKE -> Col 2 (Basic Attack)
	- ULTIMATE / FOLLOW_THROUGH -> Col 3 (Signature Ultimate)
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

local function stateToColumn(state: AnimState): number
	if state == "CHARGE" or state == "WINDUP" then
		return SpriteConfig.Columns.CHARGE -- Col 1
	elseif state == "ATTACK" or state == "STRIKE" then
		return SpriteConfig.Columns.ATTACK -- Col 2
	elseif state == "ULTIMATE" or state == "FOLLOW_THROUGH" then
		return SpriteConfig.Columns.ULTIMATE -- Col 3
	elseif state == "DASH" or state == "DASH_IN" or state == "DASH_BACK" then
		return SpriteConfig.Columns.DASH -- Col 4
	end
	return SpriteConfig.Columns.IDLE -- Col 0
end

function SpriteAnimator.ApplyPortrait(imageLabel: ImageLabel, heroId: string, col: number?, facing: FacingDirection?)
	SpriteConfig.ApplyHeroFrame(imageLabel, heroId, col or SpriteConfig.Columns.IDLE, facing or "right")
end

function SpriteAnimator.new(
	imageLabel: ImageLabel,
	row: number,
	facing: FacingDirection?,
	sheetId: string?
): SpriteAnimatorType
	local resolvedFacing: FacingDirection = facing or "right"
	local resolvedRow = math.floor(math.max(0, row)) % SpriteConfig.TotalRows
	local resolvedSheet = sheetId or SpriteConfig.MasterSheetId
	imageLabel.BackgroundTransparency = 1
	local self = setmetatable({
		ImageLabel = imageLabel,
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

	SpriteConfig.ApplyToImageLabel(imageLabel, self.Row, SpriteConfig.Columns.IDLE, resolvedFacing, resolvedSheet)
	return self
end

function SpriteAnimator:SetRow(row: number)
	self.Row = math.floor(math.max(0, row)) % SpriteConfig.TotalRows
	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(self.State), self.Facing, self.SheetId)
end

function SpriteAnimator:SetSheet(sheetId: string)
	self.SheetId = sheetId
	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(self.State), self.Facing, self.SheetId)
end

function SpriteAnimator:SetFacing(facing: FacingDirection)
	self.Facing = facing
	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(self.State), self.Facing, self.SheetId)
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

	SpriteConfig.ApplyToImageLabel(self.ImageLabel, self.Row, stateToColumn(state), self.Facing, self.SheetId)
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

--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpriteConfig = require(Modules:WaitForChild("SpriteConfig"))
local SpriteAnimator = require(Modules:WaitForChild("SpriteAnimator"))
local BossConfig = require(Modules:WaitForChild("BossConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BattleEvent = Remotes:WaitForChild("BattleEvent") :: RemoteEvent

type HeroSpriteInfo = SpriteConfig.HeroSpriteInfo
type FacingDirection = SpriteConfig.FacingDirection
type AnimState = SpriteAnimator.AnimState
type SpriteAnimatorType = SpriteAnimator.SpriteAnimatorType

local function isNumericAssetId(id: string?): boolean
	if type(id) ~= "string" then return false end
	return string.match(id, "^rbxassetid://%d+$") ~= nil
end

local FONTS = {
	Body = Enum.Font.GothamMedium,
	Heading = Enum.Font.BuilderSansBold,
	EpicSerif = Enum.Font.Antique,
	Arcade = Enum.Font.FredokaOne,
	Combo = Enum.Font.LuckiestGuy,
}

local HERO_NAME_EN: { [string]: string } = {
	Itadori = "Itadori Yuji",
	ItadoriYuji = "Itadori Yuji",
	Sukuna = "Ryomen Sukuna",
	RyomenSukuna = "Ryomen Sukuna",
	Sasuke = "Uchiha Sasuke",
	UchihaSasuke = "Uchiha Sasuke",
	Killua = "Killua Zoldyck",
	KilluaZoldyck = "Killua Zoldyck",
	Lelouch = "Lelouch vi Britannia",
	LelouchViBritannia = "Lelouch vi Britannia",
	Kizaru = "Kizaru",
	Borsalino = "Borsalino",
	GokuSSJ3 = "Goku SSJ3",
	Goku = "Goku SSJ3",
	Vegeta = "Vegeta",
	FireDragonFighter = "Itadori Yuji",
	FlameDragonFighter = "Itadori Yuji",
	StrawHatFighter = "Itadori Yuji",
	ChainsawDevil = "Ryomen Sukuna",
	OneEyedGhoul = "Ryomen Sukuna",
	FlameHashira = "Ryomen Sukuna",
	ShadowAvenger = "Uchiha Sasuke",
	BlackSwordsman = "Uchiha Sasuke",
	GodspeedAssassin = "Killua Zoldyck",
	GreenSparkHero = "Killua Zoldyck",
	SlimeMonarch = "Killua Zoldyck",
	ShadowMonarch = "Lelouch vi Britannia",
	BlindfoldedSorcerer = "Lelouch vi Britannia",
	ThreeBladeSwordsman = "Kizaru",
	GoldenWarrior = "Goku SSJ3",
	AntiMagicKnight = "Vegeta",
}

local PROFILE_ULT_EN: { [string]: string } = {
	Itadori = "Black Flash: Divergent Fist",
	Sukuna = "Malevolent Shrine: Cleave",
	Sasuke = "Chidori: Susanoo Slash",
	Killua = "Godspeed Lightning Strike",
	Lelouch = "Absolute Geass Command",
	Kizaru = "Yasakani no Magatama",
	GokuSSJ3 = "SSJ3 Golden Dragon Fist",
	Vegeta = "Final Flash: Galick Gun",
}

local UNIT_NAME_EN: { [string]: string } = {
	["อสูรเงาจันทรา"] = "Lunar Shadow Fiend",
	["หุ่นรบเพลิงทมิฬ"] = "Obsidian Flame Golem",
	["วิญญาณวารีต้องสาป"] = "Cursed Tide Wraith",
	["ปีศาจสายลมคลั่ง"] = "Tempest Demon",
	["อัศวินแสงเสื่อมสลาย"] = "Fallen Light Knight",
	["อัศวินทมิฬแห่งหุบเหว"] = "Abyssal Dark Knight",
	["จอมอสูรพิโรธ"] = "Furious Demon Lord",
	["ราชาสุริยุปราคา คาออส"] = "Eclipse King Chaos",
	["มังกรเพลิงอเวจี บัลร็อก"] = "Inferno Dragon Balrog",
	["จ้าวมหาสมุทรต้องห้าม"] = "Abyssal Sea Lord",
	["เทวทูตปีกหักแห่งรุ่งสาง"] = "Fallen Dawn Seraph",
	["จักรพรรดิมังกรเพลิงอเวจี"] = "Inferno Dragon Emperor",
	["ราชามังกรเพลิงบรรพกาล"] = "Inferno Dragon Emperor",
	["ราชันย์สมุทรเลเวียธาน"] = "Abyssal Sovereign Leviathan",
	["จักรพรรดิสมุทรเลวีอาธาน"] = "Abyssal Sovereign Leviathan",
	["พญาครุฑพายุคลั่ง"] = "Tempest Garuda King",
	["ราชันพญาครุฑพายุคลั่ง"] = "Tempest Garuda King",
	["เซราฟิมแห่งแสงพิพากษา"] = "Seraphim of Judgment",
	["เทวทูตแห่งแสงพิพากษา"] = "Seraphim of Judgment",
	["จอมมารสุริยุปราคาทมิฬ"] = "Eclipse Demon Emperor",
	["จอมมารสุริยคราส"] = "Eclipse Demon Emperor",
}

local BOSS_SKILL_EN: { [string]: string } = {
	["ดาบคู่ลาวา"] = "Molten Twin Slash",
	["ฝนดาวตกเพลิง"] = "Meteor Storm",
	["เพลิงมังกรล้างโลก"] = "Cataclysmic Dragon Roar",
	["ตรีศูลคลื่นยักษ์"] = "Tidal Trident",
	["คุกน้ำวน"] = "Maelstrom Prison",
	["มหาสึนามิกลืนพิภพ"] = "World-Ender Tsunami",
	["เคียวสายลมมรกต"] = "Emerald Gale Scythe",
	["กรงเล็บพายุคู่"] = "Twin Tornado Claws",
	["พายุทอร์นาโดพญาครุฑ"] = "Garuda Super Hurricane",
	["ดาบแสงพิพากษา"] = "Radiant Judgment Blade",
	["วงแหวนผนึกศักดิ์สิทธิ์"] = "Sacred Seal Ring",
	["ลำแสงสวรรค์ทำลายล้าง"] = "Heaven's Pillar of Light",
	["เคียวคราสตัดมิติ"] = "Eclipse Cross Scythe",
	["คำสาปแห่งสุริยคราส"] = "Curse of the Eclipse",
	["หลุมดำกลืนมิติ"] = "Dimensional Black Hole",
}

local ELEMENT_NOTE_EN: { [string]: string } = {
	["ได้เปรียบธาตุ!"] = "EFFECTIVE!",
	["เสียเปรียบธาตุ"] = "RESISTED",
	["ธาตุขั้วตรงข้าม!"] = "COUNTER!",
	["แพ้ทาง!"] = "WEAK!",
	["ต้านทาง"] = "RESIST",
}

local function localizeUnitName(heroId: string?, rawName: string?): string
	if heroId and HERO_NAME_EN[heroId] then
		return HERO_NAME_EN[heroId]
	end
	if rawName and UNIT_NAME_EN[rawName] then
		return UNIT_NAME_EN[rawName]
	end
	if rawName and string.find(rawName, "[\224-\239]") then
		return "Shadow Fiend"
	end
	return rawName or heroId or "Unit"
end

local function localizeSkillName(raw: string?, profile: string?): string
	if profile and PROFILE_ULT_EN[profile] then
		return PROFILE_ULT_EN[profile]
	end
	if raw and BOSS_SKILL_EN[raw] then
		return BOSS_SKILL_EN[raw]
	end
	if raw and not string.find(raw, "[\224-\239]") then
		return raw
	end
	return "Signature Ultimate"
end

local function applyEpicSerifStyle(lbl: TextLabel, accent: Color3?)
	lbl.Font = FONTS.EpicSerif
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 20)
	lbl.TextStrokeTransparency = 0.2
	local old = lbl:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end
	local topCol = accent or Color3.fromRGB(255, 244, 204)
	local botCol = accent and accent:Lerp(Color3.fromRGB(24, 30, 56), 0.35) or Color3.fromRGB(205, 146, 54)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.45, topCol),
		ColorSequenceKeypoint.new(1, botCol),
	})
	g.Parent = lbl
end

local ELEMENT_COLORS: { [string]: Color3 } = {
	Fire = Color3.fromRGB(249, 115, 22),
	Water = Color3.fromRGB(56, 189, 248),
	Wind = Color3.fromRGB(52, 211, 153),
	Light = Color3.fromRGB(250, 204, 21),
	Dark = Color3.fromRGB(168, 85, 247),
}

local function playBattleSfx(name: string)
	local sm = _G.AnimePixelSound
	if sm and sm.PlaySFX then
		sm:PlaySFX(name)
	end
end

local function addCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local ScreenGui: ScreenGui
local Root: Frame
local BattleArena: Frame
local ParallaxLayer: Frame
local UltDimBackdrop: Frame
local VfxLayer: Frame
local ComboContainer: Frame
local ComboCountLabel: TextLabel
local ComboWordLabel: TextLabel
local ComboScale: UIScale

local function buildArenaOverlays(arena: Frame)
	for _, name in ipairs({ "ParallaxLayer", "UltDimBackdrop", "VfxLayer", "ComboContainer" }) do
		local existing = arena:FindFirstChild(name)
		if existing then existing:Destroy() end
	end

	ParallaxLayer = Instance.new("Frame")
	ParallaxLayer.Name = "ParallaxLayer"
	ParallaxLayer.Size = UDim2.fromScale(1, 1)
	ParallaxLayer.BackgroundTransparency = 1
	ParallaxLayer.ClipsDescendants = true
	ParallaxLayer.ZIndex = 1
	ParallaxLayer.Parent = arena

	local SkyBase = Instance.new("Frame")
	SkyBase.Size = UDim2.fromScale(1, 0.72)
	SkyBase.BackgroundColor3 = Color3.fromRGB(15, 20, 40)
	SkyBase.BorderSizePixel = 0
	SkyBase.ZIndex = 1
	SkyBase.Parent = ParallaxLayer
	local skyGrad = Instance.new("UIGradient")
	skyGrad.Rotation = 90
	skyGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 12, 28)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(22, 26, 56)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(36, 30, 68)),
	})
	skyGrad.Parent = SkyBase

	local MoonHalo = Instance.new("Frame")
	MoonHalo.AnchorPoint = Vector2.new(0.5, 0.5)
	MoonHalo.Position = UDim2.fromScale(0.76, 0.24)
	MoonHalo.Size = UDim2.fromOffset(110, 110)
	MoonHalo.BackgroundColor3 = Color3.fromRGB(196, 181, 253)
	MoonHalo.BackgroundTransparency = 0.88
	MoonHalo.BorderSizePixel = 0
	MoonHalo.ZIndex = 2
	MoonHalo.Parent = ParallaxLayer
	addCorner(MoonHalo, 999)

	local FloorBase = Instance.new("Frame")
	FloorBase.Size = UDim2.fromScale(1, 0.34)
	FloorBase.Position = UDim2.fromScale(0, 0.66)
	FloorBase.BackgroundColor3 = Color3.fromRGB(18, 22, 38)
	FloorBase.BorderSizePixel = 0
	FloorBase.ZIndex = 2
	FloorBase.Parent = ParallaxLayer
	local floorGrad = Instance.new("UIGradient")
	floorGrad.Rotation = 90
	floorGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 36, 62)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 12, 22)),
	})
	floorGrad.Parent = FloorBase

	local HorizonLine = Instance.new("Frame")
	HorizonLine.Size = UDim2.new(1, 0, 0, 2)
	HorizonLine.Position = UDim2.fromScale(0, 0.66)
	HorizonLine.BackgroundColor3 = Color3.fromRGB(99, 102, 241)
	HorizonLine.BackgroundTransparency = 0.55
	HorizonLine.BorderSizePixel = 0
	HorizonLine.ZIndex = 3
	HorizonLine.Parent = ParallaxLayer

	UltDimBackdrop = Instance.new("Frame")
	UltDimBackdrop.Name = "UltDimBackdrop"
	UltDimBackdrop.Size = UDim2.fromScale(1, 1)
	UltDimBackdrop.BackgroundColor3 = Color3.fromRGB(4, 6, 14)
	UltDimBackdrop.BackgroundTransparency = 1
	UltDimBackdrop.BorderSizePixel = 0
	UltDimBackdrop.ZIndex = 24
	UltDimBackdrop.Parent = arena

	VfxLayer = Instance.new("Frame")
	VfxLayer.Name = "VfxLayer"
	VfxLayer.Size = UDim2.fromScale(1, 1)
	VfxLayer.BackgroundTransparency = 1
	VfxLayer.ClipsDescendants = false
	VfxLayer.ZIndex = 35
	VfxLayer.Parent = arena

	ComboContainer = Instance.new("Frame")
	ComboContainer.Name = "ComboContainer"
	ComboContainer.AnchorPoint = Vector2.new(1, 0.5)
	ComboContainer.Position = UDim2.fromScale(0.97, 0.30)
	ComboContainer.Size = UDim2.fromOffset(170, 88)
	ComboContainer.BackgroundTransparency = 1
	ComboContainer.Visible = false
	ComboContainer.ZIndex = 49
	ComboContainer.Parent = arena

	ComboScale = Instance.new("UIScale")
	ComboScale.Scale = 1
	ComboScale.Parent = ComboContainer

	ComboCountLabel = Instance.new("TextLabel")
	ComboCountLabel.Size = UDim2.new(1, 0, 0, 56)
	ComboCountLabel.BackgroundTransparency = 1
	ComboCountLabel.Text = "0"
	ComboCountLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	ComboCountLabel.TextStrokeColor3 = Color3.fromRGB(30, 12, 8)
	ComboCountLabel.TextStrokeTransparency = 0.08
	ComboCountLabel.Font = FONTS.Combo
	ComboCountLabel.TextSize = 48
	ComboCountLabel.TextXAlignment = Enum.TextXAlignment.Right
	ComboCountLabel.ZIndex = 50
	ComboCountLabel.Parent = ComboContainer
	local comboGrad = Instance.new("UIGradient")
	comboGrad.Rotation = 90
	comboGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 251, 210)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(251, 191, 36)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(239, 68, 68)),
	})
	comboGrad.Parent = ComboCountLabel

	ComboWordLabel = Instance.new("TextLabel")
	ComboWordLabel.Size = UDim2.new(1, 0, 0, 24)
	ComboWordLabel.Position = UDim2.fromOffset(0, 54)
	ComboWordLabel.BackgroundTransparency = 1
	ComboWordLabel.Text = "HIT COMBO!"
	ComboWordLabel.TextColor3 = Color3.fromRGB(103, 232, 249)
	ComboWordLabel.TextStrokeColor3 = Color3.fromRGB(10, 14, 28)
	ComboWordLabel.TextStrokeTransparency = 0.15
	ComboWordLabel.Font = FONTS.Arcade
	ComboWordLabel.TextSize = 18
	ComboWordLabel.TextXAlignment = Enum.TextXAlignment.Right
	ComboWordLabel.ZIndex = 50
	ComboWordLabel.Parent = ComboContainer
end

local function ensureActiveArena(): Frame
	if BattleArena and BattleArena.Parent and ScreenGui and ScreenGui.Parent then
		return BattleArena
	end
	ScreenGui = PlayerGui:WaitForChild("AnimePixelGameGui") :: ScreenGui
	Root = ScreenGui:WaitForChild("Root") :: Frame
	BattleArena = Root:WaitForChild("BattleArena") :: Frame
	buildArenaOverlays(BattleArena)
	return BattleArena
end

ensureActiveArena()

local comboCount = 0
local comboResetAt = 0

local function incrementCombo(hits: number?)
	comboCount += (hits or 1)
	comboResetAt = os.clock() + 3.2
	ComboContainer.Visible = true
	ComboCountLabel.Text = tostring(comboCount)
	ComboWordLabel.Text = (comboCount >= 25 and "UNSTOPPABLE!") or (comboCount >= 10 and "SUPER COMBO!") or "HIT COMBO!"
	ComboScale.Scale = 1.32
	TweenService:Create(ComboScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local shakeIntensity = 0
local shakeEndTime = 0
local function triggerScreenShake(intensity: number, duration: number)
	shakeIntensity = math.max(shakeIntensity, intensity)
	shakeEndTime = math.max(shakeEndTime, os.clock() + duration)
end

type UnitVisual = {
	Id: string,
	Side: "Hero" | "Enemy",
	Facing: FacingDirection,
	HeroId: string?,
	Element: string,
	AttackType: string,
	Rarity: string,
	IsBoss: boolean,
	IsRaidBoss: boolean,
	RaidElement: string?,
	HasBossSheet: boolean,
	SpriteInfo: HeroSpriteInfo,
	SpriteSheet: string,
	SpriteRow: number,
	BaseTint: Color3,
	Container: Frame,
	Sprite: ImageLabel,
	Animator: SpriteAnimatorType?,
	GroundShadow: Frame,
	HPFill: Frame,
	HomePos: UDim2,
	BaseSpriteYOffset: number,
	MaxHP: number,
	CurrentHP: number,
	Dead: boolean,
}

local ActiveUnits: { [string]: UnitVisual } = {}
local ActiveVfxSprites: { ImageLabel } = {}
local MAX_ACTIVE_VFX = 3
local CurrentBattleSpeed = 1
local IsBattlePaused = false
local LastWaveEvent: any = nil

local function setUnitPose(unit: UnitVisual, state: AnimState)
	if not unit.Sprite or not unit.Sprite.Parent then return end
	if unit.IsRaidBoss and unit.HasBossSheet and unit.RaidElement and BossConfig.ApplyBossFrame then
		local col = (state == "CHARGE" or state == "WINDUP") and 1
			or (state == "ATTACK" or state == "STRIKE") and 2
			or (state == "ULTIMATE" or state == "FOLLOW_THROUGH") and 3
			or (state == "DASH" or state == "DASH_IN" or state == "DASH_BACK") and 4
			or 0
		BossConfig.ApplyBossFrame(unit.Sprite, unit.RaidElement, col, unit.Facing)
	elseif unit.Animator then
		unit.Animator:SetState(state)
	end
end

local function getUnitCenterInArena(unit: UnitVisual): Vector2
	local arenaPos = BattleArena.AbsolutePosition
	local spPos = unit.Sprite.AbsolutePosition
	local spSize = unit.Sprite.AbsoluteSize
	return Vector2.new(spPos.X - arenaPos.X + spSize.X * 0.5, spPos.Y - arenaPos.Y + spSize.Y * 0.5)
end

local function arenaPointToContainerUDim2(attacker: UnitVisual, desiredCenterInArena: Vector2): UDim2
	local halfH = attacker.Sprite.AbsoluteSize.Y * 0.5
	if attacker.Container.AnchorPoint.Y >= 0.9 then
		return UDim2.fromOffset(math.floor(desiredCenterInArena.X), math.floor(desiredCenterInArena.Y + halfH))
	end
	return UDim2.fromOffset(math.floor(desiredCenterInArena.X), math.floor(desiredCenterInArena.Y))
end

local function clearUnits()
	for _, u in pairs(ActiveUnits) do
		u.Dead = true
		if u.Animator then u.Animator:Stop() end
		if u.Container and u.Container.Parent then
			u.Container:Destroy()
		end
	end
	table.clear(ActiveUnits)
	for _, img in ipairs(ActiveVfxSprites) do
		if img and img.Parent then img:Destroy() end
	end
	table.clear(ActiveVfxSprites)
end

local function getAliveUnitsBySide(side: "Hero" | "Enemy"): { UnitVisual }
	local out = {}
	for _, u in pairs(ActiveUnits) do
		if u.Side == side and not u.Dead then
			table.insert(out, u)
		end
	end
	return out
end

local function getSideClusterCenter(side: "Hero" | "Enemy"): Vector2
	local units = getAliveUnitsBySide(side)
	if #units == 0 then
		local sz = BattleArena.AbsoluteSize
		return Vector2.new(side == "Enemy" and sz.X * 0.72 or sz.X * 0.24, sz.Y * 0.48)
	end
	local sx, sy = 0, 0
	for _, u in ipairs(units) do
		local c = getUnitCenterInArena(u)
		sx += c.X
		sy += c.Y
	end
	return Vector2.new(sx / #units, sy / #units)
end

local function spawnDamageNumber(
	worldPos: Vector2,
	amount: number,
	isCrit: boolean,
	elemNote: string?,
	isHeal: boolean?,
	statusText: string?
)
	local lbl = Instance.new("TextLabel")
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromOffset(worldPos.X + math.random(-18, 18), worldPos.Y - 26)
	lbl.Size = UDim2.fromOffset(180, 44)
	lbl.BackgroundTransparency = 1
	lbl.TextStrokeTransparency = 0.08
	lbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 20)
	lbl.ZIndex = 46

	local sc = Instance.new("UIScale")
	sc.Scale = isCrit and 1.32 or 1.05
	sc.Parent = lbl

	if statusText then
		lbl.Text = statusText
		lbl.TextColor3 = Color3.fromRGB(244, 114, 182)
		lbl.Font = FONTS.Arcade
		lbl.TextSize = 18
	elseif isHeal then
		lbl.Text = "+" .. tostring(math.floor(amount))
		lbl.TextColor3 = Color3.fromRGB(74, 222, 128)
		lbl.Font = FONTS.Arcade
		lbl.TextSize = 23
	else
		local noteEn = elemNote and ELEMENT_NOTE_EN[elemNote] or nil
		local tag = noteEn and (" " .. noteEn) or ""
		lbl.Text = (isCrit and "CRIT! " or "-") .. tostring(math.floor(amount)) .. tag
		lbl.TextColor3 = isCrit and Color3.fromRGB(253, 224, 71)
			or ((noteEn == "EFFECTIVE!" or noteEn == "WEAK!") and Color3.fromRGB(251, 146, 60))
			or Color3.fromRGB(248, 250, 252)
		lbl.Font = isCrit and FONTS.Combo or FONTS.Arcade
		lbl.TextSize = isCrit and 27 or 20
	end
	lbl.Parent = VfxLayer

	TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local tween = TweenService:Create(lbl, TweenInfo.new(0.72, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(lbl.Position.X.Offset, lbl.Position.Y.Offset - 58),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function() lbl:Destroy() end)
end

local function spawnEnergyBeam(fromPos: Vector2, toPos: Vector2, outerColor: Color3, coreColor: Color3, thickness: number, duration: number)
	local delta = toPos - fromPos
	local dist = math.max(40, delta.Magnitude)
	local mid = (fromPos + toPos) * 0.5
	local angle = math.deg(math.atan2(delta.Y, delta.X))

	local beam = Instance.new("Frame")
	beam.AnchorPoint = Vector2.new(0.5, 0.5)
	beam.Position = UDim2.fromOffset(mid.X, mid.Y)
	beam.Size = UDim2.fromOffset(dist, thickness)
	beam.Rotation = angle
	beam.BackgroundColor3 = outerColor
	beam.BackgroundTransparency = 0.15
	beam.BorderSizePixel = 0
	beam.ZIndex = 36
	beam.Parent = VfxLayer
	addCorner(beam, 99)

	local core = Instance.new("Frame")
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromScale(0.5, 0.5)
	core.Size = UDim2.fromScale(0.98, 0.42)
	core.BackgroundColor3 = coreColor
	core.BorderSizePixel = 0
	core.ZIndex = 37
	core.Parent = beam
	addCorner(core, 99)

	local t = TweenService:Create(beam, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(dist, 2),
		BackgroundTransparency = 1,
	})
	TweenService:Create(core, TweenInfo.new(duration), { BackgroundTransparency = 1 }):Play()
	t:Play()
	t.Completed:Connect(function() beam:Destroy() end)
end

local function spawnLightningBolt(fromPos: Vector2, toPos: Vector2, color: Color3, duration: number)
	local pts: { Vector2 } = { fromPos }
	local segs = 5
	for i = 1, segs - 1 do
		local base = fromPos:Lerp(toPos, i / segs)
		table.insert(pts, Vector2.new(base.X + math.random(-18, 18), base.Y + math.random(-18, 18)))
	end
	table.insert(pts, toPos)

	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local delta = b - a
		local dist = math.max(4, delta.Magnitude)
		local mid = (a + b) * 0.5
		local seg = Instance.new("Frame")
		seg.AnchorPoint = Vector2.new(0.5, 0.5)
		seg.Position = UDim2.fromOffset(mid.X, mid.Y)
		seg.Size = UDim2.fromOffset(dist + 3, 5)
		seg.Rotation = math.deg(math.atan2(delta.Y, delta.X))
		seg.BackgroundColor3 = color
		seg.BorderSizePixel = 0
		seg.ZIndex = 37
		seg.Parent = VfxLayer
		addCorner(seg, 99)

		local t = TweenService:Create(seg, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		})
		t:Play()
		t.Completed:Connect(function() seg:Destroy() end)
	end
end

local function trackVfxSprite(img: ImageLabel)
	while #ActiveVfxSprites >= MAX_ACTIVE_VFX do
		local oldest = table.remove(ActiveVfxSprites, 1)
		if oldest and oldest.Parent then
			oldest:Destroy()
		end
	end
	table.insert(ActiveVfxSprites, img)
end

local function untrackVfxSprite(img: ImageLabel)
	local idx = table.find(ActiveVfxSprites, img)
	if idx then
		table.remove(ActiveVfxSprites, idx)
	end
end

local function spawnCharacterSkillVfx(attacker: UnitVisual, targetPos: Vector2, isUltimate: boolean)
	local info = attacker.SpriteInfo
	local profile = info.Profile
	local fromPos = getUnitCenterInArena(attacker)
	local frameTime = (isUltimate and 0.075 or 0.055) / math.max(1, CurrentBattleSpeed)
	local baseVfxSize = isUltimate and UDim2.fromOffset(165, 138) or UDim2.fromOffset(115, 96)

	local img = Instance.new("ImageLabel")
	img.Name = "SkillVfxSprite"
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromOffset(targetPos.X, targetPos.Y)
	img.Size = baseVfxSize
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ZIndex = 38
	img.Parent = VfxLayer
	trackVfxSprite(img)

	if isUltimate then
		if profile == "GokuSSJ3" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(245, 158, 11), Color3.fromRGB(254, 249, 195), 28, 0.36)
			triggerScreenShake(11, 0.32)
		elseif profile == "Vegeta" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(168, 85, 247), Color3.fromRGB(243, 232, 255), 26, 0.36)
			triggerScreenShake(10, 0.30)
		elseif profile == "Kizaru" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(250, 204, 21), Color3.fromRGB(255, 255, 240), 18, 0.28)
			triggerScreenShake(9, 0.26)
		elseif profile == "Lelouch" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(147, 51, 234), Color3.fromRGB(251, 113, 133), 20, 0.30)
			triggerScreenShake(9, 0.26)
		elseif profile == "Killua" then
			spawnLightningBolt(Vector2.new(targetPos.X, math.max(12, targetPos.Y - 190)), targetPos, Color3.fromRGB(56, 189, 248), 0.26)
			triggerScreenShake(8, 0.24)
		elseif profile == "Sasuke" then
			spawnLightningBolt(fromPos, targetPos, Color3.fromRGB(168, 85, 247), 0.26)
			triggerScreenShake(9, 0.26)
		else
			triggerScreenShake(10, 0.28)
		end
	end

	task.spawn(function()
		for c = 0, SpriteConfig.TotalCols - 1 do
			if not img.Parent then return end
			SpriteConfig.ApplyVfxFrame(img, info.VfxSheet, info.VfxRow, c, attacker.Facing)
			img.BackgroundTransparency = 1
			task.wait(frameTime)
		end
		if img.Parent then
			local fade = TweenService:Create(img, TweenInfo.new(0.12), { ImageTransparency = 1 })
			fade:Play()
			fade.Completed:Connect(function()
				untrackVfxSprite(img)
				if img.Parent then img:Destroy() end
			end)
		else
			untrackVfxSprite(img)
		end
	end)
end

local function playHitReaction(target: UnitVisual)
	if not target or target.Dead or not target.Sprite.Parent then return end
	target.Sprite.ImageColor3 = Color3.fromRGB(255, 145, 145)
	local orig = target.Sprite.Position
	local knock = (target.Side == "Enemy") and 9 or -9
	target.Sprite.Position = UDim2.new(orig.X.Scale, orig.X.Offset + knock, orig.Y.Scale, orig.Y.Offset)
	TweenService:Create(target.Sprite, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(orig.X.Scale, orig.X.Offset, orig.Y.Scale, target.BaseSpriteYOffset),
		ImageColor3 = target.BaseTint,
	}):Play()
end

local function updateUnitHPBar(unit: UnitVisual, newHP: number, maxHP: number?)
	if maxHP and maxHP > 0 then unit.MaxHP = maxHP end
	unit.CurrentHP = math.max(0, newHP)
	local ratio = math.clamp(unit.CurrentHP / math.max(1, unit.MaxHP), 0, 1)
	TweenService:Create(unit.HPFill, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(ratio, 1),
	}):Play()

	if unit.CurrentHP <= 0 and not unit.Dead then
		unit.Dead = true
		if unit.Animator then unit.Animator:Stop() end
		TweenService:Create(unit.Sprite, TweenInfo.new(0.28), { ImageTransparency = 1 }):Play()
		TweenService:Create(unit.GroundShadow, TweenInfo.new(0.28), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(unit.Container, TweenInfo.new(0.28), {
			Position = UDim2.new(unit.Container.Position.X.Scale, unit.Container.Position.X.Offset, unit.Container.Position.Y.Scale + 0.05, unit.Container.Position.Y.Offset),
		}):Play()
		task.delay(0.32, function()
			if unit.Container and unit.Container.Parent then
				unit.Container.Visible = false
			end
		end)
	end
end

local function playUltimateCutIn(attacker: UnitVisual, skillName: string)
	local cutIn = BattleArena:FindFirstChild("LeftSkillCutIn") :: Frame?
	if not cutIn then return end

	local info = attacker.SpriteInfo
	local accent = info.AccentColor
	local port = cutIn:FindFirstChild("CutInPortrait") :: ImageLabel?
	local heroTag = cutIn:FindFirstChild("HeroTagLabel") :: TextLabel?
	local skillTag = cutIn:FindFirstChild("SkillTagLabel", true) :: TextLabel?
	local skillLbl = cutIn:FindFirstChild("SkillNameLabel", true) :: TextLabel?
	local stroke = cutIn:FindFirstChild("CutInStroke") :: UIStroke?
	local grad = cutIn:FindFirstChild("CutInGradient") :: UIGradient?
	local aura = cutIn:FindFirstChild("AuraRing") :: Frame?
	local auraStroke = aura and aura:FindFirstChild("AuraStroke") :: UIStroke?

	if port then
		if attacker.HeroId then
			SpriteConfig.ApplyHeroFrame(port, attacker.HeroId, SpriteConfig.Columns.ULTIMATE, "right")
		else
			SpriteConfig.ApplyToImageLabel(port, attacker.SpriteRow, SpriteConfig.Columns.ULTIMATE, "right", attacker.SpriteSheet)
		end
		port.BackgroundTransparency = 1
	end
	if heroTag then
		heroTag.Text = string.upper(localizeUnitName(attacker.HeroId, info.Profile))
		heroTag.TextColor3 = accent
	end
	if skillTag then
		skillTag.Text = (attacker.Rarity == "UR") and "SIGNATURE ULTIMATE" or "ACTIVE SKILL"
		skillTag.TextColor3 = info.SecondaryColor
	end
	if skillLbl then
		skillLbl.Text = localizeSkillName(skillName, info.Profile)
		applyEpicSerifStyle(skillLbl, accent)
	end
	if stroke then stroke.Color = accent end
	if auraStroke then auraStroke.Color = accent end
	if grad then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, accent:Lerp(Color3.fromRGB(16, 18, 32), 0.65)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 13, 24)),
		})
	end

	cutIn.Visible = true
	cutIn.Position = UDim2.new(0, -240, 0.5, 0)
	TweenService:Create(UltDimBackdrop, TweenInfo.new(0.16), { BackgroundTransparency = 0.52 }):Play()
	TweenService:Create(cutIn, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 14, 0.5, 0),
	}):Play()

	task.delay(1.05 / math.max(1, CurrentBattleSpeed * 0.7), function()
		TweenService:Create(UltDimBackdrop, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
		local outTween = TweenService:Create(cutIn, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0, -240, 0.5, 0),
		})
		outTween:Play()
		outTween.Completed:Connect(function()
			cutIn.Visible = false
		end)
	end)
end

local HERO_POSITIONS: { Vector2 } = {
	Vector2.new(0.16, 0.34),
	Vector2.new(0.31, 0.36),
	Vector2.new(0.13, 0.53),
	Vector2.new(0.29, 0.55),
}

local ENEMY_POSITIONS: { Vector2 } = {
	Vector2.new(0.62, 0.35),
	Vector2.new(0.79, 0.34),
	Vector2.new(0.64, 0.54),
	Vector2.new(0.81, 0.53),
}

local function createUnitVisual(unitData: any, side: "Hero" | "Enemy", index: number, totalCount: number)
	local arena = ensureActiveArena()
	local unitId = tostring(unitData.UnitId or unitData.Id or (side .. "_" .. tostring(index)))
	local isRaidBoss = (unitData.IsElementalRaidBoss == true) or (unitData.IsRaidBoss == true)
	local isBoss = (unitData.IsBoss == true) or isRaidBoss
	local raidElem: string? = unitData.RaidElement or unitData.Element
	local rawBossSheet = (isRaidBoss and raidElem and BossConfig.BossSheets) and BossConfig.BossSheets[raidElem] or nil
	local hasBossSheet = isRaidBoss and isNumericAssetId(rawBossSheet)

	local slot = math.clamp(unitData.SlotIndex or index, 1, 4)
	local heroId: string? = (side == "Hero") and (unitData.HeroId or unitData.Id) or nil
	local facing: FacingDirection = (side == "Enemy") and "left" or "right"

	local spriteInfo = SpriteConfig.GetHeroSpriteInfo(
		heroId,
		unitData.SpriteRow or ((slot - 1) % SpriteConfig.TotalRows),
		unitData.SpriteSheet or ((side == "Enemy" and (slot % 2 == 0)) and SpriteConfig.CharacterSheets.Sheet2 or SpriteConfig.CharacterSheets.Sheet1)
	)

	local spriteSizeX = isRaidBoss and 240 or (isBoss and 152 or (side == "Hero" and 126 or 118))
	local spriteSizeY = isRaidBoss and 204 or (isBoss and 128 or (side == "Hero" and 106 or 100))
	local holderWidth = spriteSizeX + 12
	local holderHeight = spriteSizeY + 28

	local homePos: UDim2
	if isRaidBoss then
		homePos = UDim2.fromScale(0.74, 0.72)
	elseif side == "Hero" then
		local p = HERO_POSITIONS[slot] or HERO_POSITIONS[1]
		homePos = UDim2.fromScale(p.X, p.Y)
	else
		local p = (totalCount == 1) and Vector2.new(0.71, 0.44) or (ENEMY_POSITIONS[slot] or ENEMY_POSITIONS[1])
		homePos = UDim2.fromScale(p.X, p.Y)
	end

	local holder = Instance.new("Frame")
	holder.Name = "Unit_" .. unitId
	holder.Size = UDim2.fromOffset(holderWidth, holderHeight)
	holder.Position = homePos
	holder.AnchorPoint = isRaidBoss and Vector2.new(0.5, 1) or Vector2.new(0.5, 0.5)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.ZIndex = 8
	holder.Parent = arena

	local groundShadow = Instance.new("Frame")
	groundShadow.Name = "GroundShadow"
	groundShadow.AnchorPoint = Vector2.new(0.5, 1)
	groundShadow.Position = UDim2.new(0.5, 0, 1, -10)
	groundShadow.Size = UDim2.fromOffset(math.floor(spriteSizeX * 0.68), isRaidBoss and 22 or 14)
	groundShadow.BackgroundColor3 = Color3.fromRGB(5, 7, 15)
	groundShadow.BackgroundTransparency = 0.45
	groundShadow.BorderSizePixel = 0
	groundShadow.ZIndex = 7
	groundShadow.Parent = holder
	addCorner(groundShadow, 999)

	local sprite = Instance.new("ImageLabel")
	sprite.Name = "UnitSprite"
	sprite.AnchorPoint = Vector2.new(0.5, 0)
	sprite.Position = UDim2.new(0.5, 0, 0, 14)
	sprite.Size = UDim2.fromOffset(spriteSizeX, spriteSizeY)
	sprite.BackgroundTransparency = 1
	sprite.BorderSizePixel = 0
	sprite.ScaleType = Enum.ScaleType.Fit
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.ZIndex = 8
	sprite.Parent = holder

	local baseTint = Color3.fromRGB(255, 255, 255)
	if side == "Enemy" and not hasBossSheet then
		baseTint = isBoss and Color3.fromRGB(255, 198, 212) or Color3.fromRGB(230, 216, 255)
	end
	sprite.ImageColor3 = baseTint

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, 36, 0, 15)
	nameLbl.Position = UDim2.fromOffset(-18, -2)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = localizeUnitName(heroId, unitData.NameThai)
	nameLbl.TextColor3 = (side == "Hero") and Color3.fromRGB(241, 245, 249)
		or (isBoss and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(252, 165, 165))
	nameLbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 18)
	nameLbl.TextStrokeTransparency = 0.2
	nameLbl.Font = FONTS.Heading
	nameLbl.TextSize = isBoss and 13 or 11
	nameLbl.TextScaled = true
	nameLbl.Visible = not isRaidBoss
	nameLbl.ZIndex = 9
	nameLbl.Parent = holder
	local ntc = Instance.new("UITextSizeConstraint")
	ntc.MinTextSize = 8
	ntc.MaxTextSize = isBoss and 13 or 11
	ntc.Parent = nameLbl

	local hpBg = Instance.new("Frame")
	hpBg.AnchorPoint = Vector2.new(0.5, 1)
	hpBg.Position = UDim2.new(0.5, 0, 1, -2)
	hpBg.Size = UDim2.new(0.80, 0, 0, isBoss and 8 or 6)
	hpBg.BackgroundColor3 = Color3.fromRGB(10, 13, 22)
	hpBg.BorderSizePixel = 0
	hpBg.Visible = not isRaidBoss
	hpBg.ZIndex = 9
	hpBg.Parent = holder
	addCorner(hpBg, 99)

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(math.clamp((unitData.HP or 1) / math.max(1, unitData.MaxHP or 1), 0, 1), 1)
	hpFill.BackgroundColor3 = (side == "Hero") and Color3.fromRGB(34, 197, 94)
		or (isBoss and Color3.fromRGB(245, 158, 11) or Color3.fromRGB(239, 68, 68))
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 10
	hpFill.Parent = hpBg
	addCorner(hpFill, 99)

	local animator: SpriteAnimatorType? = nil
	if isRaidBoss and hasBossSheet and raidElem and BossConfig.ApplyBossFrame then
		BossConfig.ApplyBossFrame(sprite, raidElem, 0, facing)
	else
		animator = SpriteAnimator.new(sprite, spriteInfo.Row, facing, spriteInfo.CharacterSheet)
	end

	local unit: UnitVisual = {
		Id = unitId,
		Side = side,
		Facing = facing,
		HeroId = heroId,
		Element = unitData.Element or "Fire",
		AttackType = unitData.AttackType or "Melee",
		Rarity = unitData.Rarity or "R",
		IsBoss = isBoss,
		IsRaidBoss = isRaidBoss,
		RaidElement = raidElem,
		HasBossSheet = hasBossSheet,
		SpriteInfo = spriteInfo,
		SpriteSheet = spriteInfo.CharacterSheet,
		SpriteRow = spriteInfo.Row,
		BaseTint = baseTint,
		Container = holder,
		Sprite = sprite,
		Animator = animator,
		GroundShadow = groundShadow,
		HPFill = hpFill,
		HomePos = homePos,
		BaseSpriteYOffset = sprite.Position.Y.Offset,
		MaxHP = unitData.MaxHP or 100,
		CurrentHP = unitData.HP or 100,
		Dead = false,
	}

	ActiveUnits[unit.Id] = unit
end

local function renderWaveStart(evt: any)
	LastWaveEvent = evt
	ensureActiveArena()
	clearUnits()
	local heroes = evt.Heroes or {}
	local enemies = evt.Enemies or {}
	for i, h in ipairs(heroes) do
		createUnitVisual(h, "Hero", i, #heroes)
	end
	for i, e in ipairs(enemies) do
		createUnitVisual(e, "Enemy", i, #enemies)
	end
end

PlayerGui.ChildAdded:Connect(function(child)
	if child.Name == "AnimePixelGameGui" then
		task.defer(function()
			ScreenGui = child :: ScreenGui
			Root = ScreenGui:WaitForChild("Root") :: Frame
			BattleArena = Root:WaitForChild("BattleArena") :: Frame
			buildArenaOverlays(BattleArena)
			if LastWaveEvent then
				renderWaveStart(LastWaveEvent)
			end
		end)
	end
end)

local function playNormalMeleeAttack(attacker: UnitVisual, target: UnitVisual, damage: number, isCrit: boolean, elemNote: string?)
	local speedDiv = math.max(1, CurrentBattleSpeed)
	local dashTime = 0.14 / speedDiv
	local strikeTime = 0.14 / speedDiv
	local returnTime = 0.15 / speedDiv

	local targetCenter = getUnitCenterInArena(target)
	local standOffset = (attacker.Side == "Hero") and -62 or 62
	local dashUDim = arenaPointToContainerUDim2(attacker, Vector2.new(targetCenter.X + standOffset, targetCenter.Y))

	setUnitPose(attacker, "DASH_IN")
	TweenService:Create(attacker.Container, TweenInfo.new(dashTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = dashUDim,
	}):Play()

	task.delay(dashTime, function()
		if attacker.Dead or not attacker.Container.Parent then return end
		setUnitPose(attacker, "ATTACK")
		playBattleSfx(isCrit and "CritHit" or "BasicHit")
		if target.Container.Parent then
			playHitReaction(target)
			spawnDamageNumber(getUnitCenterInArena(target), damage, isCrit, elemNote)
			if attacker.Side == "Hero" then incrementCombo(1) end
		end

		task.delay(strikeTime, function()
			if not attacker.Container.Parent then return end
			setUnitPose(attacker, "DASH_BACK")
			TweenService:Create(attacker.Container, TweenInfo.new(returnTime, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
				Position = attacker.HomePos,
			}):Play()
			task.delay(returnTime, function()
				if not attacker.Dead and attacker.Container.Parent then
					setUnitPose(attacker, "IDLE")
				end
			end)
		end)
	end)
end

local function playNormalRangedAttack(attacker: UnitVisual, target: UnitVisual, damage: number, isCrit: boolean, elemNote: string?)
	local speedDiv = math.max(1, CurrentBattleSpeed)
	local travelTime = 0.17 / speedDiv
	local fromPos = getUnitCenterInArena(attacker)
	local toPos = getUnitCenterInArena(target)

	setUnitPose(attacker, "ATTACK")
	playBattleSfx("CastEnergy")

	local dot = Instance.new("Frame")
	dot.Name = "EnergyDot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromOffset(fromPos.X, fromPos.Y)
	dot.Size = UDim2.fromOffset(8, 8)
	dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dot.BorderSizePixel = 0
	dot.ZIndex = 38
	dot.Parent = VfxLayer
	addCorner(dot, 999)

	local glow = Instance.new("UIStroke")
	glow.Color = attacker.SpriteInfo.AccentColor
	glow.Thickness = 2.5
	glow.Transparency = 0.15
	glow.Parent = dot

	local tween = TweenService:Create(dot, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), {
		Position = UDim2.fromOffset(toPos.X, toPos.Y),
	})
	tween:Play()
	tween.Completed:Connect(function()
		dot:Destroy()
		if target.Container.Parent then
			playBattleSfx(isCrit and "CritHit" or "BasicHit")
			playHitReaction(target)
			spawnDamageNumber(toPos, damage, isCrit, elemNote)
			if attacker.Side == "Hero" then incrementCombo(1) end
		end
	end)

	task.delay(0.18 / speedDiv, function()
		if not attacker.Dead and attacker.Container.Parent then
			setUnitPose(attacker, "IDLE")
		end
	end)
end

local function playSkillOrUltimateSequence(attacker: UnitVisual, evt: any, isUltimate: boolean)
	local speedDiv = math.max(1, CurrentBattleSpeed)
	local enemyCluster = getSideClusterCenter(attacker.Side == "Hero" and "Enemy" or "Hero")

	if isUltimate then
		playBattleSfx("UltimateCast")
		playUltimateCutIn(attacker, evt.UltimateNameThai or evt.SkillNameThai or "")
	else
		playBattleSfx("CastEnergy")
	end

	local origPos = attacker.HomePos
	local stepForward = (attacker.Side == "Hero") and 0.05 or -0.05
	local castPos = UDim2.fromScale(origPos.X.Scale + stepForward, origPos.Y.Scale)

	if attacker.Animator then
		attacker.Animator:PlaySequence({
			{ State = "CHARGE", Duration = (isUltimate and 0.20 or 0.11) / speedDiv },
			{ State = "ATTACK", Duration = (isUltimate and 0.12 or 0.09) / speedDiv },
			{ State = "ULTIMATE", Duration = (isUltimate and 0.42 or 0.25) / speedDiv },
			{ State = "DASH_BACK", Duration = 0.13 / speedDiv },
		})
	else
		setUnitPose(attacker, isUltimate and "ULTIMATE" or "ATTACK")
	end

	TweenService:Create(attacker.Container, TweenInfo.new(0.16 / speedDiv, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = castPos,
	}):Play()

	task.delay((isUltimate and 0.24 or 0.13) / speedDiv, function()
		if not attacker.Container.Parent then return end
		spawnCharacterSkillVfx(attacker, enemyCluster, isUltimate)
		if attacker.Side == "Hero" then
			incrementCombo(isUltimate and 5 or 2)
		end

		for _, hit in ipairs(evt.Hits or {}) do
			local tUnit = ActiveUnits[tostring(hit.TargetId)]
			if tUnit and tUnit.Container.Parent then
				playHitReaction(tUnit)
				spawnDamageNumber(getUnitCenterInArena(tUnit), hit.Damage or 0, hit.IsCrit == true, hit.ElementNote or hit.ElementLabel, false, hit.StatusText)
				updateUnitHPBar(tUnit, hit.RemainingHP or 0, hit.MaxHP)
			end
		end

		for _, heal in ipairs(evt.Heals or {}) do
			local ally = ActiveUnits[tostring(heal.TargetId)]
			if ally and ally.Container.Parent then
				spawnDamageNumber(getUnitCenterInArena(ally), heal.Amount or 0, false, nil, true)
				updateUnitHPBar(ally, heal.RemainingHP or ally.CurrentHP, ally.MaxHP)
			end
		end

		task.delay((isUltimate and 0.46 or 0.26) / speedDiv, function()
			if attacker.Container.Parent then
				TweenService:Create(attacker.Container, TweenInfo.new(0.16 / speedDiv, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = origPos,
				}):Play()
			end
		end)
	end)
end

BattleEvent.OnClientEvent:Connect(function(evt: any)
	if not evt then return end
	ensureActiveArena()

	if evt.Type == "WaveStart" then
		renderWaveStart(evt)

	elseif evt.Type == "Attack" then
		local attacker = ActiveUnits[tostring(evt.AttackerId)]
		local target = ActiveUnits[tostring(evt.TargetId)]
		local elemNote = evt.ElementNote or evt.ElementLabel
		if attacker and target then
			local info = attacker.SpriteInfo
			local isRanged = evt.AttackType == "Ranged" or attacker.AttackType == "Ranged" or info.Profile == "Kizaru" or info.Profile == "Lelouch" or info.Profile == "Vegeta"
			if isRanged then
				playNormalRangedAttack(attacker, target, evt.Damage or 0, evt.IsCrit == true, elemNote)
			else
				playNormalMeleeAttack(attacker, target, evt.Damage or 0, evt.IsCrit == true, elemNote)
			end
			task.delay(0.20 / math.max(1, CurrentBattleSpeed), function()
				updateUnitHPBar(target, evt.RemainingHP or 0, evt.MaxHP)
			end)
		elseif target then
			updateUnitHPBar(target, evt.RemainingHP or 0, evt.MaxHP)
		end

	elseif evt.Type == "ActiveSkill" then
		local attacker = ActiveUnits[tostring(evt.AttackerId)]
		if attacker then
			playSkillOrUltimateSequence(attacker, evt, false)
		end

	elseif evt.Type == "Ultimate" then
		local attacker = ActiveUnits[tostring(evt.AttackerId)]
		if attacker then
			playSkillOrUltimateSequence(attacker, evt, true)
		end

	elseif evt.Type == "BossSkill" or evt.Type == "BossUltimate" then
		local boss = ActiveUnits[tostring(evt.AttackerId)]
		local isCalamity = (evt.Type == "BossUltimate")
		local elemColor = ELEMENT_COLORS[evt.Element or "Fire"] or Color3.fromRGB(239, 68, 68)
		local heroCluster = getSideClusterCenter("Hero")

		if boss then
			setUnitPose(boss, isCalamity and "ULTIMATE" or "ATTACK")
			task.delay(0.45, function()
				if not boss.Dead and boss.Container.Parent then setUnitPose(boss, "IDLE") end
			end)
			spawnCharacterSkillVfx(boss, heroCluster, isCalamity)
		end
		playBattleSfx(isCalamity and "BossUltimate" or "CastEnergy")
		if isCalamity then
			spawnEnergyBeam(boss and getUnitCenterInArena(boss) or heroCluster, heroCluster, elemColor, Color3.fromRGB(255, 255, 255), 24, 0.34)
			triggerScreenShake(12, 0.34)
		end

		for _, hit in ipairs(evt.Hits or {}) do
			local hUnit = ActiveUnits[tostring(hit.TargetId)]
			if hUnit and hUnit.Container.Parent then
				playHitReaction(hUnit)
				spawnDamageNumber(getUnitCenterInArena(hUnit), hit.Damage or 0, hit.IsCrit == true, hit.ElementNote or hit.ElementLabel, false, hit.StatusText)
				updateUnitHPBar(hUnit, hit.RemainingHP or 0, hit.MaxHP)
			end
		end

	elseif evt.Type == "WaveClear" or evt.Type == "BossVictoryLoot" then
		for _, hero in ipairs(getAliveUnitsBySide("Hero")) do
			setUnitPose(hero, "VICTORY")
		end

	elseif evt.Type == "StateSync" then
		CurrentBattleSpeed = evt.Speed or 1
		IsBattlePaused = (evt.IsPaused == true)
	end
end)

RunService.RenderStepped:Connect(function(dt: number)
	if not BattleArena or not BattleArena.Parent then return end
	local scaledDt = IsBattlePaused and 0 or (dt * CurrentBattleSpeed)

	if scaledDt > 0 then
		for _, u in pairs(ActiveUnits) do
			if not u.Dead and u.Animator then
				u.Animator:Update(scaledDt)
			end
		end
	end

	if ComboContainer and ComboContainer.Visible and os.clock() > comboResetAt then
		comboCount = 0
		ComboContainer.Visible = false
	end

	if os.clock() < shakeEndTime then
		local sx = math.random(-shakeIntensity, shakeIntensity)
		local sy = math.random(-shakeIntensity, shakeIntensity)
		BattleArena.Position = UDim2.fromOffset(sx, sy)
	else
		shakeIntensity = 0
		if BattleArena.Position ~= UDim2.fromScale(0, 0) then
			BattleArena.Position = UDim2.fromScale(0, 0)
		end
	end
end)

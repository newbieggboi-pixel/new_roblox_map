--!strict
--[[
	StarterPlayer/StarterPlayerScripts/BattleVisualizer.client.lua
	2D Combat Visualizer & 4x5 Pixel Sprite / Skill VFX Engine (1536x1024 · 307x256 cells)
	- Character Sheet 1 (132408375932846) + VFX Sheet 1 (130353461805912): Itadori, Sukuna, Sasuke, Killua
	- Character Sheet 2 (131208394857211) + VFX Sheet 2 (133108425916023): Lelouch, Kizaru, Goku SSJ3, Vegeta
	- Smooth 5-Column Sprite Sequence: Idle (0) -> Charge (1) -> Attack (2) -> Ultimate (3) -> Dash (4)
	- BackgroundTransparency = 1 enforced on every character sprite & VFX frame
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpriteConfig = require(Modules:WaitForChild("SpriteConfig"))
local SpriteAnimator = require(Modules:WaitForChild("SpriteAnimator"))
local HeroConfig = require(Modules:WaitForChild("HeroConfig"))
local BossConfig = require(Modules:WaitForChild("BossConfig"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local BattleEvent = Remotes:WaitForChild("BattleEvent") :: RemoteEvent

local ScreenGui = PlayerGui:WaitForChild("AnimePixelGameGui") :: ScreenGui
local Root = ScreenGui:WaitForChild("Root") :: Frame
local BattleArena = Root:WaitForChild("BattleArena") :: Frame
local LeftSpawnZone = BattleArena:WaitForChild("LeftSpawnZone") :: Frame
local RightSpawnZone = BattleArena:WaitForChild("RightSpawnZone") :: Frame

type FacingDirection = SpriteConfig.FacingDirection
type HeroSpriteInfo = SpriteConfig.HeroSpriteInfo
type SpriteAnimatorType = SpriteAnimator.SpriteAnimatorType

local function isNumericAssetId(id: string?): boolean
	if type(id) ~= "string" then return false end
	return string.match(id, "^rbxassetid://%d+$") ~= nil
end

-- ==================== TYPOGRAPHY & LOCALIZATION MAPS ====================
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
	["ราชาสุริยุปราคา คาออส"] = "Eclipse King Chaos",
	["มังกรเพลิงอเวจี บัลร็อก"] = "Inferno Dragon Balrog",
	["จ้าวมหาสมุทรต้องห้าม"] = "Abyssal Sea Lord",
	["เทวทูตปีกหักแห่งรุ่งสาง"] = "Fallen Dawn Seraph",
	["จักรพรรดิมังกรเพลิงอเวจี"] = "Inferno Dragon Emperor",
	["ราชันย์สมุทรเลเวียธาน"] = "Abyssal Sovereign Leviathan",
	["พญาครุฑพายุคลั่ง"] = "Tempest Garuda King",
	["เซราฟิมแห่งแสงพิพากษา"] = "Seraphim of Judgment",
	["จอมมารสุริยุปราคาทมิฬ"] = "Eclipse Demon Emperor",
}

local ELEMENT_NOTE_EN: { [string]: string } = {
	["ได้เปรียบธาตุ!"] = "EFFECTIVE!",
	["เสียเปรียบธาตุ"] = "RESISTED",
	["ธาตุขั้วตรงข้าม!"] = "COUNTER!",
}

local SKILL_LABEL_EN: { [string]: string } = {
	["สกิล!"] = "SKILL!",
	["ทะลวง!"] = "PIERCE!",
	["มหาไม้ตาย!"] = "CALAMITY!",
}

for id, enName in pairs(HERO_NAME_EN) do
	local def = HeroConfig.GetHero(id)
	if def and def.NameThai then
		UNIT_NAME_EN[def.NameThai] = enName
	end
end

local function translateUnitName(heroId: string?, rawName: string?): string
	if heroId and HERO_NAME_EN[heroId] then return HERO_NAME_EN[heroId] end
	if rawName and UNIT_NAME_EN[rawName] then return UNIT_NAME_EN[rawName] end
	if rawName and not string.find(rawName, "[\224]") then return rawName end
	return "Shadow Fiend"
end

local function translateElementNote(note: string?): string?
	if not note or note == "" then return nil end
	return ELEMENT_NOTE_EN[note] or (not string.find(note, "[\224]") and note or nil)
end

local function translateSkillLabel(label: string?): string?
	if not label or label == "" then return nil end
	return SKILL_LABEL_EN[label] or (not string.find(label, "[\224]") and label or "SKILL!")
end

-- ==================== LAYERS: DIM, VFX, PROCEDURAL PARALLAX & COMBO ====================
local UltDimBackdrop = Instance.new("Frame")
UltDimBackdrop.Name = "UltDimBackdrop"
UltDimBackdrop.Size = UDim2.fromScale(1, 1)
UltDimBackdrop.BackgroundColor3 = Color3.fromRGB(5, 5, 18)
UltDimBackdrop.BackgroundTransparency = 1
UltDimBackdrop.BorderSizePixel = 0
UltDimBackdrop.ZIndex = 24
UltDimBackdrop.Parent = BattleArena

local VfxLayer = Instance.new("Frame")
VfxLayer.Name = "VfxLayer"
VfxLayer.Size = UDim2.fromScale(1, 1)
VfxLayer.BackgroundTransparency = 1
VfxLayer.ZIndex = 35
VfxLayer.Parent = BattleArena

local ParallaxLayer = Instance.new("Frame")
ParallaxLayer.Name = "ParallaxLayer"
ParallaxLayer.Size = UDim2.fromScale(1, 1)
ParallaxLayer.BackgroundTransparency = 1
ParallaxLayer.ClipsDescendants = true
ParallaxLayer.ZIndex = 1
ParallaxLayer.Parent = BattleArena

local SkyBase = Instance.new("Frame")
SkyBase.Size = UDim2.fromScale(1, 0.74)
SkyBase.BackgroundColor3 = Color3.fromRGB(11, 14, 28)
SkyBase.BorderSizePixel = 0
SkyBase.ZIndex = 1
SkyBase.Parent = ParallaxLayer
local skyGrad = Instance.new("UIGradient")
skyGrad.Rotation = 90
skyGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(7, 10, 22)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(16, 20, 40)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 24, 52)),
})
skyGrad.Parent = SkyBase

local MoonHalo = Instance.new("Frame")
MoonHalo.AnchorPoint = Vector2.new(0.5, 0.5)
MoonHalo.Position = UDim2.fromScale(0.78, 0.24)
MoonHalo.Size = UDim2.fromOffset(116, 116)
MoonHalo.BackgroundColor3 = Color3.fromRGB(168, 128, 255)
MoonHalo.BackgroundTransparency = 0.86
MoonHalo.BorderSizePixel = 0
MoonHalo.ZIndex = 2
MoonHalo.Parent = SkyBase
local mhCorner = Instance.new("UICorner")
mhCorner.CornerRadius = UDim.new(1, 0)
mhCorner.Parent = MoonHalo

local MoonCore = Instance.new("Frame")
MoonCore.AnchorPoint = Vector2.new(0.5, 0.5)
MoonCore.Position = UDim2.fromScale(0.5, 0.5)
MoonCore.Size = UDim2.fromOffset(58, 58)
MoonCore.BackgroundColor3 = Color3.fromRGB(238, 226, 255)
MoonCore.BackgroundTransparency = 0.22
MoonCore.BorderSizePixel = 0
MoonCore.ZIndex = 2
MoonCore.Parent = MoonHalo
local mcCorner = Instance.new("UICorner")
mcCorner.CornerRadius = UDim.new(1, 0)
mcCorner.Parent = MoonCore
local mcStroke = Instance.new("UIStroke")
mcStroke.Color = Color3.fromRGB(245, 208, 130)
mcStroke.Thickness = 1.5
mcStroke.Transparency = 0.35
mcStroke.Parent = MoonCore

local function createStarfieldStrip(name: string): Frame
	local strip = Instance.new("Frame")
	strip.Name = name
	strip.Size = UDim2.fromScale(1, 0.72)
	strip.BackgroundTransparency = 1
	strip.ZIndex = 2
	strip.Parent = ParallaxLayer
	for i = 1, 22 do
		local star = Instance.new("Frame")
		local sz = (i % 4 == 0) and 3 or 2
		star.Size = UDim2.fromOffset(sz, sz)
		star.Position = UDim2.fromScale(((i * 47) % 97) / 100, ((i * 29) % 86) / 100)
		star.BackgroundColor3 = (i % 5 == 0) and Color3.fromRGB(245, 208, 130) or Color3.fromRGB(206, 220, 255)
		star.BackgroundTransparency = 0.25 + ((i % 4) * 0.16)
		star.BorderSizePixel = 0
		star.ZIndex = 2
		star.Parent = strip
		local sc = Instance.new("UICorner")
		sc.CornerRadius = UDim.new(1, 0)
		sc.Parent = star
	end
	return strip
end

local SkyA = createStarfieldStrip("SkyLayer_A")
local SkyB = SkyA:Clone()
SkyB.Name = "SkyLayer_B"
SkyB.Position = UDim2.fromScale(1, 0)
SkyB.Parent = ParallaxLayer

local FloorBase = Instance.new("Frame")
FloorBase.Size = UDim2.fromScale(1, 0.28)
FloorBase.Position = UDim2.fromScale(0, 0.72)
FloorBase.BackgroundColor3 = Color3.fromRGB(18, 20, 36)
FloorBase.BorderSizePixel = 0
FloorBase.ZIndex = 2
FloorBase.Parent = ParallaxLayer
local floorGrad = Instance.new("UIGradient")
floorGrad.Rotation = 90
floorGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 30, 62)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(20, 22, 38)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 12, 22)),
})
floorGrad.Parent = FloorBase

local HorizonLine = Instance.new("Frame")
HorizonLine.Size = UDim2.new(1, 0, 0, 2)
HorizonLine.Position = UDim2.fromScale(0, 0.72)
HorizonLine.BackgroundColor3 = Color3.fromRGB(129, 140, 248)
HorizonLine.BackgroundTransparency = 0.45
HorizonLine.BorderSizePixel = 0
HorizonLine.ZIndex = 3
HorizonLine.Parent = ParallaxLayer

local function createFloorGridStrip(name: string): Frame
	local strip = Instance.new("Frame")
	strip.Name = name
	strip.Size = UDim2.fromScale(1, 0.28)
	strip.Position = UDim2.fromScale(0, 0.72)
	strip.BackgroundTransparency = 1
	strip.ZIndex = 3
	strip.Parent = ParallaxLayer
	for i = 0, 7 do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(0, 2, 1, 0)
		line.Position = UDim2.fromScale(i / 8, 0)
		line.BackgroundColor3 = Color3.fromRGB(99, 102, 241)
		line.BackgroundTransparency = 0.78
		line.BorderSizePixel = 0
		line.ZIndex = 3
		line.Parent = strip
	end
	return strip
end

local FloorA = createFloorGridStrip("FloorLayer_A")
local FloorB = FloorA:Clone()
FloorB.Name = "FloorLayer_B"
FloorB.Position = UDim2.fromScale(1, 0.72)
FloorB.Parent = ParallaxLayer

local skyOffset = 0
local floorOffset = 0
local isPaused = false
local currentSpeed = 1

-- ==================== FLOATING ARCADE COMBO COUNTER ====================
local ComboContainer = Instance.new("Frame")
ComboContainer.Name = "ComboCounter"
ComboContainer.AnchorPoint = Vector2.new(1, 0)
ComboContainer.Position = UDim2.new(0.985, 0, 0.165, 0)
ComboContainer.Size = UDim2.fromOffset(170, 56)
ComboContainer.BackgroundTransparency = 1
ComboContainer.Visible = false
ComboContainer.ZIndex = 49
ComboContainer.Parent = BattleArena

local ComboScale = Instance.new("UIScale")
ComboScale.Scale = 1
ComboScale.Parent = ComboContainer

local ComboCountLabel = Instance.new("TextLabel")
ComboCountLabel.Size = UDim2.new(1, 0, 0, 34)
ComboCountLabel.BackgroundTransparency = 1
ComboCountLabel.Font = FONTS.Combo
ComboCountLabel.Text = "COMBO x1"
ComboCountLabel.TextSize = 28
ComboCountLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
ComboCountLabel.TextXAlignment = Enum.TextXAlignment.Right
ComboCountLabel.TextStrokeColor3 = Color3.fromRGB(24, 12, 8)
ComboCountLabel.TextStrokeTransparency = 0.08
ComboCountLabel.ZIndex = 50
ComboCountLabel.Parent = ComboContainer

local comboGrad = Instance.new("UIGradient")
comboGrad.Rotation = 90
comboGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 250, 185)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(251, 191, 36)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(249, 115, 22)),
})
comboGrad.Parent = ComboCountLabel

local ComboSubLabel = Instance.new("TextLabel")
ComboSubLabel.Size = UDim2.new(1, 0, 0, 16)
ComboSubLabel.Position = UDim2.fromOffset(0, 34)
ComboSubLabel.BackgroundTransparency = 1
ComboSubLabel.Font = FONTS.Arcade
ComboSubLabel.Text = "CHAIN STRIKE!"
ComboSubLabel.TextSize = 13
ComboSubLabel.TextColor3 = Color3.fromRGB(125, 211, 252)
ComboSubLabel.TextXAlignment = Enum.TextXAlignment.Right
ComboSubLabel.TextStrokeColor3 = Color3.fromRGB(10, 14, 28)
ComboSubLabel.TextStrokeTransparency = 0.2
ComboSubLabel.ZIndex = 50
ComboSubLabel.Parent = ComboContainer

local currentCombo = 0
local comboResetToken = 0

local function incrementCombo(isCrit: boolean?)
	currentCombo += 1
	comboResetToken += 1
	local myToken = comboResetToken
	ComboContainer.Visible = (currentCombo >= 2)
	if currentCombo >= 2 then
		ComboCountLabel.Text = string.format("COMBO x%d!", currentCombo)
		ComboSubLabel.Text = (currentCombo >= 15) and "UNSTOPPABLE!" or ((currentCombo >= 8) and "FEVER CHAIN!" or (isCrit and "CRITICAL CHAIN!" or "HIT CHAIN!"))
		ComboSubLabel.TextColor3 = (currentCombo >= 15) and Color3.fromRGB(244, 114, 182) or (isCrit and Color3.fromRGB(253, 224, 71) or Color3.fromRGB(125, 211, 252))
		ComboCountLabel.TextTransparency = 0
		ComboSubLabel.TextTransparency = 0
		ComboScale.Scale = isCrit and 1.28 or 1.15
		TweenService:Create(ComboScale, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	task.delay(2.5, function()
		if comboResetToken ~= myToken then return end
		currentCombo = 0
		local f1 = TweenService:Create(ComboCountLabel, TweenInfo.new(0.28), { TextTransparency = 1 })
		TweenService:Create(ComboSubLabel, TweenInfo.new(0.28), { TextTransparency = 1 }):Play()
		f1:Play()
		f1.Completed:Once(function()
			if comboResetToken == myToken then ComboContainer.Visible = false end
		end)
	end)
end

local function showWaveBanner(wave: number, isBossWave: boolean)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0.26, 0)
	banner.Size = UDim2.fromOffset(320, 54)
	banner.BackgroundColor3 = isBossWave and Color3.fromRGB(69, 10, 24) or Color3.fromRGB(14, 18, 34)
	banner.BackgroundTransparency = 0.16
	banner.ZIndex = 50
	banner.Parent = BattleArena
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = banner
	local stroke = Instance.new("UIStroke")
	stroke.Color = isBossWave and Color3.fromRGB(244, 63, 94) or Color3.fromRGB(212, 175, 55)
	stroke.Thickness = 1.5
	stroke.Parent = banner

	local mainTxt = Instance.new("TextLabel")
	mainTxt.Size = UDim2.new(1, -16, 0, 28)
	mainTxt.Position = UDim2.new(0, 8, 0, 4)
	mainTxt.BackgroundTransparency = 1
	mainTxt.Font = FONTS.EpicSerif
	mainTxt.TextSize = 24
	mainTxt.TextScaled = true
	mainTxt.TextColor3 = isBossWave and Color3.fromRGB(254, 202, 202) or Color3.fromRGB(255, 255, 255)
	mainTxt.TextStrokeColor3 = Color3.fromRGB(10, 8, 18)
	mainTxt.TextStrokeTransparency = 0.2
	mainTxt.Text = isBossWave and ("⚠ BOSS WAVE " .. tostring(wave)) or ("WAVE " .. tostring(wave))
	mainTxt.Parent = banner

	local subTxt = Instance.new("TextLabel")
	subTxt.Size = UDim2.new(1, -16, 0, 16)
	subTxt.Position = UDim2.new(0, 8, 0, 32)
	subTxt.BackgroundTransparency = 1
	subTxt.Font = FONTS.Heading
	subTxt.TextSize = 11
	subTxt.TextScaled = true
	subTxt.TextColor3 = isBossWave and Color3.fromRGB(251, 113, 133) or Color3.fromRGB(251, 191, 36)
	subTxt.Text = isBossWave and "DANGER · BOSS ENCOUNTER!" or "ENGAGE ENEMIES"
	subTxt.Parent = banner

	local scale = Instance.new("UIScale")
	scale.Scale = 0.75
	scale.Parent = banner
	TweenService:Create(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.0 }):Play()
	task.delay(1.25, function()
		if not banner.Parent then return end
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1.18 }):Play()
		local fade = TweenService:Create(banner, TweenInfo.new(0.35), { BackgroundTransparency = 1 })
		TweenService:Create(mainTxt, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
		TweenService:Create(subTxt, TweenInfo.new(0.35), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.35), { Transparency = 1 }):Play()
		fade:Play()
		fade.Completed:Once(function() banner:Destroy() end)
	end)
end

-- ==================== 2D ARENA UNIT SPAWNING (4x5 MULTI-SHEET, TRANSPARENT SPRITES) ====================
type UnitVisual = {
	UnitId: string,
	HeroId: string?,
	SpriteInfo: HeroSpriteInfo,
	BaseTint: Color3,
	Container: Frame,
	UnitScale: UIScale,
	Sprite: ImageLabel,
	HPFill: Frame,
	BasePos: UDim2,
	BaseZIndex: number,
	IsEnemy: boolean,
	IsBoss: boolean,
	Facing: FacingDirection,
	HitboxRadius: number,
	AttackType: string,
	Element: HeroConfig.ElementType,
	Animator: SpriteAnimatorType,
}

local UnitVisuals: { [string]: UnitVisual } = {}

local FALLBACK_BOSS_PROFILE: { [string]: string } = {
	Fire = "Sukuna",
	Light = "Kizaru",
	Dark = "Lelouch",
	Water = "Killua",
	Wind = "Vegeta",
}

local function clearUnits()
	for _, visual in pairs(UnitVisuals) do
		visual.Animator:Stop()
		if visual.Container then visual.Container:Destroy() end
	end
	table.clear(UnitVisuals)
	currentCombo = 0
	ComboContainer.Visible = false
	UltDimBackdrop.BackgroundTransparency = 1
	for _, vfx in ipairs(VfxLayer:GetChildren()) do vfx:Destroy() end
end

local function spawnUnitVisual(unitData: any, index: number, total: number)
	local zone = unitData.IsEnemy and RightSpawnZone or LeftSpawnZone
	local isRaidBoss = unitData.IsElementalRaidBoss == true
	local spriteH = isRaidBoss and 168 or (unitData.IsBoss and 112 or 88)
	local spriteW = math.floor(spriteH * (SpriteConfig.CellWidth / SpriteConfig.CellHeight)) -- 307:256 aspect

	local col = ((index - 1) % 2)
	local row = math.floor((index - 1) / 2)
	local xScale = isRaidBoss and 0.56 or (unitData.IsEnemy and (0.20 + col * 0.36) or (0.56 - col * 0.36))
	local yScale = isRaidBoss and 0.94 or ((total <= 2) and 0.52 or (0.30 + row * 0.38))
	local basePos = isRaidBoss
		and UDim2.new(xScale, 0, yScale, 0)
		or UDim2.new(xScale, -spriteW / 2, yScale, -spriteH / 2)

	local holder = Instance.new("Frame")
	holder.Name = unitData.UnitId
	holder.AnchorPoint = isRaidBoss and Vector2.new(0.5, 1) or Vector2.new(0, 0)
	holder.Size = UDim2.fromOffset(spriteW, spriteH + (isRaidBoss and 10 or 24))
	holder.Position = basePos
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.ZIndex = isRaidBoss and 16 or (10 + row)
	holder.Parent = zone

	local unitScale = Instance.new("UIScale")
	unitScale.Scale = 1
	unitScale.Parent = holder

	local elemInfo = HeroConfig.ElementInfo[unitData.Element] or HeroConfig.ElementInfo.Fire
	local bossDef = BossConfig.Bosses[unitData.Element] or BossConfig.Bosses.Fire

	local groundShadow = Instance.new("Frame")
	groundShadow.Name = "GroundShadow"
	groundShadow.AnchorPoint = Vector2.new(0.5, 1)
	groundShadow.Position = UDim2.new(0.5, 0, 1, -2)
	groundShadow.Size = UDim2.fromOffset(math.floor(spriteW * 0.66), math.floor(spriteH * 0.17))
	groundShadow.BackgroundColor3 = Color3.fromRGB(4, 6, 14)
	groundShadow.BackgroundTransparency = 0.52
	groundShadow.BorderSizePixel = 0
	groundShadow.ZIndex = 1
	groundShadow.Parent = holder
	local gsCorner = Instance.new("UICorner")
	gsCorner.CornerRadius = UDim.new(1, 0)
	gsCorner.Parent = groundShadow

	if unitData.IsEnemy then
		local groundRing = Instance.new("UIStroke")
		groundRing.Color = isRaidBoss and bossDef.AccentColor or elemInfo.Color
		groundRing.Thickness = isRaidBoss and 2.5 or 1.4
		groundRing.Transparency = isRaidBoss and 0.18 or 0.42
		groundRing.Parent = groundShadow
	end

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1.5, 0, 0, 16)
	nameLbl.Position = UDim2.new(-0.25, 0, 0, -16)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = translateUnitName(unitData.HeroId, unitData.NameThai)
	nameLbl.TextColor3 = unitData.IsBoss and Color3.fromRGB(245, 208, 130) or Color3.fromRGB(241, 245, 249)
	nameLbl.Font = unitData.IsBoss and FONTS.EpicSerif or FONTS.Heading
	nameLbl.TextSize = unitData.IsBoss and 14 or 11
	nameLbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 20)
	nameLbl.TextStrokeTransparency = 0.25
	nameLbl.Visible = not isRaidBoss
	nameLbl.ZIndex = 6
	nameLbl.Parent = holder

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(0.76, 0, 0, 6)
	hpBg.Position = UDim2.new(0.12, 0, 0, 2)
	hpBg.BackgroundColor3 = Color3.fromRGB(11, 15, 28)
	hpBg.BackgroundTransparency = 0.15
	hpBg.BorderSizePixel = 0
	hpBg.Visible = not isRaidBoss
	hpBg.ZIndex = 6
	hpBg.Parent = holder
	local hpBgCorner = Instance.new("UICorner")
	hpBgCorner.CornerRadius = UDim.new(1, 0)
	hpBgCorner.Parent = hpBg

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(math.clamp(unitData.HP / math.max(1, unitData.MaxHP), 0, 1), 1)
	hpFill.BackgroundColor3 = unitData.IsEnemy and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(34, 197, 94)
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 7
	hpFill.Parent = hpBg
	local hpFillCorner = Instance.new("UICorner")
	hpFillCorner.CornerRadius = UDim.new(1, 0)
	hpFillCorner.Parent = hpFill

	local rawBossSheet = isRaidBoss and (unitData.SpriteId or (BossConfig.BossSheets and BossConfig.BossSheets[unitData.Element])) or nil
	local hasValidBossSheet = isRaidBoss and isNumericAssetId(rawBossSheet)

	local spriteInfo: HeroSpriteInfo
	if isRaidBoss then
		local key = FALLBACK_BOSS_PROFILE[unitData.Element] or "Sukuna"
		spriteInfo = SpriteConfig.GetHeroSpriteInfo(key)
	else
		spriteInfo = SpriteConfig.GetHeroSpriteInfo(unitData.HeroId, unitData.SpriteRow, unitData.SpriteSheet)
	end

	local baseTint = Color3.fromRGB(255, 255, 255)
	if isRaidBoss and not hasValidBossSheet then
		baseTint = bossDef.AccentColor:Lerp(Color3.fromRGB(64, 42, 88), 0.35)
	elseif unitData.IsEnemy and not isRaidBoss then
		baseTint = elemInfo.Color:Lerp(Color3.fromRGB(235, 215, 245), 0.55)
	end

	local sprite = Instance.new("ImageLabel")
	sprite.Name = "UnitSprite"
	sprite.Size = UDim2.fromOffset(spriteW, spriteH)
	sprite.Position = UDim2.fromOffset(0, isRaidBoss and 8 or 14)
	sprite.BackgroundTransparency = 1
	sprite.Image = (hasValidBossSheet and rawBossSheet) or spriteInfo.CharacterSheet
	sprite.ImageColor3 = baseTint
	sprite.BorderSizePixel = 0
	sprite.ScaleType = Enum.ScaleType.Fit
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.ZIndex = 4
	sprite.Parent = holder

	local unitFacing: FacingDirection = unitData.IsEnemy and "left" or "right"
	local animator: any
	if hasValidBossSheet then
		animator = BossConfig.CreateBossAnimator(sprite, unitData.Element or "Fire", "left")
	else
		animator = SpriteAnimator.new(sprite, spriteInfo.Row, unitFacing, spriteInfo.CharacterSheet)
	end

	UnitVisuals[unitData.UnitId] = {
		UnitId = unitData.UnitId,
		HeroId = unitData.HeroId,
		SpriteInfo = spriteInfo,
		BaseTint = baseTint,
		Container = holder,
		UnitScale = unitScale,
		Sprite = sprite,
		HPFill = hpFill,
		BasePos = basePos,
		BaseZIndex = isRaidBoss and 16 or (10 + row),
		IsEnemy = unitData.IsEnemy,
		IsBoss = unitData.IsBoss == true,
		Facing = unitFacing,
		HitboxRadius = isRaidBoss and 74 or (unitData.IsBoss and 42 or 26),
		AttackType = unitData.AttackType or "Melee",
		Element = unitData.Element or "Fire",
		Animator = animator,
	}
end

-- ==================== GEOMETRY & VFX SPRITE SEQUENCE ENGINE (4x5 VFX SHEETS) ====================
local function getSpriteCenterInArena(visual: UnitVisual): Vector2
	local arenaPos = BattleArena.AbsolutePosition
	local absPos = visual.Sprite.AbsolutePosition
	local absSize = visual.Sprite.AbsoluteSize
	return (absPos - arenaPos) + (absSize * 0.5)
end

local function getMuzzleInArena(visual: UnitVisual): Vector2
	local center = getSpriteCenterInArena(visual)
	local reach = (visual.HitboxRadius >= 60) and 56 or 22
	local offsetX = (visual.Facing == "right") and reach or -reach
	return Vector2.new(center.X + offsetX, center.Y - 4)
end

local function arenaPointToContainerUDim2(attacker: UnitVisual, desiredCenterInArena: Vector2): UDim2
	local zone = attacker.Container.Parent :: Frame
	local zoneOffset = zone.AbsolutePosition - BattleArena.AbsolutePosition
	local localCenter = desiredCenterInArena - zoneOffset
	local halfW = attacker.Sprite.AbsoluteSize.X * 0.5
	local halfH = attacker.Sprite.AbsoluteSize.Y * 0.5
	return UDim2.fromOffset(math.floor(localCenter.X - halfW), math.floor(localCenter.Y - halfH - 14))
end

local function collectAliveEnemyCenters(): { Vector2 }
	local pts = {}
	for _, visual in pairs(UnitVisuals) do
		if visual.IsEnemy and visual.Container.Parent and visual.Container.Visible then
			table.insert(pts, getSpriteCenterInArena(visual))
		end
	end
	return pts
end

-- Smooth 4x5 VFX Sprite-Sheet Sequence Player (BackgroundTransparency = 1)
local function playVfxSpriteSequence(
	vfxSheet: string,
	vfxRow: number,
	pos: Vector2,
	sizePx: Vector2,
	facing: FacingDirection,
	totalDuration: number,
	startCol: number?,
	endCol: number?,
	endPos: Vector2?,
	zIndex: number?
)
	local cStart = math.clamp(startCol or 0, 0, SpriteConfig.TotalCols - 1)
	local cEnd = math.clamp(endCol or (SpriteConfig.TotalCols - 1), cStart, SpriteConfig.TotalCols - 1)
	local frameCount = (cEnd - cStart) + 1
	local stepTime = math.max(0.03, totalDuration / frameCount)

	local vfxImg = Instance.new("ImageLabel")
	vfxImg.Name = "SkillVfxSprite"
	vfxImg.AnchorPoint = Vector2.new(0.5, 0.5)
	vfxImg.Position = UDim2.fromOffset(pos.X, pos.Y)
	vfxImg.Size = UDim2.fromOffset(math.floor(sizePx.X * 0.72), math.floor(sizePx.Y * 0.72))
	vfxImg.BackgroundTransparency = 1
	vfxImg.BorderSizePixel = 0
	vfxImg.ImageTransparency = 0
	vfxImg.ZIndex = zIndex or 46
	vfxImg.Parent = VfxLayer

	SpriteConfig.ApplyVfxFrame(vfxImg, vfxSheet, vfxRow, cStart, facing)

	TweenService:Create(vfxImg, TweenInfo.new(totalDuration * 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(sizePx.X, sizePx.Y),
	}):Play()

	if endPos then
		TweenService:Create(vfxImg, TweenInfo.new(totalDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(endPos.X, endPos.Y),
		}):Play()
	end

	task.spawn(function()
		for col = cStart, cEnd do
			if not vfxImg.Parent then return end
			SpriteConfig.ApplyVfxFrame(vfxImg, vfxSheet, vfxRow, col, facing)
			task.wait(stepTime)
		end
		if vfxImg.Parent then
			local fade = TweenService:Create(vfxImg, TweenInfo.new(0.14), { ImageTransparency = 1 })
			fade:Play()
			fade.Completed:Once(function()
				if vfxImg.Parent then vfxImg:Destroy() end
			end)
		end
	end)
end

-- ==================== 8 ACCURATE CHARACTER SKILL VFX CHOREOGRAPHIES ====================
local function spawnCharacterSkillVfx(caster: UnitVisual, targetPt: Vector2, intensity: number)
	local info = caster.SpriteInfo
	local speedMult = math.max(1, currentSpeed)
	local life = ((intensity >= 3 and 0.68) or (intensity == 2 and 0.44) or 0.28) / speedMult
	local fromPt = getMuzzleInArena(caster)
	local arenaSize = BattleArena.AbsoluteSize
	local enemyCenter = Vector2.new(arenaSize.X * 0.74, arenaSize.Y * 0.56)
	local targetPts = collectAliveEnemyCenters()
	if #targetPts == 0 then table.insert(targetPts, targetPt) end

	local vfxScale = (intensity >= 3 and 1.65) or (intensity == 2 and 1.2) or 0.85
	local baseVfxSize = Vector2.new(math.floor(156 * vfxScale), math.floor(130 * vfxScale))

	if info.Profile == "Itadori" then
		-- Itadori Yuji (Sheet 1, Row 0): Black Flash / Divergent Fist punch with red/black cursed impacts
		playVfxSpriteSequence(info.VfxSheet, info.VfxRow, targetPt, baseVfxSize, caster.Facing, life, intensity >= 2 and 0 or 2, 4)

		-- Crimson-black cursed impact ring + delayed Divergent Fist second pulse
		for wave = 1, (intensity >= 2 and 2 or 1) do
			task.delay((wave - 1) * (0.12 / speedMult), function()
				local flash = Instance.new("Frame")
				flash.AnchorPoint = Vector2.new(0.5, 0.5)
				flash.Position = UDim2.fromOffset(targetPt.X, targetPt.Y)
				flash.Size = UDim2.fromOffset(22, 22)
				flash.BackgroundColor3 = (wave == 1) and Color3.fromRGB(18, 6, 14) or Color3.fromRGB(220, 38, 38)
				flash.BackgroundTransparency = 0.18
				flash.BorderSizePixel = 0
				flash.ZIndex = 45
				flash.Parent = VfxLayer
				local fc = Instance.new("UICorner")
				fc.CornerRadius = UDim.new(1, 0)
				fc.Parent = flash
				local fs = Instance.new("UIStroke")
				fs.Color = Color3.fromRGB(239, 68, 68)
				fs.Thickness = intensity >= 2 and 4 or 2.5
				fs.Parent = flash
				local dia = (intensity >= 3 and 165) or (intensity == 2 and 115 or 70)
				local tw = TweenService:Create(flash, TweenInfo.new(life * 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(dia, dia),
					BackgroundTransparency = 1,
				})
				TweenService:Create(fs, TweenInfo.new(life * 0.7), { Transparency = 1 }):Play()
				tw:Play()
				tw.Completed:Once(function() flash:Destroy() end)
			end)
		end

		-- Black Flash jagged red/black lightning cracks
		for i = 1, (intensity >= 2 and 8 or 4) do
			local crack = Instance.new("Frame")
			crack.AnchorPoint = Vector2.new(0.5, 0.5)
			crack.Position = UDim2.fromOffset(targetPt.X + math.random(-26, 26), targetPt.Y + math.random(-22, 22))
			crack.Size = UDim2.fromOffset(4, math.random(28, 64))
			crack.Rotation = math.random(-75, 75)
			crack.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(15, 8, 18) or Color3.fromRGB(239, 68, 68)
			crack.BorderSizePixel = 0
			crack.ZIndex = 47
			crack.Parent = VfxLayer
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromRGB(254, 202, 202)
			st.Thickness = 1
			st.Parent = crack
			local tw = TweenService:Create(crack, TweenInfo.new(life * 0.6), { BackgroundTransparency = 1 })
			TweenService:Create(st, TweenInfo.new(life * 0.6), { Transparency = 1 }):Play()
			tw:Play()
			tw.Completed:Once(function() crack:Destroy() end)
		end

	elseif info.Profile == "Sukuna" then
		-- Ryomen Sukuna (Sheet 1, Row 1): Cleave/Dismantle slashing & Malevolent Shrine domain cuts
		playVfxSpriteSequence(info.VfxSheet, info.VfxRow, targetPt, baseVfxSize, caster.Facing, life, 0, 4)

		if intensity >= 3 then
			-- Malevolent Shrine dark crimson domain aura across enemy half
			local shrine = Instance.new("Frame")
			shrine.AnchorPoint = Vector2.new(0.5, 0.5)
			shrine.Position = UDim2.fromOffset(enemyCenter.X, enemyCenter.Y)
			shrine.Size = UDim2.fromOffset(60, 60)
			shrine.BackgroundColor3 = Color3.fromRGB(127, 29, 29)
			shrine.BackgroundTransparency = 0.55
			shrine.BorderSizePixel = 0
			shrine.ZIndex = 43
			shrine.Parent = VfxLayer
			local sc = Instance.new("UICorner")
			sc.CornerRadius = UDim.new(1, 0)
			sc.Parent = shrine
			local ss = Instance.new("UIStroke")
			ss.Color = Color3.fromRGB(239, 68, 68)
			ss.Thickness = 4
			ss.Parent = shrine
			local tw = TweenService:Create(shrine, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(320, 210),
				BackgroundTransparency = 1,
			})
			TweenService:Create(ss, TweenInfo.new(life), { Transparency = 1 }):Play()
			tw:Play()
			tw.Completed:Once(function() shrine:Destroy() end)
		end

		-- Rapid cross-hatch Cleave / Dismantle razor slashes
		local cuts = (intensity >= 3 and 12) or (intensity == 2 and 6 or 3)
		for i = 1, cuts do
			task.delay(((i - 1) * 0.032) / speedMult, function()
				local pt = targetPts[((i - 1) % #targetPts) + 1]
				local slash = Instance.new("Frame")
				slash.AnchorPoint = Vector2.new(0.5, 0.5)
				slash.Position = UDim2.fromOffset(pt.X + math.random(-28, 28), pt.Y + math.random(-24, 24))
				slash.Size = UDim2.fromOffset(5, 16)
				slash.Rotation = (i % 2 == 0) and math.random(25, 65) or math.random(-65, -25)
				slash.BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(239, 68, 68)
				slash.BorderSizePixel = 0
				slash.ZIndex = 48
				slash.Parent = VfxLayer
				local st = Instance.new("UIStroke")
				st.Color = Color3.fromRGB(255, 255, 255)
				st.Thickness = 1.5
				st.Parent = slash
				local tw = TweenService:Create(slash, TweenInfo.new(0.16 / speedMult, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(2, intensity >= 2 and 128 or 72),
					BackgroundTransparency = 1,
				})
				TweenService:Create(st, TweenInfo.new(0.16 / speedMult), { Transparency = 1 }):Play()
				tw:Play()
				tw.Completed:Once(function() slash:Destroy() end)
			end)
		end

	elseif info.Profile == "Sasuke" then
		-- Uchiha Sasuke (Sheet 1, Row 2): Chidori charge & Susanoo purple avatar slash
		playVfxSpriteSequence(info.VfxSheet, info.VfxRow, targetPt, baseVfxSize, caster.Facing, life, 0, 4)

		-- Crackling Purple/Cyan Chidori Spear + Susanoo Crescent Sweep
		local sweep = Instance.new("Frame")
		sweep.AnchorPoint = Vector2.new(0.5, 0.5)
		sweep.Position = UDim2.fromOffset(fromPt.X + 18, fromPt.Y)
		sweep.Size = UDim2.fromOffset(intensity >= 3 and 48 or 24, intensity >= 3 and 165 or 96)
		sweep.Rotation = -24
		sweep.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
		sweep.BackgroundTransparency = 0.14
		sweep.BorderSizePixel = 0
		sweep.ZIndex = 47
		sweep.Parent = VfxLayer
		local swc = Instance.new("UICorner")
		swc.CornerRadius = UDim.new(1, 0)
		swc.Parent = sweep
		local sws = Instance.new("UIStroke")
		sws.Color = Color3.fromRGB(196, 181, 253)
		sws.Thickness = 3
		sws.Parent = sweep
		local tw = TweenService:Create(sweep, TweenInfo.new(life * 0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(targetPt.X + 42, targetPt.Y),
			Size = UDim2.fromOffset(10, intensity >= 3 and 230 or 125),
			Rotation = 26,
			BackgroundTransparency = 1,
		})
		TweenService:Create(sws, TweenInfo.new(life * 0.8), { Transparency = 1 }):Play()
		tw:Play()
		tw.Completed:Once(function() sweep:Destroy() end)

	elseif info.Profile == "Killua" then
		-- Killua Zoldyck (Sheet 1, Row 3): Godspeed dash & blue lightning strike shocks
		playVfxSpriteSequence(info.VfxSheet, info.VfxRow, targetPt, baseVfxSize, caster.Facing, life, 0, 4)

		local strikeTargets = (intensity >= 3) and targetPts or { targetPt }
		for idx, pt in ipairs(strikeTargets) do
			task.delay(((idx - 1) * 0.04) / speedMult, function()
				local skyBolt = Instance.new("Frame")
				skyBolt.AnchorPoint = Vector2.new(0.5, 0)
				skyBolt.Position = UDim2.fromOffset(pt.X, 0)
				skyBolt.Size = UDim2.fromOffset(intensity >= 3 and 22 or 12, pt.Y + 18)
				skyBolt.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
				skyBolt.BorderSizePixel = 0
				skyBolt.ZIndex = 47
				skyBolt.Parent = VfxLayer
				local bs = Instance.new("UIStroke")
				bs.Color = Color3.fromRGB(224, 242, 254)
				bs.Thickness = 3
				bs.Parent = skyBolt
				local tw = TweenService:Create(skyBolt, TweenInfo.new(life * 0.65), {
					Size = UDim2.fromOffset(2, pt.Y + 18),
					BackgroundTransparency = 1,
				})
				TweenService:Create(bs, TweenInfo.new(life * 0.65), { Transparency = 1 }):Play()
				tw:Play()
				tw.Completed:Once(function() skyBolt:Destroy() end)
			end)
		end

	elseif info.Profile == "Lelouch" then
		-- Lelouch vi Britannia (Sheet 2, Row 0): Geass eye burst & dark purple command/mech explosion
		local casterPt = getSpriteCenterInArena(caster)
		-- Geass Eye Sigil Burst at Caster
		local geassRing = Instance.new("Frame")
		geassRing.AnchorPoint = Vector2.new(0.5, 0.5)
		geassRing.Position = UDim2.fromOffset(casterPt.X, casterPt.Y - 12)
		geassRing.Size = UDim2.fromOffset(18, 18)
		geassRing.BackgroundColor3 = Color3.fromRGB(244, 63, 94)
		geassRing.BackgroundTransparency = 0.35
		geassRing.BorderSizePixel = 0
		geassRing.ZIndex = 47
		geassRing.Parent = VfxLayer
		local gc = Instance.new("UICorner")
		gc.CornerRadius = UDim.new(1, 0)
		gc.Parent = geassRing
		local gs = Instance.new("UIStroke")
		gs.Color = Color3.fromRGB(168, 85, 247)
		gs.Thickness = 3
		gs.Parent = geassRing
		local gTw = TweenService:Create(geassRing, TweenInfo.new(life * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(96, 96),
			BackgroundTransparency = 1,
		})
		TweenService:Create(gs, TweenInfo.new(life * 0.55), { Transparency = 1 }):Play()
		gTw:Play()
		gTw.Completed:Once(function() geassRing:Destroy() end)

		-- Dark Purple Geass Sprite Explosion over Target(s)
		playVfxSpriteSequence(info.VfxSheet, info.VfxRow, intensity >= 3 and enemyCenter or targetPt, baseVfxSize * 1.15, caster.Facing, life, 0, 4)

	elseif info.Profile == "Kizaru" then
		-- Kizaru / Borsalino (Sheet 2, Row 1): Sacred Jewel light laser beams & laser kicks
		playVfxSpriteSequence(info.VfxSheet, info.VfxRow, targetPt, baseVfxSize, caster.Facing, life, 0, 4)

		local beamCount = (intensity >= 3 and 7) or (intensity == 2 and 4 or 2)
		for i = 1, beamCount do
			task.delay(((i - 1) * 0.04) / speedMult, function()
				local pt = targetPts[((i - 1) % #targetPts) + 1]
				local origin = Vector2.new(fromPt.X + math.random(-20, 20), math.max(18, fromPt.Y - 90 + i * 10))
				local delta = pt - origin
				local len = math.max(40, delta.Magnitude + 32)
				local ang = math.deg(math.atan2(delta.Y, delta.X))

				local laser = Instance.new("Frame")
				laser.AnchorPoint = Vector2.new(0, 0.5)
				laser.Position = UDim2.fromOffset(origin.X, origin.Y)
				laser.Size = UDim2.fromOffset(14, intensity >= 3 and 16 or 10)
				laser.Rotation = ang
				laser.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
				laser.BorderSizePixel = 0
				laser.ZIndex = 47
				laser.Parent = VfxLayer
				local ls = Instance.new("UIStroke")
				ls.Color = Color3.fromRGB(254, 252, 232)
				ls.Thickness = 2
				ls.Parent = laser

				local stretch = TweenService:Create(laser, TweenInfo.new(0.10 / speedMult, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(len, intensity >= 3 and 14 or 9),
				})
				stretch:Play()
				stretch.Completed:Once(function()
					local fade = TweenService:Create(laser, TweenInfo.new(0.16 / speedMult), {
						Size = UDim2.fromOffset(len, 2),
						BackgroundTransparency = 1,
					})
					TweenService:Create(ls, TweenInfo.new(0.16 / speedMult), { Transparency = 1 }):Play()
					fade:Play()
					fade.Completed:Once(function() laser:Destroy() end)
				end)
			end)
		end

	elseif info.Profile == "GokuSSJ3" then
		-- Goku SSJ3 (Sheet 2, Row 2): Super Saiyan 3 Golden Dragon Fist rush
		playVfxSpriteSequence(
			info.VfxSheet,
			info.VfxRow,
			fromPt,
			baseVfxSize * 1.25,
			caster.Facing,
			life,
			0,
			4,
			intensity >= 3 and (enemyCenter + Vector2.new(28, 0)) or targetPt
		)

		-- Golden SSJ3 Dragon Surge Aura Ring
		local surge = Instance.new("Frame")
		surge.AnchorPoint = Vector2.new(0.5, 0.5)
		surge.Position = UDim2.fromOffset(targetPt.X, targetPt.Y)
		surge.Size = UDim2.fromOffset(32, 32)
		surge.BackgroundColor3 = Color3.fromRGB(245, 158, 11)
		surge.BackgroundTransparency = 0.28
		surge.BorderSizePixel = 0
		surge.ZIndex = 45
		surge.Parent = VfxLayer
		local sc = Instance.new("UICorner")
		sc.CornerRadius = UDim.new(1, 0)
		sc.Parent = surge
		local ss = Instance.new("UIStroke")
		ss.Color = Color3.fromRGB(254, 240, 138)
		ss.Thickness = intensity >= 3 and 5 or 3
		ss.Parent = surge
		local dia = intensity >= 3 and 200 or 110
		local tw = TweenService:Create(surge, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(dia, dia),
			BackgroundTransparency = 1,
		})
		TweenService:Create(ss, TweenInfo.new(life), { Transparency = 1 }):Play()
		tw:Play()
		tw.Completed:Once(function() surge:Destroy() end)

	else
		-- Vegeta (Sheet 2, Row 3): Final Flash / Galick Gun purple beam & purple crystal explosion
		local delta = (intensity >= 3 and enemyCenter or targetPt) - fromPt
		local beamLen = math.max(90, delta.Magnitude + (intensity >= 3 and 120 or 40))
		local ang = math.deg(math.atan2(delta.Y, delta.X))
		local beamThick = (intensity >= 3 and 56) or (intensity == 2 and 32 or 16)

		local beam = Instance.new("Frame")
		beam.AnchorPoint = Vector2.new(0, 0.5)
		beam.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
		beam.Size = UDim2.fromOffset(18, beamThick)
		beam.Rotation = ang
		beam.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
		beam.BorderSizePixel = 0
		beam.ZIndex = 45
		beam.Parent = VfxLayer
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(1, 0)
		bc.Parent = beam
		local bg = Instance.new("UIGradient")
		bg.Rotation = 90
		bg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(147, 51, 234)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(250, 245, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(147, 51, 234)),
		})
		bg.Parent = beam

		local stretch = TweenService:Create(beam, TweenInfo.new(life * 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(beamLen, beamThick),
		})
		stretch:Play()
		stretch.Completed:Once(function()
			local fade = TweenService:Create(beam, TweenInfo.new(life * 0.7), {
				Size = UDim2.fromOffset(beamLen, 4),
				BackgroundTransparency = 1,
			})
			fade:Play()
			fade.Completed:Once(function() beam:Destroy() end)
		end)

		playVfxSpriteSequence(info.VfxSheet, info.VfxRow, intensity >= 3 and enemyCenter or targetPt, baseVfxSize * 1.2, caster.Facing, life, 0, 4)
	end
end

-- ==================== CHARGE, AFTERIMAGE & HIT REACTIONS ====================
local function playSpinningMagicCircle(caster: UnitVisual, elementColor: Color3, duration: number)
	local center = getSpriteCenterInArena(caster)
	local footY = center.Y + (caster.Sprite.AbsoluteSize.Y * 0.42)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(center.X, footY)
	ring.Size = UDim2.fromOffset(96, 34)
	ring.BackgroundColor3 = elementColor
	ring.BackgroundTransparency = 0.72
	ring.ZIndex = 36
	ring.Parent = VfxLayer
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = ring
	local st = Instance.new("UIStroke")
	st.Color = elementColor
	st.Thickness = 3
	st.Parent = ring
	local tw = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Rotation = 180,
		Size = UDim2.fromOffset(128, 44),
	})
	tw:Play()
	tw.Completed:Once(function() ring:Destroy() end)
end

local function playChargeFrame(caster: UnitVisual, elementColor: Color3, duration: number, isUltimate: boolean)
	caster.Animator:SetState("CHARGE") -- Col 1: Charge
	if isUltimate then
		playSpinningMagicCircle(caster, elementColor, duration)
		-- Play Col 0..1 charge flash from the character's VFX sheet
		playVfxSpriteSequence(
			caster.SpriteInfo.VfxSheet,
			caster.SpriteInfo.VfxRow,
			getSpriteCenterInArena(caster),
			Vector2.new(118, 98),
			caster.Facing,
			duration,
			0,
			1,
			nil,
			38
		)
	end
	local muzzle = getMuzzleInArena(caster)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(muzzle.X, muzzle.Y)
	local sz = isUltimate and 44 or 22
	ring.Size = UDim2.fromOffset(sz, sz)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 43
	ring.Parent = VfxLayer
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = elementColor
	stroke.Thickness = isUltimate and 3 or 2
	stroke.Parent = ring
	local tw = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(8, 8),
	})
	tw:Play()
	tw.Completed:Once(function() if ring.Parent then ring:Destroy() end end)
end

local function spawnDashAfterimage(attacker: UnitVisual, elementColor: Color3, isUltimate: boolean)
	if not attacker.Container.Parent then return end
	local center = getSpriteCenterInArena(attacker)
	local ghost = Instance.new("ImageLabel")
	ghost.Name = "DashAfterimage"
	ghost.AnchorPoint = Vector2.new(0.5, 0.5)
	ghost.Position = UDim2.fromOffset(center.X, center.Y)
	ghost.Size = UDim2.fromOffset(attacker.Sprite.AbsoluteSize.X, attacker.Sprite.AbsoluteSize.Y)
	ghost.BackgroundTransparency = 1
	ghost.ImageTransparency = isUltimate and 0.28 or 0.48
	ghost.ImageColor3 = isUltimate and elementColor or Color3.fromRGB(255, 255, 255)
	ghost.ZIndex = 36
	ghost.Parent = VfxLayer
	SpriteConfig.ApplyToImageLabel(ghost, attacker.SpriteInfo.Row, SpriteConfig.Columns.DASH, attacker.Facing, attacker.SpriteInfo.CharacterSheet)

	local fade = TweenService:Create(ghost, TweenInfo.new(isUltimate and 0.26 or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		ImageTransparency = 1,
	})
	fade:Play()
	fade.Completed:Once(function() ghost:Destroy() end)
end

local function playHitReaction(visual: UnitVisual)
	if not visual.Container.Parent then return end
	visual.Sprite.ImageColor3 = visual.IsEnemy and Color3.fromRGB(255, 232, 220) or Color3.fromRGB(255, 255, 255)
	local baseSpritePos = visual.Sprite.Position
	local dir = (visual.Facing == "right") and -6 or 6
	local j1 = UDim2.new(baseSpritePos.X.Scale, baseSpritePos.X.Offset + dir, baseSpritePos.Y.Scale, baseSpritePos.Y.Offset)
	local j2 = UDim2.new(baseSpritePos.X.Scale, baseSpritePos.X.Offset - math.floor(dir * 0.4), baseSpritePos.Y.Scale, baseSpritePos.Y.Offset)
	local tw1 = TweenService:Create(visual.Sprite, TweenInfo.new(0.04, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = j1 })
	local tw2 = TweenService:Create(visual.Sprite, TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = j2 })
	local tw3 = TweenService:Create(visual.Sprite, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = baseSpritePos })
	tw1:Play()
	tw1.Completed:Once(function() if visual.Sprite.Parent then tw2:Play() end end)
	tw2.Completed:Once(function() if visual.Sprite.Parent then tw3:Play() end end)
	task.delay(0.14, function()
		if visual.Sprite and visual.Sprite.Parent then visual.Sprite.ImageColor3 = visual.BaseTint end
	end)
end

local function spawnImpactBurst(pos: Vector2, color: Color3, isUltimate: boolean)
	local life = isUltimate and 0.34 or 0.20
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(pos.X, pos.Y)
	ring.Size = UDim2.fromOffset(12, 12)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 43
	ring.Parent = VfxLayer
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = ring
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = isUltimate and 3 or 2
	st.Parent = ring
	local maxD = isUltimate and 68 or 34
	local tw = TweenService:Create(ring, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(maxD, maxD),
	})
	TweenService:Create(st, TweenInfo.new(life), { Transparency = 1 }):Play()
	tw:Play()
	tw.Completed:Once(function() ring:Destroy() end)
end

-- ==================== SMOOTH 5-FRAME SEQUENCES: IDLE -> CHARGE -> ATTACK -> ULTIMATE -> DASH ====================
local function runArcDashBack(attacker: UnitVisual, dashBackTime: number)
	if not attacker.Container.Parent then return end
	attacker.Animator:SetState("DASH_BACK") -- Col 4: Dash return
	local startPos = attacker.Container.Position
	local endPos = attacker.BasePos
	local elapsed = 0
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function(dt)
		if not attacker.Container.Parent then
			if conn then conn:Disconnect() end
			return
		end
		elapsed += dt
		local t = math.clamp(elapsed / math.max(0.01, dashBackTime), 0, 1)
		local ease = t * (2 - t)
		local arcLift = math.sin(t * math.pi) * 14
		attacker.Container.Position = UDim2.new(
			startPos.X.Scale + (endPos.X.Scale - startPos.X.Scale) * ease,
			math.round(startPos.X.Offset + (endPos.X.Offset - startPos.X.Offset) * ease),
			startPos.Y.Scale + (endPos.Y.Scale - startPos.Y.Scale) * ease,
			math.round(startPos.Y.Offset + (endPos.Y.Offset - startPos.Y.Offset) * ease - arcLift)
		)
		if t >= 1 then
			if conn then conn:Disconnect() end
			attacker.Container.Position = attacker.BasePos
			attacker.Container.ZIndex = attacker.BaseZIndex
			attacker.UnitScale.Scale = 1
			if attacker.Animator.State ~= "VICTORY" then
				attacker.Animator:SetState("IDLE") -- Col 0: Idle
			end
		end
	end)
end

-- Normal Melee: IDLE (0) -> CHARGE (1) -> DASH (4) -> ATTACK (2) -> DASH (4) -> IDLE (0)
local function playNormalMeleeAttack(attacker: UnitVisual, target: UnitVisual, elementColor: Color3, onImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local chargeTime = 0.10 / speedMult
	local dashInTime = 0.13 / speedMult
	local attackTime = 0.16 / speedMult
	local dashBackTime = 0.16 / speedMult

	local accent = attacker.IsEnemy and elementColor or attacker.SpriteInfo.AccentColor
	playChargeFrame(attacker, accent, chargeTime, false)
	local pullDir = (attacker.Facing == "right") and -5 or 5
	local pullPos = UDim2.new(attacker.BasePos.X.Scale, attacker.BasePos.X.Offset + pullDir, attacker.BasePos.Y.Scale, attacker.BasePos.Y.Offset)
	TweenService:Create(attacker.Container, TweenInfo.new(chargeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pullPos }):Play()

	task.delay(chargeTime, function()
		if not attacker.Container.Parent or not target.Container.Parent then
			if attacker.Container.Parent then
				attacker.Container.Position = attacker.BasePos
				attacker.Animator:SetState("IDLE")
			end
			onImpact()
			return
		end

		attacker.Animator:SetState("DASH_IN") -- Col 4: Dash
		local targetPt = getSpriteCenterInArena(target)
		local clearance = (target.HitboxRadius >= 60) and 88 or 44
		local destUDim = arenaPointToContainerUDim2(attacker, Vector2.new(targetPt.X + ((attacker.Facing == "right") and -clearance or clearance), targetPt.Y))
		local dashTw = TweenService:Create(attacker.Container, TweenInfo.new(dashInTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = destUDim })
		dashTw:Play()
		task.delay(dashInTime * 0.35, function() spawnDashAfterimage(attacker, accent, false) end)
		task.delay(dashInTime * 0.70, function() spawnDashAfterimage(attacker, accent, false) end)

		dashTw.Completed:Once(function()
			if not attacker.Container.Parent then return end
			attacker.Animator:SetState("ATTACK") -- Col 2: Basic Attack
			if target.Container.Parent then
				local tCenter = getSpriteCenterInArena(target)
				spawnImpactBurst(tCenter, accent, false)
				if not attacker.IsEnemy then
					spawnCharacterSkillVfx(attacker, tCenter, 1)
				end
			end
			onImpact()
			task.delay(attackTime, function()
				runArcDashBack(attacker, dashBackTime)
			end)
		end)
	end)
end

-- Normal Ranged: IDLE (0) -> CHARGE (1) -> ATTACK (2) -> IDLE (0)
local function playNormalRangedAttack(attacker: UnitVisual, target: UnitVisual, elementColor: Color3, onImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local chargeTime = 0.12 / speedMult
	local attackTime = 0.18 / speedMult
	local accent = attacker.IsEnemy and elementColor or attacker.SpriteInfo.AccentColor

	playChargeFrame(attacker, accent, chargeTime, false)

	task.delay(chargeTime, function()
		if not attacker.Container.Parent or not target.Container.Parent then
			onImpact()
			return
		end

		attacker.Animator:SetState("ATTACK") -- Col 2: Basic Attack
		local recoilDir = (attacker.Facing == "right") and -6 or 6
		local recoilPos = UDim2.new(attacker.BasePos.X.Scale, attacker.BasePos.X.Offset + recoilDir, attacker.BasePos.Y.Scale, attacker.BasePos.Y.Offset)
		local rTw = TweenService:Create(attacker.Container, TweenInfo.new(0.05), { Position = recoilPos })
		rTw:Play()
		rTw.Completed:Once(function()
			if attacker.Container.Parent then
				TweenService:Create(attacker.Container, TweenInfo.new(0.10), { Position = attacker.BasePos }):Play()
			end
		end)

		task.delay(attackTime, function()
			if attacker.Container.Parent and attacker.Animator.State == "ATTACK" then
				attacker.Animator:SetState("IDLE")
			end
		end)

		local fromPt = getMuzzleInArena(attacker)
		local targetCenter = getSpriteCenterInArena(target)
		local dist = (targetCenter - fromPt).Magnitude
		local travelTime = math.clamp(dist / (920 * speedMult), 0.06, 0.28)

		if not attacker.IsEnemy then
			playVfxSpriteSequence(attacker.SpriteInfo.VfxSheet, attacker.SpriteInfo.VfxRow, fromPt, Vector2.new(76, 64), attacker.Facing, travelTime, 1, 3, targetCenter, 44)
			task.delay(travelTime, function()
				spawnImpactBurst(targetCenter, accent, false)
				spawnCharacterSkillVfx(attacker, targetCenter, 1)
				onImpact()
			end)
		else
			local proj = Instance.new("Frame")
			proj.AnchorPoint = Vector2.new(0.5, 0.5)
			proj.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
			proj.Size = UDim2.fromOffset(12, 12)
			proj.BackgroundColor3 = accent
			proj.BorderSizePixel = 0
			proj.ZIndex = 42
			proj.Parent = VfxLayer
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = proj
			local tw = TweenService:Create(proj, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), {
				Position = UDim2.fromOffset(targetCenter.X, targetCenter.Y),
			})
			tw:Play()
			tw.Completed:Once(function()
				proj:Destroy()
				spawnImpactBurst(targetCenter, accent, false)
				onImpact()
			end)
		end
	end)
end

-- Active Skill: IDLE (0) -> CHARGE (1) -> DASH (4) -> ATTACK (2) -> ULTIMATE (3) -> DASH (4) -> IDLE (0)
local function playActiveSkillSequence(attacker: UnitVisual, primaryTarget: UnitVisual?, elementColor: Color3, onSkillImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local chargeTime = 0.14 / speedMult
	local dashTime = (attacker.AttackType == "Melee") and (0.12 / speedMult) or 0
	local attackTime = 0.12 / speedMult
	local ultPoseTime = 0.22 / speedMult
	local accent = attacker.IsEnemy and elementColor or attacker.SpriteInfo.AccentColor

	playChargeFrame(attacker, accent, chargeTime, false)

	local function executeComboStrike()
		if not attacker.Container.Parent then
			onSkillImpact()
			return
		end
		local strikePt = (primaryTarget and primaryTarget.Container.Parent)
			and getSpriteCenterInArena(primaryTarget)
			or (getMuzzleInArena(attacker) + Vector2.new(220, 0))

		attacker.Animator:SetState("ATTACK") -- Col 2: Basic Attack opener
		task.delay(attackTime, function()
			if not attacker.Container.Parent then return end
			attacker.Animator:SetState("ULTIMATE") -- Col 3: Signature Ultimate burst
			spawnCharacterSkillVfx(attacker, strikePt, 2)
			onSkillImpact()

			task.delay(ultPoseTime, function()
				if not attacker.Container.Parent then return end
				if attacker.AttackType == "Melee" then
					runArcDashBack(attacker, 0.16 / speedMult)
				else
					attacker.Container.Position = attacker.BasePos
					attacker.Container.ZIndex = attacker.BaseZIndex
					if attacker.Animator.State ~= "VICTORY" then
						attacker.Animator:SetState("IDLE")
					end
				end
			end)
		end)
	end

	task.delay(chargeTime, function()
		if not attacker.Container.Parent then
			onSkillImpact()
			return
		end
		if attacker.AttackType == "Melee" and primaryTarget and primaryTarget.Container.Parent then
			attacker.Animator:SetState("DASH_IN") -- Col 4: Dash
			local targetPt = getSpriteCenterInArena(primaryTarget)
			local clearance = (primaryTarget.HitboxRadius >= 60) and 88 or 44
			local destUDim = arenaPointToContainerUDim2(attacker, Vector2.new(targetPt.X - clearance, targetPt.Y))
			local dashTw = TweenService:Create(attacker.Container, TweenInfo.new(dashTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = destUDim })
			dashTw:Play()
			task.delay(dashTime * 0.45, function() spawnDashAfterimage(attacker, accent, false) end)
			dashTw.Completed:Once(executeComboStrike)
		else
			executeComboStrike()
		end
	end)
end

-- Dramatic Signature Ultimate: IDLE (0) -> CHARGE (1) -> DASH (4) -> ATTACK (2) -> ULTIMATE (3) -> DASH (4) -> IDLE (0)
local function playDramaticUltimate(attacker: UnitVisual, elementColor: Color3, onAllEnemiesImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local chargeTime = 0.36 / speedMult
	local dashTime = 0.16 / speedMult
	local openerTime = 0.12 / speedMult
	local ultTime = 0.46 / speedMult
	local dashBackTime = 0.18 / speedMult
	local totalDimTime = chargeTime + dashTime + openerTime + ultTime

	local accent = attacker.IsEnemy and elementColor or attacker.SpriteInfo.AccentColor

	TweenService:Create(UltDimBackdrop, TweenInfo.new(0.10), { BackgroundTransparency = 0.42 }):Play()
	task.delay(totalDimTime, function()
		TweenService:Create(UltDimBackdrop, TweenInfo.new(0.20), { BackgroundTransparency = 1 }):Play()
	end)

	attacker.Container.ZIndex = 34
	playChargeFrame(attacker, accent, chargeTime, true)

	local function executeUltimateClimax()
		if not attacker.Container.Parent then
			onAllEnemiesImpact()
			return
		end

		local arenaSize = BattleArena.AbsoluteSize
		local enemyCenter = Vector2.new(arenaSize.X * 0.74, arenaSize.Y * 0.56)

		-- Col 2 (Attack) brief combo transition -> Col 3 (Signature Ultimate) at 1.25x scale
		attacker.Animator:SetState("ATTACK")
		task.delay(openerTime, function()
			if not attacker.Container.Parent then return end
			attacker.Animator:SetState("ULTIMATE")
			TweenService:Create(attacker.UnitScale, TweenInfo.new(0.10, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.25 }):Play()
			spawnCharacterSkillVfx(attacker, enemyCenter, 3)
			onAllEnemiesImpact()

			task.delay(ultTime, function()
				if not attacker.Container.Parent then return end
				TweenService:Create(attacker.UnitScale, TweenInfo.new(dashBackTime), { Scale = 1.0 }):Play()
				runArcDashBack(attacker, dashBackTime)
			end)
		end)
	end

	task.delay(chargeTime, function()
		if not attacker.Container.Parent then
			onAllEnemiesImpact()
			return
		end
		-- Col 4 (Dash) with glowing character afterimages
		attacker.Animator:SetState("DASH_IN")
		local arenaSize = BattleArena.AbsoluteSize
		local stageX = (attacker.AttackType == "Melee") and 0.52 or 0.36
		local stageCenter = Vector2.new(arenaSize.X * stageX, arenaSize.Y * 0.58)
		local stageUDim = arenaPointToContainerUDim2(attacker, stageCenter)
		local dashTw = TweenService:Create(attacker.Container, TweenInfo.new(dashTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = stageUDim })
		dashTw:Play()
		for i = 1, 4 do
			task.delay(dashTime * (i * 0.2), function()
				spawnDashAfterimage(attacker, accent, true)
			end)
		end
		dashTw.Completed:Once(executeUltimateClimax)
	end)
end

-- ==================== DAMAGE POPUPS, SCREEN SHAKE & CUT-IN ====================
local function spawnDamagePopup(visual: UnitVisual, damage: number, isCrit: boolean, elementNote: string?, skillLabel: string?)
	if visual.IsEnemy then incrementCombo(isCrit) end
	local popup = Instance.new("TextLabel")
	popup.Size = UDim2.fromOffset(180, 56)
	popup.Position = UDim2.new(0.5, -90 + math.random(-14, 14), 0, -18)
	popup.BackgroundTransparency = 1
	popup.Font = isCrit and FONTS.Combo or FONTS.Arcade
	popup.TextStrokeColor3 = Color3.fromRGB(14, 10, 22)
	popup.TextStrokeTransparency = 0.08
	popup.ZIndex = 48

	local enSkill = translateSkillLabel(skillLabel)
	local enNote = translateElementNote(elementNote)
	popup.Text = (enSkill and (enSkill .. "\n") or "") .. (isCrit and "CRIT! -" or "-") .. tostring(damage) .. (enNote and ("\n" .. enNote) or "")
	popup.TextSize = isCrit and 24 or (enSkill and 20 or 17)
	popup.TextColor3 = isCrit and Color3.fromRGB(255, 255, 255) or (enSkill and Color3.fromRGB(125, 211, 252) or Color3.fromRGB(248, 250, 252))
	popup.Parent = visual.Container

	if isCrit then
		local cGrad = Instance.new("UIGradient")
		cGrad.Rotation = 90
		cGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 251, 200)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(250, 204, 21)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(249, 115, 22)),
		})
		cGrad.Parent = popup
	end

	local popScale = Instance.new("UIScale")
	popScale.Scale = isCrit and 1.38 or 1.15
	popScale.Parent = popup
	TweenService:Create(popScale, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

	local tween = TweenService:Create(popup, TweenInfo.new(0.72, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, popup.Position.X.Offset, 0, -68),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	tween.Completed:Once(function() popup:Destroy() end)
end

local function playScreenShake(intensity: number, duration: number)
	local origin = BattleArena.Position
	task.spawn(function()
		local elapsed = 0
		while elapsed < duration do
			local dt = RunService.RenderStepped:Wait()
			elapsed += dt
			BattleArena.Position = UDim2.new(origin.X.Scale, origin.X.Offset + math.random(-intensity, intensity), origin.Y.Scale, origin.Y.Offset + math.random(-intensity, intensity))
		end
		BattleArena.Position = origin
	end)
end

local LeftSkillCutIn = BattleArena:WaitForChild("LeftSkillCutIn") :: Frame
local activeCutInToken = 0

local function playLeftSkillCutIn(heroId: string, heroName: string, skillName: string, element: HeroConfig.ElementType)
	local info = SpriteConfig.GetHeroSpriteInfo(heroId)
	local elemInfo = HeroConfig.ElementInfo[element] or HeroConfig.ElementInfo.Fire
	local accent = info.AccentColor

	activeCutInToken += 1
	local myToken = activeCutInToken

	local stroke = LeftSkillCutIn:FindFirstChild("CutInStroke") :: UIStroke?
	local grad = LeftSkillCutIn:FindFirstChild("CutInGradient") :: UIGradient?
	local aura = LeftSkillCutIn:FindFirstChild("AuraRing") :: Frame?
	local speedLines = LeftSkillCutIn:FindFirstChild("SpeedLines") :: Frame?
	local portrait = LeftSkillCutIn:FindFirstChild("CutInPortrait") :: ImageLabel?
	local heroTag = LeftSkillCutIn:FindFirstChild("HeroTagLabel") :: TextLabel?
	local skillTag = LeftSkillCutIn:FindFirstChild("SkillTagLabel", true) :: TextLabel?
	local skillLbl = LeftSkillCutIn:FindFirstChild("SkillNameLabel", true) :: TextLabel?

	if stroke then stroke.Color = accent end
	if grad then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, accent:Lerp(Color3.fromRGB(10, 13, 24), 0.62)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 16, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 9, 18)),
		})
	end
	if aura then
		aura.BackgroundColor3 = accent
		local auraStroke = aura:FindFirstChild("AuraStroke") :: UIStroke?
		if auraStroke then auraStroke.Color = accent end
	end
	if speedLines then
		for _, child in ipairs(speedLines:GetChildren()) do
			if child:IsA("Frame") then
				child.BackgroundColor3 = accent
				child.Position = UDim2.new(-0.35, 0, child.Position.Y.Scale, 0)
				TweenService:Create(child, TweenInfo.new(0.35, Enum.EasingStyle.Linear), {
					Position = UDim2.new(0.35, 0, child.Position.Y.Scale, 0),
				}):Play()
			end
		end
	end
	if portrait then
		SpriteConfig.ApplyHeroFrame(portrait, heroId, SpriteConfig.Columns.ULTIMATE, "right")
	end
	if heroTag then
		heroTag.Text = string.format("%s %s", elemInfo.Symbol, translateUnitName(heroId, heroName))
	end
	if skillTag then skillTag.TextColor3 = accent end
	if skillLbl then
		skillLbl.Text = PROFILE_ULT_EN[info.Profile] or translateSkillLabel(skillName) or "ULTIMATE"
	end

	LeftSkillCutIn.Visible = true
	LeftSkillCutIn.Position = UDim2.new(0, -230, 0.5, 0)
	TweenService:Create(LeftSkillCutIn, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 0, 0.5, 0),
	}):Play()

	task.delay(1.10, function()
		if activeCutInToken ~= myToken then return end
		local slideOut = TweenService:Create(LeftSkillCutIn, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(0, -230, 0.5, 0),
		})
		slideOut:Play()
		slideOut.Completed:Once(function()
			if activeCutInToken == myToken then LeftSkillCutIn.Visible = false end
		end)
	end)
end

-- ==================== COMBAT ENGINE EVENT LISTENER ====================
BattleEvent.OnClientEvent:Connect(function(evt: any)
	if evt.Type == "WaveStart" then
		clearUnits()
		for i, h in ipairs(evt.Heroes or {}) do
			spawnUnitVisual(h, i, #(evt.Heroes or {}))
		end
		for i, e in ipairs(evt.Enemies or {}) do
			spawnUnitVisual(e, i, #(evt.Enemies or {}))
		end
		showWaveBanner(evt.Wave, evt.IsBossWave)
	elseif evt.Type == "Attack" then
		local attacker = UnitVisuals[evt.AttackerId]
		local target = UnitVisuals[evt.TargetId]
		local elemColor = (HeroConfig.ElementInfo[evt.Element] and HeroConfig.ElementInfo[evt.Element].Color) or Color3.fromRGB(248, 250, 252)

		local function applyTargetHit()
			if not target or not target.Container.Parent then return end
			playHitReaction(target)
			spawnDamagePopup(target, evt.Damage, evt.IsCrit, evt.ElementNote)
			local ratio = math.clamp(evt.RemainingHP / math.max(1, evt.MaxHP), 0, 1)
			TweenService:Create(target.HPFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
			if evt.RemainingHP <= 0 then
				task.delay(0.14, function()
					if target.Container and target.Container.Parent then target.Container.Visible = false end
				end)
			end
		end

		if attacker and target then
			if evt.AttackType == "Ranged" then
				playNormalRangedAttack(attacker, target, elemColor, applyTargetHit)
			else
				playNormalMeleeAttack(attacker, target, elemColor, applyTargetHit)
			end
		else
			applyTargetHit()
		end
	elseif evt.Type == "ActiveSkill" then
		local attacker = UnitVisuals[evt.AttackerId]
		local elemColor = (HeroConfig.ElementInfo[evt.Element] and HeroConfig.ElementInfo[evt.Element].Color) or Color3.fromRGB(56, 189, 248)
		local primaryTarget = (evt.Hits and evt.Hits[1]) and UnitVisuals[evt.Hits[1].TargetId] or nil

		local function applySkillHits()
			for _, hit in ipairs(evt.Hits or {}) do
				local target = UnitVisuals[hit.TargetId]
				if target and target.Container.Parent then
					playHitReaction(target)
					spawnImpactBurst(getSpriteCenterInArena(target), attacker and attacker.SpriteInfo.AccentColor or elemColor, false)
					spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, hit.SkillLabel or "SKILL!")
					local ratio = math.clamp(hit.RemainingHP / math.max(1, hit.MaxHP), 0, 1)
					TweenService:Create(target.HPFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
					if hit.RemainingHP <= 0 then
						task.delay(0.14, function()
							if target.Container and target.Container.Parent then target.Container.Visible = false end
						end)
					end
				end
			end
		end

		if attacker then
			playActiveSkillSequence(attacker, primaryTarget, elemColor, applySkillHits)
		else
			applySkillHits()
		end
	elseif evt.Type == "Ultimate" then
		local attacker = UnitVisuals[evt.AttackerId]
		local elemColor = (HeroConfig.ElementInfo[evt.Element] and HeroConfig.ElementInfo[evt.Element].Color) or Color3.fromRGB(244, 63, 94)

		playLeftSkillCutIn(evt.HeroId or "", evt.HeroNameThai or "UR Hero", evt.UltimateNameThai or "ULTIMATE!", evt.Element or "Dark")

		local function applyAllUltimateHits()
			playScreenShake(11, 0.36)
			for _, hit in ipairs(evt.Hits or {}) do
				local target = UnitVisuals[hit.TargetId]
				if target and target.Container.Parent then
					playHitReaction(target)
					local tCenter = getSpriteCenterInArena(target)
					spawnImpactBurst(tCenter, attacker and attacker.SpriteInfo.AccentColor or elemColor, true)
					spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, "ULTIMATE!")
					local ratio = math.clamp(hit.RemainingHP / math.max(1, hit.MaxHP), 0, 1)
					TweenService:Create(target.HPFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
					if hit.RemainingHP <= 0 then
						task.delay(0.16, function()
							if target.Container and target.Container.Parent then target.Container.Visible = false end
						end)
					end
				end
			end
		end

		if attacker then
			playDramaticUltimate(attacker, elemColor, applyAllUltimateHits)
		else
			task.delay(0.42, applyAllUltimateHits)
		end
	elseif evt.Type == "BossSkill" or evt.Type == "BossUltimate" then
		local bossVis = UnitVisuals[evt.AttackerId]
		local elem = evt.Element or "Fire"
		local bossDef = BossConfig.Bosses[elem] or BossConfig.Bosses.Fire
		local isCalamity = (evt.Type == "BossUltimate")

		if bossVis and bossVis.Container.Parent then
			playChargeFrame(bossVis, bossDef.AccentColor, isCalamity and 0.42 or 0.24, isCalamity)
			task.delay(isCalamity and 0.42 or 0.24, function()
				if not bossVis.Container.Parent then return end
				bossVis.Animator:SetState(isCalamity and "ULTIMATE" or "ATTACK")
				if isCalamity then playScreenShake(12, 0.42) end
				for _, hit in ipairs(evt.Hits or {}) do
					local target = UnitVisuals[hit.TargetId]
					if target and target.Container.Parent then
						playHitReaction(target)
						local tCenter = getSpriteCenterInArena(target)
						spawnImpactBurst(tCenter, bossDef.AccentColor, isCalamity)
						playVfxSpriteSequence(bossVis.SpriteInfo.VfxSheet, bossVis.SpriteInfo.VfxRow, tCenter, Vector2.new(140, 118), "left", 0.42, 0, 4)
						spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, isCalamity and "CALAMITY!" or nil)
						local ratio = math.clamp(hit.RemainingHP / math.max(1, hit.MaxHP), 0, 1)
						TweenService:Create(target.HPFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
					end
				end
				task.delay(isCalamity and 0.44 or 0.28, function()
					if bossVis.Container.Parent then bossVis.Animator:SetState("IDLE") end
				end)
			end)
		end
	elseif evt.Type == "BossVictoryLoot" then
		local bossDef = BossConfig.Bosses[evt.Element or "Fire"] or BossConfig.Bosses.Fire
		for i = 1, 10 do
			local orb = Instance.new("Frame")
			orb.AnchorPoint = Vector2.new(0.5, 0.5)
			orb.Position = UDim2.fromScale(0.72, 0.52)
			orb.Size = (i == 1) and UDim2.fromOffset(26, 22) or UDim2.fromOffset(14, 14)
			orb.BackgroundColor3 = (i == 1) and Color3.fromRGB(250, 204, 21) or bossDef.AccentColor
			orb.BorderSizePixel = 0
			orb.ZIndex = 48
			orb.Parent = VfxLayer
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, i == 1 and 4 or 99)
			c.Parent = orb
			TweenService:Create(orb, TweenInfo.new(0.85, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(0.52 + math.random() * 0.36, 0.30 + math.random() * 0.48),
			}):Play()
			task.delay(1.15, function() if orb.Parent then orb:Destroy() end end)
		end
		for _, visual in pairs(UnitVisuals) do
			if not visual.IsEnemy and visual.Container.Parent and visual.Container.Visible then
				visual.Animator:SetState("VICTORY")
			end
		end
	elseif evt.Type == "WaveClear" then
		for _, visual in pairs(UnitVisuals) do
			if not visual.IsEnemy and visual.Container.Parent and visual.Container.Visible then
				visual.Animator:SetState("VICTORY")
			end
		end
	elseif evt.Type == "StateSync" then
		isPaused = evt.IsPaused
		currentSpeed = evt.Speed or 1
	end
end)

-- Anti-Freeze Watchdog + Parallax & SpriteAnimator Loop
RunService.RenderStepped:Connect(function(dt: number)
	if isPaused then return end
	local scaledDt = dt * currentSpeed

	skyOffset = (skyOffset + scaledDt * 0.025) % 1
	floorOffset = (floorOffset + scaledDt * 0.14) % 1
	SkyA.Position = UDim2.fromScale(-skyOffset, 0)
	SkyB.Position = UDim2.fromScale(1 - skyOffset, 0)
	FloorA.Position = UDim2.fromScale(-floorOffset, 0.72)
	FloorB.Position = UDim2.fromScale(1 - floorOffset, 0.72)

	for _, visual in pairs(UnitVisuals) do
		visual.Animator:Update(scaledDt)
		if visual.Animator.BusyElapsed >= 2.4 then
			visual.Container.Position = visual.BasePos
			visual.Container.ZIndex = visual.BaseZIndex
			visual.UnitScale.Scale = 1
			visual.Animator:SetState("IDLE")
		end
	end
end)

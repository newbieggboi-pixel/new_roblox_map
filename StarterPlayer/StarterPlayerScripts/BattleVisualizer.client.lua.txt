--!strict
--[[
	StarterPlayer/StarterPlayerScripts/BattleVisualizer.client.lua
	2D Combat Visualizer & Procedural Anime VFX Engine
	- Verified 4x4 Hero Sprite Sheet: rbxassetid://75482847292782 (256x256/frame)
	- Zero white-box hit overlays (uses clean sprite ImageColor3 flash + recoil)
	- Bespoke 2D TweenService VFX for all 4 core hero archetypes + 5 UR Ultimates
	- Arcade Typography (FredokaOne / LuckiestGuy) for Damage, Crits & Combo Counter
	- Procedural Dark-Obsidian Moonlight Parallax & Anti-Freeze Watchdog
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
type SpriteAnimatorType = SpriteAnimator.SpriteAnimatorType

-- Enforce GreenSparkHero on Row 3 (Y = 768)
SpriteConfig.HeroRows.GreenSparkHero = 3

local function isNumericAssetId(id: string?): boolean
	if type(id) ~= "string" then return false end
	return string.match(id, "^rbxassetid://%d+$") ~= nil
end

-- ==================== CATEGORY TYPOGRAPHY & FULL ENGLISH MAPS ====================
local FONTS = {
	Body = Enum.Font.GothamMedium,
	Heading = Enum.Font.BuilderSansBold,
	EpicSerif = Enum.Font.Antique,
	Arcade = Enum.Font.FredokaOne,
	Combo = Enum.Font.LuckiestGuy,
}

local HERO_NAME_EN: { [string]: string } = {
	FireDragonFighter = "Flame Dragon Fighter",
	GreenSparkHero = "Emerald Spark Hero",
	ShadowAvenger = "Thunder Avenger",
	ShadowMonarch = "Shadow Monarch",
	ChainsawDevil = "Chainsaw Fiend",
	GodspeedAssassin = "Godspeed Assassin",
	BlackSwordsman = "Black Swordsman",
	SlimeMonarch = "Slime Sovereign",
	AntiMagicKnight = "Anti-Magic Knight",
	OneEyedGhoul = "One-Eyed Ghoul",
	GoldenWarrior = "Golden Warrior",
	BlindfoldedSorcerer = "Limitless Sorcerer",
	StrawHatFighter = "Straw Hat Brawler",
	ThreeBladeSwordsman = "Three-Blade Master",
	FlameHashira = "Flame Hashira",
}

local HERO_ULT_EN: { [string]: string } = {
	FireDragonFighter = "Fire Dragon Iron Fist",
	GreenSparkHero = "Water Dragon Slash",
	ShadowAvenger = "Chidori Heaven Splitter",
	ShadowMonarch = "Shadow Monarch's Fang",
	ChainsawDevil = "Crimson Saw Rampage",
	GodspeedAssassin = "Godspeed Lightning Storm",
	BlackSwordsman = "Starburst Stream",
	SlimeMonarch = "Megiddo Judgment Beam",
	AntiMagicKnight = "Anti-Magic Cleave",
	OneEyedGhoul = "Crimson Kagune Lance",
	GoldenWarrior = "Super Kamehameha",
	BlindfoldedSorcerer = "Hollow Purple",
	StrawHatFighter = "Red Hawk Gatling",
	ThreeBladeSwordsman = "Emerald Dragon Twister",
	FlameHashira = "Ninth Form: Rengoku",
}

local UNIT_NAME_EN: { [string]: string } = {
	-- Normal wave enemies
	["อสูรเงาจันทรา"] = "Lunar Shadow Fiend",
	["หุ่นรบเพลิงทมิฬ"] = "Obsidian Flame Golem",
	["วิญญาณวารีต้องสาป"] = "Cursed Tide Wraith",
	["ปีศาจสายลมคลั่ง"] = "Tempest Demon",
	["อัศวินแสงเสื่อมสลาย"] = "Fallen Light Knight",
	-- Wave bosses
	["ราชาสุริยุปราคา คาออส"] = "Eclipse King Chaos",
	["มังกรเพลิงอเวจี บัลร็อก"] = "Inferno Dragon Balrog",
	["จ้าวมหาสมุทรต้องห้าม"] = "Abyssal Sea Lord",
	["เทวทูตปีกหักแห่งรุ่งสาง"] = "Fallen Dawn Seraph",
	-- Raid bosses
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

-- ==================== 2. LAYERS: DIM BACKDROP, VFX, PROCEDURAL PARALLAX, COMBO & WAVE BANNER ====================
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

-- Procedural Dark-Obsidian & Moonlight Sky Gradient
local SkyBase = Instance.new("Frame")
SkyBase.Name = "SkyBase"
SkyBase.Size = UDim2.fromScale(1, 0.74)
SkyBase.Position = UDim2.fromScale(0, 0)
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

-- Eclipse Moon Glow (upper-right atmosphere)
local MoonHalo = Instance.new("Frame")
MoonHalo.Name = "EclipseMoonHalo"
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
	strip.Position = UDim2.fromScale(0, 0)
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

-- Procedural Obsidian Arena Floor + Scrolling Ground Grid
local FloorBase = Instance.new("Frame")
FloorBase.Name = "FloorBase"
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

-- ==================== FLOATING ARCADE COMBO COUNTER (LuckiestGuy) ====================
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
ComboCountLabel.Position = UDim2.fromOffset(0, 0)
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
			if comboResetToken == myToken then
				ComboContainer.Visible = false
			end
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
	local mainConstraint = Instance.new("UITextSizeConstraint")
	mainConstraint.MinTextSize = 12
	mainConstraint.MaxTextSize = 24
	mainConstraint.Parent = mainTxt
	if not isBossWave then
		local mg = Instance.new("UIGradient")
		mg.Rotation = 90
		mg.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 210)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(238, 203, 126)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 148, 68)),
		})
		mg.Parent = mainTxt
	end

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
	local subConstraint = Instance.new("UITextSizeConstraint")
	subConstraint.MinTextSize = 9
	subConstraint.MaxTextSize = 12
	subConstraint.Parent = subTxt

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
		fade.Completed:Once(function()
			banner:Destroy()
		end)
	end)
end

-- ==================== 3. 2D ARENA UNIT SPAWNING (ZERO WHITE-BOX, TRANSPARENT SPRITES) ====================
type UnitVisual = {
	UnitId: string,
	HeroId: string?,
	SpriteRow: number,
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

local FALLBACK_BOSS_ROW: { [string]: number } = {
	Fire = 0,
	Light = 1,
	Dark = 2,
	Water = 3,
	Wind = 3,
}

local function clearUnits()
	for _, visual in pairs(UnitVisuals) do
		visual.Animator:Stop()
		if visual.Container then
			visual.Container:Destroy()
		end
	end
	table.clear(UnitVisuals)
	currentCombo = 0
	ComboContainer.Visible = false
	UltDimBackdrop.BackgroundTransparency = 1
	for _, vfx in ipairs(VfxLayer:GetChildren()) do
		vfx:Destroy()
	end
end

local function spawnUnitVisual(unitData: any, index: number, total: number)
	local zone = unitData.IsEnemy and RightSpawnZone or LeftSpawnZone
	local isRaidBoss = unitData.IsElementalRaidBoss == true
	local spriteSize = isRaidBoss and 172 or (unitData.IsBoss and 112 or 86)

	local col = ((index - 1) % 2)
	local row = math.floor((index - 1) / 2)
	local xScale = isRaidBoss and 0.56 or (unitData.IsEnemy and (0.20 + col * 0.36) or (0.56 - col * 0.36))
	local yScale = isRaidBoss and 0.94 or ((total <= 2) and 0.52 or (0.30 + row * 0.38))
	local basePos = isRaidBoss
		and UDim2.new(xScale, 0, yScale, 0)
		or UDim2.new(xScale, -spriteSize / 2, yScale, -spriteSize / 2)

	local holder = Instance.new("Frame")
	holder.Name = unitData.UnitId
	holder.AnchorPoint = isRaidBoss and Vector2.new(0.5, 1) or Vector2.new(0, 0)
	holder.Size = UDim2.fromOffset(spriteSize, spriteSize + (isRaidBoss and 10 or 24))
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

	-- Subtle elliptical ground shadow so sprites stand naturally on the arena floor
	local groundShadow = Instance.new("Frame")
	groundShadow.Name = "GroundShadow"
	groundShadow.AnchorPoint = Vector2.new(0.5, 1)
	groundShadow.Position = UDim2.new(0.5, 0, 1, -2)
	groundShadow.Size = UDim2.fromOffset(math.floor(spriteSize * 0.72), math.floor(spriteSize * 0.18))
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
	nameLbl.Size = UDim2.new(1.75, 0, 0, 16)
	nameLbl.Position = UDim2.new(-0.375, 0, 0, -16)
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
	hpBg.Size = UDim2.new(0.86, 0, 0, 6)
	hpBg.Position = UDim2.new(0.07, 0, 0, 2)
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

	local baseTint = Color3.fromRGB(255, 255, 255)
	if isRaidBoss and not hasValidBossSheet then
		baseTint = bossDef.AccentColor:Lerp(Color3.fromRGB(52, 34, 72), 0.35)
	elseif unitData.IsEnemy and not isRaidBoss then
		baseTint = elemInfo.Color:Lerp(Color3.fromRGB(235, 215, 245), 0.55)
	end

	local sprite = Instance.new("ImageLabel")
	sprite.Name = "UnitSprite"
	sprite.Size = hasValidBossSheet and UDim2.fromOffset(math.floor(spriteSize * 1.35), spriteSize) or UDim2.fromOffset(spriteSize, spriteSize)
	sprite.Position = hasValidBossSheet and UDim2.fromOffset(-math.floor(spriteSize * 0.175), 8) or UDim2.fromOffset(0, 14)
	sprite.BackgroundTransparency = 1
	sprite.Image = (hasValidBossSheet and rawBossSheet) or (SpriteConfig.MasterSheetId or "")
	sprite.ImageColor3 = baseTint
	sprite.BorderSizePixel = 0
	sprite.ScaleType = Enum.ScaleType.Fit
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.ZIndex = 4
	sprite.Parent = holder

	if isRaidBoss and (unitData.BossEnrageTier or 0) > 0 then
		local aura = Instance.new("Frame")
		aura.AnchorPoint = Vector2.new(0.5, 0.5)
		aura.Position = UDim2.fromScale(0.5, 0.54)
		aura.Size = UDim2.fromOffset(spriteSize + 20, spriteSize + 20)
		aura.BackgroundTransparency = 1
		aura.ZIndex = 2
		aura.Parent = holder
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = aura
		local st = Instance.new("UIStroke")
		st.Color = bossDef.AccentColor
		st.Thickness = math.min(5, 2 + (unitData.BossEnrageTier or 0))
		st.Transparency = 0.25
		st.Parent = aura
	end

	local unitFacing: FacingDirection = unitData.IsEnemy and "left" or "right"
	local resolvedRow = 0
	local animator: any
	if hasValidBossSheet then
		animator = BossConfig.CreateBossAnimator(sprite, unitData.Element or "Fire", "left")
	else
		if isRaidBoss then
			resolvedRow = FALLBACK_BOSS_ROW[unitData.Element] or 2
		elseif unitData.HeroId == "GreenSparkHero" then
			resolvedRow = 3
		else
			resolvedRow = unitData.SpriteRow or (unitData.HeroId and SpriteConfig.HeroRows[unitData.HeroId]) or 0
		end
		animator = SpriteAnimator.new(sprite, resolvedRow, unitFacing)
	end

	UnitVisuals[unitData.UnitId] = {
		UnitId = unitData.UnitId,
		HeroId = unitData.HeroId,
		SpriteRow = resolvedRow,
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
		HitboxRadius = isRaidBoss and 74 or (unitData.IsBoss and 42 or 24),
		AttackType = unitData.AttackType or "Melee",
		Element = unitData.Element or "Fire",
		Animator = animator,
	}
end

-- ==================== 4. พิกัดมือ/อาวุธ, วงเวทหมุน, และ VFX อัลติขนาดยักษ์ ====================
local function getSpriteCenterInArena(visual: UnitVisual): Vector2
	local arenaPos = BattleArena.AbsolutePosition
	local absPos = visual.Sprite.AbsolutePosition
	local absSize = visual.Sprite.AbsoluteSize
	return (absPos - arenaPos) + (absSize * 0.5)
end

local function getMuzzleInArena(visual: UnitVisual): Vector2
	local center = getSpriteCenterInArena(visual)
	local reach = (visual.HitboxRadius >= 60) and 56 or 16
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

-- วงเวทธาตุหมุน + ออร่าพุ่งขึ้นขณะ Ultimate WINDUP (0.35s)
local function playSpinningMagicCircle(caster: UnitVisual, elementColor: Color3, duration: number)
	local center = getSpriteCenterInArena(caster)
	local footY = center.Y + (caster.Sprite.AbsoluteSize.Y * 0.42)

	local ring = Instance.new("Frame")
	ring.Name = "UltMagicCircle"
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(center.X, footY)
	ring.Size = UDim2.fromOffset(96, 34)
	ring.BackgroundColor3 = elementColor
	ring.BackgroundTransparency = 0.72
	ring.ZIndex = 36
	ring.Parent = VfxLayer

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 999)
	c.Parent = ring
	local st = Instance.new("UIStroke")
	st.Color = elementColor
	st.Thickness = 3
	st.Parent = ring

	local spinTw = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Rotation = 180,
		Size = UDim2.fromOffset(124, 42),
	})
	spinTw:Play()

	-- อนุภาคออร่าพุ่งขึ้นด้านบนรอบตัวผู้ร่าย
	for i = 1, 8 do
		local spark = Instance.new("Frame")
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromOffset(center.X + math.random(-34, 34), footY)
		spark.Size = UDim2.fromOffset(6, 12)
		spark.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 255, 255) or elementColor
		spark.BorderSizePixel = 0
		spark.ZIndex = 38
		spark.Parent = VfxLayer

		local riseTw = TweenService:Create(spark, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(spark.Position.X.Offset, footY - math.random(65, 110)),
			BackgroundTransparency = 1,
		})
		riseTw:Play()
		riseTw.Completed:Once(function()
			spark:Destroy()
		end)
	end

	spinTw.Completed:Once(function()
		ring:Destroy()
	end)
end

-- WINDUP Charge-Up Ring (Normal Attack)
local function playWindupChargeRing(caster: UnitVisual, elementColor: Color3, duration: number, isUltimate: boolean)
	caster.Animator:SetState("WINDUP")
	if isUltimate then
		playSpinningMagicCircle(caster, elementColor, duration)
	end
	local muzzle = getMuzzleInArena(caster)
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(muzzle.X, muzzle.Y)
	local startSz = isUltimate and 44 or 24
	ring.Size = UDim2.fromOffset(startSz, startSz)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 43
	ring.Parent = VfxLayer

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 999)
	corner.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = elementColor
	stroke.Thickness = isUltimate and 3 or 2
	stroke.Parent = ring

	local chargeTw = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.fromOffset(10, 10),
	})
	chargeTw:Play()
	chargeTw.Completed:Once(function()
		if ring.Parent then ring:Destroy() end
	end)
end

-- HIT Reaction (Clean sprite ImageColor3 flash + recoil jitter — zero white-box overlay!)
local function playHitReaction(visual: UnitVisual)
	if not visual.Container.Parent then return end
	visual.Sprite.ImageColor3 = Color3.fromRGB(255, 255, 255)
	if visual.IsEnemy then
		visual.Sprite.ImageColor3 = Color3.fromRGB(255, 238, 224)
	end

	local baseSpritePos = visual.Sprite.Position
	local dir = (visual.Facing == "right") and -6 or 6
	local jitter1 = UDim2.new(baseSpritePos.X.Scale, baseSpritePos.X.Offset + dir, baseSpritePos.Y.Scale, baseSpritePos.Y.Offset)
	local jitter2 = UDim2.new(baseSpritePos.X.Scale, baseSpritePos.X.Offset - math.floor(dir * 0.4), baseSpritePos.Y.Scale, baseSpritePos.Y.Offset)

	local tw1 = TweenService:Create(visual.Sprite, TweenInfo.new(0.04, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = jitter1 })
	local tw2 = TweenService:Create(visual.Sprite, TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = jitter2 })
	local tw3 = TweenService:Create(visual.Sprite, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = baseSpritePos })
	tw1:Play()
	tw1.Completed:Once(function() if visual.Sprite.Parent then tw2:Play() end end)
	tw2.Completed:Once(function() if visual.Sprite.Parent then tw3:Play() end end)

	task.delay(0.14, function()
		if visual.Sprite and visual.Sprite.Parent then
			visual.Sprite.ImageColor3 = visual.BaseTint
		end
	end)
end

-- สร้างเงาติดตาด้วย Col 4 (DASH) ขณะพุ่ง DASH_IN (เรืองแสงธาตุสำหรับ Ultimate)
local function spawnDashAfterimage(attacker: UnitVisual, elementColor: Color3, isUltimate: boolean)
	if not attacker.Container.Parent then return end
	local center = getSpriteCenterInArena(attacker)
	local ghost = Instance.new("ImageLabel")
	ghost.Name = "DashAfterimage"
	ghost.AnchorPoint = Vector2.new(0.5, 0.5)
	ghost.Position = UDim2.fromOffset(center.X, center.Y)
	ghost.Size = UDim2.fromOffset(attacker.Sprite.AbsoluteSize.X, attacker.Sprite.AbsoluteSize.Y)
	ghost.BackgroundTransparency = 1
	ghost.ImageTransparency = isUltimate and 0.30 or 0.48
	ghost.ImageColor3 = isUltimate and elementColor or Color3.fromRGB(255, 255, 255)
	ghost.ZIndex = 36
	ghost.Parent = VfxLayer
	SpriteConfig.ApplyToImageLabel(ghost, attacker.Animator.Row, SpriteConfig.Columns.DASH, attacker.Facing)

	local fade = TweenService:Create(ghost, TweenInfo.new(isUltimate and 0.26 or 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		ImageTransparency = 1,
	})
	fade:Play()
	fade.Completed:Once(function()
		ghost:Destroy()
	end)
end

-- ควันและสะเก็ดไฟจางหายในช่วง FOLLOW_THROUGH (Col 3, 0.30s)
local function spawnFollowThroughSmoke(pos: Vector2, elementColor: Color3)
	for i = 1, 6 do
		local isSmoke = (i % 2 == 0)
		local pt = Instance.new("Frame")
		pt.AnchorPoint = Vector2.new(0.5, 0.5)
		pt.Position = UDim2.fromOffset(pos.X + math.random(-22, 22), pos.Y + math.random(-14, 14))
		pt.Size = isSmoke and UDim2.fromOffset(10, 10) or UDim2.fromOffset(5, 5)
		pt.BackgroundColor3 = isSmoke and Color3.fromRGB(148, 163, 184) or elementColor
		pt.BackgroundTransparency = isSmoke and 0.45 or 0.1
		pt.BorderSizePixel = 0
		pt.ZIndex = 41
		pt.Parent = VfxLayer
		local tw = TweenService:Create(pt, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(pt.Position.X.Offset + math.random(-20, 28), pt.Position.Y.Offset - math.random(24, 48)),
			BackgroundTransparency = 1,
		})
		tw:Play()
		tw.Completed:Once(function() pt:Destroy() end)
	end
end

-- รอยฟันเสี้ยวพระจันทร์ขนาดเล็ก (Normal Melee Attack)
local function spawnDirectionalSlashArc(pos: Vector2, facing: FacingDirection, color: Color3)
	local slash = Instance.new("Frame")
	slash.AnchorPoint = Vector2.new(0.5, 0.5)
	slash.Position = UDim2.fromOffset(pos.X, pos.Y)
	slash.Size = UDim2.fromOffset(10, 44)
	slash.Rotation = (facing == "right") and -22 or 22
	slash.BackgroundColor3 = color
	slash.BorderSizePixel = 0
	slash.ZIndex = 44
	slash.Parent = VfxLayer
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromRGB(255, 255, 255)
	edge.Thickness = 2
	edge.Parent = slash

	local tw = TweenService:Create(slash, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(4, 56),
		Rotation = (facing == "right") and 28 or -28,
		BackgroundTransparency = 1,
	})
	TweenService:Create(edge, TweenInfo.new(0.18), { Transparency = 1 }):Play()
	tw:Play()
	tw.Completed:Once(function() slash:Destroy() end)
end

-- อนุภาคกระแทกพิกเซล ณ จุดปะทะจริง
local function spawnImpactBurst(pos: Vector2, color: Color3, isUltimate: boolean)
	local life = isUltimate and 0.36 or 0.22
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromOffset(pos.X, pos.Y)
	ring.Size = UDim2.fromOffset(12, 12)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 43
	ring.Parent = VfxLayer
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 999)
	c.Parent = ring
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = isUltimate and 3 or 2
	st.Parent = ring

	local maxD = isUltimate and 66 or 32
	local ringTw = TweenService:Create(ring, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(maxD, maxD),
	})
	TweenService:Create(st, TweenInfo.new(life), { Transparency = 1 }):Play()
	ringTw:Play()
	ringTw.Completed:Once(function() ring:Destroy() end)

	local sparkCount = isUltimate and 10 or 5
	for i = 1, sparkCount do
		local ang = (math.pi * 2 * i) / sparkCount
		local dist = isUltimate and 42 or 20
		local spark = Instance.new("Frame")
		spark.AnchorPoint = Vector2.new(0.5, 0.5)
		spark.Position = UDim2.fromOffset(pos.X, pos.Y)
		spark.Size = UDim2.fromOffset(5, 5)
		spark.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 255, 255) or color
		spark.BorderSizePixel = 0
		spark.ZIndex = 44
		spark.Parent = VfxLayer
		local spTw = TweenService:Create(spark, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(pos.X + math.cos(ang) * dist, pos.Y + math.sin(ang) * dist),
			BackgroundTransparency = 1,
		})
		spTw:Play()
		spTw.Completed:Once(function() spark:Destroy() end)
	end
end

-- ==================== 4B. 5 BESPOKE UR SIGNATURE FULL-SCREEN VFX ====================
local function collectAliveEnemyCenters(): { Vector2 }
	local pts = {}
	for _, visual in pairs(UnitVisuals) do
		if visual.IsEnemy and visual.Container.Parent and visual.Container.Visible then
			table.insert(pts, getSpriteCenterInArena(visual))
		end
	end
	return pts
end

local function spawnMassiveUltimateVfx(caster: UnitVisual, vfxType: string, elementColor: Color3, duration: number)
	local arenaSize = BattleArena.AbsoluteSize
	local fromPt = getMuzzleInArena(caster)
	local enemyCenter = Vector2.new(arenaSize.X * 0.76, arenaSize.Y * 0.58)
	local targetPts = collectAliveEnemyCenters()
	if #targetPts == 0 then
		table.insert(targetPts, enemyCenter)
	end

	if vfxType == "HollowPurpleSphere" then
		-- 1) โกโจ (UR): ไสยเวทหมุนทวน สีม่วง — แดง/ฟ้าหมุนรวมกัน -> ลูกแก้วสีม่วงยักษ์บดขยี้ทั้งสนาม
		local orb = Instance.new("Frame")
		orb.AnchorPoint = Vector2.new(0.5, 0.5)
		orb.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
		orb.Size = UDim2.fromOffset(52, 52)
		orb.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
		orb.BorderSizePixel = 0
		orb.ZIndex = 46
		orb.Parent = VfxLayer
		local oc = Instance.new("UICorner")
		oc.CornerRadius = UDim.new(0, 999)
		oc.Parent = orb
		local os = Instance.new("UIStroke")
		os.Color = Color3.fromRGB(240, 171, 252)
		os.Thickness = 6
		os.Parent = orb

		local core = Instance.new("Frame")
		core.AnchorPoint = Vector2.new(0.5, 0.5)
		core.Position = UDim2.fromScale(0.5, 0.5)
		core.Size = UDim2.fromScale(0.45, 0.45)
		core.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		core.BorderSizePixel = 0
		core.Parent = orb
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 999)
		cc.Parent = core

		local moveTw = TweenService:Create(orb, TweenInfo.new(duration * 0.52, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(enemyCenter.X, enemyCenter.Y),
			Size = UDim2.fromOffset(210, 210),
		})
		moveTw:Play()
		moveTw.Completed:Once(function()
			local fade = TweenService:Create(orb, TweenInfo.new(duration * 0.48), {
				Size = UDim2.fromOffset(270, 270),
				BackgroundTransparency = 1,
			})
			TweenService:Create(core, TweenInfo.new(duration * 0.48), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(os, TweenInfo.new(duration * 0.48), { Transparency = 1 }):Play()
			fade:Play()
			fade.Completed:Once(function() orb:Destroy() end)
		end)
	elseif vfxType == "MegiddoWaterBeam" then
		-- 2) ริมุรุ (UR): เมกิดโด — ลำแสงวารีสีฟ้า-ทองพุ่งลงจากฟากฟ้าใส่ศัตรูทุกตัวพร้อมวงแหวนสะท้อนแสง
		for idx, pt in ipairs(targetPts) do
			task.delay((idx - 1) * 0.04, function()
				local laser = Instance.new("Frame")
				laser.AnchorPoint = Vector2.new(0.5, 0)
				laser.Position = UDim2.fromOffset(pt.X, 0)
				laser.Size = UDim2.fromOffset(26, 0)
				laser.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
				laser.BorderSizePixel = 0
				laser.ZIndex = 46
				laser.Parent = VfxLayer

				local goldCore = Instance.new("Frame")
				goldCore.AnchorPoint = Vector2.new(0.5, 0)
				goldCore.Position = UDim2.fromScale(0.5, 0)
				goldCore.Size = UDim2.new(0.42, 0, 1, 0)
				goldCore.BackgroundColor3 = Color3.fromRGB(254, 240, 138)
				goldCore.BorderSizePixel = 0
				goldCore.Parent = laser

				local dropTw = TweenService:Create(laser, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(30, pt.Y + 26),
				})
				dropTw:Play()
				task.delay(duration * 0.62, function()
					if not laser.Parent then return end
					local fade = TweenService:Create(laser, TweenInfo.new(duration * 0.35), {
						Size = UDim2.fromOffset(4, pt.Y + 26),
						BackgroundTransparency = 1,
					})
					TweenService:Create(goldCore, TweenInfo.new(duration * 0.35), { BackgroundTransparency = 1 }):Play()
					fade:Play()
					fade.Completed:Once(function() laser:Destroy() end)
				end)
			end)
		end
	elseif vfxType == "ShadowMonarchSlash" then
		-- 3) จินอู (UR): คมเขี้ยวราชันย์เงา — เสาเงาสีม่วงดำพุ่งขึ้นใต้ศัตรูทุกตัว + คมฟันเงายักษ์พาดผ่านสนาม
		for idx, pt in ipairs(targetPts) do
			local pillar = Instance.new("Frame")
			pillar.AnchorPoint = Vector2.new(0.5, 1)
			pillar.Position = UDim2.fromOffset(pt.X, pt.Y + 34)
			pillar.Size = UDim2.fromOffset(42, 16)
			pillar.BackgroundColor3 = Color3.fromRGB(30, 12, 62)
			pillar.BorderSizePixel = 0
			pillar.ZIndex = 45
			pillar.Parent = VfxLayer
			local ps = Instance.new("UIStroke")
			ps.Color = Color3.fromRGB(168, 85, 247)
			ps.Thickness = 3
			ps.Parent = pillar

			local riseTw = TweenService:Create(pillar, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(54, 210),
			})
			riseTw:Play()
			task.delay(duration * 0.58 + idx * 0.02, function()
				if not pillar.Parent then return end
				local fade = TweenService:Create(pillar, TweenInfo.new(duration * 0.36), {
					Size = UDim2.fromOffset(10, 230),
					BackgroundTransparency = 1,
				})
				TweenService:Create(ps, TweenInfo.new(duration * 0.36), { Transparency = 1 }):Play()
				fade:Play()
				fade.Completed:Once(function() pillar:Destroy() end)
			end)
		end

		for s = 1, 2 do
			local sweep = Instance.new("Frame")
			sweep.AnchorPoint = Vector2.new(0.5, 0.5)
			sweep.Position = UDim2.fromOffset(fromPt.X + 24, fromPt.Y)
			sweep.Size = UDim2.fromOffset(56, 170)
			sweep.Rotation = (s == 1) and -28 or 28
			sweep.BackgroundColor3 = Color3.fromRGB(147, 51, 234)
			sweep.BackgroundTransparency = 0.12
			sweep.BorderSizePixel = 0
			sweep.ZIndex = 47
			sweep.Parent = VfxLayer
			local ss = Instance.new("UIStroke")
			ss.Color = Color3.fromRGB(233, 213, 255)
			ss.Thickness = 3
			ss.Parent = sweep
			local sTw = TweenService:Create(sweep, TweenInfo.new(duration * 0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(enemyCenter.X + 60, enemyCenter.Y),
				Size = UDim2.fromOffset(22, 240),
				BackgroundTransparency = 1,
			})
			TweenService:Create(ss, TweenInfo.new(duration * 0.85), { Transparency = 1 }):Play()
			sTw:Play()
			sTw.Completed:Once(function() sweep:Destroy() end)
		end
	elseif vfxType == "GodspeedLightningBeam" then
		-- 4) คิรัว (UR): กันมุล สายฟ้าเทพความเร็ว — พายุสายฟ้าสีฟ้าขาวแตกกิ่งฟาดใส่ศัตรูทุกตัว
		for idx, pt in ipairs(targetPts) do
			local delta = pt - fromPt
			local len = math.max(40, delta.Magnitude)
			local ang = math.deg(math.atan2(delta.Y, delta.X))
			local mid = (fromPt + pt) * 0.5

			local bolt = Instance.new("Frame")
			bolt.AnchorPoint = Vector2.new(0.5, 0.5)
			bolt.Position = UDim2.fromOffset(mid.X, mid.Y)
			bolt.Size = UDim2.fromOffset(len, 14)
			bolt.Rotation = ang
			bolt.BackgroundColor3 = Color3.fromRGB(125, 211, 252)
			bolt.BorderSizePixel = 0
			bolt.ZIndex = 46
			bolt.Parent = VfxLayer
			local bs = Instance.new("UIStroke")
			bs.Color = Color3.fromRGB(255, 255, 255)
			bs.Thickness = 3
			bs.Parent = bolt

			local skyBolt = Instance.new("Frame")
			skyBolt.AnchorPoint = Vector2.new(0.5, 0)
			skyBolt.Position = UDim2.fromOffset(pt.X, 0)
			skyBolt.Size = UDim2.fromOffset(18, pt.Y + 12)
			skyBolt.BackgroundColor3 = Color3.fromRGB(224, 242, 254)
			skyBolt.BorderSizePixel = 0
			skyBolt.ZIndex = 47
			skyBolt.Parent = VfxLayer

			task.delay(duration * 0.5 + idx * 0.03, function()
				if bolt.Parent then
					local f1 = TweenService:Create(bolt, TweenInfo.new(duration * 0.35), { BackgroundTransparency = 1 })
					TweenService:Create(bs, TweenInfo.new(duration * 0.35), { Transparency = 1 }):Play()
					f1:Play()
					f1.Completed:Once(function() bolt:Destroy() end)
				end
				if skyBolt.Parent then
					local f2 = TweenService:Create(skyBolt, TweenInfo.new(duration * 0.35), { BackgroundTransparency = 1 })
					f2:Play()
					f2.Completed:Once(function() skyBolt:Destroy() end)
				end
			end)
		end
	else
		-- 5) ซาซึเกะ (UR): พันปักษาทลายนภา — หอกสายฟ้าพันปักษาพาดสุดขอบสนาม + อัสนีกิเลนผ่าลงกลางแนวศัตรู
		local fullBeamLen = math.max(140, arenaSize.X - fromPt.X + 40)
		local spear = Instance.new("Frame")
		spear.AnchorPoint = Vector2.new(0, 0.5)
		spear.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
		spear.Size = UDim2.fromOffset(24, 84)
		spear.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
		spear.BackgroundTransparency = 0.16
		spear.BorderSizePixel = 0
		spear.ZIndex = 46
		spear.Parent = VfxLayer

		local core = Instance.new("Frame")
		core.AnchorPoint = Vector2.new(0, 0.5)
		core.Position = UDim2.fromScale(0, 0.5)
		core.Size = UDim2.new(1, 0, 0.44, 0)
		core.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		core.BorderSizePixel = 0
		core.Parent = spear

		TweenService:Create(spear, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(fullBeamLen, 96),
		}):Play()

		-- อัสนีกิเลนผ่าลงจากฟากฟ้ากลางฝั่งศัตรู
		local kirin = Instance.new("Frame")
		kirin.AnchorPoint = Vector2.new(0.5, 0)
		kirin.Position = UDim2.fromOffset(enemyCenter.X, 0)
		kirin.Size = UDim2.fromOffset(58, enemyCenter.Y + 40)
		kirin.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
		kirin.BorderSizePixel = 0
		kirin.ZIndex = 47
		kirin.Parent = VfxLayer
		local ks = Instance.new("UIStroke")
		ks.Color = Color3.fromRGB(255, 255, 255)
		ks.Thickness = 4
		ks.Parent = kirin

		task.delay(duration * 0.56, function()
			if spear.Parent then
				local f1 = TweenService:Create(spear, TweenInfo.new(duration * 0.42), {
					Size = UDim2.fromOffset(fullBeamLen, 4),
					BackgroundTransparency = 1,
				})
				TweenService:Create(core, TweenInfo.new(duration * 0.42), { BackgroundTransparency = 1 }):Play()
				f1:Play()
				f1.Completed:Once(function() spear:Destroy() end)
			end
			if kirin.Parent then
				local f2 = TweenService:Create(kirin, TweenInfo.new(duration * 0.42), {
					Size = UDim2.fromOffset(6, enemyCenter.Y + 40),
					BackgroundTransparency = 1,
				})
				TweenService:Create(ks, TweenInfo.new(duration * 0.42), { Transparency = 1 }):Play()
				f2:Play()
				f2.Completed:Once(function() kirin:Destroy() end)
			end
		end)
	end
end

-- ==================== 4C. BESPOKE 2D PROCEDURAL ANIME VFX (4 HERO ARCHETYPES) ====================
-- Row 0 (Flame Dragon Fighter / Natsu): Fire-Fist Burst, Dragon Roar Shockwave & Rising Fire Embers
local function spawnFlameDragonVfx(caster: UnitVisual, targetPt: Vector2, intensity: number)
	local speedMult = math.max(1, currentSpeed)
	local life = (intensity >= 2 and 0.44 or 0.28) / speedMult

	-- Expanding Blazing Fire-Fist Shockwave Ring
	local burst = Instance.new("Frame")
	burst.AnchorPoint = Vector2.new(0.5, 0.5)
	burst.Position = UDim2.fromOffset(targetPt.X, targetPt.Y)
	burst.Size = UDim2.fromOffset(22, 22)
	burst.BackgroundColor3 = Color3.fromRGB(249, 115, 22)
	burst.BackgroundTransparency = 0.22
	burst.BorderSizePixel = 0
	burst.ZIndex = 45
	burst.Parent = VfxLayer
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(1, 0)
	bc.Parent = burst
	local bs = Instance.new("UIStroke")
	bs.Color = Color3.fromRGB(254, 240, 138)
	bs.Thickness = intensity >= 2 and 4 or 2.5
	bs.Parent = burst
	local bg = Instance.new("UIGradient")
	bg.Rotation = 45
	bg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(254, 240, 138)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(249, 115, 22)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 38, 38)),
	})
	bg.Parent = burst

	local maxDia = (intensity >= 3 and 150) or (intensity == 2 and 104 or 64)
	local bTw = TweenService:Create(burst, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(maxDia, maxDia),
		BackgroundTransparency = 1,
	})
	TweenService:Create(bs, TweenInfo.new(life), { Transparency = 1 }):Play()
	bTw:Play()
	bTw.Completed:Once(function() burst:Destroy() end)

	-- Rising Fire Embers & Flame Wisps
	local emberCount = (intensity >= 2) and 14 or 7
	for i = 1, emberCount do
		local ember = Instance.new("Frame")
		ember.AnchorPoint = Vector2.new(0.5, 0.5)
		local ox = math.random(-28, 28)
		local oy = math.random(-14, 18)
		local sz = (i % 3 == 0) and 8 or 5
		ember.Position = UDim2.fromOffset(targetPt.X + ox, targetPt.Y + oy)
		ember.Size = UDim2.fromOffset(sz, sz)
		ember.Rotation = 45
		ember.BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(254, 240, 138) or ((i % 2 == 0) and Color3.fromRGB(249, 115, 22) or Color3.fromRGB(239, 68, 68))
		ember.BorderSizePixel = 0
		ember.ZIndex = 46
		ember.Parent = VfxLayer
		local eTw = TweenService:Create(ember, TweenInfo.new(life * 1.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(targetPt.X + ox + math.random(-36, 36), targetPt.Y + oy - math.random(34, 82)),
			Size = UDim2.fromOffset(2, 2),
			BackgroundTransparency = 1,
		})
		eTw:Play()
		eTw.Completed:Once(function() ember:Destroy() end)
	end
end

-- Row 1 (Golden Warrior / Super Saiyan): Crackling Golden Ki Sparks + Cyan-Blue Kamehameha Energy Beam
local function spawnGoldenWarriorVfx(caster: UnitVisual, targetPt: Vector2, intensity: number)
	local speedMult = math.max(1, currentSpeed)
	local life = (intensity >= 2 and 0.42 or 0.26) / speedMult
	local fromPt = getMuzzleInArena(caster)

	-- Crackling Golden Ki Sparks around Caster
	local casterPt = getSpriteCenterInArena(caster)
	for i = 1, (intensity >= 2 and 10 or 5) do
		local ki = Instance.new("Frame")
		ki.AnchorPoint = Vector2.new(0.5, 0.5)
		ki.Position = UDim2.fromOffset(casterPt.X + math.random(-28, 28), casterPt.Y + math.random(-24, 24))
		ki.Size = UDim2.fromOffset(3, math.random(12, 24))
		ki.Rotation = math.random(-28, 28)
		ki.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(253, 224, 71) or Color3.fromRGB(254, 249, 195)
		ki.BorderSizePixel = 0
		ki.ZIndex = 45
		ki.Parent = VfxLayer
		local kTw = TweenService:Create(ki, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(ki.Position.X.Offset, ki.Position.Y.Offset - math.random(28, 54)),
			BackgroundTransparency = 1,
		})
		kTw:Play()
		kTw.Completed:Once(function() ki:Destroy() end)
	end

	-- Stretching Blue-Cyan Kamehameha Beam + Charge Sphere
	local delta = targetPt - fromPt
	local dist = math.max(48, delta.Magnitude + (intensity >= 2 and 56 or 18))
	local angleDeg = math.deg(math.atan2(delta.Y, delta.X))
	local beamThick = (intensity >= 3 and 48) or (intensity == 2 and 30 or 14)

	local chargeOrb = Instance.new("Frame")
	chargeOrb.AnchorPoint = Vector2.new(0.5, 0.5)
	chargeOrb.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
	chargeOrb.Size = UDim2.fromOffset(beamThick + 10, beamThick + 10)
	chargeOrb.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	chargeOrb.BorderSizePixel = 0
	chargeOrb.ZIndex = 46
	chargeOrb.Parent = VfxLayer
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = chargeOrb
	local cs = Instance.new("UIStroke")
	cs.Color = Color3.fromRGB(224, 242, 254)
	cs.Thickness = 2.5
	cs.Parent = chargeOrb

	local beam = Instance.new("Frame")
	beam.AnchorPoint = Vector2.new(0, 0.5)
	beam.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
	beam.Size = UDim2.fromOffset(16, beamThick)
	beam.Rotation = angleDeg
	beam.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
	beam.BackgroundTransparency = 0.08
	beam.BorderSizePixel = 0
	beam.ZIndex = 45
	beam.Parent = VfxLayer
	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(1, 0)
	bCorner.Parent = beam
	local bGrad = Instance.new("UIGradient")
	bGrad.Rotation = 90
	bGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(56, 189, 248)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(240, 249, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
	})
	bGrad.Parent = beam

	local stretchTw = TweenService:Create(beam, TweenInfo.new(life * 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(dist, beamThick),
	})
	stretchTw:Play()
	stretchTw.Completed:Once(function()
		local fadeTw = TweenService:Create(beam, TweenInfo.new(life * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(dist, 2),
			BackgroundTransparency = 1,
		})
		TweenService:Create(chargeOrb, TweenInfo.new(life * 0.65), { Size = UDim2.fromOffset(4, 4), BackgroundTransparency = 1 }):Play()
		TweenService:Create(cs, TweenInfo.new(life * 0.65), { Transparency = 1 }):Play()
		fadeTw:Play()
		fadeTw.Completed:Once(function()
			beam:Destroy()
			chargeOrb:Destroy()
		end)
	end)
end

-- Row 2 (Black Swordsman / Kirito): Rapid Cross-Cutting Purple & Cyan Starburst Crescent Slashes
local function spawnBlackSwordsmanVfx(caster: UnitVisual, targetPt: Vector2, intensity: number)
	local speedMult = math.max(1, currentSpeed)
	local slashCount = (intensity >= 3 and 6) or (intensity == 2 and 4 or 2)
	local angles = { -38, 38, -68, 68, -14, 14 }
	for i = 1, slashCount do
		task.delay(((i - 1) * 0.045) / speedMult, function()
			local isCyan = (i % 2 == 0)
			local slash = Instance.new("Frame")
			slash.AnchorPoint = Vector2.new(0.5, 0.5)
			slash.Position = UDim2.fromOffset(targetPt.X + math.random(-14, 14), targetPt.Y + math.random(-14, 14))
			slash.Size = UDim2.fromOffset(intensity >= 2 and 12 or 8, 18)
			slash.Rotation = angles[((i - 1) % #angles) + 1]
			slash.BackgroundColor3 = isCyan and Color3.fromRGB(56, 189, 248) or Color3.fromRGB(168, 85, 247)
			slash.BorderSizePixel = 0
			slash.ZIndex = 47
			slash.Parent = VfxLayer
			local sc = Instance.new("UICorner")
			sc.CornerRadius = UDim.new(1, 0)
			sc.Parent = slash
			local ss = Instance.new("UIStroke")
			ss.Color = isCyan and Color3.fromRGB(224, 242, 254) or Color3.fromRGB(243, 232, 255)
			ss.Thickness = 2
			ss.Parent = slash

			local targetLen = (intensity >= 2) and 112 or 68
			local sTw = TweenService:Create(slash, TweenInfo.new(0.18 / speedMult, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(3, targetLen),
				BackgroundTransparency = 1,
			})
			TweenService:Create(ss, TweenInfo.new(0.18 / speedMult), { Transparency = 1 }):Play()
			sTw:Play()
			sTw.Completed:Once(function() slash:Destroy() end)
		end)
	end
end

-- Row 3 (Emerald Spark Hero / Tanjiro): Swirling Azure Water-Dragon Wave Trails & Curved Water-Wheel Slash
local function spawnEmeraldWaterDragonVfx(caster: UnitVisual, targetPt: Vector2, intensity: number)
	local speedMult = math.max(1, currentSpeed)
	local life = (intensity >= 2 and 0.44 or 0.28) / speedMult

	-- Spinning Water-Wheel Slash Ring around Target
	local wheel = Instance.new("Frame")
	wheel.AnchorPoint = Vector2.new(0.5, 0.5)
	wheel.Position = UDim2.fromOffset(targetPt.X, targetPt.Y)
	wheel.Size = UDim2.fromOffset(26, 26)
	wheel.BackgroundColor3 = Color3.fromRGB(14, 165, 233)
	wheel.BackgroundTransparency = 0.68
	wheel.BorderSizePixel = 0
	wheel.ZIndex = 45
	wheel.Parent = VfxLayer
	local wc = Instance.new("UICorner")
	wc.CornerRadius = UDim.new(1, 0)
	wc.Parent = wheel
	local ws = Instance.new("UIStroke")
	ws.Color = Color3.fromRGB(56, 189, 248)
	ws.Thickness = intensity >= 2 and 5 or 3
	ws.Parent = wheel
	local wg = Instance.new("UIGradient")
	wg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(186, 230, 253)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(14, 165, 233)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(52, 211, 153)),
	})
	wg.Parent = wheel

	local maxWheel = (intensity >= 2) and 118 or 72
	local wTw = TweenService:Create(wheel, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(maxWheel, maxWheel),
		Rotation = 240,
		BackgroundTransparency = 1,
	})
	TweenService:Create(ws, TweenInfo.new(life), { Transparency = 1 }):Play()
	wTw:Play()
	wTw.Completed:Once(function() wheel:Destroy() end)

	-- Swirling Water-Dragon Droplet Ribbons
	local dropCount = (intensity >= 2) and 12 or 6
	for i = 1, dropCount do
		local ang = (math.pi * 2 * i) / dropCount
		local drop = Instance.new("Frame")
		drop.AnchorPoint = Vector2.new(0.5, 0.5)
		drop.Position = UDim2.fromOffset(targetPt.X + math.cos(ang) * 14, targetPt.Y + math.sin(ang) * 14)
		drop.Size = UDim2.fromOffset(9, 5)
		drop.Rotation = math.deg(ang) + 45
		drop.BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(52, 211, 153) or ((i % 2 == 0) and Color3.fromRGB(186, 230, 253) or Color3.fromRGB(14, 165, 233))
		drop.BorderSizePixel = 0
		drop.ZIndex = 46
		drop.Parent = VfxLayer
		local dc = Instance.new("UICorner")
		dc.CornerRadius = UDim.new(1, 0)
		dc.Parent = drop
		local swirlAng = ang + 1.15
		local rad = (intensity >= 2) and 68 or 42
		local dTw = TweenService:Create(drop, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(targetPt.X + math.cos(swirlAng) * rad, targetPt.Y + math.sin(swirlAng) * rad),
			BackgroundTransparency = 1,
		})
		dTw:Play()
		dTw.Completed:Once(function() drop:Destroy() end)
	end
end

local function spawnHeroArchetypeVfx(attacker: UnitVisual, targetPt: Vector2, intensity: number)
	if attacker.IsEnemy then return end
	local r = attacker.SpriteRow
	if attacker.HeroId == "FireDragonFighter" or r == 0 then
		spawnFlameDragonVfx(attacker, targetPt, intensity)
	elseif attacker.HeroId == "GoldenWarrior" or r == 1 then
		spawnGoldenWarriorVfx(attacker, targetPt, intensity)
	elseif attacker.HeroId == "BlackSwordsman" or r == 2 then
		spawnBlackSwordsmanVfx(attacker, targetPt, intensity)
	elseif attacker.HeroId == "GreenSparkHero" or r == 3 then
		spawnEmeraldWaterDragonVfx(attacker, targetPt, intensity)
	end
end

-- ==================== 5. NORMAL ATTACK (~0.45s) vs DRAMATIC ULTIMATE (1.15s) ====================

local function runArcDashBack(attacker: UnitVisual, dashBackTime: number)
	if not attacker.Container.Parent then return end
	attacker.Animator:SetState("DASH_BACK")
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
		local arcLift = math.sin(t * math.pi) * 12

		local xScale = startPos.X.Scale + (endPos.X.Scale - startPos.X.Scale) * ease
		local xOff = startPos.X.Offset + (endPos.X.Offset - startPos.X.Offset) * ease
		local yScale = startPos.Y.Scale + (endPos.Y.Scale - startPos.Y.Scale) * ease
		local yOff = startPos.Y.Offset + (endPos.Y.Offset - startPos.Y.Offset) * ease - arcLift
		attacker.Container.Position = UDim2.new(xScale, math.round(xOff), yScale, math.round(yOff))

		if t >= 1 then
			if conn then conn:Disconnect() end
			attacker.Container.Position = attacker.BasePos
			attacker.Container.ZIndex = attacker.BaseZIndex
			attacker.UnitScale.Scale = 1
			if attacker.Animator.State ~= "VICTORY" then
				attacker.Animator:SetState("IDLE")
			end
		end
	end)
end

-- NORMAL MELEE (Fast 0.45s): WINDUP (Col 1, 0.10s) -> DASH_IN (Col 4, 0.14s) -> STRIKE (Col 2, 0.14s) -> DASH_BACK (Col 0, 0.16s)
local function playNormalMeleeAttack(attacker: UnitVisual, target: UnitVisual, elementColor: Color3, onImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local windupTime = 0.10 / speedMult
	local dashInTime = 0.14 / speedMult
	local strikeTime = 0.14 / speedMult
	local dashBackTime = 0.16 / speedMult

	playWindupChargeRing(attacker, elementColor, windupTime, false)
	local pullDir = (attacker.Facing == "right") and -4 or 4
	local pullPos = UDim2.new(attacker.BasePos.X.Scale, attacker.BasePos.X.Offset + pullDir, attacker.BasePos.Y.Scale, attacker.BasePos.Y.Offset)
	TweenService:Create(attacker.Container, TweenInfo.new(windupTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pullPos }):Play()

	task.delay(windupTime, function()
		if not attacker.Container.Parent or not target.Container.Parent then
			if attacker.Container.Parent then
				attacker.Container.Position = attacker.BasePos
				attacker.Animator:SetState("IDLE")
			end
			onImpact()
			return
		end

		attacker.Animator:SetState("DASH_IN") -- Col 4 DASH!
		local targetPt = getSpriteCenterInArena(target)
		local bossClearance = (target.HitboxRadius >= 60) and 88 or 42
		local frontEdgeOffset = (attacker.Facing == "right") and -bossClearance or bossClearance
		local destUDim = arenaPointToContainerUDim2(attacker, Vector2.new(targetPt.X + frontEdgeOffset, targetPt.Y))

		local dashTw = TweenService:Create(attacker.Container, TweenInfo.new(dashInTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = destUDim })
		dashTw:Play()
		task.delay(dashInTime * 0.32, function() spawnDashAfterimage(attacker, elementColor, false) end)
		task.delay(dashInTime * 0.66, function() spawnDashAfterimage(attacker, elementColor, false) end)

		dashTw.Completed:Once(function()
			if not attacker.Container.Parent then return end
			attacker.Animator:SetState("STRIKE") -- Col 2 STRIKE!
			spawnDirectionalSlashArc(getMuzzleInArena(attacker), attacker.Facing, elementColor)
			if target.Container.Parent then
				local tCenter = getSpriteCenterInArena(target)
				spawnImpactBurst(tCenter, elementColor, false)
				spawnHeroArchetypeVfx(attacker, tCenter, 1)
			end
			onImpact()

			task.delay(strikeTime, function()
				runArcDashBack(attacker, dashBackTime)
			end)
		end)
	end)
end

-- NORMAL RANGED (Fast): WINDUP (Col 1, 0.12s) -> STRIKE (Col 2, 0.18s + กระสุนเล็กเร็ว + แรงดีด 6px) -> IDLE (Col 0)
local function playNormalRangedAttack(attacker: UnitVisual, target: UnitVisual, projectileStyle: string, elementColor: Color3, onImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local windupTime = 0.12 / speedMult
	local strikeTime = 0.18 / speedMult
	playWindupChargeRing(attacker, elementColor, windupTime, false)

	task.delay(windupTime, function()
		if not attacker.Container.Parent or not target.Container.Parent then
			onImpact()
			return
		end

		attacker.Animator:SetState("STRIKE") -- Col 2 STRIKE
		local recoilDir = (attacker.Facing == "right") and -6 or 6
		local recoilPos = UDim2.new(attacker.BasePos.X.Scale, attacker.BasePos.X.Offset + recoilDir, attacker.BasePos.Y.Scale, attacker.BasePos.Y.Offset)
		local rTw = TweenService:Create(attacker.Container, TweenInfo.new(0.05), { Position = recoilPos })
		rTw:Play()
		rTw.Completed:Once(function()
			if attacker.Container.Parent then
				TweenService:Create(attacker.Container, TweenInfo.new(0.10), { Position = attacker.BasePos }):Play()
			end
		end)

		task.delay(strikeTime, function()
			if attacker.Container.Parent and attacker.Animator.State == "STRIKE" then
				attacker.Animator:SetState("IDLE")
			end
		end)

		local fromPt = getMuzzleInArena(attacker)
		local targetCenter = getSpriteCenterInArena(target)
		local delta = targetCenter - fromPt
		local totalDist = delta.Magnitude
		local angleDeg = math.deg(math.atan2(delta.Y, delta.X))
		local travelDist = math.max(8, totalDist - (target.HitboxRadius + 8) * 0.5)
		local impactPt = fromPt + ((totalDist > 0.001) and delta.Unit or Vector2.new(1, 0)) * travelDist
		local travelTime = math.clamp(travelDist / (920 * speedMult), 0.05, 0.34)

		local proj = Instance.new("Frame")
		proj.AnchorPoint = Vector2.new(0.5, 0.5)
		proj.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
		proj.Rotation = angleDeg
		proj.BackgroundColor3 = elementColor
		proj.BorderSizePixel = 0
		proj.Size = (projectileStyle == "Arrow" or projectileStyle == "LightningBolt") and UDim2.fromOffset(22, 4) or UDim2.fromOffset(12, 12)
		proj.ZIndex = 42
		proj.Parent = VfxLayer
		if projectileStyle ~= "Arrow" and projectileStyle ~= "LightningBolt" then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 999)
			c.Parent = proj
		end
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Thickness = 2
		stroke.Parent = proj

		local travelTw = TweenService:Create(proj, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), {
			Position = UDim2.fromOffset(impactPt.X, impactPt.Y),
		})
		travelTw:Play()
		travelTw.Completed:Once(function()
			proj:Destroy()
			spawnImpactBurst(impactPt, elementColor, false)
			spawnHeroArchetypeVfx(attacker, impactPt, 1)
			onImpact()
		end)
	end)
end

-- ACTIVE SKILL (< UR: R / SR / SSR) — Fast 0.60s (NO Cut-in, NO Dim, NO Shake, 1.0x Scale)
local function playActiveSkillSequence(attacker: UnitVisual, primaryTarget: UnitVisual?, elementColor: Color3, onSkillImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local windupTime = 0.14 / speedMult
	local dashTime = (attacker.AttackType == "Melee") and (0.12 / speedMult) or 0
	local strikeTime = 0.22 / speedMult
	local followTime = 0.12 / speedMult

	-- ประกายชาร์จสั้นๆ (ไม่สร้างวงเวทหมุนและไม่มืดจอ)
	playWindupChargeRing(attacker, elementColor, windupTime, false)

	local function executeCompactStrike()
		if not attacker.Container.Parent then
			onSkillImpact()
			return
		end
		attacker.Animator:SetState("STRIKE")
		if attacker.AttackType == "Melee" then
			local strikePt = (primaryTarget and primaryTarget.Container.Parent)
				and getSpriteCenterInArena(primaryTarget)
				or getMuzzleInArena(attacker)
			spawnDirectionalSlashArc(getMuzzleInArena(attacker), attacker.Facing, elementColor)
			spawnDirectionalSlashArc(getMuzzleInArena(attacker) + Vector2.new(10, -4), attacker.Facing, Color3.fromRGB(255, 255, 255))
			spawnHeroArchetypeVfx(attacker, strikePt, 2)
			onSkillImpact()
		else
			local fromPt = getMuzzleInArena(attacker)
			local toPt = (primaryTarget and primaryTarget.Container.Parent)
				and getSpriteCenterInArena(primaryTarget)
				or (fromPt + Vector2.new(260, 0))
			spawnHeroArchetypeVfx(attacker, toPt, 2)
			local orb = Instance.new("Frame")
			orb.AnchorPoint = Vector2.new(0.5, 0.5)
			orb.Position = UDim2.fromOffset(fromPt.X, fromPt.Y)
			orb.Size = UDim2.fromOffset(22, 22)
			orb.BackgroundColor3 = elementColor
			orb.BorderSizePixel = 0
			orb.ZIndex = 44
			orb.Parent = VfxLayer
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 999)
			c.Parent = orb
			local st = Instance.new("UIStroke")
			st.Color = Color3.fromRGB(255, 255, 255)
			st.Thickness = 2
			st.Parent = orb
			local tw = TweenService:Create(orb, TweenInfo.new(0.16 / speedMult, Enum.EasingStyle.Linear), {
				Position = UDim2.fromOffset(toPt.X, toPt.Y),
			})
			tw:Play()
			tw.Completed:Once(function()
				orb:Destroy()
				onSkillImpact()
			end)
		end

		task.delay(strikeTime, function()
			if not attacker.Container.Parent then return end
			attacker.Animator:SetState("FOLLOW_THROUGH")
			task.delay(followTime, function()
				if not attacker.Container.Parent then return end
				if attacker.AttackType == "Melee" then
					runArcDashBack(attacker, 0.15 / speedMult)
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

	task.delay(windupTime, function()
		if not attacker.Container.Parent then
			onSkillImpact()
			return
		end
		if attacker.AttackType == "Melee" and primaryTarget and primaryTarget.Container.Parent then
			attacker.Animator:SetState("DASH_IN")
			local targetPt = getSpriteCenterInArena(primaryTarget)
			local bossClearance = (primaryTarget.HitboxRadius >= 60) and 88 or 42
			local destUDim = arenaPointToContainerUDim2(attacker, Vector2.new(targetPt.X - bossClearance, targetPt.Y))
			local dashTw = TweenService:Create(attacker.Container, TweenInfo.new(dashTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = destUDim })
			dashTw:Play()
			task.delay(dashTime * 0.45, function() spawnDashAfterimage(attacker, elementColor, false) end)
			dashTw.Completed:Once(executeCompactStrike)
		else
			executeCompactStrike()
		end
	end)
end

-- DRAMATIC 1.30s UR TRUE ULTIMATE SEQUENCE (UR ONLY: Dim rgba(5,5,18,0.58) + Magic Circle -> Melee Col 4 Dash -> 1.25x Col 2 STRIKE + 5 Signature VFX -> Col 3 FOLLOW_THROUGH -> Home IDLE)
local function playDramaticUltimate(attacker: UnitVisual, vfxType: string, elementColor: Color3, onAllEnemiesImpact: () -> ())
	local speedMult = math.max(1, currentSpeed)
	local windupTime = 0.42 / speedMult
	local dashTime = (attacker.AttackType == "Melee") and (0.15 / speedMult) or 0
	local strikeTime = 0.40 / speedMult
	local followTime = 0.33 / speedMult
	local totalDimTime = windupTime + dashTime + strikeTime + followTime

	-- 1) ม่านมืดสนามรบ rgba(5, 5, 18, 0.58) -> Transparency 0.42
	TweenService:Create(UltDimBackdrop, TweenInfo.new(0.10), { BackgroundTransparency = 0.42 }):Play()
	task.delay(totalDimTime, function()
		TweenService:Create(UltDimBackdrop, TweenInfo.new(0.20), { BackgroundTransparency = 1 }):Play()
	end)

	attacker.Container.ZIndex = 34
	playWindupChargeRing(attacker, elementColor, windupTime, true)

	local function executeStrikeAndFollowThrough()
		if not attacker.Container.Parent then
			onAllEnemiesImpact()
			return
		end

		-- 3) STRIKE (Col 2, 0.40s) + ขยายขนาดผู้ร่าย 1.25x + เอฟเฟกต์ซิกเนเจอร์ UR เต็มฝั่งศัตรู
		attacker.Animator:SetState("STRIKE")
		TweenService:Create(attacker.UnitScale, TweenInfo.new(0.08, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.25 }):Play()
		spawnMassiveUltimateVfx(attacker, vfxType, elementColor, strikeTime + followTime)
		onAllEnemiesImpact()

		-- 4) FOLLOW_THROUGH (Col 3, 0.33s) พร้อมควันและสะเก็ดไฟก่อนคืนสู่จุดยืนเดิม
		task.delay(strikeTime, function()
			if not attacker.Container.Parent then return end
			attacker.Animator:SetState("FOLLOW_THROUGH")
			TweenService:Create(attacker.UnitScale, TweenInfo.new(followTime), { Scale = 1.0 }):Play()
			spawnFollowThroughSmoke(getMuzzleInArena(attacker), elementColor)

			task.delay(followTime, function()
				if not attacker.Container.Parent then return end
				if attacker.AttackType == "Melee" then
					runArcDashBack(attacker, 0.16 / speedMult)
				else
					attacker.Container.Position = attacker.BasePos
					attacker.Container.ZIndex = attacker.BaseZIndex
					attacker.UnitScale.Scale = 1
					if attacker.Animator.State ~= "VICTORY" then
						attacker.Animator:SetState("IDLE")
					end
				end
			end)
		end)
	end

	task.delay(windupTime, function()
		if not attacker.Container.Parent then
			onAllEnemiesImpact()
			return
		end

		if attacker.AttackType == "Melee" then
			-- 2) Melee พุ่งไปหน้าสนามด้วย Col 4 (DASH, 0.15s) พร้อมเงาติดตาธาตุเรืองแสง 4 เงา
			attacker.Animator:SetState("DASH_IN")
			local arenaSize = BattleArena.AbsoluteSize
			local stageCenter = Vector2.new(arenaSize.X * 0.52, arenaSize.Y * 0.64)
			local stageUDim = arenaPointToContainerUDim2(attacker, stageCenter)
			local dashTw = TweenService:Create(attacker.Container, TweenInfo.new(dashTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = stageUDim })
			dashTw:Play()
			for i = 1, 4 do
				task.delay(dashTime * (i * 0.2), function()
					spawnDashAfterimage(attacker, elementColor, true)
				end)
			end
			dashTw.Completed:Once(executeStrikeAndFollowThrough)
		else
			executeStrikeAndFollowThrough()
		end
	end)
end

local function spawnDamagePopup(visual: UnitVisual, damage: number, isCrit: boolean, elementNote: string?, skillLabel: string?)
	if visual.IsEnemy then
		incrementCombo(isCrit)
	end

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
	local topTag = enSkill and (enSkill .. "\n") or ""
	local prefix = isCrit and "CRIT! -" or "-"
	local suffix = enNote and ("\n" .. enNote) or ""
	popup.Text = topTag .. prefix .. tostring(damage) .. suffix
	popup.TextSize = isCrit and 24 or (enSkill and 20 or 17)
	popup.TextColor3 = isCrit
		and Color3.fromRGB(255, 255, 255)
		or (enSkill and Color3.fromRGB(125, 211, 252) or Color3.fromRGB(248, 250, 252))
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

-- Left-side Dramatic Cut-In (1.30s, UR True Ultimate Only) synced with UIBuilder.LeftSkillCutIn
local LeftSkillCutIn = BattleArena:WaitForChild("LeftSkillCutIn") :: Frame
local activeCutInToken = 0

local function playLeftSkillCutIn(heroId: string, heroName: string, skillName: string, element: HeroConfig.ElementType)
	local elemInfo = HeroConfig.ElementInfo[element] or HeroConfig.ElementInfo.Fire
	local heroDef = HeroConfig.GetHero(heroId)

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

	if stroke then stroke.Color = elemInfo.Color end
	if grad then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, elemInfo.Color:Lerp(Color3.fromRGB(10, 13, 24), 0.65)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 16, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 9, 18)),
		})
	end
	if aura then
		aura.BackgroundColor3 = elemInfo.Color
		local auraStroke = aura:FindFirstChild("AuraStroke") :: UIStroke?
		if auraStroke then auraStroke.Color = elemInfo.Color end
	end
	if speedLines then
		for _, child in ipairs(speedLines:GetChildren()) do
			if child:IsA("Frame") then
				child.BackgroundColor3 = elemInfo.Color
				child.Position = UDim2.new(-0.35, 0, child.Position.Y.Scale, 0)
				TweenService:Create(child, TweenInfo.new(0.35, Enum.EasingStyle.Linear), {
					Position = UDim2.new(0.35, 0, child.Position.Y.Scale, 0),
				}):Play()
			end
		end
	end
	if portrait and heroDef then
		SpriteAnimator.ApplyPortrait(portrait, heroDef.Id, SpriteConfig.Columns.STRIKE, "right")
		if heroDef.Id == "GreenSparkHero" then
			portrait.Image = SpriteConfig.MasterSheetId or ""
			portrait.ImageRectOffset = Vector2.new(SpriteConfig.Columns.STRIKE * 256, 768)
			portrait.ImageRectSize = Vector2.new(256, 256)
		end
	end
	if heroTag then
		heroTag.Text = string.format("%s %s", elemInfo.Symbol, translateUnitName(heroId, heroName))
	end
	if skillTag then
		skillTag.TextColor3 = elemInfo.Color
	end
	if skillLbl then
		skillLbl.Text = HERO_ULT_EN[heroId] or translateSkillLabel(skillName) or "ULTIMATE"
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
			if activeCutInToken == myToken then
				LeftSkillCutIn.Visible = false
			end
		end)
	end)
end

-- ==================== 6. COMBAT ENGINE EVENT LISTENER (100% IMPACT SYNC) ====================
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
					if target.Container and target.Container.Parent then
						target.Container.Visible = false
					end
				end)
			end
		end

		if attacker and target then
			if evt.AttackType == "Ranged" then
				playNormalRangedAttack(attacker, target, evt.ProjectileStyle or "EnergyOrb", elemColor, applyTargetHit)
			else
				playNormalMeleeAttack(attacker, target, elemColor, applyTargetHit)
			end
		else
			applyTargetHit()
		end
	elseif evt.Type == "ActiveSkill" then
		-- Case A (< UR: R / SR / SSR) — Fast 0.60s Active Skill (NO Cut-in, NO Dim, NO Shake)
		local attacker = UnitVisuals[evt.AttackerId]
		local elemColor = (HeroConfig.ElementInfo[evt.Element] and HeroConfig.ElementInfo[evt.Element].Color) or Color3.fromRGB(56, 189, 248)
		local primaryTarget = (evt.Hits and evt.Hits[1]) and UnitVisuals[evt.Hits[1].TargetId] or nil

		local function applySkillHits()
			for _, hit in ipairs(evt.Hits or {}) do
				local target = UnitVisuals[hit.TargetId]
				if target and target.Container.Parent then
					playHitReaction(target)
					spawnImpactBurst(getSpriteCenterInArena(target), elemColor, false)
					spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, hit.SkillLabel or "SKILL!")
					local ratio = math.clamp(hit.RemainingHP / math.max(1, hit.MaxHP), 0, 1)
					TweenService:Create(target.HPFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
					if hit.RemainingHP <= 0 then
						task.delay(0.14, function()
							if target.Container and target.Container.Parent then
								target.Container.Visible = false
							end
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
		-- Case B (UR ONLY) — Dramatic 1.30s True Ultimate + Left Cut-in + Dim + Shake + Signature VFX
		local attacker = UnitVisuals[evt.AttackerId]
		local elemColor = (HeroConfig.ElementInfo[evt.Element] and HeroConfig.ElementInfo[evt.Element].Color) or Color3.fromRGB(244, 63, 94)
		local vfxType = evt.UltimateVfx or "ShadowMonarchSlash"

		playLeftSkillCutIn(evt.HeroId or "", evt.HeroNameThai or "UR Hero", evt.UltimateNameThai or "ULTIMATE!", evt.Element or "Dark")

		local function applyAllUltimateHits()
			playScreenShake(11, 0.36)
			for _, hit in ipairs(evt.Hits or {}) do
				local target = UnitVisuals[hit.TargetId]
				if target and target.Container.Parent then
					playHitReaction(target)
					local tCenter = getSpriteCenterInArena(target)
					spawnImpactBurst(tCenter, elemColor, true)
					if attacker then
						spawnHeroArchetypeVfx(attacker, tCenter, 3)
					end
					spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, "ULTIMATE!")
					local ratio = math.clamp(hit.RemainingHP / math.max(1, hit.MaxHP), 0, 1)
					TweenService:Create(target.HPFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
					if hit.RemainingHP <= 0 then
						task.delay(0.16, function()
							if target.Container and target.Container.Parent then
								target.Container.Visible = false
							end
						end)
					end
				end
			end
		end

		if attacker then
			playDramaticUltimate(attacker, vfxType, elemColor, applyAllUltimateHits)
		else
			task.delay(0.42, applyAllUltimateHits)
		end
	elseif evt.Type == "BossSkill" or evt.Type == "BossUltimate" then
		local bossVis = UnitVisuals[evt.AttackerId]
		local elem = evt.Element or "Fire"
		local bossDef = BossConfig.Bosses[elem] or BossConfig.Bosses.Fire
		local isCalamity = (evt.Type == "BossUltimate")

		if bossVis and bossVis.Container.Parent then
			bossVis.Animator:SetState("WINDUP")
			playWindupChargeRing(bossVis, bossDef.AccentColor, isCalamity and 0.42 or 0.24, isCalamity)
			task.delay(isCalamity and 0.42 or 0.24, function()
				if not bossVis.Container.Parent then return end
				bossVis.Animator:SetState("STRIKE")
				if isCalamity then
					playScreenShake(12, 0.42)
					local waveFx = Instance.new("Frame")
					waveFx.AnchorPoint = Vector2.new(0.5, 0.5)
					waveFx.Position = UDim2.fromScale(0.35, 0.54)
					waveFx.Size = UDim2.fromOffset(48, 48)
					waveFx.BackgroundColor3 = bossDef.AccentColor
					waveFx.BackgroundTransparency = 0.25
					waveFx.BorderSizePixel = 0
					waveFx.ZIndex = 46
					waveFx.Parent = VfxLayer
					local wc = Instance.new("UICorner")
					wc.CornerRadius = UDim.new(1, 0)
					wc.Parent = waveFx
					TweenService:Create(waveFx, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = UDim2.fromOffset(520, 320),
						BackgroundTransparency = 1,
					}):Play()
					task.delay(0.68, function() if waveFx.Parent then waveFx:Destroy() end end)
				end

				for _, hit in ipairs(evt.Hits or {}) do
					local target = UnitVisuals[hit.TargetId]
					if target and target.Container.Parent then
						playHitReaction(target)
						spawnImpactBurst(getSpriteCenterInArena(target), bossDef.AccentColor, isCalamity)
						spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, isCalamity and "CALAMITY!" or nil)
						local ratio = math.clamp(hit.RemainingHP / math.max(1, hit.MaxHP), 0, 1)
						TweenService:Create(target.HPFill, TweenInfo.new(0.12), { Size = UDim2.fromScale(ratio, 1) }):Play()
					end
				end

				task.delay(isCalamity and 0.42 or 0.28, function()
					if not bossVis.Container.Parent then return end
					bossVis.Animator:SetState("FOLLOW_THROUGH")
					task.delay(0.24, function()
						if bossVis.Container.Parent then
							bossVis.Animator:SetState("IDLE")
						end
					end)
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
			local targetX = 0.52 + math.random() * 0.36
			local targetY = 0.30 + math.random() * 0.48
			TweenService:Create(orb, TweenInfo.new(0.85, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
				Position = UDim2.fromScale(targetX, targetY),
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

-- Anti-Freeze Watchdog + Smooth Parallax & SpriteAnimator Loop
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
		-- Anti-Freeze Watchdog: reset unit cleanly to IDLE if stuck for > 2.4s
		if visual.Animator.BusyElapsed >= 2.4 then
			visual.Container.Position = visual.BasePos
			visual.Container.ZIndex = visual.BaseZIndex
			visual.UnitScale.Scale = 1
			visual.Animator:SetState("IDLE")
		end
	end
end)

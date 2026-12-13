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

local BATTLE_BG_ID = SpriteConfig.Background or "rbxassetid://102474304732796"
local HP_BARS_SHEET_ID = "rbxassetid://89726692021090"
local cachedHpSheetSize: Vector2? = nil

local function setHpBarSliceRect(img: ImageLabel, isAlly: boolean, texSize: Vector2)
	local w = math.max(1, math.floor(texSize.X))
	local h = math.max(2, math.floor(texSize.Y))
	local halfH = math.floor(h * 0.5)
	if isAlly then
		-- Top Half: Blue Ally/Hero HP Bar frame with left diamond emblem
		img.ImageRectOffset = Vector2.new(0, 0)
		img.ImageRectSize = Vector2.new(w, halfH)
	else
		-- Bottom Half: Red Enemy/Boss HP Bar frame with right diamond emblem
		img.ImageRectOffset = Vector2.new(0, halfH)
		img.ImageRectSize = Vector2.new(w, h - halfH)
	end
end

local function applyHpBarFrameSprite(img: ImageLabel, isAlly: boolean)
	img.Image = HP_BARS_SHEET_ID
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ScaleType = Enum.ScaleType.Stretch
	img.ResampleMode = Enum.ResamplerMode.Default

	setHpBarSliceRect(img, isAlly, cachedHpSheetSize or Vector2.new(1024, 512))

	local okCur, curSz = pcall(function()
		return (img :: any).ContentSize
	end)
	if okCur and typeof(curSz) == "Vector2" and curSz.X > 0 and curSz.Y > 0 then
		cachedHpSheetSize = curSz
		setHpBarSliceRect(img, isAlly, curSz)
		return
	end

	pcall(function()
		local conn: RBXScriptConnection? = nil
		conn = img:GetPropertyChangedSignal("ContentSize"):Connect(function()
			local sz = (img :: any).ContentSize
			if typeof(sz) == "Vector2" and sz.X > 0 and sz.Y > 0 then
				cachedHpSheetSize = sz
				if img.Parent then
					setHpBarSliceRect(img, isAlly, sz)
				end
				if conn then
					conn:Disconnect()
					conn = nil
				end
			end
		end)
	end)
end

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
	-- 6 Legacy Custom-Sprite Heroes
	Rimuru = "Lord Slime",
	Gohan = "Half-Saiyan Prodigy",
	Ichigo = "Substitute Shinigami",
	SungJinWoo = "Shadow Monarch",
	Shizue = "Conqueror of Flames",
	Kenpachi = "Battle Demon",

	-- 16 New Roster Heroes (4x5 Sheets)
	Sazuke = "Sazuke",
	Tanjiri = "Tanjiri",
	Zenitso = "Zenitso",
	Goju = "Goju",
	Makimi = "Makimi",
	Megumim = "Megumim",
	Ayanokoju = "Ayanokoju",
	Kaneko = "Kaneko",
	Narito = "Narito",
	Goko = "Goko",
	Kenpach = "Kenpach",
	Goni = "Goni",
	Ichigu = "Ichigu",
	Cido = "Cido",
	Frierem = "Frierem",
	Himmek = "Himmek",

	-- Legacy ID Aliases
	SlimeMonarch = "Lord Slime",
	GreenSparkHero = "Lord Slime",
	GoldenWarrior = "Half-Saiyan Prodigy",
	ShadowAvenger = "Half-Saiyan Prodigy",
	GodspeedAssassin = "Half-Saiyan Prodigy",
	BlackSwordsman = "Substitute Shinigami",
	OneEyedGhoul = "Substitute Shinigami",
	ShadowMonarch = "Shadow Monarch",
	FireDragonFighter = "Conqueror of Flames",
	FlameDragonFighter = "Conqueror of Flames",
	StrawHatFighter = "Conqueror of Flames",
	FlameHashira = "Conqueror of Flames",
	BlindfoldedSorcerer = "Battle Demon",
	ChainsawDevil = "Battle Demon",
	ThreeBladeSwordsman = "Battle Demon",
	AntiMagicKnight = "Battle Demon",
}

local PROFILE_ULT_EN: { [string]: string } = {
	Rimuru = "Tempest Water Vortex",
	Gohan = "Beast Golden Kamehameha",
	Ichigo = "Getsuga Tensho",
	SungJinWoo = "Monarch's Shadow Fang",
	Shizue = "Crimson Flame Vortex",
	Kenpachi = "Nozarashi: Earth Splitter",
	-- 16 New Roster Heroes
	Sazuke = "Indra's Arrow",
	Tanjiri = "Hinokami Water Dragon",
	Zenitso = "Thunderclap and Flash: Godspeed",
	Goju = "Hollow Purple: Infinite Void",
	Makimi = "Dominion Chains of Control",
	Megumim = "Crimson Explosion!",
	Ayanokoju = "White Room Checkmate",
	Kaneko = "Crimson Centipede Kagune",
	Narito = "Six Paths Rasenshuriken",
	Goko = "Ultra Kamehameha",
	Kenpach = "Nozarashi: Demon Cleaver",
	Goni = "Jajanken: Paper & Rock",
	Ichigu = "Final Getsuga Tensho",
	Cido = "I Am Atomic: Violet Shot",
	Frierem = "Zoltraak: Starfall Judgment",
	Himmek = "Hero's Radiant Slash",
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
	if heroId and heroId ~= "" then
		return heroId
	end
	if rawName and UNIT_NAME_EN[rawName] then
		return UNIT_NAME_EN[rawName]
	end
	if rawName and string.find(rawName, "[\224-\239]") then
		return "Shadow Fiend"
	end
	return rawName or "Unit"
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

	local BattleBgArt = Instance.new("ImageLabel")
	BattleBgArt.Name = "MoonlitCastleBG"
	BattleBgArt.Size = UDim2.fromScale(1, 1)
	BattleBgArt.BackgroundTransparency = 1
	BattleBgArt.BorderSizePixel = 0
	BattleBgArt.Image = BATTLE_BG_ID
	BattleBgArt.ScaleType = Enum.ScaleType.Crop
	BattleBgArt.ResampleMode = Enum.ResamplerMode.Default
	BattleBgArt.ZIndex = 1
	BattleBgArt.Parent = ParallaxLayer

	local BgGradientOverlay = Instance.new("Frame")
	BgGradientOverlay.Name = "BgAtmosphereShade"
	BgGradientOverlay.Size = UDim2.fromScale(1, 1)
	BgGradientOverlay.BackgroundColor3 = Color3.fromRGB(6, 9, 18)
	BgGradientOverlay.BackgroundTransparency = 0.62
	BgGradientOverlay.BorderSizePixel = 0
	BgGradientOverlay.ZIndex = 2
	BgGradientOverlay.Parent = ParallaxLayer
	local shadeGrad = Instance.new("UIGradient")
	shadeGrad.Rotation = 90
	shadeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.72),
		NumberSequenceKeypoint.new(0.55, 0.78),
		NumberSequenceKeypoint.new(1, 0.35),
	})
	shadeGrad.Parent = BgGradientOverlay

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
	SpriteKey: string?,
	Element: string,
	AttackType: string,
	SkillAttackType: string?,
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
		local col = (state == "ATTACK" or state == "STRIKE") and 2
			or (state == "CHARGE" or state == "WINDUP") and 1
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
		return Vector2.new(side == "Enemy" and sz.X * 0.72 or sz.X * 0.30, sz.Y * 0.65)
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
	img.ResampleMode = Enum.ResamplerMode.Default
	img.ZIndex = 38
	img.Parent = VfxLayer
	trackVfxSprite(img)

	local elemCol = ELEMENT_COLORS[attacker.Element] or info.AccentColor
	local heroKey = attacker.HeroId or profile
	if isUltimate then
		if heroKey == "Gohan" or heroKey == "Goko" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(250, 204, 21), Color3.fromRGB(254, 249, 195), 30, 0.38)
			triggerScreenShake(11, 0.32)
		elseif heroKey == "SungJinWoo" or heroKey == "Makimi" then
			spawnLightningBolt(fromPos, targetPos, Color3.fromRGB(147, 51, 234), 0.28)
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(126, 34, 206), Color3.fromRGB(233, 213, 255), 22, 0.32)
			triggerScreenShake(11, 0.30)
		elseif heroKey == "Goju" then
			spawnLightningBolt(fromPos, targetPos, Color3.fromRGB(168, 85, 247), 0.30)
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(192, 132, 252), Color3.fromRGB(255, 255, 255), 32, 0.38)
			triggerScreenShake(13, 0.34)
		elseif heroKey == "Narito" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(52, 211, 153), Color3.fromRGB(236, 253, 245), 28, 0.36)
			triggerScreenShake(11, 0.30)
		elseif heroKey == "Frierem" or heroKey == "Rimuru" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(56, 189, 248), Color3.fromRGB(224, 242, 254), 26, 0.34)
			triggerScreenShake(10, 0.30)
		elseif heroKey == "Ichigo" or heroKey == "Ichigu" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(220, 38, 38), Color3.fromRGB(30, 12, 36), 22, 0.28)
			spawnLightningBolt(fromPos, targetPos, Color3.fromRGB(168, 85, 247), 0.26)
			triggerScreenShake(9, 0.26)
		elseif heroKey == "Shizue" or heroKey == "Megumim" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(239, 68, 68), Color3.fromRGB(254, 215, 170), 28, 0.36)
			triggerScreenShake(11, 0.30)
		elseif heroKey == "Kenpachi" or heroKey == "Kenpach" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(245, 158, 11), Color3.fromRGB(254, 240, 138), 32, 0.34)
			triggerScreenShake(13, 0.34)
		else
			spawnEnergyBeam(fromPos, targetPos, elemCol, Color3.fromRGB(255, 255, 255), 24, 0.32)
			triggerScreenShake(10, 0.28)
		end
	else
		if heroKey == "Gohan" or heroKey == "Zenitso" or heroKey == "Himmek" then
			spawnLightningBolt(fromPos, targetPos, Color3.fromRGB(250, 204, 21), 0.24)
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(250, 204, 21), Color3.fromRGB(254, 249, 195), 20, 0.28)
		elseif heroKey == "Shizue" or heroKey == "Megumim" then
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(249, 115, 22), Color3.fromRGB(254, 215, 170), 22, 0.30)
		elseif heroKey == "Ichigo" or heroKey == "Ichigu" or heroKey == "Sazuke" or heroKey == "Cido" then
			spawnLightningBolt(fromPos, targetPos, Color3.fromRGB(168, 85, 247), 0.24)
			spawnEnergyBeam(fromPos, targetPos, Color3.fromRGB(147, 51, 234), Color3.fromRGB(233, 213, 255), 18, 0.26)
		elseif (attacker.SkillAttackType or attacker.AttackType) == "Ranged" then
			spawnEnergyBeam(fromPos, targetPos, elemCol, Color3.fromRGB(255, 255, 255), 18, 0.26)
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
		local spriteKey = attacker.SpriteKey or attacker.HeroId
		if spriteKey and SpriteAnimator.ApplyPortrait then
			SpriteAnimator.ApplyPortrait(port, spriteKey, SpriteConfig.Columns.ULTIMATE, "right")
		elseif attacker.HeroId then
			SpriteConfig.ApplyHeroFrame(port, attacker.HeroId, SpriteConfig.Columns.ULTIMATE, "right")
		else
			SpriteConfig.ApplyToImageLabel(port, attacker.SpriteRow, SpriteConfig.Columns.ULTIMATE, "right", attacker.SpriteSheet)
		end
		if not (SpriteConfig.GetMultiSheetConfig and spriteKey and SpriteConfig.GetMultiSheetConfig(spriteKey)) then
			port.ResampleMode = Enum.ResamplerMode.Default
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
		skillLbl.Text = localizeSkillName(skillName, attacker.HeroId or info.Profile)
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
	Vector2.new(0.24, 0.57),
	Vector2.new(0.37, 0.59),
	Vector2.new(0.22, 0.72),
	Vector2.new(0.36, 0.74),
}

local ENEMY_POSITIONS: { Vector2 } = {
	Vector2.new(0.61, 0.57),
	Vector2.new(0.78, 0.56),
	Vector2.new(0.63, 0.72),
	Vector2.new(0.80, 0.71),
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
	local spriteKey: string? = (side == "Hero") and (unitData.SpriteKey or heroId) or nil
	local facing: FacingDirection = (side == "Enemy") and "left" or "right"

	local spriteInfo = SpriteConfig.GetHeroSpriteInfo(
		spriteKey or heroId,
		unitData.SpriteRow or ((slot - 1) % SpriteConfig.TotalRows),
		unitData.SpriteSheet or ((side == "Enemy" and (slot % 2 == 0)) and SpriteConfig.CharacterSheets.Sheet2 or SpriteConfig.CharacterSheets.Sheet1)
	)

	local spriteSizeX = isRaidBoss and 240 or (isBoss and 152 or (side == "Hero" and 126 or 118))
	local spriteSizeY = isRaidBoss and 204 or (isBoss and 128 or (side == "Hero" and 106 or 100))
	local holderWidth = spriteSizeX + 12
	local holderHeight = spriteSizeY + 28

	local homePos: UDim2
	if isRaidBoss then
		homePos = UDim2.fromScale(0.74, 0.77)
	elseif side == "Hero" then
		local p = HERO_POSITIONS[slot] or HERO_POSITIONS[1]
		homePos = UDim2.fromScale(p.X, p.Y)
	else
		local p = (totalCount == 1) and Vector2.new(0.71, 0.65) or (ENEMY_POSITIONS[slot] or ENEMY_POSITIONS[1])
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
	sprite.ResampleMode = Enum.ResamplerMode.Default
	sprite.ZIndex = 8
	sprite.Parent = holder

	local baseTint = Color3.fromRGB(255, 255, 255)
	if side == "Enemy" and not hasBossSheet then
		baseTint = isBoss and Color3.fromRGB(255, 198, 212) or Color3.fromRGB(230, 216, 255)
	end
	sprite.ImageColor3 = baseTint

	local isAlly = (side == "Hero")
	local hpBarW = isBoss and 132 or 104
	local hpBarH = isBoss and 22 or 18

	-- Unit HP Bar Container anchored directly to the unit's container just above the character's head
	local hpBarContainer = Instance.new("Frame")
	hpBarContainer.Name = "UnitHPBar"
	hpBarContainer.AnchorPoint = Vector2.new(0.5, 1)
	hpBarContainer.Position = UDim2.new(0.5, 0, 0, 13)
	hpBarContainer.Size = UDim2.fromOffset(hpBarW, hpBarH)
	hpBarContainer.BackgroundTransparency = 1
	hpBarContainer.BorderSizePixel = 0
	hpBarContainer.Visible = not isRaidBoss
	hpBarContainer.ZIndex = 12
	hpBarContainer.Parent = holder

	-- Strictly inset inside the hollow track so the fill never leaks outside diamond emblems or angled tips
	local trackPos = isAlly and UDim2.fromScale(0.14, 0.28) or UDim2.fromScale(0.11, 0.28)
	local trackSize = UDim2.fromScale(0.75, 0.44)

	-- Dark backing behind fill bar (ZIndex = 2)
	local hpBg = Instance.new("Frame")
	hpBg.Name = "HPBacking"
	hpBg.Position = trackPos
	hpBg.Size = trackSize
	hpBg.BackgroundColor3 = isAlly and Color3.fromRGB(10, 14, 24) or Color3.fromRGB(18, 10, 16)
	hpBg.BackgroundTransparency = 0.08
	hpBg.BorderSizePixel = 0
	hpBg.ZIndex = 2
	hpBg.Parent = hpBarContainer
	addCorner(hpBg, 3)

	-- Clipped dynamic fill track (ZIndex = 3)
	local hpFillClip = Instance.new("Frame")
	hpFillClip.Name = "HPFillClip"
	hpFillClip.Position = trackPos
	hpFillClip.Size = trackSize
	hpFillClip.BackgroundTransparency = 1
	hpFillClip.BorderSizePixel = 0
	hpFillClip.ClipsDescendants = true
	hpFillClip.ZIndex = 3
	hpFillClip.Parent = hpBarContainer
	addCorner(hpFillClip, 3)

	local hpFill = Instance.new("Frame")
	hpFill.Name = "HPFill"
	hpFill.Position = UDim2.fromScale(0, 0)
	hpFill.Size = UDim2.fromScale(math.clamp((unitData.HP or 1) / math.max(1, unitData.MaxHP or 1), 0, 1), 1)
	hpFill.BackgroundColor3 = isAlly and Color3.fromRGB(34, 211, 153)
		or (isBoss and Color3.fromRGB(245, 158, 11) or Color3.fromRGB(239, 68, 68))
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 3
	hpFill.Parent = hpFillClip
	addCorner(hpFill, 3)

	local hpFillGrad = Instance.new("UIGradient")
	hpFillGrad.Color = isAlly
		and ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 197, 94)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
		})
		or ColorSequence.new({
			ColorSequenceKeypoint.new(0, isBoss and Color3.fromRGB(234, 88, 12) or Color3.fromRGB(220, 38, 38)),
			ColorSequenceKeypoint.new(1, isBoss and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(248, 113, 113)),
		})
	hpFillGrad.Parent = hpFill

	-- Sliced HP bar metallic frame overlay (ZIndex = 5; Top Half = Ally Blue, Bottom Half = Enemy Red)
	local hpFrameImg = Instance.new("ImageLabel")
	hpFrameImg.Name = "HPBarFrameArt"
	hpFrameImg.Position = UDim2.fromScale(0, 0)
	hpFrameImg.Size = UDim2.fromScale(1, 1)
	hpFrameImg.ZIndex = 5
	applyHpBarFrameSprite(hpFrameImg, isAlly)
	hpFrameImg.Parent = hpBarContainer

	-- Unit NameLabel anchored directly above the HP bar as a child of the unit container
	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "UnitNameLabel"
	nameLbl.AnchorPoint = Vector2.new(0.5, 1)
	nameLbl.Position = UDim2.new(0.5, 0, 0, 13 - hpBarH - 2)
	nameLbl.Size = UDim2.fromOffset(hpBarW + 24, 14)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = localizeUnitName(heroId, unitData.NameThai)
	nameLbl.TextColor3 = isAlly and Color3.fromRGB(241, 245, 249)
		or (isBoss and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(252, 165, 165))
	nameLbl.Font = FONTS.Heading
	nameLbl.TextSize = isBoss and 12 or 10
	nameLbl.TextScaled = true
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.Visible = not isRaidBoss
	nameLbl.ZIndex = 13
	nameLbl.Parent = holder
	local nameStroke = Instance.new("UIStroke")
	nameStroke.Color = Color3.fromRGB(6, 8, 16)
	nameStroke.Thickness = 1.6
	nameStroke.Transparency = 0.12
	nameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	nameStroke.Parent = nameLbl
	local ntc = Instance.new("UITextSizeConstraint")
	ntc.MinTextSize = 8
	ntc.MaxTextSize = isBoss and 12 or 10
	ntc.Parent = nameLbl

	local animator: SpriteAnimatorType? = nil
	if isRaidBoss and hasBossSheet and raidElem and BossConfig.ApplyBossFrame then
		BossConfig.ApplyBossFrame(sprite, raidElem, 0, facing)
	else
		animator = SpriteAnimator.new(sprite, spriteInfo.Row, facing, spriteInfo.CharacterSheet, spriteKey)
	end

	local unit: UnitVisual = {
		Id = unitId,
		Side = side,
		Facing = facing,
		HeroId = heroId,
		SpriteKey = spriteKey,
		Element = unitData.Element or "Fire",
		AttackType = unitData.AttackType or "Melee",
		SkillAttackType = unitData.SkillAttackType or unitData.AttackType or "Melee",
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

local function getUnitMultiSheet(unit: UnitVisual): SpriteConfig.MultiSheetConfig?
	if not SpriteConfig.GetMultiSheetConfig then return nil end
	return SpriteConfig.GetMultiSheetConfig(unit.SpriteKey or unit.HeroId)
end

-- ฟังก์ชันช่วยสลับรูปและเลือกแถว (row = 1 คือบน, row = 2 คือล่าง)
local function setSprite(imageLabel: ImageLabel, assetId: string, row: number, cellSize: Vector2, facing: FacingDirection?)
	if SpriteConfig.SetSprite then
		SpriteConfig.SetSprite(imageLabel, assetId, row, cellSize, facing)
		return
	end
	local offY = (math.max(1, math.floor(row)) - 1) * cellSize.Y
	imageLabel.Image = assetId
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	if facing == "left" then
		imageLabel.ImageRectSize = Vector2.new(-cellSize.X, cellSize.Y)
		imageLabel.ImageRectOffset = Vector2.new(cellSize.X, offY)
	else
		imageLabel.ImageRectSize = cellSize
		imageLabel.ImageRectOffset = Vector2.new(0, offY)
	end
end

local function playMultiSheetSkill(
	attacker: UnitVisual,
	targetCenter: Vector2,
	charData: SpriteConfig.MultiSheetConfig,
	isUltimate: boolean,
	onHitCallback: (() -> ())?
)
	local sheets = charData.Sheets
	local size = charData.CellSize
	local startPos = attacker.HomePos
	local speedDiv = math.max(1, CurrentBattleSpeed)
	local dirSign = (attacker.Facing == "left") and -1 or 1

	-- ปิดอัปเดตแอนิเมชันชั่วคราวไม่ให้ทับเฟรมระหว่างเล่นสกิล
	if attacker.Animator then
		attacker.Animator.Playing = false
		attacker.Sprite.Rotation = 0
	end

	local function finishAndRestoreIdle()
		if attacker.Dead or not attacker.Sprite.Parent then return end
		setSprite(attacker.Sprite, sheets.Base, 1, size, attacker.Facing)
		if attacker.Animator then
			attacker.Animator.Playing = true
			attacker.Animator:SetState("IDLE")
		end
	end

	if charData.SkillType == "Melee" then
		-- 1. พุ่งเข้าหาศัตรู (รูป 2 แถว 1)
		setSprite(attacker.Sprite, sheets.Combat, 1, size, attacker.Facing)
		local dashPos = arenaPointToContainerUDim2(attacker, Vector2.new(targetCenter.X - (80 * dirSign), targetCenter.Y))
		local dashTween = TweenService:Create(attacker.Container, TweenInfo.new(0.25 / speedDiv), { Position = dashPos })
		dashTween:Play()
		dashTween.Completed:Wait()

		-- 2. โจมตีปกติ + แสดงเอฟเฟกต์ข้างตัว/บนศัตรู (รูป 2 แถว 2 + รูป 5 แถว 2)
		if not attacker.Dead and attacker.Sprite.Parent then
			setSprite(attacker.Sprite, sheets.Combat, 2, size, attacker.Facing)
		end

		local vfx = Instance.new("ImageLabel")
		vfx.Name = "MultiSheetMeleeVfx"
		vfx.BackgroundTransparency = 1
		vfx.BorderSizePixel = 0
		vfx.AnchorPoint = Vector2.new(0.5, 0.5)
		vfx.Size = UDim2.fromOffset(isUltimate and 172 or 140, isUltimate and 172 or 140)
		vfx.Position = UDim2.fromOffset(targetCenter.X, targetCenter.Y)
		vfx.ZIndex = 40
		vfx.Parent = VfxLayer
		trackVfxSprite(vfx)
		setSprite(vfx, sheets.VFX, 2, size, attacker.Facing) -- เอฟเฟกต์ระเบิด/สกิล

		if isUltimate then
			triggerScreenShake(11, 0.30)
		end
		if onHitCallback then onHitCallback() end
		task.wait(0.35 / speedDiv)
		untrackVfxSprite(vfx)
		if vfx.Parent then vfx:Destroy() end

		-- 3. กลับจุดเดิมและยืนปกติ (รูป 1 แถว 1)
		if attacker.Container.Parent then
			local backTween = TweenService:Create(attacker.Container, TweenInfo.new(0.2 / speedDiv), { Position = startPos })
			backTween:Play()
			backTween.Completed:Wait()
		end
		finishAndRestoreIdle()

	elseif charData.SkillType == "Projectile" then
		-- 1. ยืนอยู่กับที่ เตรียมปล่อยสกิล (รูป 3 แถว 1 -> แถว 2)
		if attacker.Dead or not attacker.Sprite.Parent then return end
		setSprite(attacker.Sprite, sheets.Charge, 1, size, attacker.Facing)
		task.wait(0.2 / speedDiv)
		if attacker.Dead or not attacker.Sprite.Parent then return end
		setSprite(attacker.Sprite, sheets.Charge, 2, size, attacker.Facing)
		task.wait(0.25 / speedDiv)
		if attacker.Dead or not attacker.Sprite.Parent then return end

		-- 2. ปล่อยสกิล (รูป 4 แถว 1 -> แถว 2)
		setSprite(attacker.Sprite, sheets.Cast, 1, size, attacker.Facing)
		task.wait(0.15 / speedDiv)
		if attacker.Dead or not attacker.Sprite.Parent then return end
		setSprite(attacker.Sprite, sheets.Cast, 2, size, attacker.Facing)

		-- 3. สร้างโปรเจกไทล์แล้วยิงไปหาศัตรู (รูป 5 แถว 1)
		local fromCenter = getUnitCenterInArena(attacker)
		local proj = Instance.new("ImageLabel")
		proj.Name = "MultiSheetProjectile"
		proj.BackgroundTransparency = 1
		proj.BorderSizePixel = 0
		proj.AnchorPoint = Vector2.new(0.5, 0.5)
		proj.Size = UDim2.fromOffset(isUltimate and 140 or 120, isUltimate and 140 or 120)
		proj.Position = UDim2.fromOffset(fromCenter.X + (60 * dirSign), fromCenter.Y)
		proj.ZIndex = 39
		proj.Parent = VfxLayer
		trackVfxSprite(proj)
		setSprite(proj, sheets.VFX, 1, size, attacker.Facing)

		local flyTween = TweenService:Create(proj, TweenInfo.new(0.35 / speedDiv, Enum.EasingStyle.Linear), {
			Position = UDim2.fromOffset(targetCenter.X, targetCenter.Y),
		})
		flyTween:Play()
		flyTween.Completed:Wait()

		-- 4. ชนศัตรู เปลี่ยนเป็นแรงระเบิด (รูป 5 แถว 2)
		if proj.Parent then
			proj.Size = UDim2.fromOffset(isUltimate and 168 or 140, isUltimate and 168 or 140)
			setSprite(proj, sheets.VFX, 2, size, attacker.Facing)
		end
		if isUltimate then
			triggerScreenShake(11, 0.30)
		end
		if onHitCallback then onHitCallback() end
		task.wait(0.3 / speedDiv)
		untrackVfxSprite(proj)
		if proj.Parent then proj:Destroy() end

		-- 5. กลับสู่ท่ายืนปกติ (รูป 1 แถว 1)
		finishAndRestoreIdle()
	else
		if onHitCallback then onHitCallback() end
		finishAndRestoreIdle()
	end
end

local function spawnMultiSheetProjectileVfx(
	attacker: UnitVisual,
	fromPos: Vector2,
	toPos: Vector2,
	multiCfg: SpriteConfig.MultiSheetConfig,
	isUltimate: boolean,
	onImpact: (() -> ())?
)
	local speedDiv = math.max(1, CurrentBattleSpeed)
	local dirSign = (attacker.Facing == "left") and -1 or 1
	local proj = Instance.new("ImageLabel")
	proj.Name = "MultiSheetBasicProjectile"
	proj.AnchorPoint = Vector2.new(0.5, 0.5)
	proj.Position = UDim2.fromOffset(fromPos.X + (50 * dirSign), fromPos.Y)
	proj.Size = UDim2.fromOffset(isUltimate and 140 or 110, isUltimate and 140 or 110)
	proj.BackgroundTransparency = 1
	proj.BorderSizePixel = 0
	proj.ZIndex = 39
	proj.Parent = VfxLayer
	trackVfxSprite(proj)
	setSprite(proj, multiCfg.Sheets.VFX, 1, multiCfg.CellSize, attacker.Facing)

	local flyTween = TweenService:Create(proj, TweenInfo.new(0.3 / speedDiv, Enum.EasingStyle.Linear), {
		Position = UDim2.fromOffset(toPos.X, toPos.Y),
	})
	flyTween:Play()
	flyTween.Completed:Connect(function()
		if proj.Parent then
			setSprite(proj, multiCfg.Sheets.VFX, 2, multiCfg.CellSize, attacker.Facing)
		end
		if onImpact then onImpact() end
		task.delay(0.28 / speedDiv, function()
			untrackVfxSprite(proj)
			if proj.Parent then proj:Destroy() end
		end)
	end)
end

local function isRangedCombatUnit(unit: UnitVisual, evtAttackType: string?): boolean
	local multiCfg = getUnitMultiSheet(unit)
	if multiCfg and multiCfg.SkillType == "Projectile" then
		return true
	end
	if evtAttackType == "Ranged" then
		return true
	elseif evtAttackType == "Melee" then
		return false
	end
	return unit.AttackType == "Ranged"
end

local function playNormalMeleeAttack(attacker: UnitVisual, target: UnitVisual, damage: number, isCrit: boolean, elemNote: string?, statusText: string?)
	local speedDiv = math.max(1, CurrentBattleSpeed)
	local dashTime = 0.14 / speedDiv
	local strikeTime = 0.14 / speedDiv
	local returnTime = 0.15 / speedDiv

	local targetCenter = getUnitCenterInArena(target)
	local standOffset = (attacker.Side == "Hero") and -58 or 58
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
			local tCenter = getUnitCenterInArena(target)
			spawnDamageNumber(tCenter, damage, isCrit, elemNote)
			if statusText then
				spawnDamageNumber(Vector2.new(tCenter.X, tCenter.Y - 22), 0, false, nil, false, statusText)
			end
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

local function playNormalRangedAttack(
	attacker: UnitVisual,
	target: UnitVisual,
	damage: number,
	isCrit: boolean,
	elemNote: string?,
	projectileStyle: string?,
	statusText: string?
)
	local speedDiv = math.max(1, CurrentBattleSpeed)
	local travelTime = 0.18 / speedDiv
	local fromPos = getUnitCenterInArena(attacker)
	local toPos = getUnitCenterInArena(target)

	-- Ranged units remain stationary in backline formation and launch energy/fire/custom sheet projectiles
	setUnitPose(attacker, "ATTACK")
	playBattleSfx("CastEnergy")

	local multiCfg = getUnitMultiSheet(attacker)
	if multiCfg and multiCfg.SkillType == "Projectile" then
		spawnMultiSheetProjectileVfx(attacker, fromPos, toPos, multiCfg, false, function()
			if target.Container.Parent then
				playBattleSfx(isCrit and "CritHit" or "BasicHit")
				playHitReaction(target)
				spawnDamageNumber(toPos, damage, isCrit, elemNote)
				if statusText then
					spawnDamageNumber(Vector2.new(toPos.X, toPos.Y - 22), 0, false, nil, false, statusText)
				end
			end
		end)
		task.delay(0.24 / speedDiv, function()
			if not attacker.Dead and attacker.Container.Parent then
				setUnitPose(attacker, "IDLE")
			end
		end)
		return
	end

	local isFireball = (projectileStyle == "Fireball") or (attacker.SpriteInfo.Profile == "Shizue")
	local isEmpowered = (statusText == "SAIYAN FURY!")
	local orbSize = isEmpowered and 20 or (isFireball and 16 or 13)
	local outerCol = isFireball and Color3.fromRGB(249, 115, 22)
		or (isEmpowered and Color3.fromRGB(250, 204, 21) or attacker.SpriteInfo.AccentColor)
	local coreCol = isFireball and Color3.fromRGB(254, 240, 138) or Color3.fromRGB(255, 255, 255)

	local proj = Instance.new("Frame")
	proj.Name = isFireball and "FireballOrb" or "EnergyOrb"
	proj.AnchorPoint = Vector2.new(0.5, 0.5)
	proj.Position = UDim2.fromOffset(fromPos.X, fromPos.Y)
	proj.Size = UDim2.fromOffset(orbSize, orbSize)
	proj.BackgroundColor3 = coreCol
	proj.BorderSizePixel = 0
	proj.ZIndex = 38
	proj.Parent = VfxLayer
	addCorner(proj, 999)

	local glow = Instance.new("UIStroke")
	glow.Color = outerCol
	glow.Thickness = isEmpowered and 4.5 or 3.2
	glow.Transparency = 0.12
	glow.Parent = proj

	if isEmpowered then
		spawnEnergyBeam(fromPos, toPos, Color3.fromRGB(250, 204, 21), Color3.fromRGB(254, 249, 195), 14, 0.22)
	end

	local tween = TweenService:Create(proj, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), {
		Position = UDim2.fromOffset(toPos.X, toPos.Y),
	})
	tween:Play()
	tween.Completed:Connect(function()
		proj:Destroy()
		if target.Container.Parent then
			playBattleSfx(isCrit and "CritHit" or "BasicHit")
			playHitReaction(target)
			spawnDamageNumber(toPos, damage, isCrit, elemNote)
			if statusText then
				spawnDamageNumber(Vector2.new(toPos.X, toPos.Y - 22), 0, false, nil, false, statusText)
			end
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
	local multiCfg = getUnitMultiSheet(attacker)
	local isRanged = (multiCfg ~= nil and multiCfg.SkillType == "Projectile") or isRangedCombatUnit(attacker, evt.AttackType)

	if isUltimate then
		playBattleSfx("UltimateCast")
		playUltimateCutIn(attacker, evt.UltimateNameThai or evt.SkillNameThai or "")
	else
		playBattleSfx("CastEnergy")
	end

	local function applyHitsAndHeals()
		for _, hit in ipairs(evt.Hits or {}) do
			local tUnit = ActiveUnits[tostring(hit.TargetId)]
			if tUnit and tUnit.Container.Parent then
				playHitReaction(tUnit)
				local tCenter = getUnitCenterInArena(tUnit)
				spawnDamageNumber(tCenter, hit.Damage or 0, hit.IsCrit == true, hit.ElementNote or hit.ElementLabel, false, nil)
				if hit.StatusText then
					spawnDamageNumber(Vector2.new(tCenter.X, tCenter.Y - 24), 0, false, nil, false, hit.StatusText)
				end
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
	end

	-- Multi-Sheet characters use the dedicated Melee / Projectile playSkill pipeline
	if multiCfg then
		local primaryTargetCenter = enemyCluster
		local firstHit = evt.Hits and evt.Hits[1]
		if firstHit then
			local firstTarget = ActiveUnits[tostring(firstHit.TargetId)]
			if firstTarget and firstTarget.Container.Parent then
				primaryTargetCenter = getUnitCenterInArena(firstTarget)
			end
		end
		task.spawn(function()
			playMultiSheetSkill(attacker, primaryTargetCenter, multiCfg, isUltimate, applyHitsAndHeals)
		end)
		return
	end

	local origPos = attacker.HomePos
	local castPos = origPos
	local impactDelay = (isUltimate and 0.24 or 0.14) / speedDiv

	if not isRanged then
		-- Melee skill/ultimate: rapidly dash into melee range in front of the target cluster before unleashing VFX
		local standOffset = (attacker.Side == "Hero") and -68 or 68
		castPos = arenaPointToContainerUDim2(attacker, Vector2.new(enemyCluster.X + standOffset, enemyCluster.Y))
		if attacker.Animator then
			attacker.Animator:PlaySequence({
				{ State = "DASH_IN", Duration = (isUltimate and 0.18 or 0.13) / speedDiv },
				{ State = "ATTACK", Duration = (isUltimate and 0.12 or 0.10) / speedDiv },
				{ State = "ULTIMATE", Duration = (isUltimate and 0.42 or 0.24) / speedDiv },
				{ State = "DASH_BACK", Duration = 0.15 / speedDiv },
			})
		else
			setUnitPose(attacker, "DASH_IN")
		end
		TweenService:Create(attacker.Container, TweenInfo.new((isUltimate and 0.18 or 0.13) / speedDiv, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = castPos,
		}):Play()
		impactDelay = (isUltimate and 0.22 or 0.15) / speedDiv
	else
		-- Ranged skill/ultimate: remain stationary in backline formation and fire beam/vortex across arena
		if attacker.Animator then
			attacker.Animator:PlaySequence({
				{ State = "CHARGE", Duration = (isUltimate and 0.20 or 0.12) / speedDiv },
				{ State = "ULTIMATE", Duration = (isUltimate and 0.44 or 0.28) / speedDiv },
			})
		else
			setUnitPose(attacker, isUltimate and "ULTIMATE" or "ATTACK")
		end
		impactDelay = (isUltimate and 0.22 or 0.13) / speedDiv
	end

	task.delay(impactDelay, function()
		if not attacker.Container.Parent then return end

		spawnCharacterSkillVfx(attacker, enemyCluster, isUltimate)
		applyHitsAndHeals()

		if not isRanged then
			task.delay((isUltimate and 0.46 or 0.26) / speedDiv, function()
				if attacker.Container.Parent then
					TweenService:Create(attacker.Container, TweenInfo.new(0.16 / speedDiv, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Position = origPos,
					}):Play()
				end
			end)
		end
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
			if isRangedCombatUnit(attacker, evt.AttackType) then
				playNormalRangedAttack(attacker, target, evt.Damage or 0, evt.IsCrit == true, elemNote, evt.ProjectileStyle, evt.StatusText)
			else
				playNormalMeleeAttack(attacker, target, evt.Damage or 0, evt.IsCrit == true, elemNote, evt.StatusText)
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

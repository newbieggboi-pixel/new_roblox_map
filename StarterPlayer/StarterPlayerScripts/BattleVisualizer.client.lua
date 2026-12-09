--!strict
--[[
	StarterPlayer/StarterPlayerScripts/BattleVisualizer.client.lua
	ระบบแสดงผลภาพตัวละครจริงจาก 15x5 Master Sprite Sheet (rbxassetid://76534252804516)
	- Normal Attack (เดี่ยว, รวดเร็ว ~0.45s):
	  * Melee: WINDUP (Col 1, 0.10s) -> DASH_IN (Col 4, 0.14s) -> STRIKE (Col 2, 0.14s) -> DASH_BACK (Col 0, 0.16s) -> IDLE
	  * Ranged: WINDUP (Col 1, 0.12s) -> STRIKE (Col 2, 0.18s + กระสุนเร็ว + แรงดีด 6px) -> IDLE
	- Active Skill (< UR: R / SR / SSR — รวดเร็ว 0.60s, ไม่มี Cut-in, ไม่มืดจอ, ไม่สั่นจอ):
	  * WINDUP (Col 1, 0.14s ประกายเล็ก) -> Melee DASH_IN (Col 4, 0.12s) -> STRIKE (Col 2, 0.22s สเกล 1.0x + VFX กะทัดรัด + ข้อความลอย "สกิล!"/"ทะลวง!") -> FOLLOW_THROUGH (Col 3, 0.12s) -> DASH_BACK (Col 0, 0.15s) -> IDLE
	- True Ultimate (UR 5 ตัวเท่านั้น: จินอู, ริมุรุ, โกโจ, คิรัว, ซาซึเกะ — อลังการ 1.30s):
	  1. ม่านมืดสนามรบ rgba(5,5,18,0.58) + Left-Side Cut-in (1.30s) + WINDUP (Col 1, 0.42s) พร้อมวงเวทหมุนและออร่าพุ่งขึ้น
	  2. Melee พุ่งไปหน้าสนามด้วย Col 4 (DASH, 0.15s) พร้อมเงาติดตาธาตุเรืองแสง
	  3. ขยายตัวผู้ร่าย 1.25x (UIScale) + Col 2 (STRIKE, 0.40s) + 5 VFX ซิกเนเจอร์เฉพาะตัว UR + จอสั่น + แฟลชขาว AoE ทุกตัว (5.5x + เจาะเกราะ 25%)
	  4. ต่อเนื่อง Col 3 (FOLLOW_THROUGH, 0.33s) พร้อมควันและสะเก็ดไฟก่อนคืนสู่จุดยืนเดิมและ Col 0 (IDLE)
	- Anti-Freeze Watchdog: ป้องกันยูนิตค้างเกิน 2.4s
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

-- ==================== 2. เลเยอร์ม่านมืดอัลติ (UR Only), VFX, Parallax และแบนเนอร์ ====================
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
ParallaxLayer.ZIndex = 1
ParallaxLayer.Parent = BattleArena

local function createScrollingStrip(name: string, zIndex: number, heightScale: number, yScale: number, bgColor: Color3, imageId: string): (ImageLabel, ImageLabel)
	local a = Instance.new("ImageLabel")
	a.Name = name .. "_A"
	a.Size = UDim2.fromScale(1, heightScale)
	a.Position = UDim2.fromScale(0, yScale)
	a.BackgroundColor3 = bgColor
	a.BorderSizePixel = 0
	a.Image = imageId
	a.ScaleType = Enum.ScaleType.Crop
	a.ResampleMode = Enum.ResamplerMode.Pixelated
	a.ZIndex = zIndex
	a.Parent = ParallaxLayer

	local b = a:Clone()
	b.Name = name .. "_B"
	b.Position = UDim2.fromScale(1, yScale)
	b.Parent = ParallaxLayer
	return a, b
end

local SkyA, SkyB = createScrollingStrip("SkyLayer", 1, 0.72, 0, Color3.fromRGB(16, 19, 36), "rbxassetid://1000000901")
local FloorA, FloorB = createScrollingStrip("FloorLayer", 2, 0.28, 0.72, Color3.fromRGB(26, 28, 44), "rbxassetid://1000000902")

local skyOffset = 0
local floorOffset = 0
local isPaused = false
local currentSpeed = 1

local function showWaveBanner(wave: number, isBossWave: boolean)
	local banner = Instance.new("Frame")
	banner.AnchorPoint = Vector2.new(0.5, 0.5)
	banner.Position = UDim2.fromScale(0.5, 0.22)
	banner.Size = UDim2.fromOffset(380, 92)
	banner.BackgroundColor3 = isBossWave and Color3.fromRGB(69, 10, 24) or Color3.fromRGB(20, 26, 48)
	banner.BackgroundTransparency = 0.08
	banner.ZIndex = 50
	banner.Parent = BattleArena

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = banner

	local stroke = Instance.new("UIStroke")
	stroke.Color = isBossWave and Color3.fromRGB(244, 63, 94) or Color3.fromRGB(245, 158, 11)
	stroke.Thickness = 3
	stroke.Parent = banner

	local mainTxt = Instance.new("TextLabel")
	mainTxt.Size = UDim2.new(1, 0, 0, 52)
	mainTxt.Position = UDim2.new(0, 0, 0, 6)
	mainTxt.BackgroundTransparency = 1
	mainTxt.Font = Enum.Font.GothamBlack
	mainTxt.TextSize = 36
	mainTxt.TextColor3 = isBossWave and Color3.fromRGB(254, 202, 202) or Color3.fromRGB(255, 255, 255)
	mainTxt.Text = isBossWave and ("⚠ BOSS WAVE " .. tostring(wave)) or ("WAVE " .. tostring(wave))
	mainTxt.Parent = banner

	local subTxt = Instance.new("TextLabel")
	subTxt.Size = UDim2.new(1, 0, 0, 24)
	subTxt.Position = UDim2.new(0, 0, 0, 58)
	subTxt.BackgroundTransparency = 1
	subTxt.Font = Enum.Font.GothamBold
	subTxt.TextSize = 16
	subTxt.TextColor3 = isBossWave and Color3.fromRGB(251, 113, 133) or Color3.fromRGB(251, 191, 36)
	subTxt.Text = isBossWave and ("คลื่นบอสที่ " .. tostring(wave) .. " · ระวังการโจมตีรุนแรง!") or ("คลื่น " .. tostring(wave))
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
		fade:Play()
		fade.Completed:Once(function()
			banner:Destroy()
		end)
	end)
end

-- ==================== 3. จัดการตัวละคร 2D ในสนามรบ ====================
type UnitVisual = {
	UnitId: string,
	Container: Frame,
	UnitScale: UIScale,
	Sprite: ImageLabel,
	WhiteFlashOverlay: Frame,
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

local function clearUnits()
	for _, visual in pairs(UnitVisuals) do
		visual.Animator:Stop()
		if visual.Container then
			visual.Container:Destroy()
		end
	end
	table.clear(UnitVisuals)
	UltDimBackdrop.BackgroundTransparency = 1
	for _, vfx in ipairs(VfxLayer:GetChildren()) do
		vfx:Destroy()
	end
end

local function spawnUnitVisual(unitData: any, index: number, total: number)
	local zone = unitData.IsEnemy and RightSpawnZone or LeftSpawnZone
	local isRaidBoss = unitData.IsElementalRaidBoss == true
	-- บอสเรดธาตุขนาดยักษ์ 2.45x (206px เทียบกับ 84px ของฮีโร่ ~60% ของความสูงสนามรบ) ยึดพื้นฝั่งขวาอย่างสง่างาม
	local spriteSize = isRaidBoss and 206 or (unitData.IsBoss and 120 or 84)

	local col = ((index - 1) % 2)
	local row = math.floor((index - 1) / 2)
	local xScale = isRaidBoss and 0.56 or (unitData.IsEnemy and (0.20 + col * 0.36) or (0.56 - col * 0.36))
	local yScale = isRaidBoss and 0.90 or ((total <= 2) and 0.48 or (0.30 + row * 0.36))
	local basePos = isRaidBoss
		and UDim2.new(xScale, 0, yScale, 0)
		or UDim2.new(xScale, -spriteSize / 2, yScale, -spriteSize / 2)

	local holder = Instance.new("Frame")
	holder.Name = unitData.UnitId
	holder.AnchorPoint = isRaidBoss and Vector2.new(0.5, 1) or Vector2.new(0, 0)
	holder.Size = UDim2.fromOffset(spriteSize, spriteSize + (isRaidBoss and 10 or 24))
	holder.Position = basePos
	holder.BackgroundTransparency = 1
	holder.ZIndex = isRaidBoss and 16 or (10 + row)
	holder.Parent = zone

	local unitScale = Instance.new("UIScale")
	unitScale.Scale = 1
	unitScale.Parent = holder

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1.6, 0, 0, 16)
	nameLbl.Position = UDim2.new(-0.3, 0, 0, -16)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = unitData.NameThai
	nameLbl.TextColor3 = unitData.IsBoss and Color3.fromRGB(245, 158, 11) or Color3.fromRGB(241, 245, 249)
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = unitData.IsBoss and 13 or 11
	nameLbl.Visible = not isRaidBoss -- บอสเรดธาตุแสดงชื่อและหลอดเลือดบน Top-Center Boss HUD
	nameLbl.Parent = holder

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(0.88, 0, 0, 7)
	hpBg.Position = UDim2.new(0.06, 0, 0, 2)
	hpBg.BackgroundColor3 = Color3.fromRGB(15, 23, 42)
	hpBg.BorderSizePixel = 0
	hpBg.Visible = not isRaidBoss
	hpBg.Parent = holder

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(math.clamp(unitData.HP / math.max(1, unitData.MaxHP), 0, 1), 1)
	hpFill.BackgroundColor3 = unitData.IsEnemy and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(34, 197, 94)
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpBg

	local sprite = Instance.new("ImageLabel")
	sprite.Size = isRaidBoss and UDim2.fromOffset(math.floor(spriteSize * 1.35), spriteSize) or UDim2.fromOffset(math.floor(spriteSize * 1.45), spriteSize)
	sprite.Position = isRaidBoss and UDim2.fromOffset(-math.floor(spriteSize * 0.175), 8) or UDim2.fromOffset(-math.floor(spriteSize * 0.225), 14)
	sprite.BackgroundTransparency = 1
	sprite.Image = isRaidBoss and (unitData.SpriteId or BossConfig.Bosses.Fire.SheetAssetId) or SpriteConfig.MasterSheetId
	sprite.ImageColor3 = (unitData.IsEnemy and not isRaidBoss) and Color3.fromRGB(255, 224, 232) or Color3.fromRGB(255, 255, 255)
	sprite.BorderSizePixel = 0
	sprite.ScaleType = Enum.ScaleType.Fit
	sprite.ResampleMode = Enum.ResamplerMode.Pixelated
	sprite.Parent = holder

	if isRaidBoss and (unitData.BossEnrageTier or 0) > 0 then
		local aura = Instance.new("Frame")
		aura.AnchorPoint = Vector2.new(0.5, 0.5)
		aura.Position = UDim2.fromScale(0.5, 0.54)
		aura.Size = UDim2.fromOffset(spriteSize + 20, spriteSize + 20)
		aura.BackgroundTransparency = 1
		aura.ZIndex = 12
		aura.Parent = holder
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = aura
		local st = Instance.new("UIStroke")
		st.Color = (BossConfig.Bosses[unitData.Element] and BossConfig.Bosses[unitData.Element].AccentColor) or Color3.fromRGB(249, 115, 22)
		st.Thickness = math.min(6, 2 + (unitData.BossEnrageTier or 0))
		st.Transparency = 0.25
		st.Parent = aura
	end

	local whiteOverlay = Instance.new("Frame")
	whiteOverlay.Name = "WhiteHitFlash"
	whiteOverlay.Size = UDim2.fromScale(1, 1)
	whiteOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	whiteOverlay.BackgroundTransparency = 1
	whiteOverlay.BorderSizePixel = 0
	whiteOverlay.ZIndex = 18
	whiteOverlay.Parent = sprite

	local unitFacing: FacingDirection = unitData.IsEnemy and "left" or "right"
	local animator: any
	if isRaidBoss then
		animator = BossConfig.CreateBossAnimator(sprite, unitData.Element or "Fire", "left")
	else
		local spriteRow = unitData.SpriteRow or (unitData.HeroId and SpriteConfig.HeroRows[unitData.HeroId]) or 0
		animator = SpriteAnimator.new(sprite, spriteRow, unitFacing)
	end

	UnitVisuals[unitData.UnitId] = {
		UnitId = unitData.UnitId,
		Container = holder,
		UnitScale = unitScale,
		Sprite = sprite,
		WhiteFlashOverlay = whiteOverlay,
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

-- HIT Reaction (แฟลชขาว + สั่นกระตุก 6px โดยไม่ทับเฟรมท่าทางของยูนิต)
local function playHitReaction(visual: UnitVisual)
	if not visual.Container.Parent then return end
	visual.Sprite.ImageColor3 = Color3.fromRGB(255, 255, 255)
	visual.WhiteFlashOverlay.BackgroundTransparency = 0.10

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
			visual.WhiteFlashOverlay.BackgroundTransparency = 1
			visual.Sprite.ImageColor3 = visual.IsEnemy and Color3.fromRGB(255, 224, 232) or Color3.fromRGB(255, 255, 255)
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
				spawnImpactBurst(getSpriteCenterInArena(target), elementColor, false)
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
			spawnDirectionalSlashArc(getMuzzleInArena(attacker), attacker.Facing, elementColor)
			spawnDirectionalSlashArc(getMuzzleInArena(attacker) + Vector2.new(10, -4), attacker.Facing, Color3.fromRGB(255, 255, 255))
			onSkillImpact()
		else
			local fromPt = getMuzzleInArena(attacker)
			local toPt = (primaryTarget and primaryTarget.Container.Parent)
				and getSpriteCenterInArena(primaryTarget)
				or (fromPt + Vector2.new(260, 0))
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
	local popup = Instance.new("TextLabel")
	popup.Size = UDim2.fromOffset(170, 48)
	popup.Position = UDim2.new(0.5, -85, 0, -14)
	popup.BackgroundTransparency = 1
	popup.Font = Enum.Font.GothamBlack
	popup.TextStrokeTransparency = 0.2
	popup.ZIndex = 48

	local topTag = skillLabel and (skillLabel .. "\n") or ""
	local prefix = isCrit and "คริ! -" or "-"
	local suffix = elementNote and ("\n" .. elementNote) or ""
	popup.Text = topTag .. prefix .. tostring(damage) .. suffix
	popup.TextSize = isCrit and 22 or (skillLabel and 18 or 16)
	popup.TextColor3 = isCrit
		and Color3.fromRGB(250, 204, 21)
		or (skillLabel and Color3.fromRGB(125, 211, 252) or Color3.fromRGB(248, 250, 252))
	popup.Parent = visual.Container

	local tween = TweenService:Create(popup, TweenInfo.new(0.68, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -85, 0, -60),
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

-- คัตซีนฝั่งซ้ายจอตอนปล่อยสกิล (1.15s) เชื่อมต่อตรงกับ LeftSkillCutIn ที่ UIBuilder สร้างไว้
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
		-- ตัดภาพฮีโร่ขนาดใหญ่จาก 15x5 Master Sprite Sheet คอลัมน์ 2 (STRIKE) พร้อมเปิด Pixelated
		SpriteAnimator.ApplyPortrait(portrait, heroDef.Id, SpriteConfig.Columns.STRIKE, "right")
	end
	if heroTag then
		heroTag.Text = string.format("%s %s", elemInfo.Symbol, heroName)
	end
	if skillTag then
		skillTag.TextColor3 = elemInfo.Color
	end
	if skillLbl then
		skillLbl.Text = skillName
	end

	LeftSkillCutIn.Visible = true
	LeftSkillCutIn.Position = UDim2.new(0, -230, 0.5, 0)

	-- สไลด์เข้าจากขอบซ้าย -> ค้างโชว์ -> สไลด์ออก (รวม 1.30 วินาที สำหรับ UR True Ultimate เท่านั้น)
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

-- ==================== 6. รับอีเวนต์จาก CombatEngine (ซิงค์ปะทะ 100%) ====================
BattleEvent.OnClientEvent:Connect(function(evt: any)
	if evt.Type == "WaveStart" then
		clearUnits()
		for i, h in ipairs(evt.Heroes) do
			spawnUnitVisual(h, i, #evt.Heroes)
		end
		for i, e in ipairs(evt.Enemies) do
			spawnUnitVisual(e, i, #evt.Enemies)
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
					spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, hit.SkillLabel or "สกิล!")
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
		-- Case B (UR ONLY) — Dramatic 1.30s True Ultimate + Left Cut-in + Dim + Shake + 5 Signature VFX
		local attacker = UnitVisuals[evt.AttackerId]
		local elemColor = (HeroConfig.ElementInfo[evt.Element] and HeroConfig.ElementInfo[evt.Element].Color) or Color3.fromRGB(244, 63, 94)
		local vfxType = evt.UltimateVfx or "ShadowMonarchSlash"

		playLeftSkillCutIn(evt.HeroId or "", evt.HeroNameThai or "ฮีโร่ UR", evt.UltimateNameThai or "ท่าอัลติเมท!", evt.Element or "Dark")

		local function applyAllUltimateHits()
			playScreenShake(11, 0.36)
			for _, hit in ipairs(evt.Hits) do
				local target = UnitVisuals[hit.TargetId]
				if target and target.Container.Parent then
					playHitReaction(target)
					spawnImpactBurst(getSpriteCenterInArena(target), elemColor, true)
					spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote)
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
		-- บอสเรดธาตุ 1x5: Col 1 (WINDUP) -> Col 2 (STRIKE + เอฟเฟกต์ธาตุทั้ง 5) -> Col 3 (FOLLOW_THROUGH) -> Col 0 (IDLE)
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
					-- คลื่นมหาอัลติเมทบอสเต็มสนามตามธาตุ (Fire/Water/Wind/Light/Dark)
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
						spawnDamagePopup(target, hit.Damage, hit.IsCrit, hit.ElementNote, isCalamity and (evt.SkillNameThai or "มหาไม้ตาย!") or nil)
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
		-- ระเบิดลูกแก้วสมบัติและหีบสีทองพุ่งกระจายเมื่อพิชิตบอสเรดธาตุสำเร็จ!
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

	skyOffset = (skyOffset + scaledDt * 0.03) % 1
	floorOffset = (floorOffset + scaledDt * 0.14) % 1

	SkyA.Position = UDim2.fromScale(-skyOffset, 0)
	SkyB.Position = UDim2.fromScale(1 - skyOffset, 0)
	FloorA.Position = UDim2.fromScale(-floorOffset, 0.72)
	FloorB.Position = UDim2.fromScale(1 - floorOffset, 0.72)

	for _, visual in pairs(UnitVisuals) do
		visual.Animator:Update(scaledDt)
		-- Anti-Freeze Watchdog: หากยูนิตค้างนอก IDLE นานเกิน 2.4s ให้รีเซ็ตกลับจุดยืนเดิมทันที
		if visual.Animator.BusyElapsed >= 2.4 then
			visual.Container.Position = visual.BasePos
			visual.Container.ZIndex = visual.BaseZIndex
			visual.UnitScale.Scale = 1
			visual.Animator:SetState("IDLE")
		end
	end
end)

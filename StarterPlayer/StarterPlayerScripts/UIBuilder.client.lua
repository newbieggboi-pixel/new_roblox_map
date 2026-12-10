--!strict
--[[
	StarterPlayer/StarterPlayerScripts/UIBuilder.client.lua
	สร้างอินเทอร์เฟซ 2D ScreenGui ธีม Modern Dark-Obsidian (#0B0E17) & Champagne-Gold (#E6C786) 100%
	- ผูก UIKitAtlas = "rbxassetid://100180332817277" (Normalized 1024x576 ImageRectOffset/ImageRectSize + ScaleType.Slice)
	- Tactile Spring Button Bounce (0.90x -> 1.09x -> 1.00x), Modal Pop-in (0.80 -> 1.04 -> 1.00) + 55ms Stagger
	- Periodic 3.2s Champagne-Gold Diagonal Sheen Sweep & Cosmic Orbital Ring Rotations
	- ปุ่ม Speaker Mute/Unmute ด้านล่างแถบเมนูซ้าย เชื่อมตรงกับ SoundManager.client.lua (_G.AnimePixelSound)
]]

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpriteConfig = require(Modules:WaitForChild("SpriteConfig"))
local SpriteAnimator = require(Modules:WaitForChild("SpriteAnimator"))
local HeroConfig = require(Modules:WaitForChild("HeroConfig"))
local BossConfig = require(Modules:WaitForChild("BossConfig"))
local GearConfig = require(Modules:WaitForChild("GearConfig"))
local TeamOptimizer = require(Modules:WaitForChild("TeamOptimizer"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SyncProfileEvent = Remotes:WaitForChild("SyncProfile") :: RemoteEvent
local BattleEvent = Remotes:WaitForChild("BattleEvent") :: RemoteEvent
local BattleCommand = Remotes:WaitForChild("BattleCommand") :: RemoteEvent
local NotifyClient = Remotes:WaitForChild("NotifyClient") :: RemoteEvent
local RequestInitialDataFn = Remotes:WaitForChild("RequestInitialData") :: RemoteFunction
local SummonHeroFn = Remotes:WaitForChild("SummonHero") :: RemoteFunction
local ManageHeroOrGearFn = Remotes:WaitForChild("ManageHeroOrGear") :: RemoteFunction

-- ซ่อนจอยเสมือนบนมือถือ (Virtual Thumbstick / Jump) และ CoreGui ที่อาจบังการ์ดทีมและปุ่ม Summon
if UserInputService.TouchEnabled then
	UserInputService.ModalEnabled = true
end
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

-- ==================== MODERN UI ASSET KIT ATLAS (1024x576 Normalized) ====================
local UIKitAtlas = "rbxassetid://100180332817277"

local UI_KIT_RECTS = {
	MainModalFrame = { Offset = Vector2.new(36, 132), Size = Vector2.new(309, 186) },
	VictoryModalFrame = { Offset = Vector2.new(364, 164), Size = Vector2.new(170, 136) },
	CardExpedition = { Offset = Vector2.new(567, 135), Size = Vector2.new(125, 179) },
	CardElementalTrial = { Offset = Vector2.new(708, 131), Size = Vector2.new(139, 186) },
	CardVoidTower = { Offset = Vector2.new(864, 135), Size = Vector2.new(125, 179) },
	CosmicSummonBtn = { Offset = Vector2.new(34, 376), Size = Vector2.new(118, 128) },
	ConfirmBtn = { Offset = Vector2.new(174, 379), Size = Vector2.new(121, 34) },
	CancelBtn = { Offset = Vector2.new(174, 425), Size = Vector2.new(121, 34) },
	AutoToggle = { Offset = Vector2.new(176, 471), Size = Vector2.new(115, 25) },
	SpeedPill = { Offset = Vector2.new(176, 504), Size = Vector2.new(115, 25) },
	DragonBossCrest = { Offset = Vector2.new(402, 372), Size = Vector2.new(54, 62) },
	BossHpBar = { Offset = Vector2.new(452, 400), Size = Vector2.new(156, 20) },
	UltimateReadyBar = { Offset = Vector2.new(404, 492), Size = Vector2.new(126, 28) },
	WaveOrbitalGauge = { Offset = Vector2.new(546, 460), Size = Vector2.new(64, 64) },
	-- Section 5: 6 Role Diamond Badges & 5 Glowing Element Orbs
	RoleStriker = { Offset = Vector2.new(648, 371), Size = Vector2.new(47, 50) },
	RoleVanguard = { Offset = Vector2.new(708, 371), Size = Vector2.new(47, 50) },
	RoleRanger = { Offset = Vector2.new(768, 371), Size = Vector2.new(47, 50) },
	RoleHealer = { Offset = Vector2.new(648, 427), Size = Vector2.new(47, 50) },
	RoleArcane = { Offset = Vector2.new(708, 427), Size = Vector2.new(47, 50) },
	RoleSupport = { Offset = Vector2.new(768, 427), Size = Vector2.new(47, 50) },
	ElemFire = { Offset = Vector2.new(647, 487), Size = Vector2.new(30, 30) },
	ElemWater = { Offset = Vector2.new(683, 487), Size = Vector2.new(30, 30) },
	ElemWind = { Offset = Vector2.new(719, 487), Size = Vector2.new(30, 30) },
	ElemLight = { Offset = Vector2.new(755, 487), Size = Vector2.new(30, 30) },
	ElemDark = { Offset = Vector2.new(791, 487), Size = Vector2.new(30, 30) },
}

local THEME = {
	Canvas = Color3.fromRGB(11, 14, 23),
	Surface1 = Color3.fromRGB(18, 23, 39),
	Surface2 = Color3.fromRGB(27, 34, 58),
	PixelBorder = Color3.fromRGB(130, 110, 74),
	Primary = Color3.fromRGB(147, 108, 255),
	Gold = Color3.fromRGB(230, 199, 134),
	GoldBright = Color3.fromRGB(246, 224, 168),
	HP = Color3.fromRGB(34, 197, 94),
	Energy = Color3.fromRGB(56, 189, 248),
	Danger = Color3.fromRGB(239, 68, 68),
	TextMain = Color3.fromRGB(248, 250, 252),
	TextMuted = Color3.fromRGB(156, 168, 196),
}

local function playUiSfx(name: string)
	local sm = _G.AnimePixelSound
	if sm and sm.PlaySFX then
		sm:PlaySFX(name)
	end
end

local function setBgmMode(mode: string)
	local sm = _G.AnimePixelSound
	if sm and sm.SetBGM then
		sm:SetBGM(mode)
	end
end

local function applyAtlasRect(img: ImageLabel, rectKey: string, useSlice: boolean?)
	local rect = UI_KIT_RECTS[rectKey]
	if not rect then return end
	img.Image = UIKitAtlas
	img.ImageRectOffset = rect.Offset
	img.ImageRectSize = rect.Size
	if useSlice then
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter = Rect.new(20, 20, math.max(24, rect.Size.X - 20), math.max(24, rect.Size.Y - 20))
	else
		img.ScaleType = Enum.ScaleType.Fit
	end
end

local function addCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addPixelStroke(parent: Instance, color: Color3, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

-- Tactile Spring Bounce (0.90x -> 1.09x -> 1.00x Back overshoot + Sound)
local function attachSpringBounce(btn: GuiButton, sfxName: string?)
	local uiScale = btn:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	uiScale.Scale = 1
	uiScale.Parent = btn

	btn.MouseButton1Down:Connect(function()
		TweenService:Create(uiScale, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 0.90,
		}):Play()
	end)

	local function springRelease()
		local upTw = TweenService:Create(uiScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.06,
		})
		upTw:Play()
		upTw.Completed:Once(function()
			TweenService:Create(uiScale, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Scale = 1.00,
			}):Play()
		end)
	end

	btn.MouseButton1Up:Connect(springRelease)
	btn.MouseLeave:Connect(function()
		TweenService:Create(uiScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 1.00,
		}):Play()
	end)
	btn.MouseButton1Click:Connect(function()
		playUiSfx(sfxName or "ButtonBounce")
	end)
end

-- Modal Pop-in (0.80 -> 1.04 -> 1.00)
local function playModalPopIn(frame: GuiObject, delaySec: number?)
	local uiScale = frame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	uiScale.Scale = 0.80
	uiScale.Parent = frame
	local function trigger()
		if not frame.Parent then return end
		local tw = TweenService:Create(uiScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.00,
		})
		tw:Play()
	end
	if delaySec and delaySec > 0 then
		task.delay(delaySec, trigger)
	else
		trigger()
	end
end

-- Periodic 3.2s Champagne-Gold Diagonal Sheen Sweep
local function attachGoldSheen(parent: GuiObject)
	local sheen = Instance.new("Frame")
	sheen.Name = "GoldSheen"
	sheen.Size = UDim2.fromScale(1, 1)
	sheen.BackgroundColor3 = THEME.GoldBright
	sheen.BackgroundTransparency = 0.72
	sheen.BorderSizePixel = 0
	sheen.ZIndex = (parent.ZIndex or 1) + 2
	sheen.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Rotation = 25
	grad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.42, 1),
		NumberSequenceKeypoint.new(0.5, 0.25),
		NumberSequenceKeypoint.new(0.58, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	grad.Offset = Vector2.new(-1.3, 0)
	grad.Parent = sheen

	task.spawn(function()
		while sheen.Parent do
			grad.Offset = Vector2.new(-1.3, 0)
			TweenService:Create(grad, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
				Offset = Vector2.new(1.3, 0),
			}):Play()
			task.wait(3.2)
		end
	end)
end

local function applyScaledConstraint(lbl: TextLabel, minSize: number, maxSize: number)
	lbl.TextScaled = true
	lbl.TextTruncate = Enum.TextTruncate.None
	local constraint = lbl:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	constraint.MinTextSize = minSize
	constraint.MaxTextSize = maxSize
	constraint.Parent = lbl
end

local function createText(parent: Instance, props: {
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	TextSize: number?,
	Font: Enum.Font?,
	Color: Color3?,
	XAlign: Enum.TextXAlignment?,
	Scaled: boolean?,
	MinTextSize: number?,
	MaxTextSize: number?,
}): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Text = props.Text
	lbl.Size = props.Size
	lbl.Position = props.Position or UDim2.new(0, 0, 0, 0)
	lbl.TextSize = props.TextSize or 14
	lbl.Font = props.Font or Enum.Font.GothamBold
	lbl.TextColor3 = props.Color or THEME.TextMain
	lbl.TextXAlignment = props.XAlign or Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = parent
	if props.Scaled then
		applyScaledConstraint(lbl, props.MinTextSize or 8, props.MaxTextSize or (props.TextSize or 14))
	end
	return lbl
end

local existing = PlayerGui:FindFirstChild("AnimePixelGameGui")
if existing then
	existing:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AnimePixelGameGui"
ScreenGui.IgnoreGuiInset = true
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local Root = Instance.new("Frame")
Root.Name = "Root"
Root.Size = UDim2.fromScale(1, 1)
Root.Position = UDim2.fromScale(0, 0)
Root.BackgroundColor3 = Color3.fromHex("#0B0E17")
Root.BorderSizePixel = 0
Root.Parent = ScreenGui

-- ==================== 1. HIGH-CONTRAST FULLSCREEN TOP BAR ====================
local TopHUD = Instance.new("Frame")
TopHUD.Name = "TopBar"
TopHUD.Size = UDim2.new(1, 0, 0.13, 0)
TopHUD.Position = UDim2.fromScale(0, 0)
TopHUD.BackgroundColor3 = THEME.Surface1
TopHUD.BorderSizePixel = 0
TopHUD.ZIndex = 20
TopHUD.Parent = Root
addPixelStroke(TopHUD, THEME.PixelBorder, 2)

local TopPad = Instance.new("UIPadding")
TopPad.PaddingTop = UDim.new(0, 8)
TopPad.PaddingBottom = UDim.new(0, 6)
TopPad.PaddingLeft = UDim.new(0, 96)
TopPad.PaddingRight = UDim.new(0, 14)
TopPad.Parent = TopHUD

local TopLayout = Instance.new("UIListLayout")
TopLayout.FillDirection = Enum.FillDirection.Horizontal
TopLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TopLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
TopLayout.SortOrder = Enum.SortOrder.LayoutOrder
TopLayout.Padding = UDim.new(0.012, 0)
TopLayout.Parent = TopHUD

-- ฝั่งซ้าย: แถบเลเวลและหลอด EXP (เว้นระยะซ้าย 96px หลบไอคอนเมนู Roblox มุมซ้ายบน)
local LevelBox = Instance.new("Frame")
LevelBox.Name = "LevelBox"
LevelBox.LayoutOrder = 1
LevelBox.Size = UDim2.fromScale(0.24, 1)
LevelBox.BackgroundColor3 = THEME.Surface2
LevelBox.BorderSizePixel = 0
LevelBox.Parent = TopHUD
addCorner(LevelBox, 6)
addPixelStroke(LevelBox, THEME.Gold, 2)

local LevelLabel = createText(LevelBox, {
	Text = "★ เลเวล 1",
	Size = UDim2.fromScale(0.90, 0.48),
	Position = UDim2.fromScale(0.05, 0.06),
	TextSize = 14,
	Font = Enum.Font.GothamBlack,
	Color = THEME.Gold,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 16,
})

local ExpTrack = Instance.new("Frame")
ExpTrack.Size = UDim2.fromScale(0.90, 0.26)
ExpTrack.Position = UDim2.fromScale(0.05, 0.62)
ExpTrack.BackgroundColor3 = THEME.Canvas
ExpTrack.BorderSizePixel = 0
ExpTrack.Parent = LevelBox
addCorner(ExpTrack, 2)
addPixelStroke(ExpTrack, THEME.PixelBorder, 1)

local ExpFill = Instance.new("Frame")
ExpFill.Size = UDim2.fromScale(0.1, 1)
ExpFill.BackgroundColor3 = THEME.Primary
ExpFill.BorderSizePixel = 0
ExpFill.Parent = ExpTrack
addCorner(ExpFill, 2)

-- แถบสกุลเงิน Dark-Obsidian & Champagne-Gold
local CurrencyBox = Instance.new("Frame")
CurrencyBox.Name = "CurrencyBox"
CurrencyBox.LayoutOrder = 2
CurrencyBox.Size = UDim2.fromScale(0.33, 1)
CurrencyBox.BackgroundColor3 = THEME.Surface2
CurrencyBox.BorderSizePixel = 0
CurrencyBox.Parent = TopHUD
addCorner(CurrencyBox, 18)
addPixelStroke(CurrencyBox, THEME.Gold, 1.5)

local GemsLabel = createText(CurrencyBox, {
	Text = "เพชร 3,600",
	Size = UDim2.fromScale(0.45, 0.80),
	Position = UDim2.fromScale(0.04, 0.10),
	TextSize = 14,
	Font = Enum.Font.GothamBlack,
	Color = Color3.fromRGB(186, 230, 253),
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 15,
})

local GoldLabel = createText(CurrencyBox, {
	Text = "ทอง 1,500",
	Size = UDim2.fromScale(0.45, 0.80),
	Position = UDim2.fromScale(0.51, 0.10),
	TextSize = 14,
	Font = Enum.Font.GothamBlack,
	Color = THEME.GoldBright,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 15,
})

local function createHudButton(text: string, layoutOrder: number, widthScale: number, bg: Color3): TextButton
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = layoutOrder
	btn.Size = UDim2.fromScale(widthScale, 0.92)
	btn.BackgroundColor3 = bg
	btn.Text = text
	btn.TextColor3 = THEME.TextMain
	btn.Font = Enum.Font.GothamBlack
	btn.TextSize = 13
	btn.TextScaled = true
	btn.AutoButtonColor = false
	btn.Parent = TopHUD
	local c = Instance.new("UITextSizeConstraint")
	c.MinTextSize = 8
	c.MaxTextSize = 14
	c.Parent = btn
	addCorner(btn, 10)
	addPixelStroke(btn, THEME.Gold, 1.5)
	attachSpringBounce(btn, "UIClick")
	return btn
end

local PauseBtn = createHudButton("หยุด", 3, 0.105, THEME.Surface2)
local SpeedBtn = createHudButton("ความเร็ว 1x", 4, 0.125, THEME.Surface2)
local AutoBtn = createHudButton("อัตโนมัติ: เปิด", 5, 0.152, THEME.Primary)

PauseBtn.MouseButton1Click:Connect(function()
	BattleCommand:FireServer({ Command = "TogglePause" })
end)
SpeedBtn.MouseButton1Click:Connect(function()
	BattleCommand:FireServer({ Command = "CycleSpeed" })
end)
AutoBtn.MouseButton1Click:Connect(function()
	BattleCommand:FireServer({ Command = "ToggleAuto" })
end)

-- ==================== 2. LEFT SIDEBAR MENU (11% WIDTH) ====================
local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.fromScale(0.11, 0.55)
Sidebar.Position = UDim2.fromScale(0, 0.13)
Sidebar.BackgroundColor3 = THEME.Surface1
Sidebar.BorderSizePixel = 0
Sidebar.ZIndex = 15
Sidebar.Parent = Root
addPixelStroke(Sidebar, THEME.PixelBorder, 2)

local SidePad = Instance.new("UIPadding")
SidePad.PaddingTop = UDim.new(0.03, 0)
SidePad.PaddingBottom = UDim.new(0.03, 0)
SidePad.PaddingLeft = UDim.new(0.08, 0)
SidePad.PaddingRight = UDim.new(0.08, 0)
SidePad.Parent = Sidebar

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0.024, 0)
SideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
SideLayout.VerticalAlignment = Enum.VerticalAlignment.Center
SideLayout.SortOrder = Enum.SortOrder.LayoutOrder
SideLayout.Parent = Sidebar

local MenuTabs = {
	{ Key = "Play", Icon = "⚔", Label = "เล่น" },
	{ Key = "Heroes", Icon = "★", Label = "ฮีโร่" },
	{ Key = "Bag", Icon = "◆", Label = "กระเป๋า" },
	{ Key = "Summon", Icon = "✦", Label = "อัญเชิญ" },
	{ Key = "Modes", Icon = "⚑", Label = "โหมดด่าน" },
}

local SidebarButtons: { [string]: TextButton } = {}
local SidebarBadges: { [string]: TextLabel } = {}

-- ==================== 3. CENTER 2D BATTLEFIELD (89% WIDTH) ====================
local ArenaContainer = Instance.new("Frame")
ArenaContainer.Name = "BattleArena"
ArenaContainer.Size = UDim2.fromScale(0.89, 0.55)
ArenaContainer.Position = UDim2.fromScale(0.11, 0.13)
ArenaContainer.BackgroundColor3 = Color3.fromRGB(17, 22, 38)
ArenaContainer.ClipsDescendants = true
ArenaContainer.BorderSizePixel = 0
ArenaContainer.Parent = Root

-- ตัวบอกคลื่นหลักเพียงชุดเดียว ยึดกึ่งกลางด้านบนของสนามรบ (Y = 0.03)
local WaveContainer = Instance.new("Frame")
WaveContainer.Name = "WaveIndicator"
WaveContainer.AnchorPoint = Vector2.new(0.5, 0)
WaveContainer.Size = UDim2.fromScale(0.36, 0.105)
WaveContainer.Position = UDim2.new(0.5, 0, 0.03, 0)
WaveContainer.BackgroundColor3 = THEME.Surface2
WaveContainer.BackgroundTransparency = 0.08
WaveContainer.BorderSizePixel = 0
WaveContainer.ZIndex = 34
WaveContainer.Parent = ArenaContainer
addCorner(WaveContainer, 10)
addPixelStroke(WaveContainer, THEME.Gold, 1.5)
local waveSizeConstraint = Instance.new("UISizeConstraint")
waveSizeConstraint.MinSize = Vector2.new(170, 28)
waveSizeConstraint.MaxSize = Vector2.new(360, 56)
waveSizeConstraint.Parent = WaveContainer

local WaveRingImg = Instance.new("ImageLabel")
WaveRingImg.AnchorPoint = Vector2.new(0, 0.5)
WaveRingImg.Size = UDim2.fromScale(0.14, 0.80)
WaveRingImg.Position = UDim2.fromScale(0.04, 0.5)
WaveRingImg.BackgroundTransparency = 1
WaveRingImg.ZIndex = 35
WaveRingImg.Parent = WaveContainer
local waveRingRatio = Instance.new("UIAspectRatioConstraint")
waveRingRatio.AspectRatio = 1
waveRingRatio.Parent = WaveRingImg
applyAtlasRect(WaveRingImg, "WaveOrbitalGauge", false)

local WaveLabel = createText(WaveContainer, {
	Text = "คลื่น 1 / WAVE 1",
	Size = UDim2.fromScale(0.76, 0.50),
	Position = UDim2.fromScale(0.20, 0.06),
	TextSize = 15,
	Font = Enum.Font.GothamBlack,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Left,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 16,
})
WaveLabel.ZIndex = 35

local BossCountdownLabel = createText(WaveContainer, {
	Text = "บอสในอีก 4 คลื่น",
	Size = UDim2.fromScale(0.76, 0.38),
	Position = UDim2.fromScale(0.20, 0.56),
	TextSize = 11,
	Font = Enum.Font.GothamBold,
	Color = Color3.fromRGB(251, 113, 133),
	XAlign = Enum.TextXAlignment.Left,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 12,
})
BossCountdownLabel.ZIndex = 35

local LeftSpawnZone = Instance.new("Frame")
LeftSpawnZone.Name = "LeftSpawnZone"
LeftSpawnZone.Size = UDim2.fromScale(0.42, 0.69)
LeftSpawnZone.Position = UDim2.fromScale(0.04, 0.27)
LeftSpawnZone.BackgroundTransparency = 1
LeftSpawnZone.ZIndex = 6
LeftSpawnZone.Parent = ArenaContainer

local RightSpawnZone = Instance.new("Frame")
RightSpawnZone.Name = "RightSpawnZone"
RightSpawnZone.Size = UDim2.fromScale(0.42, 0.69)
RightSpawnZone.Position = UDim2.fromScale(0.54, 0.27)
RightSpawnZone.BackgroundTransparency = 1
RightSpawnZone.ZIndex = 6
RightSpawnZone.Parent = ArenaContainer

-- ==================== 3A. TOP-CENTER DRAGON-CREST RAID BOSS HP + SHIELD + RAGE GAUGE HUD ====================
local BossHudFrame = Instance.new("Frame")
BossHudFrame.Name = "BossHudFrame"
BossHudFrame.AnchorPoint = Vector2.new(0.5, 0)
BossHudFrame.Position = UDim2.new(0.5, 0, 0.02, 0)
BossHudFrame.Size = UDim2.fromScale(0.64, 0.24)
BossHudFrame.BackgroundColor3 = Color3.fromRGB(13, 16, 28)
BossHudFrame.BackgroundTransparency = 0.06
BossHudFrame.Visible = false
BossHudFrame.ZIndex = 36
BossHudFrame.Parent = ArenaContainer
local bossHudConstraint = Instance.new("UISizeConstraint")
bossHudConstraint.MinSize = Vector2.new(260, 52)
bossHudConstraint.MaxSize = Vector2.new(520, 78)
bossHudConstraint.Parent = BossHudFrame
addCorner(BossHudFrame, 12)
addPixelStroke(BossHudFrame, THEME.Gold, 2)

local DragonCrestImg = Instance.new("ImageLabel")
DragonCrestImg.Name = "DragonBossCrest"
DragonCrestImg.AnchorPoint = Vector2.new(0, 0.5)
DragonCrestImg.Size = UDim2.fromScale(0.13, 0.84)
DragonCrestImg.Position = UDim2.fromScale(0.02, 0.5)
DragonCrestImg.BackgroundTransparency = 1
DragonCrestImg.ZIndex = 38
DragonCrestImg.Parent = BossHudFrame
local dragonCrestRatio = Instance.new("UIAspectRatioConstraint")
dragonCrestRatio.AspectRatio = 0.88
dragonCrestRatio.Parent = DragonCrestImg
applyAtlasRect(DragonCrestImg, "DragonBossCrest", false)

local BossHudTitle = createText(BossHudFrame, {
	Text = "BOSS W.1 · จักรพรรดิมังกรเพลิง",
	Size = UDim2.fromScale(0.49, 0.30),
	Position = UDim2.fromScale(0.15, 0.08),
	TextSize = 14,
	Font = Enum.Font.GothamBlack,
	Color = THEME.GoldBright,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 15,
})

local BossHudHpText = createText(BossHudFrame, {
	Text = "3,400 / 3,400",
	Size = UDim2.fromScale(0.32, 0.30),
	Position = UDim2.fromScale(0.65, 0.08),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	Color = Color3.fromRGB(254, 205, 211),
	XAlign = Enum.TextXAlignment.Right,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 13,
})

local BossHpTrack = Instance.new("Frame")
BossHpTrack.Size = UDim2.fromScale(0.82, 0.22)
BossHpTrack.Position = UDim2.fromScale(0.15, 0.43)
BossHpTrack.BackgroundColor3 = Color3.fromRGB(9, 6, 17)
BossHpTrack.BorderSizePixel = 0
BossHpTrack.Parent = BossHudFrame
addCorner(BossHpTrack, 4)
addPixelStroke(BossHpTrack, THEME.Gold, 1)

local BossHpFill = Instance.new("Frame")
BossHpFill.Size = UDim2.fromScale(1, 1)
BossHpFill.BackgroundColor3 = Color3.fromRGB(225, 29, 72)
BossHpFill.BorderSizePixel = 0
BossHpFill.Parent = BossHpTrack
addCorner(BossHpFill, 4)

local BossShieldFill = Instance.new("Frame")
BossShieldFill.AnchorPoint = Vector2.new(1, 0)
BossShieldFill.Position = UDim2.fromScale(1, 0)
BossShieldFill.Size = UDim2.fromScale(0, 1)
BossShieldFill.BackgroundColor3 = THEME.GoldBright
BossShieldFill.BorderSizePixel = 0
BossShieldFill.Parent = BossHpTrack
addCorner(BossShieldFill, 4)

local BossRageText = createText(BossHudFrame, {
	Text = "RAGE 0%",
	Size = UDim2.fromScale(0.16, 0.24),
	Position = UDim2.fromScale(0.15, 0.70),
	TextSize = 11,
	Font = Enum.Font.GothamBlack,
	Color = THEME.Gold,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 12,
})

local BossRageTrack = Instance.new("Frame")
BossRageTrack.Size = UDim2.fromScale(0.46, 0.14)
BossRageTrack.Position = UDim2.fromScale(0.32, 0.75)
BossRageTrack.BackgroundColor3 = Color3.fromRGB(10, 8, 18)
BossRageTrack.BorderSizePixel = 0
BossRageTrack.Parent = BossHudFrame
addCorner(BossRageTrack, 3)

local BossRageFill = Instance.new("Frame")
BossRageFill.Size = UDim2.fromScale(0, 1)
BossRageFill.BackgroundColor3 = Color3.fromRGB(249, 115, 22)
BossRageFill.BorderSizePixel = 0
BossRageFill.Parent = BossRageTrack
addCorner(BossRageFill, 3)

local BossDebuffText = createText(BossHudFrame, {
	Text = "",
	Size = UDim2.fromScale(0.18, 0.24),
	Position = UDim2.fromScale(0.79, 0.70),
	TextSize = 10,
	Color = Color3.fromRGB(253, 164, 175),
	XAlign = Enum.TextXAlignment.Right,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 11,
})

-- ==================== 3A-2. CRIMSON BOSS CALAMITY WARNING BANNER ====================
local BossWarningBanner = Instance.new("Frame")
BossWarningBanner.Name = "BossWarningBanner"
BossWarningBanner.AnchorPoint = Vector2.new(0.5, 0)
BossWarningBanner.Position = UDim2.new(0.5, 0, 0.26, 0)
BossWarningBanner.Size = UDim2.fromScale(0.58, 0.19)
BossWarningBanner.BackgroundColor3 = Color3.fromRGB(102, 10, 28)
BossWarningBanner.Visible = false
BossWarningBanner.ZIndex = 58
BossWarningBanner.Parent = ArenaContainer
addCorner(BossWarningBanner, 10)
addPixelStroke(BossWarningBanner, THEME.GoldBright, 2.5)

local BossWarningTitle = createText(BossWarningBanner, {
	Text = "คำเตือน: บอสกำลังใช้ท่าไม้ตาย!",
	Size = UDim2.fromScale(0.94, 0.46),
	Position = UDim2.fromScale(0.03, 0.08),
	TextSize = 16,
	Font = Enum.Font.GothamBlack,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 17,
})

local BossWarningSub = createText(BossWarningBanner, {
	Text = "",
	Size = UDim2.fromScale(0.94, 0.38),
	Position = UDim2.fromScale(0.03, 0.56),
	TextSize = 13,
	Color = THEME.TextMain,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 14,
})

-- ==================== 3A-3. WINGED OBSIDIAN-GOLD BOSS VICTORY LOOT MODAL ====================
local BossVictoryOverlay = Instance.new("Frame")
BossVictoryOverlay.Name = "BossVictoryOverlay"
BossVictoryOverlay.Size = UDim2.fromScale(1, 1)
BossVictoryOverlay.BackgroundColor3 = Color3.fromRGB(4, 6, 14)
BossVictoryOverlay.BackgroundTransparency = 0.22
BossVictoryOverlay.Visible = false
BossVictoryOverlay.ZIndex = 62
BossVictoryOverlay.Parent = ArenaContainer

local BossVictoryCard = Instance.new("Frame")
BossVictoryCard.AnchorPoint = Vector2.new(0.5, 0.5)
BossVictoryCard.Position = UDim2.fromScale(0.5, 0.5)
BossVictoryCard.Size = UDim2.fromScale(0.84, 0.88)
BossVictoryCard.BackgroundColor3 = THEME.Surface1
BossVictoryCard.ClipsDescendants = true
BossVictoryCard.Parent = BossVictoryOverlay
local victorySizeCon = Instance.new("UISizeConstraint")
victorySizeCon.MaxSize = Vector2.new(500, 320)
victorySizeCon.Parent = BossVictoryCard
addCorner(BossVictoryCard, 14)
addPixelStroke(BossVictoryCard, THEME.Gold, 2.5)

local VictoryArtFrame = Instance.new("ImageLabel")
VictoryArtFrame.Size = UDim2.fromScale(1, 0.25)
VictoryArtFrame.Position = UDim2.fromScale(0, 0.01)
VictoryArtFrame.BackgroundTransparency = 1
VictoryArtFrame.ImageTransparency = 0.22
VictoryArtFrame.Parent = BossVictoryCard
applyAtlasRect(VictoryArtFrame, "VictoryModalFrame", false)

local BossVictoryHeader = createText(BossVictoryCard, {
	Text = "VICTORY · พิชิตบอสเรดธาตุสำเร็จ!",
	Size = UDim2.fromScale(0.92, 0.12),
	Position = UDim2.fromScale(0.04, 0.06),
	TextSize = 19,
	Font = Enum.Font.GothamBlack,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 10,
	MaxTextSize = 20,
})

local BossVictorySub = createText(BossVictoryCard, {
	Text = "",
	Size = UDim2.fromScale(0.92, 0.09),
	Position = UDim2.fromScale(0.04, 0.18),
	TextSize = 13,
	Color = THEME.TextMuted,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 14,
})

local BossVictoryLootText = createText(BossVictoryCard, {
	Text = "",
	Size = UDim2.fromScale(0.90, 0.44),
	Position = UDim2.fromScale(0.05, 0.29),
	TextSize = 14,
	Color = THEME.TextMain,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 15,
})
BossVictoryLootText.TextWrapped = true

local LastVictoryElement: string = "Fire"
local LastVictoryWave: number = 1

local function makeVictoryBtn(text: string, xScale: number, bg: Color3, isPrimary: boolean?): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromScale(0.305, 0.16)
	b.Position = UDim2.fromScale(xScale, 0.79)
	b.BackgroundColor3 = bg
	b.Text = text
	b.TextColor3 = isPrimary and THEME.Canvas or THEME.TextMain
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 12
	b.TextScaled = true
	b.ClipsDescendants = true
	b.Parent = BossVictoryCard
	local bc = Instance.new("UITextSizeConstraint")
	bc.MinTextSize = 7
	bc.MaxTextSize = 13
	bc.Parent = b
	addCorner(b, 10)
	addPixelStroke(b, THEME.Gold, isPrimary and 2 or 1)
	attachSpringBounce(b, isPrimary and "SummonChime" or "UIClick")
	if isPrimary then
		attachGoldSheen(b)
	end
	return b
end

local NextWaveBtn = makeVictoryBtn("ท้าทาย Wave ถัดไป", 0.025, THEME.Gold, true)
local RepeatWaveBtn = makeVictoryBtn("ฟาร์ม Wave นี้ซ้ำ", 0.347, THEME.Surface2, false)
local BackModesBtn = makeVictoryBtn("เลือกบอสอื่น", 0.67, Color3.fromRGB(36, 46, 74), false)

-- ==================== 3B. LEFT-SIDE ANIME SKILL CUT-IN PANEL ====================
-- ยึดขอบซ้ายของสนามรบ (AnchorPoint = (0, 0.5), Position = UDim2.new(0, 0, 0.5, 0) ตอนแสดงผล) ไม่บดบังฝั่งศัตรู
local LeftSkillCutIn = Instance.new("Frame")
LeftSkillCutIn.Name = "LeftSkillCutIn"
LeftSkillCutIn.AnchorPoint = Vector2.new(0, 0.5)
LeftSkillCutIn.Position = UDim2.new(0, -230, 0.5, 0)
LeftSkillCutIn.Size = UDim2.fromOffset(210, 190)
LeftSkillCutIn.BackgroundColor3 = Color3.fromRGB(10, 13, 24)
LeftSkillCutIn.BorderSizePixel = 0
LeftSkillCutIn.ClipsDescendants = true
LeftSkillCutIn.Visible = false
LeftSkillCutIn.ZIndex = 65
LeftSkillCutIn.Parent = ArenaContainer
addCorner(LeftSkillCutIn, 6)

local CutInStroke = Instance.new("UIStroke")
CutInStroke.Name = "CutInStroke"
CutInStroke.Color = THEME.Primary
CutInStroke.Thickness = 3
CutInStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
CutInStroke.Parent = LeftSkillCutIn

local CutInGradient = Instance.new("UIGradient")
CutInGradient.Name = "CutInGradient"
CutInGradient.Rotation = 135
CutInGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 20, 62)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 16, 30)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(7, 9, 18)),
})
CutInGradient.Parent = LeftSkillCutIn

local CutInSpeedLayer = Instance.new("Frame")
CutInSpeedLayer.Name = "SpeedLines"
CutInSpeedLayer.Size = UDim2.fromScale(1, 1)
CutInSpeedLayer.BackgroundTransparency = 1
CutInSpeedLayer.ZIndex = 66
CutInSpeedLayer.Parent = LeftSkillCutIn

for i = 1, 5 do
	local line = Instance.new("Frame")
	line.Name = "Line_" .. tostring(i)
	line.Size = UDim2.new(0.85, 0, 0, (i % 2 == 0) and 3 or 2)
	line.Position = UDim2.new(-0.15, 0, 0.14 + (i - 1) * 0.15, 0)
	line.BackgroundColor3 = THEME.Primary
	line.BackgroundTransparency = 0.25
	line.BorderSizePixel = 0
	line.ZIndex = 66
	line.Parent = CutInSpeedLayer
end

local CutInAura = Instance.new("Frame")
CutInAura.Name = "AuraRing"
CutInAura.AnchorPoint = Vector2.new(0.5, 0.5)
CutInAura.Position = UDim2.fromScale(0.48, 0.44)
CutInAura.Size = UDim2.fromOffset(122, 122)
CutInAura.BackgroundTransparency = 0.82
CutInAura.BackgroundColor3 = THEME.Primary
CutInAura.ZIndex = 67
CutInAura.Parent = LeftSkillCutIn
addCorner(CutInAura, 999)
local CutInAuraStroke = Instance.new("UIStroke")
CutInAuraStroke.Name = "AuraStroke"
CutInAuraStroke.Color = THEME.Primary
CutInAuraStroke.Thickness = 2
CutInAuraStroke.Parent = CutInAura

local CutInPortrait = Instance.new("ImageLabel")
CutInPortrait.Name = "CutInPortrait"
CutInPortrait.AnchorPoint = Vector2.new(0.5, 0.5)
CutInPortrait.Position = UDim2.fromScale(0.48, 0.44)
CutInPortrait.Size = UDim2.fromOffset(136, 136)
CutInPortrait.BackgroundTransparency = 1
CutInPortrait.Image = SpriteConfig.MasterSheetId
CutInPortrait.ResampleMode = Enum.ResamplerMode.Pixelated
CutInPortrait.ScaleType = Enum.ScaleType.Fit
CutInPortrait.ZIndex = 68
CutInPortrait.Parent = LeftSkillCutIn

local CutInHeroTag = createText(LeftSkillCutIn, {
	Text = "✦ ชื่อฮีโร่",
	Size = UDim2.new(1, -18, 0, 20),
	Position = UDim2.fromOffset(10, 6),
	TextSize = 12,
	Font = Enum.Font.GothamBold,
	Color = THEME.TextMain,
})
CutInHeroTag.Name = "HeroTagLabel"
CutInHeroTag.ZIndex = 70
CutInHeroTag.TextStrokeTransparency = 0.2

local CutInBottomShade = Instance.new("Frame")
CutInBottomShade.Size = UDim2.new(1, 0, 0, 54)
CutInBottomShade.Position = UDim2.new(0, 0, 1, -54)
CutInBottomShade.BackgroundColor3 = Color3.fromRGB(7, 9, 18)
CutInBottomShade.BackgroundTransparency = 0.14
CutInBottomShade.BorderSizePixel = 0
CutInBottomShade.ZIndex = 69
CutInBottomShade.Parent = LeftSkillCutIn

local CutInSkillTag = createText(CutInBottomShade, {
	Text = "UR ULTIMATE · ท่าอัลติเมท",
	Size = UDim2.new(1, -16, 0, 14),
	Position = UDim2.fromOffset(10, 4),
	TextSize = 10,
	Font = Enum.Font.GothamBlack,
	Color = Color3.fromRGB(244, 63, 94),
})
CutInSkillTag.Name = "SkillTagLabel"
CutInSkillTag.ZIndex = 70

local CutInSkillName = createText(CutInBottomShade, {
	Text = "ชื่อท่าอัลติเมท UR",
	Size = UDim2.new(1, -16, 0, 28),
	Position = UDim2.fromOffset(10, 18),
	TextSize = 16,
	Font = Enum.Font.GothamBlack,
	Color = Color3.fromRGB(255, 255, 255),
})
CutInSkillName.Name = "SkillNameLabel"
CutInSkillName.ZIndex = 70
CutInSkillName.TextStrokeTransparency = 0.15
CutInSkillName.TextStrokeColor3 = Color3.fromRGB(5, 7, 14)

-- ==================== 4. PROPORTIONED BOTTOM PARTY DOCK & SUMMON BUTTON ====================
local BottomBar = Instance.new("Frame")
BottomBar.Name = "BottomSquadBar"
BottomBar.Size = UDim2.fromScale(1, 0.32)
BottomBar.Position = UDim2.fromScale(0, 0.68)
BottomBar.BackgroundColor3 = THEME.Surface1
BottomBar.BorderSizePixel = 0
BottomBar.ZIndex = 20
BottomBar.Parent = Root
addPixelStroke(BottomBar, THEME.PixelBorder, 2)

local BottomPad = Instance.new("UIPadding")
BottomPad.PaddingTop = UDim.new(0, 8)
BottomPad.PaddingBottom = UDim.new(0, 8)
BottomPad.PaddingLeft = UDim.new(0, 8)
BottomPad.PaddingRight = UDim.new(0, 8)
BottomPad.Parent = BottomBar

local BottomLayout = Instance.new("UIListLayout")
BottomLayout.FillDirection = Enum.FillDirection.Horizontal
BottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
BottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
BottomLayout.SortOrder = Enum.SortOrder.LayoutOrder
BottomLayout.Padding = UDim.new(0.012, 0)
BottomLayout.Parent = BottomBar

type SquadCardRefs = {
	Button: TextButton,
	PortraitBox: Frame,
	Portrait: ImageLabel,
	PortraitStroke: UIStroke,
	NameLabel: TextLabel,
	MetaLabel: TextLabel,
	HPFill: Frame,
	EnergyFill: Frame,
	ReadyHint: TextLabel,
}

local SquadCards: { SquadCardRefs } = {}

for slot = 1, 4 do
	local card = Instance.new("TextButton")
	card.Name = "HeroSlot_" .. tostring(slot)
	card.LayoutOrder = slot
	card.Size = UDim2.fromScale(0.185, 1)
	card.BackgroundColor3 = THEME.Surface2
	card.Text = ""
	card.AutoButtonColor = false
	card.ClipsDescendants = true
	card.Parent = BottomBar
	addCorner(card, 8)
	addPixelStroke(card, THEME.PixelBorder, 2)

	-- กรอบพอร์ตเทรตฮีโร่: ตัดจากแถวของฮีโร่ที่คอลัมน์ 0 (IDLE) แบบ ScaleType.Fit + Pixelated
	local portraitBox = Instance.new("Frame")
	portraitBox.Name = "PortraitBox"
	portraitBox.AnchorPoint = Vector2.new(0, 0.5)
	portraitBox.Size = UDim2.fromScale(0.32, 0.66)
	portraitBox.Position = UDim2.fromScale(0.05, 0.5)
	portraitBox.BackgroundColor3 = THEME.Canvas
	portraitBox.BorderSizePixel = 0
	portraitBox.ClipsDescendants = true
	portraitBox.Parent = card
	local pRatio = Instance.new("UIAspectRatioConstraint")
	pRatio.AspectRatio = 1
	pRatio.Parent = portraitBox
	addCorner(portraitBox, 6)

	local portraitStroke = Instance.new("UIStroke")
	portraitStroke.Color = THEME.PixelBorder
	portraitStroke.Thickness = 2
	portraitStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	portraitStroke.Parent = portraitBox

	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.Size = UDim2.fromScale(1, 1)
	portrait.BackgroundTransparency = 1
	portrait.Image = SpriteConfig.MasterSheetId
	portrait.ResampleMode = Enum.ResamplerMode.Pixelated
	portrait.ScaleType = Enum.ScaleType.Fit
	portrait.Visible = false
	portrait.Parent = portraitBox

	local nameLbl = createText(card, {
		Text = "ว่าง",
		Size = UDim2.fromScale(0.55, 0.22),
		Position = UDim2.fromScale(0.41, 0.08),
		TextSize = 14,
		Scaled = true,
		MinTextSize = 7,
		MaxTextSize = 15,
	})

	local metaLbl = createText(card, {
		Text = "ธาตุ - · ★1 · Lv.1",
		Size = UDim2.fromScale(0.55, 0.17),
		Position = UDim2.fromScale(0.41, 0.31),
		TextSize = 11,
		Color = THEME.TextMuted,
		Scaled = true,
		MinTextSize = 7,
		MaxTextSize = 12,
	})

	local hpTrack = Instance.new("Frame")
	hpTrack.Size = UDim2.fromScale(0.55, 0.09)
	hpTrack.Position = UDim2.fromScale(0.41, 0.52)
	hpTrack.BackgroundColor3 = THEME.Canvas
	hpTrack.BorderSizePixel = 0
	hpTrack.Parent = card
	addCorner(hpTrack, 3)

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = THEME.HP
	hpFill.BorderSizePixel = 0
	hpFill.Parent = hpTrack
	addCorner(hpFill, 3)

	local enTrack = Instance.new("Frame")
	enTrack.Size = UDim2.fromScale(0.55, 0.09)
	enTrack.Position = UDim2.fromScale(0.41, 0.65)
	enTrack.BackgroundColor3 = THEME.Canvas
	enTrack.BorderSizePixel = 0
	enTrack.Parent = card
	addCorner(enTrack, 3)

	local enFill = Instance.new("Frame")
	enFill.Size = UDim2.fromScale(0.35, 1)
	enFill.BackgroundColor3 = THEME.Energy
	enFill.BorderSizePixel = 0
	enFill.Parent = enTrack
	addCorner(enFill, 3)

	local readyHint = createText(card, {
		Text = "สกิลพร้อม",
		Size = UDim2.fromScale(0.55, 0.18),
		Position = UDim2.fromScale(0.41, 0.77),
		TextSize = 12,
		Font = Enum.Font.GothamBlack,
		Color = THEME.Energy,
		XAlign = Enum.TextXAlignment.Left,
		Scaled = true,
		MinTextSize = 7,
		MaxTextSize = 13,
	})
	readyHint.Visible = false

	card.MouseButton1Click:Connect(function()
		BattleCommand:FireServer({ Command = "CastUltimate", SlotIndex = slot })
	end)

	SquadCards[slot] = {
		Button = card,
		PortraitBox = portraitBox,
		Portrait = portrait,
		PortraitStroke = portraitStroke,
		NameLabel = nameLbl,
		MetaLabel = metaLbl,
		HPFill = hpFill,
		EnergyFill = enFill,
		ReadyHint = readyHint,
	}
end

local QuickSummonBtn = Instance.new("TextButton")
QuickSummonBtn.Name = "QuickSummonButton"
QuickSummonBtn.LayoutOrder = 5
QuickSummonBtn.Size = UDim2.fromScale(0.21, 1)
QuickSummonBtn.BackgroundColor3 = Color3.fromRGB(20, 24, 44)
QuickSummonBtn.Text = ""
QuickSummonBtn.ClipsDescendants = true
QuickSummonBtn.Parent = BottomBar
addCorner(QuickSummonBtn, 12)
addPixelStroke(QuickSummonBtn, THEME.Gold, 2)
attachSpringBounce(QuickSummonBtn, "SummonChime")
attachGoldSheen(QuickSummonBtn)

-- วงแหวนเวทมนตร์สีทองเรืองแสงภายในปุ่ม SUMMON · อัญเชิญ มุมขวาล่าง
local SummonGlowCircle = Instance.new("Frame")
SummonGlowCircle.Name = "GoldMagicGlow"
SummonGlowCircle.AnchorPoint = Vector2.new(0.5, 0.5)
SummonGlowCircle.Position = UDim2.fromScale(0.5, 0.40)
SummonGlowCircle.Size = UDim2.fromScale(0.56, 0.62)
SummonGlowCircle.BackgroundColor3 = THEME.GoldBright
SummonGlowCircle.BackgroundTransparency = 0.84
SummonGlowCircle.Parent = QuickSummonBtn
local glowRatio = Instance.new("UIAspectRatioConstraint")
glowRatio.AspectRatio = 1
glowRatio.Parent = SummonGlowCircle
addCorner(SummonGlowCircle, 999)
addPixelStroke(SummonGlowCircle, THEME.GoldBright, 2.5)

local SummonMagicRune = Instance.new("Frame")
SummonMagicRune.Name = "GoldMagicRune"
SummonMagicRune.AnchorPoint = Vector2.new(0.5, 0.5)
SummonMagicRune.Position = UDim2.fromScale(0.5, 0.40)
SummonMagicRune.Size = UDim2.fromScale(0.40, 0.44)
SummonMagicRune.Rotation = 45
SummonMagicRune.BackgroundTransparency = 1
SummonMagicRune.Parent = QuickSummonBtn
local runeRatio = Instance.new("UIAspectRatioConstraint")
runeRatio.AspectRatio = 1
runeRatio.Parent = SummonMagicRune
addPixelStroke(SummonMagicRune, THEME.Gold, 1.5)

local SummonOrbitalImg = Instance.new("ImageLabel")
SummonOrbitalImg.AnchorPoint = Vector2.new(0.5, 0.5)
SummonOrbitalImg.Position = UDim2.fromScale(0.5, 0.40)
SummonOrbitalImg.Size = UDim2.fromScale(0.52, 0.58)
SummonOrbitalImg.BackgroundTransparency = 1
SummonOrbitalImg.ImageColor3 = THEME.GoldBright
SummonOrbitalImg.ZIndex = 3
SummonOrbitalImg.Parent = QuickSummonBtn
local orbitalRatio = Instance.new("UIAspectRatioConstraint")
orbitalRatio.AspectRatio = 1
orbitalRatio.Parent = SummonOrbitalImg
applyAtlasRect(SummonOrbitalImg, "CosmicSummonBtn", false)

createText(QuickSummonBtn, {
	Text = "SUMMON · อัญเชิญ",
	Size = UDim2.fromScale(0.90, 0.21),
	Position = UDim2.fromScale(0.05, 0.75),
	TextSize = 14,
	Font = Enum.Font.GothamBlack,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 15,
}).ZIndex = 4

-- หมุนวงแหวนเวทมนตร์สีทองของปุ่ม Summon และ Wave Gauge แบบต่อเนื่อง
RunService.RenderStepped:Connect(function(dt: number)
	SummonOrbitalImg.Rotation = (SummonOrbitalImg.Rotation + dt * 22) % 360
	SummonMagicRune.Rotation = (SummonMagicRune.Rotation - dt * 16) % 360
	WaveRingImg.Rotation = (WaveRingImg.Rotation - dt * 14) % 360
end)

-- ==================== 5. 30-FRAME FLIPBOOK GACHA CUTSCENE OVERLAY ====================
local VFX_SHEET_ID = "rbxassetid://100180332817277" -- หรือ ID แผ่น VFX Flipbook ของคุณ
local FRAMES_X = 6  -- 6 เฟรมต่อแถว
local FRAMES_Y = 5  -- 5 แถว (รวม 30 เฟรม)
local CELL_W = 320  -- ขนาดเฟรมกว้าง
local CELL_H = 180  -- ขนาดเฟรมสูง

local HERO_ROLE_META = {
	Striker = { RectKey = "RoleStriker", NameEN = "ASSASSIN / STRIKER", NameThai = "นักฆ่า / นักโจมตี" },
	Vanguard = { RectKey = "RoleVanguard", NameEN = "VANGUARD", NameThai = "ผู้พิทักษ์แนวหน้า" },
	Ranger = { RectKey = "RoleRanger", NameEN = "RANGER", NameThai = "พลยิงระยะไกล" },
	Healer = { RectKey = "RoleHealer", NameEN = "HEALER", NameThai = "นักฟื้นฟู" },
	Arcane = { RectKey = "RoleArcane", NameEN = "ARCANE MAGE", NameThai = "จอมเวทอาร์เคน" },
	Support = { RectKey = "RoleSupport", NameEN = "SUPPORT", NameThai = "สายสนับสนุน" },
}

local function resolveHeroRoleKey(heroDef: any): string
	if not heroDef then return "Striker" end
	if heroDef.UltimateTargetType == "TeamHealAndStrike" then return "Healer" end
	if heroDef.AttackType == "Ranged" and heroDef.Element == "Dark" then return "Arcane" end
	if heroDef.AttackType == "Ranged" then return "Ranger" end
	if (heroDef.BaseDEF or 0) >= 120 or heroDef.Id == "AntiMagicKnight" then return "Vanguard" end
	if heroDef.Element == "Wind" then return "Support" end
	return "Striker"
end

local GachaCutsceneOverlay = Instance.new("Frame")
GachaCutsceneOverlay.Name = "GachaCutsceneOverlay"
GachaCutsceneOverlay.Size = UDim2.fromScale(1, 1)
GachaCutsceneOverlay.BackgroundColor3 = Color3.fromRGB(5, 7, 14)
GachaCutsceneOverlay.Visible = false
GachaCutsceneOverlay.ZIndex = 90
GachaCutsceneOverlay.Parent = Root

local CutsceneVfxLayer = Instance.new("Frame")
CutsceneVfxLayer.Size = UDim2.fromScale(1, 1)
CutsceneVfxLayer.BackgroundTransparency = 1
CutsceneVfxLayer.ZIndex = 91
CutsceneVfxLayer.Parent = GachaCutsceneOverlay

local SkipCutsceneBtn = Instance.new("TextButton")
SkipCutsceneBtn.Name = "SkipButton"
SkipCutsceneBtn.Size = UDim2.new(0, 124, 0, 40)
SkipCutsceneBtn.Position = UDim2.new(1, -144, 0, 22)
SkipCutsceneBtn.BackgroundColor3 = THEME.Surface2
SkipCutsceneBtn.Text = "ข้าม (Skip) >>"
SkipCutsceneBtn.TextColor3 = THEME.GoldBright
SkipCutsceneBtn.Font = Enum.Font.GothamBlack
SkipCutsceneBtn.TextSize = 14
SkipCutsceneBtn.ZIndex = 99
SkipCutsceneBtn.Parent = GachaCutsceneOverlay
addCorner(SkipCutsceneBtn, 6)
addPixelStroke(SkipCutsceneBtn, THEME.Gold, 2)

local cutsceneSkipped = false
SkipCutsceneBtn.MouseButton1Click:Connect(function()
	cutsceneSkipped = true
end)

local function waitCutscene(seconds: number): boolean
	local elapsed = 0
	while elapsed < seconds do
		if cutsceneSkipped then
			return true
		end
		elapsed += task.wait(0.03)
	end
	return cutsceneSkipped
end

local function PlaySummonFlipbook(imageLabel: ImageLabel, onComplete: (() -> ())?)
	local fps = 30
	local frameTime = 1 / fps
	local totalFrames = FRAMES_X * FRAMES_Y

	for frame = 0, totalFrames - 1 do
		if cutsceneSkipped or not imageLabel.Parent then
			break
		end
		local col = frame % FRAMES_X
		local row = math.floor(frame / FRAMES_X)
		imageLabel.ImageRectOffset = Vector2.new(col * CELL_W, row * CELL_H)
		imageLabel.ImageRectSize = Vector2.new(CELL_W, CELL_H)
		task.wait(frameTime)
	end
	if onComplete then onComplete() end
end

local function playGachaCutscene(results: { any })
	cutsceneSkipped = false
	for _, c in ipairs(CutsceneVfxLayer:GetChildren()) do
		c:Destroy()
	end

	-- หาระดับความหายากสูงสุดที่สุ่มได้ในรอบนี้เพื่อกำหนดคัตซีน
	local bestItem = results[1]
	local bestRank = 0
	for _, item in ipairs(results) do
		local rank = HeroConfig.RarityOrder[item.Rarity] or 1
		if rank > bestRank then
			bestRank = rank
			bestItem = item
		end
	end

	local rarity: HeroConfig.RarityType = bestItem and bestItem.Rarity or "R"
	local heroDef = bestItem and HeroConfig.GetHero(bestItem.HeroId)
	local rarityColor = HeroConfig.RarityInfo[rarity].Color
	local isUR = rarity == "UR"
	local elem = heroDef and HeroConfig.ElementInfo[heroDef.Element] or HeroConfig.ElementInfo.Fire
	local roleKey = resolveHeroRoleKey(heroDef)
	local roleMeta = HERO_ROLE_META[roleKey] or HERO_ROLE_META.Striker

	GachaCutsceneOverlay.Visible = true
	GachaCutsceneOverlay.BackgroundColor3 = Color3.fromRGB(5, 7, 14)
	playUiSfx("SummonChime")

	-- เลเยอร์ VFX Flipbook 30 เฟรม (6x5 @ 30 FPS) เล่นประสานงานตลอดลำดับอัญเชิญ
	local flipbookImg = Instance.new("ImageLabel")
	flipbookImg.Name = "SummonVfxFlipbook"
	flipbookImg.AnchorPoint = Vector2.new(0.5, 0.5)
	flipbookImg.Position = UDim2.fromScale(0.5, 0.5)
	flipbookImg.Size = UDim2.fromScale(1, 1)
	flipbookImg.BackgroundTransparency = 1
	flipbookImg.Image = VFX_SHEET_ID
	flipbookImg.ImageTransparency = isUR and 0.28 or 0.42
	flipbookImg.ScaleType = Enum.ScaleType.Crop
	flipbookImg.ZIndex = 92
	flipbookImg.Parent = CutsceneVfxLayer
	task.spawn(function()
		PlaySummonFlipbook(flipbookImg, function()
			if flipbookImg.Parent then
				TweenService:Create(flipbookImg, TweenInfo.new(0.25), { ImageTransparency = 1 }):Play()
			end
		end)
	end)

	-- ==================== PHASE 1 & 2: CONVERGENCE RITUAL & PRISMATIC CRYSTAL BURST ====================
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(80, 80)
	ring.BackgroundTransparency = 0.78
	ring.BackgroundColor3 = rarityColor
	ring.ZIndex = 93
	ring.Parent = CutsceneVfxLayer
	addCorner(ring, 999)
	addPixelStroke(ring, rarityColor, 4)

	TweenService:Create(ring, TweenInfo.new(0.52, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(isUR and 460 or (rarity == "SSR" and 360 or 260), isUR and 460 or (rarity == "SSR" and 360 or 260)),
	}):Play()

	if isUR or rarity == "SSR" then
		local beam = Instance.new("Frame")
		beam.AnchorPoint = Vector2.new(0.5, 0.5)
		beam.Position = UDim2.fromScale(0.5, 0.5)
		beam.Size = UDim2.new(0, 26, 1, 0)
		beam.BackgroundColor3 = isUR and Color3.fromRGB(232, 121, 249) or Color3.fromRGB(251, 191, 36)
		beam.BorderSizePixel = 0
		beam.ZIndex = 93
		beam.Parent = CutsceneVfxLayer
		TweenService:Create(beam, TweenInfo.new(0.45, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, isUR and 340 or 240, 1, 0),
			BackgroundTransparency = 0.45,
		}):Play()

		local prismColors = isUR
			and { Color3.fromRGB(244, 63, 94), Color3.fromRGB(250, 204, 21), Color3.fromRGB(56, 189, 248), Color3.fromRGB(168, 85, 247) }
			or { Color3.fromRGB(250, 204, 21), Color3.fromRGB(245, 158, 11) }
		for idx, col in ipairs(prismColors) do
			local waveRing = Instance.new("Frame")
			waveRing.AnchorPoint = Vector2.new(0.5, 0.5)
			waveRing.Position = UDim2.fromScale(0.5, 0.5)
			waveRing.Size = UDim2.fromOffset(48, 48)
			waveRing.BackgroundTransparency = 1
			waveRing.ZIndex = 93
			waveRing.Parent = CutsceneVfxLayer
			addCorner(waveRing, 999)
			addPixelStroke(waveRing, col, 5)
			TweenService:Create(waveRing, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(820 + idx * 110, 820 + idx * 110),
			}):Play()
		end

		-- จอสั่นรับแรงระเบิดปริซึม
		for _ = 1, 8 do
			if waitCutscene(0.04) then break end
			CutsceneVfxLayer.Position = UDim2.fromOffset(math.random(-10, 10), math.random(-10, 10))
		end
		CutsceneVfxLayer.Position = UDim2.fromOffset(0, 0)
		if waitCutscene(0.45) then
			GachaCutsceneOverlay.Visible = false
			return
		end
		beam:Destroy()
	else
		if waitCutscene(0.55) then
			GachaCutsceneOverlay.Visible = false
			return
		end
	end
	ring:Destroy()

	-- ==================== PHASE 3 (UR+ PULLS ONLY): ELEMENT & CLASS PRELUDE ====================
	if isUR and heroDef then
		local preludeStage = Instance.new("Frame")
		preludeStage.Name = "ElementClassPrelude"
		preludeStage.Size = UDim2.fromScale(1, 1)
		preludeStage.BackgroundTransparency = 1
		preludeStage.ZIndex = 95
		preludeStage.Parent = CutsceneVfxLayer

		-- 3A. แสดงตราธาตุ (Element Crest) ก่อนเป็นเวลา 0.45s
		local elemHolder = Instance.new("Frame")
		elemHolder.AnchorPoint = Vector2.new(0.5, 0.5)
		elemHolder.Position = UDim2.fromScale(0.5, 0.46)
		elemHolder.Size = UDim2.fromOffset(132, 132)
		elemHolder.BackgroundTransparency = 1
		elemHolder.ZIndex = 96
		elemHolder.Parent = preludeStage

		local elemImg = Instance.new("ImageLabel")
		elemImg.Size = UDim2.fromScale(1, 1)
		elemImg.BackgroundTransparency = 1
		elemImg.ZIndex = 96
		elemImg.Parent = elemHolder
		applyAtlasRect(elemImg, "Elem" .. heroDef.Element, false)

		local elemScale = Instance.new("UIScale")
		elemScale.Scale = 2.0
		elemScale.Parent = elemHolder
		TweenService:Create(elemScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

		local preludeLabel = createText(preludeStage, {
			Text = string.format("%s ELEMENT  ·  ธาตุ%s", string.upper(heroDef.Element), elem.NameThai),
			Size = UDim2.new(1, 0, 0, 36),
			Position = UDim2.new(0, 0, 0.63, 0),
			TextSize = 22,
			Font = Enum.Font.GothamBlack,
			Color = elem.Color,
			XAlign = Enum.TextXAlignment.Center,
		})
		preludeLabel.ZIndex = 96
		playUiSfx("UIClick")

		if waitCutscene(0.45) then
			GachaCutsceneOverlay.Visible = false
			return
		end

		-- 3B. แสดงตราคลาส/สายอาชีพทรงเพชร (Class/Role Diamond Badge) ต่อเป็นเวลา 0.45s
		elemHolder.Visible = false
		local roleHolder = Instance.new("Frame")
		roleHolder.AnchorPoint = Vector2.new(0.5, 0.5)
		roleHolder.Position = UDim2.fromScale(0.5, 0.46)
		roleHolder.Size = UDim2.fromOffset(136, 136)
		roleHolder.BackgroundTransparency = 1
		roleHolder.ZIndex = 96
		roleHolder.Parent = preludeStage

		local roleImg = Instance.new("ImageLabel")
		roleImg.Size = UDim2.fromScale(1, 1)
		roleImg.BackgroundTransparency = 1
		roleImg.ZIndex = 96
		roleImg.Parent = roleHolder
		applyAtlasRect(roleImg, roleMeta.RectKey, false)

		local roleScale = Instance.new("UIScale")
		roleScale.Scale = 2.0
		roleScale.Parent = roleHolder
		TweenService:Create(roleScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()

		preludeLabel.Text = string.format("CLASS: %s  ·  %s", roleMeta.NameEN, roleMeta.NameThai)
		preludeLabel.TextColor3 = THEME.GoldBright
		playUiSfx("UIClick")

		if waitCutscene(0.45) then
			GachaCutsceneOverlay.Visible = false
			return
		end

		-- 3C. ล็อกทั้ง 2 ตราร่วมกันในวงแหวนเวทเรืองแสง (0.35s) ก่อนเข้าสู่เงา Silhouette
		local arcaneRing = Instance.new("Frame")
		arcaneRing.AnchorPoint = Vector2.new(0.5, 0.5)
		arcaneRing.Position = UDim2.fromScale(0.5, 0.46)
		arcaneRing.Size = UDim2.fromOffset(310, 124)
		arcaneRing.BackgroundColor3 = Color3.fromRGB(32, 22, 54)
		arcaneRing.BackgroundTransparency = 0.55
		arcaneRing.ZIndex = 95
		arcaneRing.Parent = preludeStage
		addCorner(arcaneRing, 999)
		addPixelStroke(arcaneRing, THEME.GoldBright, 3)

		elemHolder.Visible = true
		elemHolder.Size = UDim2.fromOffset(96, 96)
		roleHolder.Size = UDim2.fromOffset(96, 96)
		elemHolder.Position = UDim2.new(0.5, -62, 0.46, 0)
		roleHolder.Position = UDim2.new(0.5, 62, 0.46, 0)
		preludeLabel.Text = string.format("%s  ·  %s", string.upper(heroDef.Element), roleMeta.NameEN)
		playUiSfx("SummonChime")

		if waitCutscene(0.35) then
			GachaCutsceneOverlay.Visible = false
			return
		end
		preludeStage:Destroy()
	end

	-- ==================== PHASE 4 (0.45s): PURE-BLACK COL 0 SILHOUETTE + PRISMATIC LIGHTNING CRACKS ====================
	if heroDef then
		local silStage = Instance.new("Frame")
		silStage.Name = "SilhouetteStage"
		silStage.Size = UDim2.fromScale(1, 1)
		silStage.BackgroundTransparency = 1
		silStage.ZIndex = 95
		silStage.Parent = CutsceneVfxLayer

		-- สายฟ้าปริซึมแตกร้าวรอบเงาสีดำ
		local crackColors = isUR
			and { Color3.fromRGB(255, 242, 204), Color3.fromRGB(232, 121, 249), Color3.fromRGB(56, 189, 248), Color3.fromRGB(244, 63, 94) }
			or { rarityColor, THEME.GoldBright }
		for i = 1, 6 do
			local crack = Instance.new("Frame")
			crack.AnchorPoint = Vector2.new(0.5, 0.5)
			crack.Position = UDim2.fromScale(0.5, 0.48)
			crack.Size = UDim2.fromOffset(5, 280)
			crack.Rotation = (i - 1) * 30 + math.random(-8, 8)
			crack.BackgroundColor3 = crackColors[((i - 1) % #crackColors) + 1]
			crack.BorderSizePixel = 0
			crack.ZIndex = 96
			crack.Parent = silStage
			TweenService:Create(crack, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(2, 420),
				BackgroundTransparency = 0.25,
			}):Play()
		end

		-- ใช้ Normal Standing Idle Pose (Col 0) เท่านั้น ไม่ใช้ Col 2!
		local silSprite = Instance.new("ImageLabel")
		silSprite.Name = "HeroSilhouetteIdle"
		silSprite.AnchorPoint = Vector2.new(0.5, 0.5)
		silSprite.Position = UDim2.fromScale(0.5, 0.48)
		silSprite.Size = UDim2.fromOffset(144, 144)
		silSprite.BackgroundTransparency = 1
		silSprite.ImageColor3 = Color3.fromRGB(0, 0, 0) -- Pure-black silhouette
		silSprite.ZIndex = 97
		silSprite.Parent = silStage
		SpriteAnimator.ApplyPortrait(silSprite, heroDef.Id, SpriteConfig.Columns.IDLE)

		if waitCutscene(0.45) then
			GachaCutsceneOverlay.Visible = false
			return
		end
		silStage:Destroy()

		-- ==================== PHASE 5: FULL-COLOR COL 0 AT 2.3x SCALE INSIDE WINGED GOLD CARD FRAME ====================
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = Color3.fromRGB(255, 248, 224)
		flash.BackgroundTransparency = 0.05
		flash.ZIndex = 98
		flash.Parent = CutsceneVfxLayer
		TweenService:Create(flash, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
		}):Play()
		playUiSfx(isUR and "VictoryFanfare" or "SummonChime")

		local revealContainer = Instance.new("Frame")
		revealContainer.AnchorPoint = Vector2.new(0.5, 0.5)
		revealContainer.Position = UDim2.fromScale(0.5, 0.47)
		revealContainer.Size = UDim2.fromOffset(520, 420)
		revealContainer.BackgroundTransparency = 1
		revealContainer.ZIndex = 96
		revealContainer.Parent = CutsceneVfxLayer

		-- ปีกทองซ้าย-ขวา (Winged Gold Card Frame)
		for _, side in ipairs({ -1, 1 }) do
			local wing = Instance.new("Frame")
			wing.AnchorPoint = Vector2.new(0.5, 0.5)
			wing.Position = UDim2.new(0.5, side * 140, 0.42, 0)
			wing.Size = UDim2.fromOffset(118, 178)
			wing.Rotation = side * -12
			wing.BackgroundColor3 = isUR and THEME.Gold or rarityColor
			wing.BackgroundTransparency = 0.22
			wing.ZIndex = 96
			wing.Parent = revealContainer
			addCorner(wing, 24)
			addPixelStroke(wing, THEME.GoldBright, 2.5)
			TweenService:Create(wing, TweenInfo.new(0.46, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Position = UDim2.new(0.5, side * 168, 0.40, 0),
				Rotation = side * -6,
			}):Play()
		end

		-- การ์ดขอบทองสองชั้นตรงกลาง
		local goldCard = Instance.new("Frame")
		goldCard.Name = "WingedGoldCardFrame"
		goldCard.AnchorPoint = Vector2.new(0.5, 0.5)
		goldCard.Position = UDim2.new(0.5, 0, 0.42, 0)
		goldCard.Size = UDim2.fromOffset(252, 294)
		goldCard.BackgroundColor3 = Color3.fromRGB(16, 20, 36)
		goldCard.ClipsDescendants = true
		goldCard.ZIndex = 97
		goldCard.Parent = revealContainer
		addCorner(goldCard, 12)
		addPixelStroke(goldCard, isUR and THEME.GoldBright or rarityColor, 3)
		attachGoldSheen(goldCard)

		-- มุมบนซ้าย-ขวาของการ์ด: ตรา Rarity + ตราธาตุ + ตราคลาส
		createText(goldCard, {
			Text = "[" .. rarity .. "]",
			Size = UDim2.fromOffset(74, 24),
			Position = UDim2.fromOffset(12, 10),
			TextSize = 15,
			Font = Enum.Font.GothamBlack,
			Color = rarityColor,
		}).ZIndex = 98

		local cardElemIcon = Instance.new("ImageLabel")
		cardElemIcon.Size = UDim2.fromOffset(24, 24)
		cardElemIcon.Position = UDim2.new(1, -64, 0, 10)
		cardElemIcon.BackgroundTransparency = 1
		cardElemIcon.ZIndex = 98
		cardElemIcon.Parent = goldCard
		applyAtlasRect(cardElemIcon, "Elem" .. heroDef.Element, false)

		local cardRoleIcon = Instance.new("ImageLabel")
		cardRoleIcon.Size = UDim2.fromOffset(24, 24)
		cardRoleIcon.Position = UDim2.new(1, -34, 0, 10)
		cardRoleIcon.BackgroundTransparency = 1
		cardRoleIcon.ZIndex = 98
		cardRoleIcon.Parent = goldCard
		applyAtlasRect(cardRoleIcon, roleMeta.RectKey, false)

		-- ตัวละครยืนท่า Normal Standing Idle (Col 0) สีเต็ม ขยายระดับ 2.3x กลางการ์ด!
		local heroRevealImg = Instance.new("ImageLabel")
		heroRevealImg.Name = "HeroIdleReveal23x"
		heroRevealImg.AnchorPoint = Vector2.new(0.5, 0.5)
		heroRevealImg.Position = UDim2.fromScale(0.5, 0.52)
		heroRevealImg.Size = UDim2.fromOffset(78, 78) -- Base 78px x 2.3 scale = ~180px crisp pixel reveal
		heroRevealImg.BackgroundTransparency = 1
		heroRevealImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
		heroRevealImg.ZIndex = 98
		heroRevealImg.Parent = goldCard
		SpriteAnimator.ApplyPortrait(heroRevealImg, heroDef.Id, SpriteConfig.Columns.IDLE)

		local revealScale = Instance.new("UIScale")
		revealScale.Scale = 0.85
		revealScale.Parent = heroRevealImg
		TweenService:Create(revealScale, TweenInfo.new(0.44, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 2.3,
		}):Play()

		-- ป้ายชื่อ, ระดับหายาก, ธาตุ และคลาสใต้การ์ดปีกทอง
		createText(revealContainer, {
			Text = heroDef.NameThai,
			Size = UDim2.new(1, 0, 0, 38),
			Position = UDim2.new(0, 0, 0.79, 0),
			TextSize = 30,
			Font = Enum.Font.GothamBlack,
			Color = THEME.TextMain,
			XAlign = Enum.TextXAlignment.Center,
		}).ZIndex = 98

		createText(revealContainer, {
			Text = string.format("[%s] · ธาตุ%s · %s (%s)", rarity, elem.NameThai, roleMeta.NameThai, roleMeta.NameEN),
			Size = UDim2.new(1, 0, 0, 26),
			Position = UDim2.new(0, 0, 0.89, 0),
			TextSize = 15,
			Font = Enum.Font.GothamBold,
			Color = THEME.GoldBright,
			XAlign = Enum.TextXAlignment.Center,
		}).ZIndex = 98

		waitCutscene(isUR and 1.85 or 1.35)
	end

	GachaCutsceneOverlay.Visible = false
end

-- ==================== 6. MODAL OVERLAY (ฮีโร่ / กระเป๋า / อัญเชิญ / โหมด) ====================
local OverlayModal = Instance.new("Frame")
OverlayModal.Name = "OverlayModal"
OverlayModal.Size = UDim2.fromScale(0.875, 0.53)
OverlayModal.Position = UDim2.fromScale(0.115, 0.14)
OverlayModal.BackgroundColor3 = THEME.Surface1
OverlayModal.Visible = false
OverlayModal.ZIndex = 40
OverlayModal.Parent = Root
addCorner(OverlayModal, 10)
addPixelStroke(OverlayModal, THEME.Primary, 2)

local ModalHeader = createText(OverlayModal, {
	Text = "หน้าต่างระบบ",
	Size = UDim2.new(1, -100, 0, 36),
	Position = UDim2.new(0, 20, 0, 12),
	TextSize = 20,
})

local CloseModalBtn = Instance.new("TextButton")
CloseModalBtn.Size = UDim2.new(0, 82, 0, 32)
CloseModalBtn.Position = UDim2.new(1, -96, 0, 14)
CloseModalBtn.BackgroundColor3 = THEME.Surface2
CloseModalBtn.Text = "ปิด"
CloseModalBtn.TextColor3 = THEME.TextMain
CloseModalBtn.Font = Enum.Font.GothamBold
CloseModalBtn.TextSize = 14
CloseModalBtn.Parent = OverlayModal
addCorner(CloseModalBtn, 6)

local ModalBody = Instance.new("ScrollingFrame")
ModalBody.Size = UDim2.new(1, -32, 1, -66)
ModalBody.Position = UDim2.new(0, 16, 0, 56)
ModalBody.BackgroundTransparency = 1
ModalBody.BorderSizePixel = 0
ModalBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
ModalBody.CanvasSize = UDim2.new(0, 0, 0, 0)
ModalBody.ScrollBarThickness = 6
ModalBody.Parent = OverlayModal

-- ยึดแบนเนอร์แจ้งเตือนผ่านคลื่นไว้ด้านบนใต้ตัวบอกคลื่น เพื่อไม่ให้ทับหลอดเลือดและป้ายชื่อตรงกลางสนามรบ
local ToastLabel = Instance.new("TextLabel")
ToastLabel.Name = "WaveRewardBanner"
ToastLabel.AnchorPoint = Vector2.new(0.5, 0)
ToastLabel.Size = UDim2.new(0.62, 0, 0.11, 0)
ToastLabel.Position = UDim2.new(0.5, 0, 0.14, 0)
ToastLabel.BackgroundColor3 = THEME.Surface2
ToastLabel.TextColor3 = THEME.Gold
ToastLabel.Font = Enum.Font.GothamBold
ToastLabel.TextSize = 13
ToastLabel.Visible = false
ToastLabel.ZIndex = 60
ToastLabel.Parent = ArenaContainer
applyScaledConstraint(ToastLabel, 8, 14)
addCorner(ToastLabel, 8)
addPixelStroke(ToastLabel, THEME.Gold, 1.5)

local function showToast(msg: string)
	ToastLabel.Text = msg
	ToastLabel.Visible = true
	task.delay(3.0, function()
		if ToastLabel.Text == msg then
			ToastLabel.Visible = false
		end
	end)
end

local CurrentProfile: any = nil
local ActiveTab = "Play"
local HeroSubTab = "Roster" -- "Roster" | "Gear" | "Traits" | "Stars"
local SelectedGearHeroId: string? = nil
local BagSlotFilter = "All" -- "All" | "Weapon" | "Armor" | "Relic"
local SelectedBanner = "Limited" -- "Limited" | "Standard"
local ModesSubView = "Main" -- "Main" (3 Illustrated Mode Cards) | "Raid" (5 Elemental Raid Bosses)
local SelectedRaidWave = 1

local function shakeGuiFrame(card: GuiObject)
	if card and card.Parent then
		local origBg = card.BackgroundColor3
		card.BackgroundColor3 = Color3.fromRGB(78, 22, 36)
		TweenService:Create(card, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundColor3 = origBg,
		}):Play()
	end
	if not OverlayModal or not OverlayModal.Parent then return end
	local basePos = OverlayModal.Position
	task.spawn(function()
		local offsets = { 10, -10, 7, -7, 4, -4, 0 }
		for _, dx in ipairs(offsets) do
			if not OverlayModal.Parent then break end
			local tw = TweenService:Create(OverlayModal, TweenInfo.new(0.035, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
				Position = UDim2.new(basePos.X.Scale, basePos.X.Offset + dx, basePos.Y.Scale, basePos.Y.Offset),
			})
			tw:Play()
			task.wait(0.04)
		end
		if OverlayModal.Parent then
			OverlayModal.Position = basePos
		end
	end)
end

local function createItemSheetIcon(parent: Instance, offset: Vector2, size: Vector2, borderColor: Color3, iconSizePx: number, pos: UDim2): Frame
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(iconSizePx, iconSizePx)
	box.Position = pos
	box.BackgroundColor3 = THEME.Canvas
	box.BorderSizePixel = 0
	box.Parent = parent
	addCorner(box, 8)
	addPixelStroke(box, borderColor, 1.5)

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(1, -6, 1, -6)
	img.Position = UDim2.fromOffset(3, 3)
	img.BackgroundTransparency = 1
	img.Image = GearConfig.ItemSheetId
	img.ImageRectOffset = offset
	img.ImageRectSize = size
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.Parent = box
	return box
end

local function formatGearStatsSummary(gear: GearConfig.GearInstance): string
	local s = GearConfig.GetGearStats(gear)
	local parts = {}
	if s.ATK > 0 then table.insert(parts, string.format("ATK +%d", s.ATK)) end
	if s.AtkPct > 0 then table.insert(parts, string.format("ATK +%.0f%%", s.AtkPct * 100)) end
	if s.CritRateAdd > 0 then table.insert(parts, string.format("Crit +%.1f%%", s.CritRateAdd * 100)) end
	if s.HP > 0 then table.insert(parts, string.format("HP +%d", s.HP)) end
	if s.HpPct > 0 then table.insert(parts, string.format("HP +%.0f%%", s.HpPct * 100)) end
	if s.DEF > 0 then table.insert(parts, string.format("DEF +%d", s.DEF)) end
	if s.EnergyGainPct > 0 then table.insert(parts, string.format("Energy +%.0f%%", s.EnergyGainPct * 100)) end
	if s.SpdPct > 0 then table.insert(parts, string.format("ASPD +%.0f%%", s.SpdPct * 100)) end
	if s.CritDmgAdd > 0 then table.insert(parts, string.format("CritDMG +%.0f%%", s.CritDmgAdd * 100)) end
	return #parts > 0 and table.concat(parts, " · ") or "-"
end

local function clearModalBody()
	for _, child in ipairs(ModalBody:GetChildren()) do
		child:Destroy()
	end
end

local function renderModal()
	clearModalBody()
	if ActiveTab == "Play" or not CurrentProfile then
		OverlayModal.Visible = false
		return
	end

	local wasHidden = not OverlayModal.Visible
	OverlayModal.Visible = true
	if wasHidden then
		playUiSfx("ModalPop")
		playModalPopIn(OverlayModal, 0)
	end
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.Parent = ModalBody

	if ActiveTab == "Heroes" then
		ModalHeader.Text = "ทำเนียบฮีโร่ · อุปกรณ์ 3 ช่อง · นิสัย · อัปดาว"

		-- แถบเลือกแท็บย่อยในเมนูฮีโร่
		local subBar = Instance.new("Frame")
		subBar.Size = UDim2.new(1, -12, 0, 42)
		subBar.BackgroundTransparency = 1
		subBar.Parent = ModalBody
		local subLayout = Instance.new("UIListLayout")
		subLayout.FillDirection = Enum.FillDirection.Horizontal
		subLayout.Padding = UDim.new(0, 8)
		subLayout.Parent = subBar

		local subTabs = {
			{ Key = "Roster", Text = "จัดทีม & ปลดลิมิต" },
			{ Key = "Gear", Text = "อุปกรณ์สวมใส่ (3 ช่อง)" },
			{ Key = "Traits", Text = string.format("สุ่มนิสัย (%d)", CurrentProfile.TraitTokens or 0) },
			{ Key = "Stars", Text = string.format("อัปดาว 1-6★ (%d)", CurrentProfile.StarFragments or 0) },
		}
		for _, st in ipairs(subTabs) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0, 145, 0, 38)
			b.BackgroundColor3 = (HeroSubTab == st.Key) and THEME.Primary or THEME.Surface2
			b.Text = st.Text
			b.TextColor3 = THEME.TextMain
			b.Font = Enum.Font.GothamBold
			b.TextSize = 12
			b.Parent = subBar
			addCorner(b, 6)
			b.MouseButton1Click:Connect(function()
				HeroSubTab = st.Key
				renderModal()
			end)
		end

		local bestBtn = Instance.new("TextButton")
		bestBtn.Size = UDim2.new(0, 165, 0, 38)
		bestBtn.BackgroundColor3 = THEME.Gold
		bestBtn.Text = "จัดตัวที่ดีที่สุด"
		bestBtn.TextColor3 = THEME.Canvas
		bestBtn.Font = Enum.Font.GothamBlack
		bestBtn.TextSize = 12
		bestBtn.Parent = subBar
		addCorner(bestBtn, 6)
		bestBtn.MouseButton1Click:Connect(function()
			local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestTeam")
			if res and res.Message then showToast(res.Message) end
		end)

		if HeroSubTab == "Roster" then
			local stones = CurrentProfile.ElementalStones or {}
			createText(ModalBody, {
				Text = string.format(
					"คลังหินธาตุ: 🔥ไฟ %d · 💧น้ำ %d · 🌪ลม %d · ✦แสง %d · ☾มืด %d",
					stones.Fire or 0, stones.Water or 0, stones.Wind or 0, stones.Light or 0, stones.Dark or 0
				),
				Size = UDim2.new(1, -12, 0, 24),
				TextSize = 13,
				Color = THEME.Gold,
			})

			for heroId, owned in pairs(CurrentProfile.OwnedHeroes) do
				local def = HeroConfig.GetHero(heroId)
				if def then
					local stats = TeamOptimizer.CalculateHeroStats(owned, CurrentProfile.GearInventory)
					local inSquad = table.find(CurrentProfile.EquippedSquad, heroId) ~= nil
					local trait = owned.TraitId and HeroConfig.Traits[owned.TraitId] or nil
					local cap = owned.LevelCap or 20
					local isAtCap = owned.Level >= cap
					local btReq = HeroConfig.GetBreakthroughRequirement(cap, def.Element)
					local lvCost = HeroConfig.GetHeroLevelUpGoldCost(owned.Level)

					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -12, 0, 88)
					row.BackgroundColor3 = THEME.Surface2
					row.Parent = ModalBody
					addCorner(row, 8)
					addPixelStroke(row, inSquad and THEME.Primary or THEME.PixelBorder, 2)

					-- รูปพอร์ตเทรตฮีโร่ (ตัดจาก Row ของฮีโร่ที่ Col 0 IDLE)
					local rowPortraitBox = Instance.new("Frame")
					rowPortraitBox.Size = UDim2.fromOffset(62, 62)
					rowPortraitBox.Position = UDim2.new(0, 12, 0.5, -31)
					rowPortraitBox.BackgroundColor3 = THEME.Canvas
					rowPortraitBox.BorderSizePixel = 0
					rowPortraitBox.Parent = row
					addCorner(rowPortraitBox, 6)
					addPixelStroke(rowPortraitBox, HeroConfig.RarityInfo[def.Rarity].Color, 2)

					local rowPortrait = Instance.new("ImageLabel")
					rowPortrait.Size = UDim2.fromScale(1, 1)
					rowPortrait.BackgroundTransparency = 1
					rowPortrait.Parent = rowPortraitBox
					SpriteAnimator.ApplyPortrait(rowPortrait, def.Id, SpriteConfig.Columns.IDLE)

					createText(row, {
						Text = string.format("[%s] %s · ★%d · Lv.%d/%d", def.Rarity, def.NameThai, owned.Stars, owned.Level, cap),
						Size = UDim2.new(0.48, 0, 0, 24),
						Position = UDim2.new(0, 84, 0, 8),
						TextSize = 15,
						Color = HeroConfig.RarityInfo[def.Rarity].Color,
					})
					createText(row, {
						Text = string.format(
							"นิสัย: %s · CP %d · ATK %d · HP %d",
							trait and (trait.NameThai .. " (" .. trait.DescThai .. ")") or "-",
							stats.CombatPower,
							stats.ATK,
							stats.HP
						),
						Size = UDim2.new(0.50, 0, 0, 20),
						Position = UDim2.new(0, 84, 0, 34),
						TextSize = 12,
						Color = THEME.TextMuted,
					})
					local setStatus = GearConfig.GetHeroSetStatus(heroId, CurrentProfile.GearInventory)
					local eqCount = 0
					for _ in pairs(setStatus.SlotMap) do
						eqCount += 1
					end
					local rInfo = HeroConfig.RarityInfo[def.Rarity]
					local skillSummary = (def.Rarity == "UR")
						and string.format("อัลติเมท (5.5x AoE · เจาะเกราะ 25%%): %s", def.UltimateNameThai)
						or string.format("%s (%.1fx): %s", rInfo.SkillCategoryThai, def.UltimateMultiplier, def.UltimateNameThai)
					local setNote = setStatus.ActiveSet and (" · [เซ็ท 3/3: " .. setStatus.ActiveSet.NameThai .. "]") or ""
					createText(row, {
						Text = string.format("ธาตุ%s · อุปกรณ์ %d/3%s · %s", HeroConfig.ElementInfo[def.Element].NameThai, eqCount, setNote, skillSummary),
						Size = UDim2.new(0.50, 0, 0, 18),
						Position = UDim2.new(0, 84, 0, 58),
						TextSize = 11,
						Color = setStatus.ActiveSet and THEME.GoldBright or ((def.Rarity == "UR") and Color3.fromRGB(232, 121, 249) or THEME.Energy),
					})

					-- ปุ่มอัปเลเวล หรือ ปลดลิมิตเลเวล (20/40/60 -> 80)
					local lvBtn = Instance.new("TextButton")
					lvBtn.Size = UDim2.new(0, 200, 0, 32)
					lvBtn.Position = UDim2.new(1, -326, 0, 10)
					lvBtn.BackgroundColor3 = isAtCap and THEME.Gold or THEME.Energy
					lvBtn.TextColor3 = THEME.Canvas
					lvBtn.Font = Enum.Font.GothamBlack
					lvBtn.TextSize = 11
					if not isAtCap then
						lvBtn.Text = string.format("อัปเลเวล +1 (%d ทอง)", lvCost)
						lvBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("LevelUpHero", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end)
					elseif btReq then
						lvBtn.Text = string.format("ปลดลิมิต Lv.%d (%d ทอง+%d หิน)", btReq.ToCap, btReq.GoldCost, btReq.StonesCost)
						lvBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("BreakthroughHero", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end)
					else
						lvBtn.Text = "เลเวลสูงสุด Lv.80"
					end
					lvBtn.Parent = row
					addCorner(lvBtn, 6)

					local gearBtn = Instance.new("TextButton")
					gearBtn.Size = UDim2.new(0, 140, 0, 30)
					gearBtn.Position = UDim2.new(1, -266, 0, 48)
					gearBtn.BackgroundColor3 = THEME.Surface1
					gearBtn.Text = "จัดอุปกรณ์ 3 ช่อง"
					gearBtn.TextColor3 = THEME.GoldBright
					gearBtn.Font = Enum.Font.GothamBold
					gearBtn.TextSize = 11
					gearBtn.Parent = row
					addCorner(gearBtn, 6)
					gearBtn.MouseButton1Click:Connect(function()
						SelectedGearHeroId = heroId
						HeroSubTab = "Gear"
						renderModal()
					end)

					local squadBtn = Instance.new("TextButton")
					squadBtn.Size = UDim2.new(0, 110, 0, 70)
					squadBtn.Position = UDim2.new(1, -118, 0, 9)
					squadBtn.BackgroundColor3 = inSquad and THEME.Danger or THEME.HP
					squadBtn.Text = inSquad and "ถอดจากทีม" or "นำเข้าทีม"
					squadBtn.TextColor3 = THEME.TextMain
					squadBtn.Font = Enum.Font.GothamBold
					squadBtn.TextSize = 12
					squadBtn.Parent = row
					addCorner(squadBtn, 6)
					squadBtn.MouseButton1Click:Connect(function()
						local res = ManageHeroOrGearFn:InvokeServer("SetHeroInSquad", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end)
				end
			end
		elseif HeroSubTab == "Gear" then
			-- ==================== แท็บอุปกรณ์สวมใส่ 3 ช่อง + ตีบวกเพชร + ปลดลิมิต + เซ็ท 3 ชิ้น ====================
			if not SelectedGearHeroId or not CurrentProfile.OwnedHeroes[SelectedGearHeroId] then
				SelectedGearHeroId = CurrentProfile.EquippedSquad[1]
				if not SelectedGearHeroId then
					for hId in pairs(CurrentProfile.OwnedHeroes) do
						SelectedGearHeroId = hId
						break
					end
				end
			end

			local heroStrip = Instance.new("ScrollingFrame")
			heroStrip.Size = UDim2.new(1, -12, 0, 68)
			heroStrip.BackgroundTransparency = 1
			heroStrip.CanvasSize = UDim2.new(0, 0, 0, 0)
			heroStrip.AutomaticCanvasSize = Enum.AutomaticSize.X
			heroStrip.ScrollBarThickness = 4
			heroStrip.Parent = ModalBody
			local stripLayout = Instance.new("UIListLayout")
			stripLayout.FillDirection = Enum.FillDirection.Horizontal
			stripLayout.Padding = UDim.new(0, 8)
			stripLayout.Parent = heroStrip

			for heroId, owned in pairs(CurrentProfile.OwnedHeroes) do
				local def = HeroConfig.GetHero(heroId)
				if def then
					local isSel = (heroId == SelectedGearHeroId)
					local hChip = Instance.new("TextButton")
					hChip.Size = UDim2.new(0, 170, 0, 60)
					hChip.BackgroundColor3 = isSel and THEME.Surface2 or THEME.Surface1
					hChip.Text = ""
					hChip.AutoButtonColor = false
					hChip.Parent = heroStrip
					addCorner(hChip, 8)
					addPixelStroke(hChip, isSel and THEME.GoldBright or THEME.PixelBorder, isSel and 2 or 1)

					local pBox = Instance.new("ImageLabel")
					pBox.Size = UDim2.fromOffset(44, 44)
					pBox.Position = UDim2.fromOffset(8, 8)
					pBox.BackgroundColor3 = THEME.Canvas
					pBox.Parent = hChip
					addCorner(pBox, 6)
					SpriteAnimator.ApplyPortrait(pBox, def.Id, SpriteConfig.Columns.IDLE)

					createText(hChip, {
						Text = def.NameThai,
						Size = UDim2.new(1, -60, 0, 20),
						Position = UDim2.fromOffset(58, 8),
						TextSize = 11,
						Color = HeroConfig.RarityInfo[def.Rarity].Color,
					})
					local hStatus = GearConfig.GetHeroSetStatus(heroId, CurrentProfile.GearInventory)
					local cnt = 0
					for _ in pairs(hStatus.SlotMap) do cnt += 1 end
					createText(hChip, {
						Text = string.format("Lv.%d · อุปกรณ์ %d/3", owned.Level, cnt),
						Size = UDim2.new(1, -60, 0, 18),
						Position = UDim2.fromOffset(58, 30),
						TextSize = 10,
						Color = hStatus.ActiveSet and THEME.GoldBright or THEME.TextMuted,
					})
					hChip.MouseButton1Click:Connect(function()
						SelectedGearHeroId = heroId
						renderModal()
					end)
				end
			end

			local selHeroId = SelectedGearHeroId
			local selOwned = selHeroId and CurrentProfile.OwnedHeroes[selHeroId]
			local selDef = selHeroId and HeroConfig.GetHero(selHeroId)
			if selHeroId and selOwned and selDef then
				local selStats = TeamOptimizer.CalculateHeroStats(selOwned, CurrentProfile.GearInventory)
				local setStatus = GearConfig.GetHeroSetStatus(selHeroId, CurrentProfile.GearInventory)

				-- แถบค่าพลังรวม + ปุ่มสวมอุปกรณ์ดีสุด
				local statBar = Instance.new("Frame")
				statBar.Size = UDim2.new(1, -12, 0, 56)
				statBar.BackgroundColor3 = THEME.Surface2
				statBar.Parent = ModalBody
				addCorner(statBar, 8)
				addPixelStroke(statBar, THEME.Gold, 1.5)

				createText(statBar, {
					Text = string.format("[%s] %s · CP %d", selDef.Rarity, selDef.NameThai, selStats.CombatPower),
					Size = UDim2.new(0.68, 0, 0, 22),
					Position = UDim2.fromOffset(12, 6),
					TextSize = 13,
					Color = THEME.GoldBright,
				})
				createText(statBar, {
					Text = string.format(
						"ATK %d · HP %d · DEF %d · SPD %d · Crit %.0f%% · CritDMG %.0f%%",
						selStats.ATK, selStats.HP, selStats.DEF, selStats.SPD,
						selStats.CritRate * 100, selStats.CritDamage * 100
					),
					Size = UDim2.new(0.72, 0, 0, 18),
					Position = UDim2.fromOffset(12, 30),
					TextSize = 11,
					Color = THEME.TextMain,
				})

				local autoGearBtn = Instance.new("TextButton")
				autoGearBtn.Size = UDim2.new(0, 150, 0, 36)
				autoGearBtn.Position = UDim2.new(1, -162, 0.5, -18)
				autoGearBtn.BackgroundColor3 = THEME.Gold
				autoGearBtn.Text = "สวมใส่ดีสุดอัตโนมัติ"
				autoGearBtn.TextColor3 = THEME.Canvas
				autoGearBtn.Font = Enum.Font.GothamBlack
				autoGearBtn.TextSize = 11
				autoGearBtn.Parent = statBar
				addCorner(autoGearBtn, 6)
				autoGearBtn.MouseButton1Click:Connect(function()
					local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestGear", { HeroId = selHeroId })
					if res and res.Message then showToast(res.Message) end
				end)

				-- ช่องอุปกรณ์ทั้ง 3 ช่อง (Weapon, Armor, Relic)
				for _, slotKey in ipairs(GearConfig.Slots) do
					local slotMeta = GearConfig.SlotInfo[slotKey]
					local equippedGear = setStatus.SlotMap[slotKey]
					local tpl = equippedGear and GearConfig.GetTemplate(equippedGear.TemplateId) or nil
					local rInfo = tpl and GearConfig.RarityInfo[tpl.Rarity] or nil

					local slotCard = Instance.new("Frame")
					slotCard.Size = UDim2.new(1, -12, 0, 86)
					slotCard.BackgroundColor3 = THEME.Surface2
					slotCard.Parent = ModalBody
					addCorner(slotCard, 8)
					addPixelStroke(slotCard, rInfo and rInfo.Color or THEME.PixelBorder, equippedGear and 2 or 1)

					if equippedGear and tpl and rInfo then
						createItemSheetIcon(slotCard, tpl.IconOffset, tpl.IconSize, rInfo.Color, 64, UDim2.new(0, 12, 0.5, -32))
						local dupCnt = GearConfig.CountDuplicates(equippedGear, CurrentProfile.GearInventory)
						local setInfo = GearConfig.Sets[tpl.SetId]
						createText(slotCard, {
							Text = string.format("%s: [%s] %s +%d", slotMeta.ShortThai, tpl.Rarity, tpl.NameThai, equippedGear.Level or 0),
							Size = UDim2.new(0.55, 0, 0, 22),
							Position = UDim2.fromOffset(88, 8),
							TextSize = 13,
							Color = rInfo.Color,
						})
						createText(slotCard, {
							Text = formatGearStatsSummary(equippedGear),
							Size = UDim2.new(0.56, 0, 0, 18),
							Position = UDim2.fromOffset(88, 32),
							TextSize = 11,
							Color = THEME.TextMain,
						})
						createText(slotCard, {
							Text = string.format("%s · ชิ้นซ้ำในคลัง: %d%s", setInfo and setInfo.NameThai or "", dupCnt, equippedGear.LimitBroken and " · ปลดลิมิตแล้ว" or ""),
							Size = UDim2.new(0.56, 0, 0, 18),
							Position = UDim2.fromOffset(88, 54),
							TextSize = 10,
							Color = THEME.Gold,
						})

						local lv = equippedGear.Level or 0
						local needsLB = (lv >= GearConfig.LimitBreakLevel and not equippedGear.LimitBroken)
						local actBtn = Instance.new("TextButton")
						actBtn.Size = UDim2.new(0, 168, 0, 34)
						actBtn.Position = UDim2.new(1, -246, 0.5, -17)
						actBtn.Font = Enum.Font.GothamBlack
						actBtn.TextSize = 11
						actBtn.Parent = slotCard
						addCorner(actBtn, 6)

						if lv >= GearConfig.MaxGearLevel then
							actBtn.BackgroundColor3 = THEME.Surface1
							actBtn.Text = "ระดับสูงสุด +10"
							actBtn.TextColor3 = THEME.GoldBright
						elseif needsLB then
							local reqDup = GearConfig.GetLimitBreakReq(tpl.Rarity)
							actBtn.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
							actBtn.Text = string.format("ปลดลิมิต (%d/%d ซ้ำ)", dupCnt, reqDup)
							actBtn.TextColor3 = THEME.TextMain
							actBtn.MouseButton1Click:Connect(function()
								local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = equippedGear.Uid })
								if res and res.Success then
									playUiSfx("LimitBreak")
								else
									playUiSfx("EnhanceFail")
									shakeGuiFrame(slotCard)
								end
								if res and res.Message then showToast(res.Message) end
							end)
						else
							local gemCost = GearConfig.GetEnhanceCostGems(equippedGear)
							local rate = GearConfig.GetEnhanceSuccessRate(equippedGear)
							actBtn.BackgroundColor3 = THEME.Gold
							actBtn.Text = string.format("ตีบวก +%d (%d เพชร · %d%%)", lv + 1, gemCost, rate)
							actBtn.TextColor3 = THEME.Canvas
							actBtn.MouseButton1Click:Connect(function()
								local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = equippedGear.Uid })
								if res and res.Success then
									if res.Succeeded then
										playUiSfx("EnhanceSuccess")
									else
										playUiSfx("EnhanceFail")
										shakeGuiFrame(slotCard)
									end
								else
									playUiSfx("EnhanceFail")
									shakeGuiFrame(slotCard)
								end
								if res and res.Message then showToast(res.Message) end
							end)
						end

						local uneqBtn = Instance.new("TextButton")
						uneqBtn.Size = UDim2.new(0, 62, 0, 34)
						uneqBtn.Position = UDim2.new(1, -70, 0.5, -17)
						uneqBtn.BackgroundColor3 = THEME.Danger
						uneqBtn.Text = "ถอด"
						uneqBtn.TextColor3 = THEME.TextMain
						uneqBtn.Font = Enum.Font.GothamBold
						uneqBtn.TextSize = 11
						uneqBtn.Parent = slotCard
						addCorner(uneqBtn, 6)
						uneqBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("UnequipGear", { GearUid = equippedGear.Uid })
							if res and res.Message then showToast(res.Message) end
						end)
					else
						createText(slotCard, {
							Text = string.format("%s — ยังไม่ได้สวมใส่", slotMeta.NameThai),
							Size = UDim2.new(0.85, 0, 0, 24),
							Position = UDim2.fromOffset(16, 16),
							TextSize = 13,
							Color = THEME.TextMuted,
						})
						createText(slotCard, {
							Text = string.format("ค่าสถานะหลัก: %s · เลือกสวมใส่จากรายการด้านล่าง", slotMeta.FocusThai),
							Size = UDim2.new(0.85, 0, 0, 20),
							Position = UDim2.fromOffset(16, 44),
							TextSize = 11,
							Color = THEME.Energy,
						})
					end
				end

				-- การ์ดโบนัสเซ็ท 3 ชิ้น (5 Sets)
				local setCard = Instance.new("Frame")
				setCard.Size = UDim2.new(1, -12, 0, 74)
				setCard.BackgroundColor3 = THEME.Surface1
				setCard.Parent = ModalBody
				addCorner(setCard, 8)
				addPixelStroke(setCard, setStatus.ActiveSet and setStatus.ActiveSet.Color or THEME.PixelBorder, setStatus.ActiveSet and 2 or 1)

				if setStatus.ActiveSet then
					createText(setCard, {
						Text = string.format("เปิดใช้งานเซ็ท 3/3: %s (%s)", setStatus.ActiveSet.NameThai, setStatus.ActiveSet.BonusDescThai),
						Size = UDim2.new(1, -24, 0, 22),
						Position = UDim2.fromOffset(12, 10),
						TextSize = 13,
						Color = setStatus.ActiveSet.Color,
					})
					createText(setCard, {
						Text = string.format("พาสซีฟ [%s]: %s", setStatus.ActiveSet.PassiveNameThai, setStatus.ActiveSet.PassiveDescThai),
						Size = UDim2.new(1, -24, 0, 26),
						Position = UDim2.fromOffset(12, 36),
						TextSize = 11,
						Color = THEME.TextMain,
					})
				else
					createText(setCard, {
						Text = "โบนัสเซ็ท 3 ชิ้น (3/3): ยังไม่ครบเซ็ท",
						Size = UDim2.new(1, -24, 0, 22),
						Position = UDim2.fromOffset(12, 10),
						TextSize = 13,
						Color = THEME.Gold,
					})
					createText(setCard, {
						Text = "สวมใส่ อาวุธ + ชุดเกราะ + เครื่องประดับ จากเซ็ทเดียวกันครบ 3 ชิ้นเพื่อปลดล็อกพาสซีฟประจำเซ็ท",
						Size = UDim2.new(1, -24, 0, 24),
						Position = UDim2.fromOffset(12, 36),
						TextSize = 11,
						Color = THEME.TextMuted,
					})
				end

				-- รายการอุปกรณ์ในกระเป๋าสำหรับสวมใส่ให้ฮีโร่นี้
				createText(ModalBody, {
					Text = "คลังอุปกรณ์สำหรับสวมใส่ให้ " .. selDef.NameThai,
					Size = UDim2.new(1, -12, 0, 24),
					TextSize = 13,
					Color = THEME.GoldBright,
				})

				for _, gear in ipairs(CurrentProfile.GearInventory) do
					if gear.EquippedHeroId ~= selHeroId then
						local tpl = GearConfig.GetTemplate(gear.TemplateId)
						if tpl then
							local rInfo = GearConfig.RarityInfo[tpl.Rarity]
							local setInfo = GearConfig.Sets[tpl.SetId]
							local gRow = Instance.new("Frame")
							gRow.Size = UDim2.new(1, -12, 0, 68)
							gRow.BackgroundColor3 = THEME.Surface2
							gRow.Parent = ModalBody
							addCorner(gRow, 8)
							addPixelStroke(gRow, rInfo.Color, 1.5)

							createItemSheetIcon(gRow, tpl.IconOffset, tpl.IconSize, rInfo.Color, 48, UDim2.new(0, 10, 0.5, -24))
							local eqOwner = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)
							createText(gRow, {
								Text = string.format("[%s] %s +%d (%s)", tpl.Rarity, tpl.NameThai, gear.Level or 0, GearConfig.SlotInfo[tpl.Slot].ShortThai),
								Size = UDim2.new(0.62, 0, 0, 20),
								Position = UDim2.fromOffset(68, 8),
								TextSize = 12,
								Color = rInfo.Color,
							})
							createText(gRow, {
								Text = string.format("%s · %s%s", setInfo and setInfo.NameThai or "", formatGearStatsSummary(gear), eqOwner and (" · สวมโดย " .. eqOwner.NameThai) or ""),
								Size = UDim2.new(0.66, 0, 0, 22),
								Position = UDim2.fromOffset(68, 32),
								TextSize = 10,
								Color = THEME.TextMuted,
							})

							local eqBtn = Instance.new("TextButton")
							eqBtn.Size = UDim2.new(0, 104, 0, 34)
							eqBtn.Position = UDim2.new(1, -116, 0.5, -17)
							eqBtn.BackgroundColor3 = THEME.Primary
							eqBtn.Text = eqOwner and "สลับสวมใส่" or "สวมใส่"
							eqBtn.TextColor3 = THEME.TextMain
							eqBtn.Font = Enum.Font.GothamBold
							eqBtn.TextSize = 11
							eqBtn.Parent = gRow
							addCorner(eqBtn, 6)
							eqBtn.MouseButton1Click:Connect(function()
								local res = ManageHeroOrGearFn:InvokeServer("EquipGear", { GearUid = gear.Uid, HeroId = selHeroId })
								if res and res.Message then showToast(res.Message) end
							end)
						end
					end
				end
			end
		elseif HeroSubTab == "Traits" then
			createText(ModalBody, {
				Text = string.format(
					"หินสุ่มนิสัยคงเหลือ: %d ชิ้น · อัตราออก: ธรรมดา 60%% · หายาก 25%% · มหากาพย์ 12%% · ตำนานเทพ 3%% (ราชันย์ไร้พ่าย / เทพเจ้าแห่งสงคราม)",
					CurrentProfile.TraitTokens or 0
				),
				Size = UDim2.new(1, -12, 0, 28),
				TextSize = 12,
				Color = THEME.Gold,
			})

			for heroId, owned in pairs(CurrentProfile.OwnedHeroes) do
				local def = HeroConfig.GetHero(heroId)
				if def then
					local trait = owned.TraitId and HeroConfig.Traits[owned.TraitId] or nil
					local tColor = trait and HeroConfig.TraitRarityInfo[trait.Rarity].Color or THEME.TextMuted
					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -12, 0, 72)
					row.BackgroundColor3 = THEME.Surface2
					row.Parent = ModalBody
					addCorner(row, 8)
					addPixelStroke(row, tColor, 2)

					createText(row, {
						Text = string.format("[%s] %s", def.Rarity, def.NameThai),
						Size = UDim2.new(0.55, 0, 0, 24),
						Position = UDim2.new(0, 14, 0, 10),
						TextSize = 15,
						Color = HeroConfig.RarityInfo[def.Rarity].Color,
					})
					createText(row, {
						Text = trait and string.format("นิสัยปัจจุบัน: [%s] %s — %s", HeroConfig.TraitRarityInfo[trait.Rarity].NameThai, trait.NameThai, trait.DescThai) or "ยังไม่มีนิสัย",
						Size = UDim2.new(0.66, 0, 0, 20),
						Position = UDim2.new(0, 14, 0, 38),
						TextSize = 12,
						Color = tColor,
					})

					local rerollBtn = Instance.new("TextButton")
					rerollBtn.Size = UDim2.new(0, 180, 0, 38)
					rerollBtn.Position = UDim2.new(1, -194, 0, 17)
					rerollBtn.BackgroundColor3 = THEME.Gold
					rerollBtn.Text = "🎲 สุ่มนิสัย (1 หินสุ่มนิสัย)"
					rerollBtn.TextColor3 = THEME.Canvas
					rerollBtn.Font = Enum.Font.GothamBlack
					rerollBtn.TextSize = 12
					rerollBtn.Parent = row
					addCorner(rerollBtn, 6)
					rerollBtn.MouseButton1Click:Connect(function()
						local res = ManageHeroOrGearFn:InvokeServer("RerollTrait", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end)
				end
			end
		elseif HeroSubTab == "Stars" then
			local autoSalvage = CurrentProfile.Settings.AutoSalvageRSR ~= false
			local toggleBtn = Instance.new("TextButton")
			toggleBtn.Size = UDim2.new(1, -12, 0, 38)
			toggleBtn.BackgroundColor3 = autoSalvage and THEME.HP or THEME.Surface2
			toggleBtn.Text = string.format(
				"♻ ย่อยตัวซ้ำ R/SR อัตโนมัติ: %s · เศษดาว: %d · เศษวิญญาณ: %d",
				autoSalvage and "เปิด (เก็บ 1 ร่างซ้ำ)" or "ปิด",
				CurrentProfile.StarFragments or 0,
				CurrentProfile.SoulShards or 0
			)
			toggleBtn.TextColor3 = THEME.TextMain
			toggleBtn.Font = Enum.Font.GothamBold
			toggleBtn.TextSize = 13
			toggleBtn.Parent = ModalBody
			addCorner(toggleBtn, 6)
			toggleBtn.MouseButton1Click:Connect(function()
				local res = ManageHeroOrGearFn:InvokeServer("ToggleAutoSalvage")
				if res and res.Message then showToast(res.Message) end
			end)

			for heroId, owned in pairs(CurrentProfile.OwnedHeroes) do
				local def = HeroConfig.GetHero(heroId)
				if def then
					local req = HeroConfig.GetStarUpgradeRequirement(owned.Stars, def.Rarity)
					local rInfo = HeroConfig.RarityInfo[def.Rarity]
					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -12, 0, 76)
					row.BackgroundColor3 = THEME.Surface2
					row.Parent = ModalBody
					addCorner(row, 8)
					addPixelStroke(row, rInfo.Color, 2)

					createText(row, {
						Text = string.format("[%s] %s · ★%d / 6★ · ร่างซ้ำ: %d", def.Rarity, def.NameThai, owned.Stars, owned.Copies or 0),
						Size = UDim2.new(0.58, 0, 0, 24),
						Position = UDim2.new(0, 14, 0, 10),
						TextSize = 14,
						Color = rInfo.Color,
					})
					createText(row, {
						Text = req and string.format("อัปเป็น ★%d: ใช้ %d ร่างซ้ำ + %d เศษดาว", req.NextStar, req.CopiesNeeded, req.StarFragmentsNeeded) or "✦ อัปดาวถึงระดับสูงสุด 6★ แล้ว!",
						Size = UDim2.new(0.58, 0, 0, 20),
						Position = UDim2.new(0, 14, 0, 40),
						TextSize = 12,
						Color = THEME.TextMuted,
					})

					local salvageBtn = Instance.new("TextButton")
					salvageBtn.Size = UDim2.new(0, 145, 0, 34)
					salvageBtn.Position = UDim2.new(1, -285, 0, 21)
					salvageBtn.BackgroundColor3 = THEME.Surface1
					salvageBtn.Text = string.format("ย่อย 1 ร่าง (+%d ดาว)", rInfo.SalvageStarFragments)
					salvageBtn.TextColor3 = THEME.TextMain
					salvageBtn.Font = Enum.Font.GothamBold
					salvageBtn.TextSize = 11
					salvageBtn.Parent = row
					addCorner(salvageBtn, 6)
					salvageBtn.MouseButton1Click:Connect(function()
						local res = ManageHeroOrGearFn:InvokeServer("SalvageHeroCopy", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end)

					if req then
						local starBtn = Instance.new("TextButton")
						starBtn.Size = UDim2.new(0, 124, 0, 34)
						starBtn.Position = UDim2.new(1, -134, 0, 21)
						starBtn.BackgroundColor3 = THEME.Gold
						starBtn.Text = string.format("★ อัปเป็น %d★", req.NextStar)
						starBtn.TextColor3 = THEME.Canvas
						starBtn.Font = Enum.Font.GothamBlack
						starBtn.TextSize = 12
						starBtn.Parent = row
						addCorner(starBtn, 6)
						starBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("UpgradeHeroStar", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end)
					end
				end
			end
		end
	elseif ActiveTab == "Bag" then
		ModalHeader.Text = "กระเป๋าอุปกรณ์ (ตีบวกด้วยเพชร +0 ถึง +10 · ปลดลิมิต +5)"

		-- แถบกรองช่องอุปกรณ์ (ทั้งหมด / อาวุธโจมตี / ชุดเกราะ / เครื่องประดับ)
		local filterBar = Instance.new("Frame")
		filterBar.Size = UDim2.new(1, -12, 0, 38)
		filterBar.BackgroundTransparency = 1
		filterBar.Parent = ModalBody
		local fLayout = Instance.new("UIListLayout")
		fLayout.FillDirection = Enum.FillDirection.Horizontal
		fLayout.Padding = UDim.new(0, 8)
		fLayout.Parent = filterBar

		for _, fOpt in ipairs({
			{ Key = "All", Label = "ทั้งหมด" },
			{ Key = "Weapon", Label = "อาวุธโจมตี" },
			{ Key = "Armor", Label = "ชุดเกราะป้องกัน" },
			{ Key = "Relic", Label = "เครื่องประดับ" },
		}) do
			local fBtn = Instance.new("TextButton")
			fBtn.Size = UDim2.new(0, 146, 0, 34)
			fBtn.BackgroundColor3 = (BagSlotFilter == fOpt.Key) and THEME.Primary or THEME.Surface2
			fBtn.Text = fOpt.Label
			fBtn.TextColor3 = THEME.TextMain
			fBtn.Font = Enum.Font.GothamBold
			fBtn.TextSize = 12
			fBtn.Parent = filterBar
			addCorner(fBtn, 6)
			fBtn.MouseButton1Click:Connect(function()
				BagSlotFilter = fOpt.Key
				renderModal()
			end)
		end

		for _, gear in ipairs(CurrentProfile.GearInventory) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl and (BagSlotFilter == "All" or tpl.Slot == BagSlotFilter) then
				local rInfo = GearConfig.RarityInfo[tpl.Rarity]
				local setInfo = GearConfig.Sets[tpl.SetId]
				local dupCnt = GearConfig.CountDuplicates(gear, CurrentProfile.GearInventory)
				local eqHero = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)
				local lv = gear.Level or 0
				local needsLB = (lv >= GearConfig.LimitBreakLevel and not gear.LimitBroken)

				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -12, 0, 82)
				row.BackgroundColor3 = THEME.Surface2
				row.Parent = ModalBody
				addCorner(row, 8)
				addPixelStroke(row, rInfo.Color, 2)

				createItemSheetIcon(row, tpl.IconOffset, tpl.IconSize, rInfo.Color, 58, UDim2.new(0, 12, 0.5, -29))

				createText(row, {
					Text = string.format("[%s] %s +%d (%s)", tpl.Rarity, tpl.NameThai, lv, GearConfig.SlotInfo[tpl.Slot].ShortThai),
					Size = UDim2.new(0.56, 0, 0, 22),
					Position = UDim2.fromOffset(82, 8),
					TextSize = 14,
					Color = rInfo.Color,
				})
				createText(row, {
					Text = formatGearStatsSummary(gear),
					Size = UDim2.new(0.56, 0, 0, 18),
					Position = UDim2.fromOffset(82, 32),
					TextSize = 11,
					Color = THEME.TextMain,
				})
				createText(row, {
					Text = string.format(
						"%s · ชิ้นซ้ำ: %d%s%s",
						setInfo and setInfo.NameThai or "",
						dupCnt,
						eqHero and (" · สวมโดย " .. eqHero.NameThai) or "",
						gear.LimitBroken and " · ปลดลิมิตแล้ว" or ""
					),
					Size = UDim2.new(0.56, 0, 0, 18),
					Position = UDim2.fromOffset(82, 54),
					TextSize = 10,
					Color = THEME.Gold,
				})

				local upBtn = Instance.new("TextButton")
				upBtn.Size = UDim2.new(0, 196, 0, 38)
				upBtn.Position = UDim2.new(1, -210, 0.5, -19)
				upBtn.Font = Enum.Font.GothamBlack
				upBtn.TextSize = 11
				upBtn.Parent = row
				addCorner(upBtn, 6)

				if lv >= GearConfig.MaxGearLevel then
					upBtn.BackgroundColor3 = THEME.Surface1
					upBtn.Text = "ตีบวกสูงสุด +10"
					upBtn.TextColor3 = THEME.GoldBright
				elseif needsLB then
					local reqDup = GearConfig.GetLimitBreakReq(tpl.Rarity)
					upBtn.BackgroundColor3 = Color3.fromRGB(168, 85, 247)
					upBtn.Text = string.format("ปลดลิมิต +5 (%d/%d ซ้ำ)", dupCnt, reqDup)
					upBtn.TextColor3 = THEME.TextMain
					upBtn.MouseButton1Click:Connect(function()
						local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = gear.Uid })
						if res and res.Success then
							playUiSfx("LimitBreak")
						else
							playUiSfx("EnhanceFail")
							shakeGuiFrame(row)
						end
						if res and res.Message then showToast(res.Message) end
					end)
				else
					local gemCost = GearConfig.GetEnhanceCostGems(gear)
					local rate = GearConfig.GetEnhanceSuccessRate(gear)
					upBtn.BackgroundColor3 = THEME.Gold
					upBtn.Text = string.format("ตีบวก +%d (%d เพชร · %d%%)", lv + 1, gemCost, rate)
					upBtn.TextColor3 = THEME.Canvas
					upBtn.MouseButton1Click:Connect(function()
						local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = gear.Uid })
						if res and res.Success then
							if res.Succeeded then
								playUiSfx("EnhanceSuccess")
							else
								playUiSfx("EnhanceFail")
								shakeGuiFrame(row)
							end
						else
							playUiSfx("EnhanceFail")
							shakeGuiFrame(row)
						end
						if res and res.Message then showToast(res.Message) end
					end)
				end
			end
		end
	elseif ActiveTab == "Summon" then
		local urPity = CurrentProfile.URPityCount or 0
		local ssrPity = CurrentProfile.PityCount or 0
		ModalHeader.Text = string.format("แท่นอัญเชิญจันทราทมิฬ (UR Pity: %d / %d)", urPity, HeroConfig.URPityThreshold)

		-- ตัวเลือกตู้ลิมิเต็ด (5 UR Rate-Up) / ตู้มาตรฐาน (Standard)
		local bannerBar = Instance.new("Frame")
		bannerBar.Size = UDim2.new(1, -12, 0, 40)
		bannerBar.BackgroundTransparency = 1
		bannerBar.Parent = ModalBody
		local bannerLayout = Instance.new("UIListLayout")
		bannerLayout.FillDirection = Enum.FillDirection.Horizontal
		bannerLayout.Padding = UDim.new(0, 8)
		bannerLayout.Parent = bannerBar

		for _, bOpt in ipairs({
			{ Key = "Limited", Label = "ตู้ลิมิเต็ด: 5 ราชันย์ UR (Rate-Up)" },
			{ Key = "Standard", Label = "ตู้มาตรฐาน: รวมฮีโร่ 15 ตัว" },
		}) do
			local bBtn = Instance.new("TextButton")
			bBtn.Size = UDim2.new(0, 260, 0, 36)
			bBtn.BackgroundColor3 = (SelectedBanner == bOpt.Key)
				and ((bOpt.Key == "Limited") and Color3.fromRGB(168, 85, 247) or THEME.Gold)
				or THEME.Surface2
			bBtn.Text = bOpt.Label
			bBtn.TextColor3 = (SelectedBanner == bOpt.Key and bOpt.Key == "Standard") and THEME.Canvas or THEME.TextMain
			bBtn.Font = Enum.Font.GothamBlack
			bBtn.TextSize = 12
			bBtn.Parent = bannerBar
			addCorner(bBtn, 6)
			addPixelStroke(bBtn, (bOpt.Key == "Limited") and Color3.fromRGB(244, 63, 94) or THEME.Gold, 2)
			bBtn.MouseButton1Click:Connect(function()
				SelectedBanner = bOpt.Key
				renderModal()
			end)
		end

		local info = createText(ModalBody, {
			Text = "UR 1.50% (จินอู · ริมุรุ · โกโจ · คิรัว · ซาซึเกะ เท่านั้น) · SSR 13.50% · SR 35.00% · R 50.00% · การันตี UR ครบ 150 โรล",
			Size = UDim2.new(1, -12, 0, 28),
			TextSize = 12,
			Color = THEME.TextMuted,
		})
		info.TextWrapped = true

		-- หลอดความคืบหน้า UR Pity: X / 150
		local pityCard = Instance.new("Frame")
		pityCard.Size = UDim2.new(1, -12, 0, 56)
		pityCard.BackgroundColor3 = THEME.Surface2
		pityCard.Parent = ModalBody
		addCorner(pityCard, 6)
		addPixelStroke(pityCard, Color3.fromRGB(244, 63, 94), 2)

		createText(pityCard, {
			Text = string.format("UR Pity: %d / %d  ·  SSR Pity: %d / %d", urPity, HeroConfig.URPityThreshold, ssrPity, HeroConfig.SSRPityThreshold),
			Size = UDim2.new(1, -20, 0, 22),
			Position = UDim2.new(0, 12, 0, 6),
			TextSize = 13,
			Color = Color3.fromRGB(244, 114, 182),
		})
		local urTrack = Instance.new("Frame")
		urTrack.Size = UDim2.new(1, -24, 0, 14)
		urTrack.Position = UDim2.new(0, 12, 0, 32)
		urTrack.BackgroundColor3 = THEME.Canvas
		urTrack.BorderSizePixel = 0
		urTrack.Parent = pityCard
		addCorner(urTrack, 4)

		local urFill = Instance.new("Frame")
		urFill.Size = UDim2.fromScale(math.clamp(urPity / HeroConfig.URPityThreshold, 0, 1), 1)
		urFill.BackgroundColor3 = Color3.fromRGB(244, 63, 94)
		urFill.BorderSizePixel = 0
		urFill.Parent = urTrack
		addCorner(urFill, 4)

		-- ปุ่มสลับย่อยตัวซ้ำ R/SR อัตโนมัติ
		local autoSalvage = CurrentProfile.Settings.AutoSalvageRSR ~= false
		local autoSalvageBtn = Instance.new("TextButton")
		autoSalvageBtn.Size = UDim2.new(0, 340, 0, 34)
		autoSalvageBtn.BackgroundColor3 = autoSalvage and THEME.HP or THEME.Surface2
		autoSalvageBtn.Text = "ย่อยตัวซ้ำ R/SR อัตโนมัติ: " .. (autoSalvage and "เปิด" or "ปิด")
		autoSalvageBtn.TextColor3 = THEME.TextMain
		autoSalvageBtn.Font = Enum.Font.GothamBold
		autoSalvageBtn.TextSize = 12
		autoSalvageBtn.Parent = ModalBody
		addCorner(autoSalvageBtn, 6)
		autoSalvageBtn.MouseButton1Click:Connect(function()
			local res = ManageHeroOrGearFn:InvokeServer("ToggleAutoSalvage")
			if res and res.Message then showToast(res.Message) end
		end)

		local function doPull(count: number)
			local res = SummonHeroFn:InvokeServer(count, SelectedBanner)
			if not res then return end
			if not res.Success then
				showToast(res.Message or "อัญเชิญไม่สำเร็จ")
				return
			end
			playGachaCutscene(res.Results)
			local names = {}
			for _, item in ipairs(res.Results) do
				local tag = item.IsNew and " ใหม่!" or (item.WasSalvaged and string.format(" (+%d ดาว)", item.StarFragmentsGained) or " (ร่างซ้ำ+1)")
				table.insert(names, string.format("[%s]%s%s", item.Rarity, item.NameThai, tag))
			end
			showToast("ได้รับ: " .. table.concat(names, ", "))
		end

		local pull1 = Instance.new("TextButton")
		pull1.Size = UDim2.new(0, 290, 0, 48)
		pull1.BackgroundColor3 = THEME.Surface2
		pull1.Text = "   อัญเชิญ 1 ครั้ง (100 เพชร)"
		pull1.TextColor3 = THEME.TextMain
		pull1.Font = Enum.Font.GothamBold
		pull1.TextSize = 15
		pull1.Parent = ModalBody
		addCorner(pull1, 8)
		addPixelStroke(pull1, THEME.Primary, 2)
		local ticket1 = Instance.new("ImageLabel")
		ticket1.Size = UDim2.fromOffset(26, 26)
		ticket1.Position = UDim2.new(0, 12, 0.5, -13)
		ticket1.BackgroundTransparency = 1
		ticket1.Image = GearConfig.ItemSheetId
		ticket1.ImageRectOffset = GearConfig.TicketIcon.Offset
		ticket1.ImageRectSize = GearConfig.TicketIcon.Size
		ticket1.ScaleType = Enum.ScaleType.Fit
		ticket1.Parent = pull1
		pull1.MouseButton1Click:Connect(function() doPull(1) end)

		local pull10 = Instance.new("TextButton")
		pull10.Size = UDim2.new(0, 350, 0, 50)
		pull10.BackgroundColor3 = Color3.fromRGB(190, 24, 93)
		pull10.Text = "   อัญเชิญ 10 ครั้ง (900 เพชร · การันตี SR+)"
		pull10.TextColor3 = THEME.TextMain
		pull10.Font = Enum.Font.GothamBlack
		pull10.TextSize = 15
		pull10.Parent = ModalBody
		addCorner(pull10, 8)
		addPixelStroke(pull10, Color3.fromRGB(232, 121, 249), 2)
		local ticket10 = Instance.new("ImageLabel")
		ticket10.Size = UDim2.fromOffset(28, 28)
		ticket10.Position = UDim2.new(0, 12, 0.5, -14)
		ticket10.BackgroundTransparency = 1
		ticket10.Image = GearConfig.ItemSheetId
		ticket10.ImageRectOffset = GearConfig.TicketIcon.Offset
		ticket10.ImageRectSize = GearConfig.TicketIcon.Size
		ticket10.ScaleType = Enum.ScaleType.Fit
		ticket10.Parent = pull10
		pull10.MouseButton1Click:Connect(function() doPull(10) end)
	elseif ActiveTab == "Modes" then
		if ModesSubView == "Main" then
			-- ==================== VIEW 1: ILLUSTRATED 3-CARD CENTER MODE SHOWCASE ====================
			ModalHeader.Text = "เลือกโหมดการต่อสู้ (โหมดด่าน)"
			local gridHolder = Instance.new("Frame")
			gridHolder.Size = UDim2.new(1, -12, 0, 340)
			gridHolder.BackgroundTransparency = 1
			gridHolder.Parent = ModalBody

			local modeCards = {
				{
					Id = "Campaign",
					AtlasRect = "CardExpedition",
					Featured = false,
					Title = "โหมดเนื้อเรื่อง",
					Subtitle = "EXPEDITION · ด่านเนื้อเรื่องจันทราทมิฬ",
					Progress = "ด่านสูงสุด: " .. tostring(CurrentProfile.CampaignStage or 1),
					Reward = "รางวัลหลัก: เพชร + ทอง + อุปกรณ์",
					BtnText = "เข้าสู่เนื้อเรื่อง",
					BgColor = Color3.fromRGB(20, 26, 48),
					Accent = Color3.fromRGB(96, 165, 250),
				},
				{
					Id = "ElementalRaid",
					AtlasRect = "CardElementalTrial",
					Featured = true,
					Title = "บอสเรดธาตุ",
					Subtitle = "ELEMENTAL TRIAL · 5 บอสธาตุสเกลตาม Wave",
					Progress = "บอส 5 ธาตุ · Enrage ทุก 5 Wave",
					Reward = "รางวัลหลัก: หินธาตุ + หินสุ่มนิสัย + Relic",
					BtnText = "เลือกบอสธาตุทั้ง 5",
					BgColor = Color3.fromRGB(36, 20, 32),
					Accent = THEME.Gold,
				},
				{
					Id = "Endless",
					AtlasRect = "CardVoidTower",
					Featured = false,
					Title = "หอคอยไร้ที่สิ้นสุด",
					Subtitle = "VOID TOWER · ไต่คลื่นอสูรไม่จำกัด",
					Progress = "สถิติสูงสุด: คลื่น " .. tostring(CurrentProfile.HighestWave or 1),
					Reward = "รางวัลหลัก: เพชร + เศษดาว + อุปกรณ์ตำนาน",
					BtnText = "เริ่มไต่หอคอย",
					BgColor = Color3.fromRGB(24, 18, 46),
					Accent = Color3.fromRGB(168, 85, 247),
				},
			}

			for idx, mc in ipairs(modeCards) do
				local card = Instance.new("Frame")
				card.Size = UDim2.new(0.32, 0, 1, 0)
				card.Position = UDim2.new((idx - 1) * 0.34, 0, 0, 0)
				card.BackgroundColor3 = mc.BgColor
				card.ClipsDescendants = true
				card.Parent = gridHolder
				addCorner(card, 14)
				addPixelStroke(card, mc.Featured and THEME.GoldBright or mc.Accent, mc.Featured and 2.5 or 1.5)
				playModalPopIn(card, (idx - 1) * 0.055)

				-- ภาพพื้นหลังการ์ดจาก UIKitAtlas (rbxassetid://100180332817277)
				local artImg = Instance.new("ImageLabel")
				artImg.Size = UDim2.fromScale(1, 0.72)
				artImg.Position = UDim2.fromScale(0, 0)
				artImg.BackgroundTransparency = 1
				artImg.ImageTransparency = 0.14
				artImg.ScaleType = Enum.ScaleType.Crop
				artImg.Parent = card
				applyAtlasRect(artImg, mc.AtlasRect, false)
				artImg.ScaleType = Enum.ScaleType.Crop

				local grad = Instance.new("UIGradient")
				grad.Rotation = 90
				grad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, mc.BgColor),
					ColorSequenceKeypoint.new(0.55, Color3.fromRGB(13, 17, 30)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 12, 22)),
				})
				grad.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.58),
					NumberSequenceKeypoint.new(1, 0),
				})
				grad.Parent = card

				if mc.Featured then
					attachGoldSheen(card)
				end

				createText(card, {
					Text = mc.Progress,
					Size = UDim2.new(1, -20, 0, 22),
					Position = UDim2.new(0, 10, 0, 14),
					TextSize = 11,
					Font = Enum.Font.GothamBlack,
					Color = mc.Featured and THEME.GoldBright or mc.Accent,
				})
				createText(card, {
					Text = mc.Title,
					Size = UDim2.new(1, -20, 0, 32),
					Position = UDim2.new(0, 10, 0, 134),
					TextSize = 20,
					Font = Enum.Font.GothamBlack,
					Color = THEME.TextMain,
				})
				createText(card, {
					Text = mc.Subtitle,
					Size = UDim2.new(1, -20, 0, 22),
					Position = UDim2.new(0, 10, 0, 168),
					TextSize = 11,
					Color = THEME.TextMuted,
				})
				createText(card, {
					Text = mc.Reward,
					Size = UDim2.new(1, -20, 0, 36),
					Position = UDim2.new(0, 10, 0, 198),
					TextSize = 12,
					Color = THEME.Gold,
				}).TextWrapped = true

				local goBtn = Instance.new("TextButton")
				goBtn.Size = UDim2.new(1, -20, 0, 42)
				goBtn.Position = UDim2.new(0, 10, 1, -54)
				goBtn.BackgroundColor3 = mc.Featured and THEME.Gold or mc.Accent
				goBtn.Text = mc.BtnText
				goBtn.TextColor3 = Color3.fromRGB(10, 14, 24)
				goBtn.Font = Enum.Font.GothamBlack
				goBtn.TextSize = 14
				goBtn.ClipsDescendants = true
				goBtn.Parent = card
				addCorner(goBtn, 10)
				attachSpringBounce(goBtn, mc.Featured and "SummonChime" or "UIClick")

				goBtn.MouseButton1Click:Connect(function()
					if mc.Id == "ElementalRaid" then
						ModesSubView = "Raid"
						renderModal()
					else
						BattleCommand:FireServer({ Command = "SwitchMode", Mode = mc.Id })
						ActiveTab = "Play"
						renderModal()
					end
				end)
			end
		else
			-- ==================== VIEW 2: DEDICATED 5 ELEMENTAL RAID BOSSES + WAVE TIER SELECTOR ====================
			ModalHeader.Text = "บอสเรดธาตุทั้ง 5 — เลือกระดับ Wave และธาตุบอส"

			local topCtrl = Instance.new("Frame")
			topCtrl.Size = UDim2.new(1, -12, 0, 42)
			topCtrl.BackgroundTransparency = 1
			topCtrl.Parent = ModalBody
			local topLayout = Instance.new("UIListLayout")
			topLayout.FillDirection = Enum.FillDirection.Horizontal
			topLayout.Padding = UDim.new(0, 8)
			topLayout.Parent = topCtrl

			local backBtn = Instance.new("TextButton")
			backBtn.Size = UDim2.new(0, 110, 0, 36)
			backBtn.BackgroundColor3 = THEME.Surface2
			backBtn.Text = "← กลับโหมดด่าน"
			backBtn.TextColor3 = THEME.TextMain
			backBtn.Font = Enum.Font.GothamBold
			backBtn.TextSize = 12
			backBtn.Parent = topCtrl
			addCorner(backBtn, 6)
			backBtn.MouseButton1Click:Connect(function()
				ModesSubView = "Main"
				renderModal()
			end)

			for _, tierW in ipairs(BossConfig.WaveTiers) do
				local wBtn = Instance.new("TextButton")
				wBtn.Size = UDim2.new(0, 74, 0, 36)
				wBtn.BackgroundColor3 = (SelectedRaidWave == tierW) and THEME.Danger or THEME.Surface2
				wBtn.Text = "Wave " .. tostring(tierW)
				wBtn.TextColor3 = THEME.TextMain
				wBtn.Font = Enum.Font.GothamBlack
				wBtn.TextSize = 12
				wBtn.Parent = topCtrl
				addCorner(wBtn, 6)
				wBtn.MouseButton1Click:Connect(function()
					SelectedRaidWave = tierW
					renderModal()
				end)
			end

			local minusBtn = Instance.new("TextButton")
			minusBtn.Size = UDim2.new(0, 40, 0, 36)
			minusBtn.BackgroundColor3 = THEME.Surface2
			minusBtn.Text = "-1"
			minusBtn.TextColor3 = THEME.TextMain
			minusBtn.Font = Enum.Font.GothamBlack
			minusBtn.TextSize = 12
			minusBtn.Parent = topCtrl
			addCorner(minusBtn, 6)
			minusBtn.MouseButton1Click:Connect(function()
				SelectedRaidWave = math.max(1, SelectedRaidWave - 1)
				renderModal()
			end)

			local plusBtn = Instance.new("TextButton")
			plusBtn.Size = UDim2.new(0, 44, 0, 36)
			plusBtn.BackgroundColor3 = THEME.Surface2
			plusBtn.Text = "+5"
			plusBtn.TextColor3 = THEME.Gold
			plusBtn.Font = Enum.Font.GothamBlack
			plusBtn.TextSize = 12
			plusBtn.Parent = topCtrl
			addCorner(plusBtn, 6)
			plusBtn.MouseButton1Click:Connect(function()
				SelectedRaidWave = math.min(200, SelectedRaidWave + 5)
				renderModal()
			end)

			local enrageTier = math.floor(SelectedRaidWave / 5)
			createText(ModalBody, {
				Text = string.format(
					"ระดับที่เลือก: Wave %d · Enrage Lv.%d (+%d%% SPD) · ชนะเพื่อรับหินธาตุ เพชร ทอง หินสุ่มนิสัย และ Relic",
					SelectedRaidWave,
					enrageTier,
					enrageTier * 10
				),
				Size = UDim2.new(1, -12, 0, 22),
				TextSize = 12,
				Color = THEME.Gold,
			})

			for _, elem in ipairs(BossConfig.ElementOrder) do
				local boss = BossConfig.Bosses[elem]
				local eInfo = HeroConfig.ElementInfo[elem]
				local counterInfo = HeroConfig.ElementInfo[boss.CounterElement]
				local scaled = BossConfig.GetScaledStats(elem, SelectedRaidWave)
				local loot = BossConfig.GetWaveLoot(elem, SelectedRaidWave)
				local ownedStones = (CurrentProfile.ElementalStones and CurrentProfile.ElementalStones[elem]) or 0

				local rCard = Instance.new("Frame")
				rCard.Size = UDim2.new(1, -12, 0, 114)
				rCard.BackgroundColor3 = THEME.Surface2
				rCard.Parent = ModalBody
				addCorner(rCard, 10)
				addPixelStroke(rCard, boss.AccentColor, 2)

				local bossImg = Instance.new("ImageLabel")
				bossImg.Size = UDim2.fromOffset(92, 92)
				bossImg.Position = UDim2.new(0, 10, 0, 11)
				bossImg.BackgroundColor3 = Color3.fromRGB(10, 14, 26)
				bossImg.BorderSizePixel = 0
				bossImg.Parent = rCard
				addCorner(bossImg, 8)
				BossConfig.ApplyBossFrame(bossImg, elem, 0, "left")

				createText(rCard, {
					Text = string.format("%s (%s) · แพ้ธาตุ%s", boss.BossNameThai, boss.RaidNameThai, counterInfo.NameThai),
					Size = UDim2.new(1, -240, 0, 22),
					Position = UDim2.new(0, 114, 0, 10),
					TextSize = 15,
					Font = Enum.Font.GothamBlack,
					Color = boss.AccentColor,
				})
				createText(rCard, {
					Text = string.format("HP %d · ATK %d · DEF %d · SPD %d (มี %d %s)", scaled.HP, scaled.ATK, scaled.DEF, scaled.SPD, ownedStones, eInfo.StoneNameThai),
					Size = UDim2.new(1, -240, 0, 20),
					Position = UDim2.new(0, 114, 0, 34),
					TextSize = 12,
					Color = THEME.TextMain,
				})
				createText(rCard, {
					Text = string.format("สกิล: %s / %s / อัลติ: %s", boss.Skill1.NameThai, boss.Skill2.NameThai, boss.Skill3.NameThai),
					Size = UDim2.new(1, -240, 0, 18),
					Position = UDim2.new(0, 114, 0, 56),
					TextSize = 11,
					Color = THEME.TextMuted,
				})
				createText(rCard, {
					Text = string.format(
						"ดรอป Wave %d: +%d %s · +%d เพชร · +%d ทอง · +%d หินนิสัย · Relic %d%%",
						SelectedRaidWave,
						loot.Stones,
						eInfo.StoneNameThai,
						loot.Gems,
						loot.Gold,
						loot.TraitTokens,
						math.floor(loot.RelicDropChance * 100)
					),
					Size = UDim2.new(1, -240, 0, 20),
					Position = UDim2.new(0, 114, 0, 80),
					TextSize = 11,
					Color = THEME.Gold,
				})

				local fightBtn = Instance.new("TextButton")
				fightBtn.Size = UDim2.new(0, 114, 0, 44)
				fightBtn.Position = UDim2.new(1, -126, 0.5, -22)
				fightBtn.BackgroundColor3 = boss.AccentColor
				fightBtn.Text = "ท้าทาย W" .. tostring(SelectedRaidWave)
				fightBtn.TextColor3 = Color3.fromRGB(10, 14, 24)
				fightBtn.Font = Enum.Font.GothamBlack
				fightBtn.TextSize = 13
				fightBtn.Parent = rCard
				addCorner(fightBtn, 8)
				fightBtn.MouseButton1Click:Connect(function()
					BossVictoryOverlay.Visible = false
					BattleCommand:FireServer({
						Command = "StartElementalRaid",
						Element = elem,
						Wave = SelectedRaidWave,
					})
					ActiveTab = "Play"
					renderModal()
				end)
			end
		end
	end
end

local function selectTab(tabKey: string)
	ActiveTab = tabKey
	for key, btn in pairs(SidebarButtons) do
		btn.BackgroundColor3 = (key == tabKey) and THEME.Primary or THEME.Surface2
	end
	renderModal()
end

for idx, tab in ipairs(MenuTabs) do
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = idx
	btn.Size = UDim2.fromScale(1, 0.145)
	btn.BackgroundColor3 = (tab.Key == "Play") and THEME.Primary or THEME.Surface2
	btn.Text = tab.Icon .. "\n" .. tab.Label
	btn.TextColor3 = THEME.TextMain
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.TextScaled = true
	btn.AutoButtonColor = false
	btn.Parent = Sidebar
	local sc = Instance.new("UITextSizeConstraint")
	sc.MinTextSize = 7
	sc.MaxTextSize = 13
	sc.Parent = btn
	addCorner(btn, 8)
	addPixelStroke(btn, (tab.Key == "Play") and THEME.Gold or THEME.PixelBorder, 1.5)
	attachSpringBounce(btn, "UIClick")

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.fromScale(0.28, 0.38)
	badge.Position = UDim2.fromScale(0.76, -0.08)
	badge.BackgroundColor3 = THEME.Danger
	badge.Text = ""
	badge.TextColor3 = THEME.TextMain
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 10
	badge.TextScaled = true
	badge.Visible = false
	badge.Parent = btn
	local bRatio = Instance.new("UIAspectRatioConstraint")
	bRatio.AspectRatio = 1
	bRatio.Parent = badge
	local bCon = Instance.new("UITextSizeConstraint")
	bCon.MinTextSize = 7
	bCon.MaxTextSize = 11
	bCon.Parent = badge
	addCorner(badge, 99)

	btn.MouseButton1Click:Connect(function()
		selectTab(tab.Key)
	end)

	SidebarButtons[tab.Key] = btn
	SidebarBadges[tab.Key] = badge
end

-- ปุ่ม Speaker Mute/Unmute ประจำด้านล่างแถบเมนูซ้าย (เชื่อม SoundManager.client.lua)
local MuteAudioBtn = Instance.new("TextButton")
MuteAudioBtn.Name = "MuteAudioBtn"
MuteAudioBtn.LayoutOrder = 6
MuteAudioBtn.Size = UDim2.fromScale(1, 0.145)
MuteAudioBtn.BackgroundColor3 = THEME.Surface2
MuteAudioBtn.Text = "เสียง: เปิด"
MuteAudioBtn.TextColor3 = THEME.GoldBright
MuteAudioBtn.Font = Enum.Font.GothamBlack
MuteAudioBtn.TextSize = 11
MuteAudioBtn.TextScaled = true
MuteAudioBtn.AutoButtonColor = false
MuteAudioBtn.Parent = Sidebar
local muteCon = Instance.new("UITextSizeConstraint")
muteCon.MinTextSize = 7
muteCon.MaxTextSize = 12
muteCon.Parent = MuteAudioBtn
addCorner(MuteAudioBtn, 8)
addPixelStroke(MuteAudioBtn, THEME.Gold, 1.5)
attachSpringBounce(MuteAudioBtn, "UIClick")
MuteAudioBtn.MouseButton1Click:Connect(function()
	local sm = _G.AnimePixelSound
	local muted = (sm and sm.ToggleMute) and sm:ToggleMute() or false
	MuteAudioBtn.Text = muted and "เสียง: ปิด" or "เสียง: เปิด"
	MuteAudioBtn.TextColor3 = muted and THEME.TextMuted or THEME.GoldBright
end)

CloseModalBtn.MouseButton1Click:Connect(function() selectTab("Play") end)
QuickSummonBtn.MouseButton1Click:Connect(function() selectTab("Summon") end)

NextWaveBtn.MouseButton1Click:Connect(function()
	BossVictoryOverlay.Visible = false
	SelectedRaidWave = math.min(200, LastVictoryWave + 1)
	BattleCommand:FireServer({ Command = "StartElementalRaid", Element = LastVictoryElement, Wave = SelectedRaidWave })
end)
RepeatWaveBtn.MouseButton1Click:Connect(function()
	BossVictoryOverlay.Visible = false
	SelectedRaidWave = LastVictoryWave
	BattleCommand:FireServer({ Command = "StartElementalRaid", Element = LastVictoryElement, Wave = LastVictoryWave })
end)
BackModesBtn.MouseButton1Click:Connect(function()
	BossVictoryOverlay.Visible = false
	ModesSubView = "Raid"
	selectTab("Modes")
end)

local function updateProfileHUD(profile: any)
	CurrentProfile = profile
	LevelLabel.Text = "★ เลเวล " .. tostring(profile.Level)
	local need = math.floor(100 * (profile.Level ^ 1.35))
	ExpFill.Size = UDim2.fromScale(math.clamp(profile.Exp / math.max(1, need), 0, 1), 1)
	GemsLabel.Text = "เพชร " .. tostring(profile.Gems)
	GoldLabel.Text = "ทอง " .. tostring(profile.Gold)

	local summonCount = math.floor(profile.Gems / 100)
	SidebarBadges.Summon.Visible = summonCount > 0
	SidebarBadges.Summon.Text = summonCount > 9 and "9+" or tostring(summonCount)

	local unequippedGear = 0
	for _, g in ipairs(profile.GearInventory) do
		if not g.EquippedHeroId then
			unequippedGear += 1
		end
	end
	SidebarBadges.Bag.Visible = unequippedGear > 0
	SidebarBadges.Bag.Text = tostring(math.min(99, unequippedGear))

	for slot = 1, 4 do
		local refs = SquadCards[slot]
		local heroId = profile.EquippedSquad[slot]
		local owned = heroId and profile.OwnedHeroes[heroId]
		local def = heroId and HeroConfig.GetHero(heroId)
		if owned and def then
			local elem = HeroConfig.ElementInfo[def.Element]
			local rInfo = HeroConfig.RarityInfo[def.Rarity]
			local rColor = rInfo.Color
			local trait = owned.TraitId and HeroConfig.Traits[owned.TraitId] or nil
			refs.Portrait.Visible = true
			refs.PortraitStroke.Color = rColor
			-- ตัดภาพฮีโร่จากแถวของตัวเองที่คอลัมน์ 0 (IDLE) พร้อมเปิด Pixelated
			SpriteAnimator.ApplyPortrait(refs.Portrait, def.Id, SpriteConfig.Columns.IDLE)
			refs.NameLabel.Text = string.format("[%s] %s", def.Rarity, def.NameThai)
			refs.NameLabel.TextColor3 = rColor
			refs.MetaLabel.Text = string.format(
				"ธาตุ%s · ★%d · Lv.%d/%d%s",
				elem.NameThai,
				owned.Stars,
				owned.Level,
				owned.LevelCap or 20,
				trait and (" · " .. trait.NameThai) or ""
			)
			-- ป้ายสถานะพร้อมใช้: UR = อัลติเมทพร้อม | R/SR/SSR = สกิลพร้อม
			refs.ReadyHint.Text = rInfo.ReadyLabelThai
			refs.ReadyHint.TextColor3 = (def.Rarity == "UR") and Color3.fromRGB(244, 114, 182) or Color3.fromRGB(56, 189, 248)
			refs.EnergyFill.BackgroundColor3 = (def.Rarity == "UR") and Color3.fromRGB(232, 121, 249) or THEME.Energy
		else
			refs.Portrait.Visible = false
			refs.PortraitStroke.Color = THEME.PixelBorder
			refs.NameLabel.Text = "ช่องว่าง"
			refs.NameLabel.TextColor3 = THEME.TextMuted
			refs.MetaLabel.Text = "เพิ่มฮีโร่ในเมนูฮีโร่"
		end
	end

	if ActiveTab ~= "Play" then
		renderModal()
	end
end

SyncProfileEvent.OnClientEvent:Connect(updateProfileHUD)
NotifyClient.OnClientEvent:Connect(function(msg: string) showToast(msg) end)

BattleEvent.OnClientEvent:Connect(function(evt: any)
	if evt.Type == "WaveStart" then
		BossVictoryOverlay.Visible = false
		if evt.Mode == "ElementalRaid" and evt.RaidElement then
			local bossInfo = BossConfig.Bosses[evt.RaidElement]
			local enrageTier = math.floor((evt.Wave or 1) / 5)
			WaveLabel.Text = string.format("RAID W.%d · %s", evt.Wave, bossInfo and bossInfo.BossNameThai or "บอสเรดธาตุ")
			BossCountdownLabel.Text = enrageTier > 0 and ("Enrage Lv." .. tostring(enrageTier)) or "บอสเรดธาตุ"
			WaveContainer.Visible = false
			BossHudFrame.Visible = true
			setBgmMode("BossRaid")
		else
			WaveLabel.Text = string.format("คลื่น %d / WAVE %d", evt.Wave, evt.Wave)
			BossCountdownLabel.Text = evt.IsBossWave
				and "คลื่นบอสปรากฏตัว!"
				or string.format("บอสในอีก %d คลื่น", evt.BossIn)
			WaveContainer.Visible = true
			BossHudFrame.Visible = false
			setBgmMode("Campaign")
		end
		for _, h in ipairs(evt.Heroes) do
			local card = SquadCards[h.SlotIndex]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp(h.HP / math.max(1, h.MaxHP), 0, 1), 1)
				card.EnergyFill.Size = UDim2.fromScale(math.clamp(h.Energy / 100, 0, 1), 1)
				card.ReadyHint.Visible = h.Energy >= 100
			end
		end
	elseif evt.Type == "BossHudSync" then
		BossHudFrame.Visible = true
		local enrageNote = (evt.EnrageTier and evt.EnrageTier > 0) and (" · ENRAGE Lv." .. tostring(evt.EnrageTier)) or ""
		BossHudTitle.Text = string.format("BOSS W.%d · %s%s", evt.Wave or 1, evt.BossNameThai or "บอส", enrageNote)
		local shieldSuffix = (evt.ShieldHP and evt.ShieldHP > 0) and (" [โล่ " .. tostring(evt.ShieldHP) .. "]") or ""
		BossHudHpText.Text = string.format("%d / %d%s", evt.HP or 0, evt.MaxHP or 1, shieldSuffix)
		BossHpFill.Size = UDim2.fromScale(math.clamp((evt.HP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 1)
		BossShieldFill.Size = UDim2.fromScale(math.clamp((evt.ShieldHP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 1)
		local g = math.clamp(evt.BossGauge or 0, 0, 100)
		BossRageText.Text = "RAGE " .. tostring(g) .. "%"
		BossRageFill.Size = UDim2.fromScale(g / 100, 1)
		BossDebuffText.Text = (evt.SquadDebuffs and #evt.SquadDebuffs > 0) and table.concat(evt.SquadDebuffs, " ") or ""
	elseif evt.Type == "BossWarning" then
		playUiSfx("BossWarning")
		BossWarningSub.Text = string.format("%s · %s", evt.BossNameThai or "บอส", evt.SkillNameThai or "ท่าไม้ตาย")
		BossWarningBanner.Visible = true
		playModalPopIn(BossWarningBanner, 0)
		task.delay(1.5, function()
			BossWarningBanner.Visible = false
		end)
	elseif evt.Type == "BossVictoryLoot" then
		playUiSfx("VictoryFanfare")
		LastVictoryElement = evt.Element or "Fire"
		LastVictoryWave = evt.Wave or 1
		local eInfo = HeroConfig.ElementInfo[LastVictoryElement]
		BossVictorySub.Text = string.format("%s · Wave %d", evt.BossNameThai or "บอส", LastVictoryWave)
		local relicLine = evt.GearDropThai and string.format("\nโบนัส Relic: [%s] %s", evt.GearDropRarity or "SSR", evt.GearDropThai) or ""
		BossVictoryLootText.Text = string.format(
			"+%d %s\n+%d เพชร · +%d ทอง\n+%d หินสุ่มนิสัย · +%d เศษดาว%s",
			evt.Stones or 0,
			eInfo and eInfo.StoneNameThai or "หินธาตุ",
			evt.Gems or 0,
			evt.Gold or 0,
			evt.TraitTokens or 0,
			evt.StarFragments or 0,
			relicLine
		)
		NextWaveBtn.Text = "ท้าทาย Wave " .. tostring(LastVictoryWave + 1)
		RepeatWaveBtn.Text = "ฟาร์ม Wave " .. tostring(LastVictoryWave) .. " ซ้ำ"
		BossVictoryOverlay.Visible = true
		playModalPopIn(BossVictoryCard, 0)
	elseif evt.Type == "Attack" then
		if string.sub(evt.AttackerId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.AttackerId, 6))
			local card = slot and SquadCards[slot]
			if card and evt.AttackerEnergy then
				card.EnergyFill.Size = UDim2.fromScale(math.clamp(evt.AttackerEnergy / 100, 0, 1), 1)
				card.ReadyHint.Visible = evt.AttackerEnergy >= 100
			end
		elseif string.sub(evt.TargetId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.TargetId, 6))
			local card = slot and SquadCards[slot]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp(evt.RemainingHP / math.max(1, evt.MaxHP), 0, 1), 1)
				if evt.TargetEnergy then
					card.EnergyFill.Size = UDim2.fromScale(math.clamp(evt.TargetEnergy / 100, 0, 1), 1)
					card.ReadyHint.Visible = evt.TargetEnergy >= 100
				end
			end
		end
	elseif evt.Type == "Ultimate" or evt.Type == "ActiveSkill" or evt.Type == "BossSkill" or evt.Type == "BossUltimate" then
		for _, h in ipairs(evt.Heroes or {}) do
			local card = SquadCards[h.SlotIndex]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp(h.HP / math.max(1, h.MaxHP), 0, 1), 1)
				card.EnergyFill.Size = UDim2.fromScale(math.clamp(h.Energy / 100, 0, 1), 1)
				card.ReadyHint.Visible = h.Energy >= 100
			end
		end
	elseif evt.Type == "StateSync" then
		PauseBtn.Text = evt.IsPaused and "เล่นต่อ" or "หยุด"
		SpeedBtn.Text = "ความเร็ว " .. tostring(evt.Speed) .. "x"
		AutoBtn.Text = evt.AutoBattle and "อัตโนมัติ: เปิด" or "อัตโนมัติ: ปิด"
		AutoBtn.BackgroundColor3 = evt.AutoBattle and THEME.Primary or THEME.Surface2
	elseif evt.Type == "WaveClear" then
		local bonus = evt.GearDropThai and (" · ดรอป: " .. evt.GearDropThai) or ""
		showToast(string.format("ผ่านคลื่น %d! +%d ทอง%s", evt.Wave, evt.Gold, bonus))
	end
end)

task.spawn(function()
	local initialProfile = RequestInitialDataFn:InvokeServer()
	if initialProfile then
		updateProfileHUD(initialProfile)
	end
end)

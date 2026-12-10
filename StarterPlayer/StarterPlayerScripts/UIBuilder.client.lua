--!strict
--[[
	StarterPlayer/StarterPlayerScripts/UIBuilder.client.lua
	Modern Tactical Bento-Grid Floating Fantasy RPG HUD (100% English Localization)
	- Controls & Summon Sheet (1024x1024): rbxassetid://136673251491201 (frameless sprites, zero borders)
	- Hero 4x4 Sprite Sheet (1024x1024): rbxassetid://75482847292782 (Row 0 FireDragon, Row 1 GoldenWarrior, Row 2 BlackSwordsman, Row 3 GreenSparkHero)
	- Gear & Ticket Icon Sheet: rbxassetid://124664729841069
	- UI Kit Atlas (1024x576): rbxassetid://138819673915853
]]

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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

if UserInputService.TouchEnabled then
	UserInputService.ModalEnabled = true
end
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

-- ==================== VERIFIED ASSET ATLASES ====================
local UIKitAtlas = "rbxassetid://138819673915853"
local ControlsAtlas = "rbxassetid://136673251491201"
local HERO_SPRITE_SHEET = SpriteConfig.MasterSheetId or "rbxassetid://75482847292782"
local VFX_SHEET_ID = "rbxassetid://110112201424295"

-- Confirmed Hero Row Mapping (Row 0 FireDragonFighter, Row 1 GoldenWarrior, Row 2 BlackSwordsman, Row 3 GreenSparkHero)
SpriteConfig.HeroRows.FireDragonFighter = 0
SpriteConfig.HeroRows.GoldenWarrior = 1
SpriteConfig.HeroRows.BlackSwordsman = 2
SpriteConfig.HeroRows.GreenSparkHero = 3

local function resolveHeroRow(heroId: string): number
	local row = SpriteConfig.HeroRows[heroId]
	if type(row) == "number" then
		return math.clamp(row, 0, 3)
	end
	return 0
end

-- Zoomed-in face portrait crop for bottom-left squad cards
local function applyHeroFacePortrait(img: ImageLabel, heroId: string)
	local row = resolveHeroRow(heroId)
	img.Image = HERO_SPRITE_SHEET
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Crop
	img.ImageRectOffset = Vector2.new(44, 14 + row * 256)
	img.ImageRectSize = Vector2.new(168, 168)
	img.ResampleMode = Enum.ResamplerMode.Pixelated
end

-- Full 256x256 portrait for modals & gacha reveal
local function applyHeroPortrait(img: ImageLabel, heroId: string, col: number?)
	local row = resolveHeroRow(heroId)
	local c = col or SpriteConfig.Columns.IDLE
	img.Image = HERO_SPRITE_SHEET
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Fit
	img.ImageRectOffset = Vector2.new(c * 256, row * 256)
	img.ImageRectSize = Vector2.new(256, 256)
	img.ResampleMode = Enum.ResamplerMode.Pixelated
end

local function isNumericAssetId(id: string?): boolean
	if type(id) ~= "string" then return false end
	return string.match(id, "^rbxassetid://%d+$") ~= nil
end

-- ==================== TYPOGRAPHY & FULL ENGLISH LOCALIZATION ====================
local FONTS = {
	Body = Enum.Font.GothamMedium,
	Heading = Enum.Font.BuilderSansBold,
	EpicSerif = Enum.Font.Antique,
	Arcade = Enum.Font.FredokaOne,
}

local function applyEpicSerifStyle(lbl: TextLabel, accent: string?)
	lbl.Font = FONTS.EpicSerif
	lbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 20)
	lbl.TextStrokeTransparency = 0.2
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	local oldGrad = lbl:FindFirstChildOfClass("UIGradient")
	if oldGrad then oldGrad:Destroy() end
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	if accent == "Cyan" then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 249, 255)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(103, 232, 249)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
		})
	else
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 248, 214)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(244, 208, 122)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(204, 150, 62)),
		})
	end
	g.Parent = lbl
end

local HERO_NAME_EN: { [string]: string } = {
	FireDragonFighter = "Flame Dragon",
	GreenSparkHero = "Emerald Spark",
	ShadowAvenger = "Thunder Avenger",
	ShadowMonarch = "Shadow Monarch",
	ChainsawDevil = "Chainsaw Fiend",
	GodspeedAssassin = "Godspeed",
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

local ELEMENT_EN: { [string]: { Name: string, Stone: string } } = {
	Fire = { Name = "Fire", Stone = "Fire Stones" },
	Water = { Name = "Water", Stone = "Water Stones" },
	Wind = { Name = "Wind", Stone = "Wind Stones" },
	Light = { Name = "Light", Stone = "Light Stones" },
	Dark = { Name = "Dark", Stone = "Dark Stones" },
}

local SLOT_EN: { [string]: { Name: string, Focus: string } } = {
	Weapon = { Name = "Weapon", Focus = "ATK · ATK% · Crit Rate" },
	Armor = { Name = "Armor", Focus = "HP · HP% · DEF" },
	Relic = { Name = "Relic", Focus = "Energy% · ASPD% · Crit DMG%" },
}

local RARITY_READY_EN: { [string]: string } = {
	R = "SKILL READY",
	SR = "SKILL READY",
	SSR = "SKILL READY",
	UR = "ULT READY",
}

local TRAIT_EN: { [string]: { Name: string, Desc: string } } = {
	strong = { Name = "Mighty", Desc = "+8% ATK" },
	tough = { Name = "Sturdy", Desc = "+10% HP" },
	swift = { Name = "Swift", Desc = "+8% SPD" },
	berserk = { Name = "Berserker", Desc = "+15% ATK, -5% DEF" },
	precise = { Name = "Deadeye", Desc = "+12% CRIT Rate" },
	iron_fortress = { Name = "Iron Fortress", Desc = "+18% DEF" },
	destroyer = { Name = "Destroyer", Desc = "+22% ATK, +15% CRIT DMG" },
	arcane_emperor = { Name = "Arcane Emperor", Desc = "+20% Ult DMG & +15% Energy" },
	undefeated_king = { Name = "Undefeated King", Desc = "+30% All Stats" },
	god_of_war = { Name = "God of War", Desc = "+40% ATK & +25% CRIT DMG" },
}

local GEAR_SET_EN: { [string]: { Name: string, Bonus: string, PassiveName: string, PassiveDesc: string } } = {
	VanguardIron = { Name = "Vanguard Iron Set", Bonus = "+12% HP · +12% DEF", PassiveName = "Opening Bulwark", PassiveDesc = "-10% damage taken during first 10s of each wave." },
	ArcaneMystic = { Name = "Arcane Mystic Set", Bonus = "+16% ATK · +15% Energy Gain", PassiveName = "Arcane Reflow", PassiveDesc = "+15% Energy restored after casting a skill or ultimate." },
	SunfirePaladin = { Name = "Sunfire Paladin Set", Bonus = "+22% ATK · +20% HP", PassiveName = "Solar Scorch", PassiveDesc = "Crits ignite enemies for 25% ATK burn damage." },
	ShadowMonarch = { Name = "Shadow Monarch Set", Bonus = "+35% ATK · +18% Crit · +25% Crit DMG", PassiveName = "Soul Devourer", PassiveDesc = "Ignores 30% DEF and grants 12% lifesteal under 50% HP." },
	CelestialArchangel = { Name = "Celestial Archangel Set", Bonus = "+35% HP · +30% DEF · +25% Energy", PassiveName = "Divine Aegis", PassiveDesc = "Survives lethal hit once/wave with 35% Max HP shield." },
}

local GEAR_NAME_EN: { [string]: string } = {
	wpn_vanguard_iron = "Vanguard Iron Blade",
	arm_vanguard_iron = "Vanguard Iron Cuirass",
	rel_vanguard_iron = "Vanguard Crest",
	wpn_arcane_mystic = "Arcane Mystic Staff",
	arm_arcane_mystic = "Arcane Mystic Robe",
	rel_arcane_mystic = "Arcane Grimoire",
	wpn_sunfire_paladin = "Sunfire Paladin Greatsword",
	arm_sunfire_paladin = "Sunfire Golden Plate",
	rel_sunfire_paladin = "Sunfire Signet Ring",
	wpn_shadow_monarch = "Shadow Monarch's Fang",
	arm_shadow_monarch = "Abyssal Monarch Armor",
	rel_shadow_monarch = "Monarch's Soul Stone",
	wpn_celestial_archangel = "Archangel Radiant Spear",
	arm_celestial_archangel = "Celestial Winged Plate",
	rel_celestial_archangel = "Archangel Halo Crown",
}

local BOSS_EN: { [string]: { Name: string, Raid: string, S1: string, S2: string, S3: string } } = {
	Fire = { Name = "Inferno Dragon Emperor", Raid = "Dragon's Caldera", S1 = "Molten Twin Slash", S2 = "Meteor Storm", S3 = "Cataclysmic Dragon Roar" },
	Water = { Name = "Abyssal Sovereign Leviathan", Raid = "Sunken Trench", S1 = "Tidal Trident", S2 = "Maelstrom Prison", S3 = "World-Ender Tsunami" },
	Wind = { Name = "Tempest Garuda King", Raid = "Cyclone Spire", S1 = "Emerald Gale Scythe", S2 = "Twin Tornado Claws", S3 = "Garuda Super Hurricane" },
	Light = { Name = "Seraphim of Judgment", Raid = "Sanctum of Light", S1 = "Radiant Judgment Blade", S2 = "Sacred Seal Ring", S3 = "Heaven's Pillar of Light" },
	Dark = { Name = "Eclipse Demon Emperor", Raid = "Eclipse Throne", S1 = "Eclipse Cross Scythe", S2 = "Curse of the Eclipse", S3 = "Dimensional Black Hole" },
}

local THAI_TO_EN_MAP: { [string]: string } = {}
for id, name in pairs(HERO_NAME_EN) do
	local def = HeroConfig.GetHero(id)
	if def and def.NameThai then THAI_TO_EN_MAP[def.NameThai] = name end
end
for id, name in pairs(GEAR_NAME_EN) do
	local tpl = GearConfig.GetTemplate(id)
	if tpl and tpl.NameThai then THAI_TO_EN_MAP[tpl.NameThai] = name end
end
for elem, info in pairs(BOSS_EN) do
	local b = BossConfig.Bosses[elem]
	if b then
		THAI_TO_EN_MAP[b.BossNameThai] = info.Name
		THAI_TO_EN_MAP[b.Skill1.NameThai] = info.S1
		THAI_TO_EN_MAP[b.Skill2.NameThai] = info.S2
		THAI_TO_EN_MAP[b.Skill3.NameThai] = info.S3
	end
end

local function getHeroNameEn(heroId: string?, fallback: string?): string
	if heroId and HERO_NAME_EN[heroId] then return HERO_NAME_EN[heroId] end
	if fallback and THAI_TO_EN_MAP[fallback] then return THAI_TO_EN_MAP[fallback] end
	return heroId or "Hero"
end

local function getGearNameEn(templateId: string?, fallback: string?): string
	if templateId and GEAR_NAME_EN[templateId] then return GEAR_NAME_EN[templateId] end
	if fallback and THAI_TO_EN_MAP[fallback] then return THAI_TO_EN_MAP[fallback] end
	return "Mystic Gear"
end

local function getBossNameEn(element: string?, fallback: string?): string
	if element and BOSS_EN[element] then return BOSS_EN[element].Name end
	if fallback and THAI_TO_EN_MAP[fallback] then return THAI_TO_EN_MAP[fallback] end
	return "Elemental Raid Boss"
end

local function localizeServerMessage(raw: string?): string
	if not raw or raw == "" then return "" end
	if THAI_TO_EN_MAP[raw] then return THAI_TO_EN_MAP[raw] end
	if string.find(raw, "เพชรไม่เพียงพอ", 1, true) then return "Not enough Gems!" end
	if string.find(raw, "ทองไม่เพียงพอ", 1, true) then return "Not enough Coins!" end
	if string.find(raw, "หินสุ่มนิสัย", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Trait Tokens!" end
	if string.find(raw, "เศษดาว", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Star Fragments!" end
	if string.find(raw, "ร่างซ้ำ", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Hero Copies!" end
	if string.find(raw, "ชิ้นซ้ำ", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough duplicate gear for Limit Break!" end
	if string.find(raw, "จัดทีมที่ดีที่สุด", 1, true) or string.find(raw, "จัดตัวที่ดีที่สุด", 1, true) then return "Auto-equipped strongest squad!" end
	if string.find(raw, "สวมใส่อุปกรณ์ที่ดีที่สุด", 1, true) then return "Auto-equipped best gear!" end
	if string.find(raw, "ปลดลิมิต", 1, true) and string.find(raw, "สำเร็จ", 1, true) then return "Limit Break succeeded!" end
	if string.find(raw, "ตีบวกสำเร็จ", 1, true) then return "Gear enhancement succeeded!" end
	if string.find(raw, "ตีบวกล้มเหลว", 1, true) then return "Enhancement failed — try again!" end
	if string.find(raw, "อัปเลเวล", 1, true) then return "Hero leveled up!" end
	if string.find(raw, "อัปดาว", 1, true) then return "Hero Star Rank upgraded!" end
	if string.find(raw, "สุ่มนิสัย", 1, true) then return "Hero Trait rerolled!" end
	if string.find(raw, "ย่อยตัวซ้ำ", 1, true) then return "Auto-Salvage setting updated!" end
	if string.find(raw, "สวมใส่", 1, true) then return "Gear equipped!" end
	if string.find(raw, "ถอด", 1, true) then return "Gear unequipped!" end
	if string.find(raw, "เข้าทีม", 1, true) or string.find(raw, "ออกจากทีม", 1, true) then return "Squad updated!" end
	if string.find(raw, "สูงสุด", 1, true) then return "Already at maximum level!" end
	if string.find(raw, "ระบบข้อมูลยังไม่พร้อม", 1, true) then return "Profile loading, please try again." end
	if string.find(raw, "[\224-\239]") then
		return "Action completed!"
	end
	return raw
end

-- ==================== ATLAS RECT COORDINATES ====================
type KitRect = {
	Atlas: string?,
	Offset: Vector2,
	Size: Vector2,
	SliceCenter: Rect?,
}

local UI_KIT_RECTS: { [string]: KitRect } = {
	MainModalFrame = { Offset = Vector2.new(30, 129), Size = Vector2.new(315, 184), SliceCenter = Rect.new(54, 48, 261, 146) },
	VictoryModalFrame = { Offset = Vector2.new(365, 155), Size = Vector2.new(165, 142), SliceCenter = Rect.new(28, 48, 137, 118) },
	CardExpedition = { Offset = Vector2.new(563, 131), Size = Vector2.new(138, 189) },
	CardElementalTrial = { Offset = Vector2.new(700, 118), Size = Vector2.new(156, 207) },
	CardVoidTower = { Offset = Vector2.new(855, 131), Size = Vector2.new(138, 189) },

	-- Controls & Summon Sheet (1024x1024: rbxassetid://136673251491201)
	CosmicSummonBtn = { Atlas = ControlsAtlas, Offset = Vector2.new(30, 230), Size = Vector2.new(455, 545) },
	ConfirmBtn = { Atlas = ControlsAtlas, Offset = Vector2.new(545, 265), Size = Vector2.new(425, 120) },
	CancelBtn = { Atlas = ControlsAtlas, Offset = Vector2.new(545, 420), Size = Vector2.new(425, 115) },
	AutoToggle = { Atlas = ControlsAtlas, Offset = Vector2.new(545, 575), Size = Vector2.new(425, 100) },
	SpeedPill = { Atlas = ControlsAtlas, Offset = Vector2.new(545, 705), Size = Vector2.new(425, 100) },

	IconGear = { Offset = Vector2.new(338, 381), Size = Vector2.new(22, 22) },
	IconSpeaker = { Offset = Vector2.new(338, 474), Size = Vector2.new(22, 21) },
	DragonBossCrest = { Offset = Vector2.new(404, 372), Size = Vector2.new(52, 61) },
	BossHpBar = { Offset = Vector2.new(448, 396), Size = Vector2.new(162, 24), SliceCenter = Rect.new(12, 6, 150, 18) },

	RoleStriker = { Offset = Vector2.new(649, 373), Size = Vector2.new(46, 45) },
	RoleVanguard = { Offset = Vector2.new(707, 373), Size = Vector2.new(46, 45) },
	RoleRanger = { Offset = Vector2.new(765, 373), Size = Vector2.new(46, 45) },
	RoleHealer = { Offset = Vector2.new(649, 426), Size = Vector2.new(46, 45) },
	RoleArcane = { Offset = Vector2.new(707, 426), Size = Vector2.new(46, 45) },
	RoleSupport = { Offset = Vector2.new(765, 426), Size = Vector2.new(46, 45) },

	ElemFire = { Offset = Vector2.new(649, 489), Size = Vector2.new(29, 31) },
	ElemWater = { Offset = Vector2.new(684, 489), Size = Vector2.new(29, 31) },
	ElemWind = { Offset = Vector2.new(718, 489), Size = Vector2.new(29, 31) },
	ElemLight = { Offset = Vector2.new(753, 489), Size = Vector2.new(29, 31) },
	ElemDark = { Offset = Vector2.new(787, 489), Size = Vector2.new(29, 31) },

	CurrencyGems = { Offset = Vector2.new(846, 374), Size = Vector2.new(74, 22) },
	CurrencyGold = { Offset = Vector2.new(923, 374), Size = Vector2.new(76, 22) },
	CurrencyTicket = { Offset = Vector2.new(846, 409), Size = Vector2.new(77, 22) },
	ItemSlot1 = { Offset = Vector2.new(845, 443), Size = Vector2.new(44, 43) },
	ItemSlot2 = { Offset = Vector2.new(897, 443), Size = Vector2.new(45, 43) },
	ItemSlot3 = { Offset = Vector2.new(949, 443), Size = Vector2.new(44, 43) },
	ItemSlot4 = { Offset = Vector2.new(845, 490), Size = Vector2.new(44, 43) },
	ItemSlot5 = { Offset = Vector2.new(897, 490), Size = Vector2.new(45, 43) },
	ItemSlot6 = { Offset = Vector2.new(949, 490), Size = Vector2.new(44, 43) },
}

local ITEM_SLOT_KEYS = { "ItemSlot1", "ItemSlot2", "ItemSlot3", "ItemSlot4", "ItemSlot5", "ItemSlot6" }

local HERO_ROLE_META = {
	Striker = { RectKey = "RoleStriker", NameEN = "STRIKER" },
	Vanguard = { RectKey = "RoleVanguard", NameEN = "VANGUARD" },
	Ranger = { RectKey = "RoleRanger", NameEN = "RANGER" },
	Healer = { RectKey = "RoleHealer", NameEN = "HEALER" },
	Arcane = { RectKey = "RoleArcane", NameEN = "MAGE" },
	Support = { RectKey = "RoleSupport", NameEN = "SUPPORT" },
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

local THEME = {
	Canvas = Color3.fromRGB(11, 14, 23),
	Glass = Color3.fromRGB(14, 18, 30),
	Drawer = Color3.fromRGB(16, 21, 36),
	Surface2 = Color3.fromRGB(24, 31, 54),
	Border = Color3.fromRGB(130, 152, 198),
	Cyan = Color3.fromRGB(56, 189, 248),
	CyanGlow = Color3.fromRGB(103, 232, 249),
	Gold = Color3.fromRGB(232, 196, 118),
	GoldBright = Color3.fromRGB(250, 226, 158),
	HP = Color3.fromRGB(34, 197, 94),
	Energy = Color3.fromRGB(56, 189, 248),
	Danger = Color3.fromRGB(239, 68, 68),
	TextMain = Color3.fromRGB(248, 250, 252),
	TextMuted = Color3.fromRGB(156, 170, 200),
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

local function applyAtlasRect(img: ImageLabel | ImageButton, rectKey: string, useSlice: boolean?)
	local rect = UI_KIT_RECTS[rectKey]
	if not rect then return end
	img.BackgroundTransparency = 1
	img.Image = rect.Atlas or UIKitAtlas
	img.ImageRectOffset = rect.Offset
	img.ImageRectSize = rect.Size
	if useSlice and rect.SliceCenter then
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter = rect.SliceCenter
	else
		img.ScaleType = Enum.ScaleType.Fit
	end
end

local function formatNumber(n: number): string
	local s = tostring(math.floor(n or 0))
	local formatted = s
	while true do
		local nextStr, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextStr
		if k == 0 then break end
	end
	return formatted
end

-- ==================== SAFE UI HELPERS (FIXED NIL RETURN BUG) ====================
local function addCorner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function addPixelStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or THEME.Border
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.55
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function createText(parent: Instance, props: {
	Text: string,
	Size: UDim2?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	Color: Color3?,
	Font: Enum.Font?,
	TextSize: number?,
	AlignX: Enum.TextXAlignment?,
	AlignY: Enum.TextYAlignment?,
	ZIndex: number?,
	Scaled: boolean?,
	Wrap: boolean?,
	Name: string?,
}): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name = props.Name or "Label"
	lbl.BackgroundTransparency = 1
	lbl.Text = props.Text
	lbl.Size = props.Size or UDim2.fromScale(1, 1)
	lbl.Position = props.Position or UDim2.fromScale(0, 0)
	lbl.AnchorPoint = props.AnchorPoint or Vector2.zero
	lbl.TextColor3 = props.Color or THEME.TextMain
	lbl.Font = props.Font or FONTS.Heading
	lbl.TextSize = props.TextSize or 14
	lbl.TextScaled = props.Scaled == true
	lbl.TextWrapped = props.Wrap == true
	lbl.TextXAlignment = props.AlignX or Enum.TextXAlignment.Center
	lbl.TextYAlignment = props.AlignY or Enum.TextYAlignment.Center
	lbl.ZIndex = props.ZIndex or 10
	lbl.Parent = parent
	if props.Scaled then
		local tc = Instance.new("UITextSizeConstraint")
		tc.MinTextSize = 8
		tc.MaxTextSize = props.TextSize or 20
		tc.Parent = lbl
	end
	return lbl
end

local function createSpriteButton(parent: Instance, props: {
	Text: string,
	Style: "Confirm" | "Cancel",
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	ZIndex: number?,
	TextSize: number?,
	OnClick: (() -> ())?,
}): ImageButton
	local btn = Instance.new("ImageButton")
	btn.Size = props.Size
	btn.Position = props.Position or UDim2.fromScale(0, 0)
	btn.AnchorPoint = props.AnchorPoint or Vector2.zero
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.ZIndex = props.ZIndex or 45
	applyAtlasRect(btn, props.Style == "Confirm" and "ConfirmBtn" or "CancelBtn", false)
	btn.Parent = parent

	createText(btn, {
		Name = "BtnLabel",
		Text = props.Text,
		Size = UDim2.fromScale(0.86, 0.78),
		Position = UDim2.fromScale(0.07, 0.11),
		Color = Color3.fromRGB(255, 255, 255),
		Font = FONTS.Heading,
		TextSize = props.TextSize or 13,
		Scaled = true,
		ZIndex = (props.ZIndex or 45) + 1,
	})

	btn.MouseButton1Down:Connect(function()
		btn.ImageColor3 = Color3.fromRGB(205, 210, 225)
	end)
	btn.MouseButton1Up:Connect(function()
		btn.ImageColor3 = Color3.fromRGB(255, 255, 255)
	end)
	btn.MouseLeave:Connect(function()
		btn.ImageColor3 = Color3.fromRGB(255, 255, 255)
	end)
	if props.OnClick then
		btn.MouseButton1Click:Connect(function()
			playUiSfx("ButtonClick")
			props.OnClick()
		end)
	end
	return btn
end

local function createGlassButton(parent: Instance, props: {
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	Color: Color3?,
	BorderColor: Color3?,
	TextColor: Color3?,
	ZIndex: number?,
	TextSize: number?,
	OnClick: (() -> ())?,
}): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = props.Size
	btn.Position = props.Position or UDim2.fromScale(0, 0)
	btn.BackgroundColor3 = props.Color or THEME.Surface2
	btn.BackgroundTransparency = 0.2
	btn.BorderSizePixel = 0
	btn.Text = props.Text
	btn.TextColor3 = props.TextColor or THEME.TextMain
	btn.Font = FONTS.Heading
	btn.TextSize = props.TextSize or 12
	btn.TextScaled = true
	btn.AutoButtonColor = true
	btn.ZIndex = props.ZIndex or 45
	btn.Parent = parent
	addCorner(btn, 8)
	addPixelStroke(btn, props.BorderColor or THEME.Border, 1, 0.45)
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 8
	tc.MaxTextSize = props.TextSize or 14
	tc.Parent = btn
	if props.OnClick then
		btn.MouseButton1Click:Connect(function()
			playUiSfx("ButtonClick")
			props.OnClick()
		end)
	end
	return btn
end

local function playModalPopIn(frame: GuiObject)
	local scale = frame:FindFirstChild("PopScale") :: UIScale?
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PopScale"
		scale.Parent = frame
	end
	scale.Scale = 0.92
	TweenService:Create(scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- ==================== ROOT FULLSCREEN GUI & LIVE BATTLEFIELD ====================
local oldGui = PlayerGui:FindFirstChild("AnimePixelGameGui")
if oldGui then oldGui:Destroy() end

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
Root.BackgroundColor3 = THEME.Canvas
Root.BorderSizePixel = 0
Root.ClipsDescendants = true
Root.Parent = ScreenGui

-- Full-Screen Live Battle Arena (ZIndex = 1, runs completely unobstructed behind floating HUD)
local BattleArena = Instance.new("Frame")
BattleArena.Name = "BattleArena"
BattleArena.Size = UDim2.fromScale(1, 1)
BattleArena.Position = UDim2.fromScale(0, 0)
BattleArena.BackgroundTransparency = 1
BattleArena.BorderSizePixel = 0
BattleArena.ZIndex = 1
BattleArena.Parent = Root

local LeftSpawnZone = Instance.new("Frame")
LeftSpawnZone.Name = "LeftSpawnZone"
LeftSpawnZone.Size = UDim2.fromScale(0.42, 0.56)
LeftSpawnZone.Position = UDim2.fromScale(0.05, 0.18)
LeftSpawnZone.BackgroundTransparency = 1
LeftSpawnZone.ZIndex = 6
LeftSpawnZone.Parent = BattleArena

local RightSpawnZone = Instance.new("Frame")
RightSpawnZone.Name = "RightSpawnZone"
RightSpawnZone.Size = UDim2.fromScale(0.44, 0.56)
RightSpawnZone.Position = UDim2.fromScale(0.51, 0.18)
RightSpawnZone.BackgroundTransparency = 1
RightSpawnZone.ZIndex = 6
RightSpawnZone.Parent = BattleArena

-- Left-Side Dramatic Cut-In Frame (required by BattleVisualizer.client.lua)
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
LeftSkillCutIn.Parent = BattleArena
addCorner(LeftSkillCutIn, 10)

local CutInStroke = addPixelStroke(LeftSkillCutIn, THEME.Gold, 2.5, 0.05)
CutInStroke.Name = "CutInStroke"

local CutInGradient = Instance.new("UIGradient")
CutInGradient.Name = "CutInGradient"
CutInGradient.Rotation = 135
CutInGradient.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 20, 62)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 13, 24)),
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
	line.Size = UDim2.new(0.85, 0, 0, 2)
	line.Position = UDim2.fromScale(0.08, 0.14 * i)
	line.BackgroundColor3 = THEME.GoldBright
	line.BackgroundTransparency = 0.65
	line.BorderSizePixel = 0
	line.ZIndex = 66
	line.Parent = CutInSpeedLayer
end

local CutInAura = Instance.new("Frame")
CutInAura.Name = "AuraRing"
CutInAura.AnchorPoint = Vector2.new(0.5, 0.5)
CutInAura.Position = UDim2.fromScale(0.5, 0.44)
CutInAura.Size = UDim2.fromOffset(118, 118)
CutInAura.BackgroundTransparency = 0.85
CutInAura.BackgroundColor3 = THEME.Gold
CutInAura.ZIndex = 67
CutInAura.Parent = LeftSkillCutIn
addCorner(CutInAura, 999)
local CutInAuraStroke = addPixelStroke(CutInAura, THEME.GoldBright, 2.5, 0.15)
CutInAuraStroke.Name = "AuraStroke"

local CutInPortrait = Instance.new("ImageLabel")
CutInPortrait.Name = "CutInPortrait"
CutInPortrait.AnchorPoint = Vector2.new(0.5, 0.5)
CutInPortrait.Position = UDim2.fromScale(0.5, 0.44)
CutInPortrait.Size = UDim2.fromOffset(112, 112)
CutInPortrait.BackgroundTransparency = 1
CutInPortrait.ScaleType = Enum.ScaleType.Fit
CutInPortrait.ResampleMode = Enum.ResamplerMode.Pixelated
CutInPortrait.ZIndex = 68
CutInPortrait.Parent = LeftSkillCutIn

createText(LeftSkillCutIn, {
	Name = "HeroTagLabel",
	Text = "UR HERO",
	Size = UDim2.new(1, -12, 0, 18),
	Position = UDim2.fromOffset(6, 6),
	Color = THEME.GoldBright,
	Font = FONTS.Heading,
	TextSize = 12,
	Scaled = true,
	ZIndex = 70,
})

local CutInBottomShade = Instance.new("Frame")
CutInBottomShade.Size = UDim2.new(1, 0, 0, 48)
CutInBottomShade.Position = UDim2.new(0, 0, 1, -48)
CutInBottomShade.BackgroundColor3 = Color3.fromRGB(6, 8, 16)
CutInBottomShade.BackgroundTransparency = 0.18
CutInBottomShade.BorderSizePixel = 0
CutInBottomShade.ZIndex = 69
CutInBottomShade.Parent = LeftSkillCutIn

createText(CutInBottomShade, {
	Name = "SkillTagLabel",
	Text = "ULTIMATE",
	Size = UDim2.new(1, -10, 0, 14),
	Position = UDim2.fromOffset(5, 4),
	Color = THEME.CyanGlow,
	Font = FONTS.Heading,
	TextSize = 10,
	Scaled = true,
	ZIndex = 70,
})

local CutInSkillName = createText(CutInBottomShade, {
	Name = "SkillNameLabel",
	Text = "TRUE ULTIMATE",
	Size = UDim2.new(1, -10, 0, 24),
	Position = UDim2.fromOffset(5, 19),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 15,
	Scaled = true,
	ZIndex = 70,
})
applyEpicSerifStyle(CutInSkillName, "Gold")

-- ==================== 1. FRAMELESS FLOATING TOP HUD (ZIndex = 15) ====================
local FloatingTopHUD = Instance.new("Frame")
FloatingTopHUD.Name = "FloatingTopHUD"
FloatingTopHUD.Position = UDim2.fromScale(0.22, 0.015)
FloatingTopHUD.Size = UDim2.fromScale(0.765, 0.075)
FloatingTopHUD.BackgroundTransparency = 1
FloatingTopHUD.BorderSizePixel = 0
FloatingTopHUD.ZIndex = 15
FloatingTopHUD.Parent = Root

local topLayout = Instance.new("UIListLayout")
topLayout.FillDirection = Enum.FillDirection.Horizontal
topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
topLayout.Padding = UDim.new(0.008, 0)
topLayout.SortOrder = Enum.SortOrder.LayoutOrder
topLayout.Parent = FloatingTopHUD

-- 1A. Player Pill (LV. + DisplayName + Slim XP Bar)
local PlayerPill = Instance.new("Frame")
PlayerPill.Name = "PlayerPill"
PlayerPill.LayoutOrder = 1
PlayerPill.Size = UDim2.fromScale(0.275, 0.92)
PlayerPill.BackgroundColor3 = THEME.Glass
PlayerPill.BackgroundTransparency = 0.32
PlayerPill.BorderSizePixel = 0
PlayerPill.ZIndex = 16
PlayerPill.Parent = FloatingTopHUD
addCorner(PlayerPill, 10)
addPixelStroke(PlayerPill, THEME.Border, 1, 0.65)

local LevelBadge = Instance.new("Frame")
LevelBadge.Size = UDim2.fromScale(0.32, 0.64)
LevelBadge.Position = UDim2.fromScale(0.03, 0.12)
LevelBadge.BackgroundColor3 = Color3.fromRGB(36, 46, 78)
LevelBadge.BackgroundTransparency = 0.18
LevelBadge.BorderSizePixel = 0
LevelBadge.ZIndex = 17
LevelBadge.Parent = PlayerPill
addCorner(LevelBadge, 7)
addPixelStroke(LevelBadge, THEME.Gold, 1, 0.45)

local LevelLabel = createText(LevelBadge, {
	Text = "LV. 1",
	Color = THEME.GoldBright,
	Font = FONTS.Arcade,
	TextSize = 14,
	Scaled = true,
	ZIndex = 18,
})

createText(PlayerPill, {
	Name = "PlayerNameLabel",
	Text = LocalPlayer.DisplayName or LocalPlayer.Name or "Commander",
	Size = UDim2.fromScale(0.60, 0.56),
	Position = UDim2.fromScale(0.37, 0.12),
	Color = THEME.TextMain,
	Font = FONTS.Heading,
	TextSize = 13,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 17,
})

local ExpTrack = Instance.new("Frame")
ExpTrack.Size = UDim2.fromScale(0.94, 0.13)
ExpTrack.Position = UDim2.fromScale(0.03, 0.80)
ExpTrack.BackgroundColor3 = Color3.fromRGB(8, 12, 22)
ExpTrack.BackgroundTransparency = 0.2
ExpTrack.BorderSizePixel = 0
ExpTrack.ZIndex = 17
ExpTrack.Parent = PlayerPill
addCorner(ExpTrack, 99)

local ExpFill = Instance.new("Frame")
ExpFill.Size = UDim2.fromScale(0.08, 1)
ExpFill.BackgroundColor3 = THEME.Cyan
ExpFill.BorderSizePixel = 0
ExpFill.ZIndex = 18
ExpFill.Parent = ExpTrack
addCorner(ExpFill, 99)

-- 1B. Team Power Pill (CP <TotalTeamCP>)
local PowerPill = Instance.new("Frame")
PowerPill.Name = "PowerPill"
PowerPill.LayoutOrder = 2
PowerPill.Size = UDim2.fromScale(0.155, 0.92)
PowerPill.BackgroundColor3 = THEME.Glass
PowerPill.BackgroundTransparency = 0.32
PowerPill.BorderSizePixel = 0
PowerPill.ZIndex = 16
PowerPill.Parent = FloatingTopHUD
addCorner(PowerPill, 10)
addPixelStroke(PowerPill, THEME.Gold, 1, 0.55)

local TeamCpLabel = createText(PowerPill, {
	Text = "CP 0",
	Size = UDim2.fromScale(0.90, 0.78),
	Position = UDim2.fromScale(0.05, 0.11),
	Color = Color3.fromRGB(255, 255, 255),
	Font = FONTS.Arcade,
	TextSize = 16,
	Scaled = true,
	ZIndex = 17,
})
local cpGrad = Instance.new("UIGradient")
cpGrad.Rotation = 90
cpGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 200)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(246, 210, 118)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(92, 226, 255)),
})
cpGrad.Parent = TeamCpLabel

-- 1C. Compact Currency Pills (Gems, Coins, Summon Tickets)
local function createCurrencyPill(order: number, rectKey: string, initialText: string, accentColor: Color3): TextLabel
	local pill = Instance.new("Frame")
	pill.LayoutOrder = order
	pill.Size = UDim2.fromScale(0.095, 0.92)
	pill.BackgroundColor3 = THEME.Glass
	pill.BackgroundTransparency = 0.32
	pill.BorderSizePixel = 0
	pill.ZIndex = 16
	pill.Parent = FloatingTopHUD
	addCorner(pill, 10)
	addPixelStroke(pill, accentColor, 1, 0.65)

	local icon = Instance.new("ImageLabel")
	icon.Size = UDim2.fromScale(0.32, 0.64)
	icon.Position = UDim2.fromScale(0.06, 0.18)
	icon.ZIndex = 17
	applyAtlasRect(icon, rectKey, false)
	icon.Parent = pill

	return createText(pill, {
		Text = initialText,
		Size = UDim2.fromScale(0.58, 0.76),
		Position = UDim2.fromScale(0.39, 0.12),
		Color = THEME.TextMain,
		Font = FONTS.Arcade,
		TextSize = 13,
		AlignX = Enum.TextXAlignment.Right,
		Scaled = true,
		ZIndex = 17,
	})
end

local GemsLabel = createCurrencyPill(3, "CurrencyGems", "0", THEME.Cyan)
local GoldLabel = createCurrencyPill(4, "CurrencyGold", "0", THEME.Gold)
local TicketLabel = createCurrencyPill(5, "CurrencyTicket", "0", Color3.fromRGB(192, 132, 252))

-- 1D. Frameless Battle Controls (Pause, Speed 1x/2x, Auto — ZERO boxy borders)
local ControlsCluster = Instance.new("Frame")
ControlsCluster.Name = "ControlsCluster"
ControlsCluster.LayoutOrder = 6
ControlsCluster.Size = UDim2.fromScale(0.245, 0.96)
ControlsCluster.BackgroundTransparency = 1
ControlsCluster.BorderSizePixel = 0
ControlsCluster.ZIndex = 16
ControlsCluster.Parent = FloatingTopHUD

local ctrlLayout = Instance.new("UIListLayout")
ctrlLayout.FillDirection = Enum.FillDirection.Horizontal
ctrlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
ctrlLayout.VerticalAlignment = Enum.VerticalAlignment.Center
ctrlLayout.Padding = UDim.new(0.025, 0)
ctrlLayout.Parent = ControlsCluster

local PauseBtn = Instance.new("TextButton")
PauseBtn.Name = "PauseBtn"
PauseBtn.LayoutOrder = 1
PauseBtn.Size = UDim2.fromScale(0.24, 0.86)
PauseBtn.BackgroundTransparency = 1
PauseBtn.BorderSizePixel = 0
PauseBtn.Text = "II"
PauseBtn.TextColor3 = THEME.GoldBright
PauseBtn.Font = FONTS.Arcade
PauseBtn.TextScaled = true
PauseBtn.ZIndex = 17
PauseBtn.Parent = ControlsCluster
local pauseTc = Instance.new("UITextSizeConstraint")
pauseTc.MinTextSize = 10
pauseTc.MaxTextSize = 16
pauseTc.Parent = PauseBtn

local SpeedBtn = Instance.new("ImageButton")
SpeedBtn.Name = "SpeedBtn"
SpeedBtn.LayoutOrder = 2
SpeedBtn.Size = UDim2.fromScale(0.36, 0.96)
SpeedBtn.BackgroundTransparency = 1
SpeedBtn.BorderSizePixel = 0
SpeedBtn.AutoButtonColor = false
SpeedBtn.ZIndex = 17
applyAtlasRect(SpeedBtn, "SpeedPill", false)
SpeedBtn.Parent = ControlsCluster

local SpeedBtnLabel = createText(SpeedBtn, {
	Text = "1x",
	Size = UDim2.fromScale(0.42, 0.56),
	Position = UDim2.fromScale(0.52, 0.22),
	Color = THEME.GoldBright,
	Font = FONTS.Arcade,
	TextSize = 13,
	Scaled = true,
	ZIndex = 18,
})

local AutoBtn = Instance.new("ImageButton")
AutoBtn.Name = "AutoBtn"
AutoBtn.LayoutOrder = 3
AutoBtn.Size = UDim2.fromScale(0.36, 0.96)
AutoBtn.BackgroundTransparency = 1
AutoBtn.BorderSizePixel = 0
AutoBtn.AutoButtonColor = false
AutoBtn.ZIndex = 17
applyAtlasRect(AutoBtn, "AutoToggle", false)
AutoBtn.Parent = ControlsCluster

local AutoBtnLabel = createText(AutoBtn, {
	Text = "ON",
	Size = UDim2.fromScale(0.40, 0.54),
	Position = UDim2.fromScale(0.54, 0.23),
	Color = THEME.GoldBright,
	Font = FONTS.Arcade,
	TextSize = 12,
	Scaled = true,
	ZIndex = 18,
})

-- Floating Top-Center Wave Indicator (ZIndex = 12)
local WaveIndicator = Instance.new("Frame")
WaveIndicator.Name = "WaveIndicator"
WaveIndicator.Position = UDim2.fromScale(0.42, 0.10)
WaveIndicator.Size = UDim2.fromScale(0.16, 0.062)
WaveIndicator.BackgroundTransparency = 1
WaveIndicator.BorderSizePixel = 0
WaveIndicator.ZIndex = 12
WaveIndicator.Parent = Root

local WaveLabel = createText(WaveIndicator, {
	Text = "WAVE 1",
	Size = UDim2.fromScale(1, 0.64),
	Position = UDim2.fromScale(0, 0),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 22,
	Scaled = true,
	ZIndex = 13,
})
applyEpicSerifStyle(WaveLabel, "Gold")

local WaveSubLabel = createText(WaveIndicator, {
	Text = "Boss in 4 waves",
	Size = UDim2.fromScale(1, 0.34),
	Position = UDim2.fromScale(0, 0.64),
	Color = THEME.TextMuted,
	Font = FONTS.Heading,
	TextSize = 11,
	Scaled = true,
	ZIndex = 13,
})

-- Floating Elemental Raid Boss HUD (shown during Boss Raids)
local BossHudFrame = Instance.new("Frame")
BossHudFrame.Name = "BossHudFrame"
BossHudFrame.AnchorPoint = Vector2.new(0.5, 0)
BossHudFrame.Position = UDim2.fromScale(0.5, 0.098)
BossHudFrame.Size = UDim2.fromScale(0.38, 0.095)
BossHudFrame.BackgroundColor3 = THEME.Glass
BossHudFrame.BackgroundTransparency = 0.25
BossHudFrame.BorderSizePixel = 0
BossHudFrame.Visible = false
BossHudFrame.ZIndex = 14
BossHudFrame.Parent = Root
addCorner(BossHudFrame, 10)
addPixelStroke(BossHudFrame, THEME.Danger, 1.5, 0.35)

local BossCrest = Instance.new("ImageLabel")
BossCrest.Size = UDim2.fromScale(0.12, 0.88)
BossCrest.Position = UDim2.fromScale(0.015, 0.06)
BossCrest.ZIndex = 15
applyAtlasRect(BossCrest, "DragonBossCrest", false)
BossCrest.Parent = BossHudFrame

local BossHudTitle = createText(BossHudFrame, {
	Text = "ELEMENTAL RAID BOSS",
	Size = UDim2.fromScale(0.62, 0.34),
	Position = UDim2.fromScale(0.15, 0.06),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 15,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 15,
})
applyEpicSerifStyle(BossHudTitle, "Gold")

local BossRageText = createText(BossHudFrame, {
	Text = "RAGE 0%",
	Size = UDim2.fromScale(0.20, 0.30),
	Position = UDim2.fromScale(0.78, 0.08),
	Color = Color3.fromRGB(251, 146, 60),
	Font = FONTS.Arcade,
	TextSize = 12,
	AlignX = Enum.TextXAlignment.Right,
	Scaled = true,
	ZIndex = 15,
})

local BossHpTrack = Instance.new("Frame")
BossHpTrack.Size = UDim2.fromScale(0.82, 0.26)
BossHpTrack.Position = UDim2.fromScale(0.15, 0.43)
BossHpTrack.BackgroundColor3 = Color3.fromRGB(16, 10, 18)
BossHpTrack.BorderSizePixel = 0
BossHpTrack.ZIndex = 15
BossHpTrack.Parent = BossHudFrame
addCorner(BossHpTrack, 6)

local BossHpFill = Instance.new("Frame")
BossHpFill.Size = UDim2.fromScale(1, 1)
BossHpFill.BackgroundColor3 = THEME.Danger
BossHpFill.BorderSizePixel = 0
BossHpFill.ZIndex = 16
BossHpFill.Parent = BossHpTrack
addCorner(BossHpFill, 6)

local BossShieldFill = Instance.new("Frame")
BossShieldFill.Size = UDim2.fromScale(0, 1)
BossShieldFill.BackgroundColor3 = THEME.CyanGlow
BossShieldFill.BackgroundTransparency = 0.25
BossShieldFill.BorderSizePixel = 0
BossShieldFill.ZIndex = 17
BossShieldFill.Parent = BossHpTrack
addCorner(BossShieldFill, 6)

local BossHudHpText = createText(BossHpTrack, {
	Text = "0 / 0",
	Color = THEME.TextMain,
	Font = FONTS.Arcade,
	TextSize = 11,
	Scaled = true,
	ZIndex = 18,
})

local BossRageTrack = Instance.new("Frame")
BossRageTrack.Size = UDim2.fromScale(0.52, 0.14)
BossRageTrack.Position = UDim2.fromScale(0.15, 0.76)
BossRageTrack.BackgroundColor3 = Color3.fromRGB(12, 14, 24)
BossRageTrack.BorderSizePixel = 0
BossRageTrack.ZIndex = 15
BossRageTrack.Parent = BossHudFrame
addCorner(BossRageTrack, 99)

local BossRageFill = Instance.new("Frame")
BossRageFill.Size = UDim2.fromScale(0, 1)
BossRageFill.BackgroundColor3 = Color3.fromRGB(249, 115, 22)
BossRageFill.BorderSizePixel = 0
BossRageFill.ZIndex = 16
BossRageFill.Parent = BossRageTrack
addCorner(BossRageFill, 99)

local BossDebuffText = createText(BossHudFrame, {
	Text = "",
	Size = UDim2.fromScale(0.28, 0.20),
	Position = UDim2.fromScale(0.69, 0.73),
	Color = Color3.fromRGB(244, 114, 182),
	Font = FONTS.Heading,
	TextSize = 10,
	AlignX = Enum.TextXAlignment.Right,
	Scaled = true,
	ZIndex = 16,
})

-- Boss Ultimate Warning Banner
local BossWarningBanner = Instance.new("Frame")
BossWarningBanner.AnchorPoint = Vector2.new(0.5, 0.5)
BossWarningBanner.Position = UDim2.fromScale(0.5, 0.28)
BossWarningBanner.Size = UDim2.fromScale(0.46, 0.11)
BossWarningBanner.BackgroundColor3 = Color3.fromRGB(48, 10, 18)
BossWarningBanner.BackgroundTransparency = 0.14
BossWarningBanner.BorderSizePixel = 0
BossWarningBanner.Visible = false
BossWarningBanner.ZIndex = 55
BossWarningBanner.Parent = Root
addCorner(BossWarningBanner, 10)
addPixelStroke(BossWarningBanner, THEME.Danger, 2, 0.15)

local BossWarnTitle = createText(BossWarningBanner, {
	Text = "WARNING · BOSS CALAMITY",
	Size = UDim2.fromScale(0.94, 0.48),
	Position = UDim2.fromScale(0.03, 0.08),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 20,
	Scaled = true,
	ZIndex = 56,
})
applyEpicSerifStyle(BossWarnTitle, "Gold")

local BossWarningSub = createText(BossWarningBanner, {
	Text = "Incoming Ultimate!",
	Size = UDim2.fromScale(0.94, 0.36),
	Position = UDim2.fromScale(0.03, 0.56),
	Color = THEME.TextMain,
	Font = FONTS.Heading,
	TextSize = 13,
	Scaled = true,
	ZIndex = 56,
})

-- ==================== 2. BOTTOM-LEFT 4-HERO TEAM STRIP (ZIndex = 15) ====================
type SquadCardRefs = {
	Button: TextButton,
	CardStroke: UIStroke,
	Portrait: ImageLabel,
	PortraitStroke: UIStroke,
	LevelChip: TextLabel,
	NameLabel: TextLabel,
	RarityTag: TextLabel,
	ElementBadge: ImageLabel,
	RoleText: TextLabel,
	HPFill: Frame,
	EnergyFill: Frame,
	EnergyStroke: UIStroke,
	ReadyHint: TextLabel,
}

local TeamStrip = Instance.new("Frame")
TeamStrip.Name = "TeamStrip"
TeamStrip.Position = UDim2.fromScale(0.015, 0.77)
TeamStrip.Size = UDim2.fromScale(0.56, 0.21)
TeamStrip.BackgroundTransparency = 1
TeamStrip.BorderSizePixel = 0
TeamStrip.ZIndex = 15
TeamStrip.Parent = Root

local stripLayout = Instance.new("UIListLayout")
stripLayout.FillDirection = Enum.FillDirection.Horizontal
stripLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
stripLayout.VerticalAlignment = Enum.VerticalAlignment.Center
stripLayout.Padding = UDim.new(0.012, 0)
stripLayout.SortOrder = Enum.SortOrder.LayoutOrder
stripLayout.Parent = TeamStrip

local SquadCards: { [number]: SquadCardRefs } = {}

for slot = 1, 4 do
	local cardBtn = Instance.new("TextButton")
	cardBtn.Name = "SquadCard_" .. tostring(slot)
	cardBtn.LayoutOrder = slot
	cardBtn.Size = UDim2.fromScale(0.241, 1)
	cardBtn.BackgroundColor3 = THEME.Glass
	cardBtn.BackgroundTransparency = 0.24
	cardBtn.BorderSizePixel = 0
	cardBtn.Text = ""
	cardBtn.AutoButtonColor = false
	cardBtn.ZIndex = 16
	cardBtn.Parent = TeamStrip
	addCorner(cardBtn, 10)
	local cardStroke = addPixelStroke(cardBtn, THEME.Border, 1.4, 0.45)

	-- Left Square Zoomed Face Portrait Frame
	local portraitBox = Instance.new("Frame")
	portraitBox.Size = UDim2.fromScale(0.39, 0.84)
	portraitBox.Position = UDim2.fromScale(0.035, 0.08)
	portraitBox.BackgroundColor3 = Color3.fromRGB(9, 12, 22)
	portraitBox.BackgroundTransparency = 0.1
	portraitBox.BorderSizePixel = 0
	portraitBox.ClipsDescendants = true
	portraitBox.ZIndex = 17
	portraitBox.Parent = cardBtn
	addCorner(portraitBox, 8)
	local pRatio = Instance.new("UIAspectRatioConstraint")
	pRatio.AspectRatio = 1
	pRatio.DominantAxis = Enum.DominantAxis.Height
	pRatio.Parent = portraitBox
	local portraitStroke = addPixelStroke(portraitBox, THEME.Border, 1.5, 0.25)

	local portraitImg = Instance.new("ImageLabel")
	portraitImg.Name = "FacePortrait"
	portraitImg.Size = UDim2.fromScale(1, 1)
	portraitImg.BackgroundTransparency = 1
	portraitImg.Visible = false
	portraitImg.ZIndex = 18
	portraitImg.Parent = portraitBox

	local levelChip = createText(portraitBox, {
		Text = "",
		Size = UDim2.fromScale(0.92, 0.26),
		Position = UDim2.fromScale(0.04, 0.72),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Right,
		Scaled = true,
		ZIndex = 19,
	})
	levelChip.TextStrokeTransparency = 0.2

	-- Right Details Stack
	local infoBox = Instance.new("Frame")
	infoBox.Size = UDim2.fromScale(0.54, 0.86)
	infoBox.Position = UDim2.fromScale(0.435, 0.07)
	infoBox.BackgroundTransparency = 1
	infoBox.ZIndex = 17
	infoBox.Parent = cardBtn

	-- Line 1: Hero Name + Rarity Tag
	local nameLabel = createText(infoBox, {
		Text = "Empty",
		Size = UDim2.fromScale(0.72, 0.26),
		Position = UDim2.fromScale(0, 0),
		Color = THEME.TextMuted,
		Font = FONTS.Heading,
		TextSize = 12,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 18,
	})

	local rarityTag = createText(infoBox, {
		Text = "",
		Size = UDim2.fromScale(0.28, 0.24),
		Position = UDim2.fromScale(0.72, 0.01),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 11,
		AlignX = Enum.TextXAlignment.Right,
		Scaled = true,
		ZIndex = 18,
	})

	-- Line 2: Element Badge + Class/Role
	local elemBadge = Instance.new("ImageLabel")
	elemBadge.Size = UDim2.fromScale(0.17, 0.24)
	elemBadge.Position = UDim2.fromScale(0, 0.28)
	elemBadge.BackgroundTransparency = 1
	elemBadge.Visible = false
	elemBadge.ZIndex = 18
	elemBadge.Parent = infoBox

	local roleText = createText(infoBox, {
		Text = "Assign in TEAM",
		Size = UDim2.fromScale(0.80, 0.23),
		Position = UDim2.fromScale(0.20, 0.28),
		Color = THEME.TextMuted,
		Font = FONTS.Body,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 18,
	})

	-- Line 3A: HP Bar
	local hpTrack = Instance.new("Frame")
	hpTrack.Size = UDim2.fromScale(1, 0.14)
	hpTrack.Position = UDim2.fromScale(0, 0.56)
	hpTrack.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	hpTrack.BorderSizePixel = 0
	hpTrack.ZIndex = 18
	hpTrack.Parent = infoBox
	addCorner(hpTrack, 99)

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = THEME.HP
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 19
	hpFill.Parent = hpTrack
	addCorner(hpFill, 99)

	-- Line 3B: Glowing Energy Bar + Skill Ready Indicator
	local enTrack = Instance.new("Frame")
	enTrack.Size = UDim2.fromScale(1, 0.24)
	enTrack.Position = UDim2.fromScale(0, 0.75)
	enTrack.BackgroundColor3 = Color3.fromRGB(10, 14, 26)
	enTrack.BorderSizePixel = 0
	enTrack.ZIndex = 18
	enTrack.Parent = infoBox
	addCorner(enTrack, 6)
	local enStroke = addPixelStroke(enTrack, THEME.Cyan, 1, 0.65)

	local enFill = Instance.new("Frame")
	enFill.Size = UDim2.fromScale(0, 1)
	enFill.BackgroundColor3 = THEME.Energy
	enFill.BorderSizePixel = 0
	enFill.ZIndex = 19
	enFill.Parent = enTrack
	addCorner(enFill, 6)

	local readyHint = createText(enTrack, {
		Text = "0%",
		Color = THEME.TextMuted,
		Font = FONTS.Arcade,
		TextSize = 10,
		Scaled = true,
		ZIndex = 20,
	})

	cardBtn.MouseButton1Click:Connect(function()
		playUiSfx("ButtonClick")
		BattleCommand:FireServer({ Command = "CastUltimate", SlotIndex = slot })
	end)

	SquadCards[slot] = {
		Button = cardBtn,
		CardStroke = cardStroke,
		Portrait = portraitImg,
		PortraitStroke = portraitStroke,
		LevelChip = levelChip,
		NameLabel = nameLabel,
		RarityTag = rarityTag,
		ElementBadge = elemBadge,
		RoleText = roleText,
		HPFill = hpFill,
		EnergyFill = enFill,
		EnergyStroke = enStroke,
		ReadyHint = readyHint,
	}
end

-- ==================== 3. BOTTOM-RIGHT ANCHOR: MENU & SETTINGS (ZIndex = 20) ====================
local CornerActions = Instance.new("Frame")
CornerActions.Name = "CornerActions"
CornerActions.Position = UDim2.fromScale(0.76, 0.87)
CornerActions.Size = UDim2.fromScale(0.225, 0.105)
CornerActions.BackgroundTransparency = 1
CornerActions.BorderSizePixel = 0
CornerActions.ZIndex = 20
CornerActions.Parent = Root

local cornerLayout = Instance.new("UIListLayout")
cornerLayout.FillDirection = Enum.FillDirection.Horizontal
cornerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
cornerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
cornerLayout.Padding = UDim.new(0.03, 0)
cornerLayout.Parent = CornerActions

local MenuBtn = Instance.new("TextButton")
MenuBtn.Name = "MenuBtn"
MenuBtn.LayoutOrder = 1
MenuBtn.Size = UDim2.fromScale(0.62, 1)
MenuBtn.BackgroundColor3 = THEME.Drawer
MenuBtn.BackgroundTransparency = 0.16
MenuBtn.BorderSizePixel = 0
MenuBtn.Text = ""
MenuBtn.AutoButtonColor = false
MenuBtn.ZIndex = 21
MenuBtn.Parent = CornerActions
addCorner(MenuBtn, 12)
local MenuBtnStroke = addPixelStroke(MenuBtn, THEME.CyanGlow, 1.8, 0.18)

local menuGrad = Instance.new("UIGradient")
menuGrad.Rotation = 135
menuGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(28, 42, 74)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 18, 34)),
})
menuGrad.Parent = MenuBtn

local MenuBtnLabel = createText(MenuBtn, {
	Text = "MENU",
	Size = UDim2.fromScale(0.86, 0.62),
	Position = UDim2.fromScale(0.07, 0.19),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 18,
	Scaled = true,
	ZIndex = 22,
})
applyEpicSerifStyle(MenuBtnLabel, "Gold")

local MenuNotifDot = Instance.new("Frame")
MenuNotifDot.Size = UDim2.fromOffset(10, 10)
MenuNotifDot.Position = UDim2.new(1, -14, 0, 6)
MenuNotifDot.BackgroundColor3 = THEME.Danger
MenuNotifDot.BorderSizePixel = 0
MenuNotifDot.Visible = false
MenuNotifDot.ZIndex = 23
MenuNotifDot.Parent = MenuBtn
addCorner(MenuNotifDot, 99)

local SettingsBtn = Instance.new("TextButton")
SettingsBtn.Name = "SettingsBtn"
SettingsBtn.LayoutOrder = 2
SettingsBtn.Size = UDim2.fromScale(0.35, 1)
SettingsBtn.BackgroundColor3 = THEME.Glass
SettingsBtn.BackgroundTransparency = 0.22
SettingsBtn.BorderSizePixel = 0
SettingsBtn.Text = ""
SettingsBtn.AutoButtonColor = false
SettingsBtn.ZIndex = 21
SettingsBtn.Parent = CornerActions
addCorner(SettingsBtn, 12)
addPixelStroke(SettingsBtn, THEME.Border, 1.2, 0.45)

local SettingsIcon = Instance.new("ImageLabel")
SettingsIcon.AnchorPoint = Vector2.new(0.5, 0)
SettingsIcon.Position = UDim2.fromScale(0.5, 0.14)
SettingsIcon.Size = UDim2.fromScale(0.46, 0.44)
SettingsIcon.ZIndex = 22
applyAtlasRect(SettingsIcon, "IconGear", false)
SettingsIcon.Parent = SettingsBtn

createText(SettingsBtn, {
	Text = "SETTINGS",
	Size = UDim2.fromScale(0.92, 0.28),
	Position = UDim2.fromScale(0.04, 0.65),
	Color = THEME.TextMuted,
	Font = FONTS.Heading,
	TextSize = 9,
	Scaled = true,
	ZIndex = 22,
})

-- ==================== 4. 40% RIGHT-SIDE TACTICAL BENTO-GRID DRAWER (ZIndex = 25) ====================
local DRAWER_OPEN_POS = UDim2.fromScale(0.585, 0.11)
local DRAWER_CLOSED_POS = UDim2.fromScale(1.04, 0.11)

local BentoDrawer = Instance.new("Frame")
BentoDrawer.Name = "BentoDrawer"
BentoDrawer.Position = DRAWER_CLOSED_POS
BentoDrawer.Size = UDim2.fromScale(0.40, 0.74)
BentoDrawer.BackgroundColor3 = THEME.Drawer
BentoDrawer.BackgroundTransparency = 0.18
BentoDrawer.BorderSizePixel = 0
BentoDrawer.Visible = false
BentoDrawer.ZIndex = 25
BentoDrawer.Parent = Root
addCorner(BentoDrawer, 14)
addPixelStroke(BentoDrawer, THEME.Cyan, 1.5, 0.38)

local DrawerHeaderBar = Instance.new("Frame")
DrawerHeaderBar.Size = UDim2.fromScale(0.94, 0.085)
DrawerHeaderBar.Position = UDim2.fromScale(0.03, 0.02)
DrawerHeaderBar.BackgroundTransparency = 1
DrawerHeaderBar.ZIndex = 26
DrawerHeaderBar.Parent = BentoDrawer

local DrawerTitle = createText(DrawerHeaderBar, {
	Text = "TACTICAL COMMAND",
	Size = UDim2.fromScale(0.82, 0.90),
	Position = UDim2.fromScale(0, 0.05),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 19,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 27,
})
applyEpicSerifStyle(DrawerTitle, "Gold")

local DrawerCloseBtn = createGlassButton(DrawerHeaderBar, {
	Text = "X",
	Size = UDim2.fromScale(0.13, 0.84),
	Position = UDim2.fromScale(0.87, 0.08),
	Color = Color3.fromRGB(48, 22, 34),
	BorderColor = THEME.Danger,
	TextColor = THEME.TextMain,
	TextSize = 13,
	ZIndex = 27,
})

local BentoBody = Instance.new("Frame")
BentoBody.Size = UDim2.fromScale(0.94, 0.865)
BentoBody.Position = UDim2.fromScale(0.03, 0.115)
BentoBody.BackgroundTransparency = 1
BentoBody.ZIndex = 26
BentoBody.Parent = BentoDrawer

-- Tier 1 (38% H, full width): SUMMON Featured Tile
local TileSummon = Instance.new("TextButton")
TileSummon.Name = "TileSummon"
TileSummon.Position = UDim2.fromScale(0, 0)
TileSummon.Size = UDim2.fromScale(1, 0.375)
TileSummon.BackgroundColor3 = Color3.fromRGB(20, 26, 48)
TileSummon.BackgroundTransparency = 0.16
TileSummon.BorderSizePixel = 0
TileSummon.Text = ""
TileSummon.AutoButtonColor = false
TileSummon.ZIndex = 27
TileSummon.Parent = BentoBody
addCorner(TileSummon, 12)
addPixelStroke(TileSummon, THEME.Gold, 1.6, 0.25)

local summonTileGrad = Instance.new("UIGradient")
summonTileGrad.Rotation = 120
summonTileGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 30, 74)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 22, 42)),
})
summonTileGrad.Parent = TileSummon

local SummonPortalSprite = Instance.new("ImageLabel")
SummonPortalSprite.Name = "SummonPortalSprite"
SummonPortalSprite.Position = UDim2.fromScale(0.03, 0.04)
SummonPortalSprite.Size = UDim2.fromScale(0.36, 0.92)
SummonPortalSprite.ZIndex = 28
applyAtlasRect(SummonPortalSprite, "CosmicSummonBtn", false)
SummonPortalSprite.Parent = TileSummon

local TileSummonTitle = createText(TileSummon, {
	Text = "SUMMON",
	Size = UDim2.fromScale(0.56, 0.32),
	Position = UDim2.fromScale(0.41, 0.14),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 24,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})
applyEpicSerifStyle(TileSummonTitle, "Gold")

local TileSummonSub = createText(TileSummon, {
	Text = "Eclipse Hero Altar · UR Pity 0/80",
	Size = UDim2.fromScale(0.56, 0.20),
	Position = UDim2.fromScale(0.41, 0.47),
	Color = THEME.TextMuted,
	Font = FONTS.Body,
	TextSize = 11,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})

local TileSummonBadge = Instance.new("Frame")
TileSummonBadge.Position = UDim2.fromScale(0.41, 0.70)
TileSummonBadge.Size = UDim2.fromScale(0.48, 0.22)
TileSummonBadge.BackgroundColor3 = Color3.fromRGB(58, 34, 96)
TileSummonBadge.BackgroundTransparency = 0.15
TileSummonBadge.BorderSizePixel = 0
TileSummonBadge.ZIndex = 28
TileSummonBadge.Parent = TileSummon
addCorner(TileSummonBadge, 8)
addPixelStroke(TileSummonBadge, THEME.Gold, 1, 0.35)

local TileSummonBadgeText = createText(TileSummonBadge, {
	Text = "TICKETS: 0",
	Color = THEME.GoldBright,
	Font = FONTS.Arcade,
	TextSize = 12,
	Scaled = true,
	ZIndex = 29,
})

-- Tier 2 (34% H, 2 equal columns): MODES & TEAM
local TileModes = Instance.new("TextButton")
TileModes.Name = "TileModes"
TileModes.Position = UDim2.fromScale(0, 0.40)
TileModes.Size = UDim2.fromScale(0.488, 0.335)
TileModes.BackgroundColor3 = Color3.fromRGB(18, 26, 46)
TileModes.BackgroundTransparency = 0.18
TileModes.BorderSizePixel = 0
TileModes.Text = ""
TileModes.AutoButtonColor = false
TileModes.ZIndex = 27
TileModes.Parent = BentoBody
addCorner(TileModes, 12)
addPixelStroke(TileModes, THEME.Cyan, 1.3, 0.4)

local TileModesTitle = createText(TileModes, {
	Text = "MODES",
	Size = UDim2.fromScale(0.86, 0.32),
	Position = UDim2.fromScale(0.07, 0.12),
	Color = THEME.CyanGlow,
	Font = FONTS.EpicSerif,
	TextSize = 20,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})
applyEpicSerifStyle(TileModesTitle, "Cyan")

local TileModesProgress = createText(TileModes, {
	Text = "Wave 1 · Expedition",
	Size = UDim2.fromScale(0.86, 0.26),
	Position = UDim2.fromScale(0.07, 0.46),
	Color = THEME.TextMain,
	Font = FONTS.Heading,
	TextSize = 12,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})

createText(TileModes, {
	Text = "Campaign · Elemental Raids",
	Size = UDim2.fromScale(0.86, 0.20),
	Position = UDim2.fromScale(0.07, 0.72),
	Color = THEME.TextMuted,
	Font = FONTS.Body,
	TextSize = 10,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})

local TileTeam = Instance.new("TextButton")
TileTeam.Name = "TileTeam"
TileTeam.Position = UDim2.fromScale(0.512, 0.40)
TileTeam.Size = UDim2.fromScale(0.488, 0.335)
TileTeam.BackgroundColor3 = Color3.fromRGB(22, 24, 46)
TileTeam.BackgroundTransparency = 0.18
TileTeam.BorderSizePixel = 0
TileTeam.Text = ""
TileTeam.AutoButtonColor = false
TileTeam.ZIndex = 27
TileTeam.Parent = BentoBody
addCorner(TileTeam, 12)
addPixelStroke(TileTeam, THEME.Gold, 1.3, 0.4)

local TileTeamTitle = createText(TileTeam, {
	Text = "TEAM",
	Size = UDim2.fromScale(0.86, 0.32),
	Position = UDim2.fromScale(0.07, 0.12),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 20,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})
applyEpicSerifStyle(TileTeamTitle, "Gold")

local TileTeamCp = createText(TileTeam, {
	Text = "CP 0",
	Size = UDim2.fromScale(0.86, 0.28),
	Position = UDim2.fromScale(0.07, 0.45),
	Color = THEME.GoldBright,
	Font = FONTS.Arcade,
	TextSize = 15,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})

local TileTeamSub = createText(TileTeam, {
	Text = "0 / 4 Heroes Deployed",
	Size = UDim2.fromScale(0.86, 0.20),
	Position = UDim2.fromScale(0.07, 0.73),
	Color = THEME.TextMuted,
	Font = FONTS.Body,
	TextSize = 10,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 28,
})

-- Tier 3 (24% H, 3 equal columns): UNITS, BAG, GEAR
local function createTier3Tile(name: string, xScale: number, title: string, sub: string, borderCol: Color3): (TextButton, TextLabel, TextLabel)
	local tile = Instance.new("TextButton")
	tile.Name = name
	tile.Position = UDim2.fromScale(xScale, 0.76)
	tile.Size = UDim2.fromScale(0.317, 0.24)
	tile.BackgroundColor3 = THEME.Surface2
	tile.BackgroundTransparency = 0.22
	tile.BorderSizePixel = 0
	tile.Text = ""
	tile.AutoButtonColor = false
	tile.ZIndex = 27
	tile.Parent = BentoBody
	addCorner(tile, 10)
	addPixelStroke(tile, borderCol, 1.2, 0.45)

	createText(tile, {
		Text = title,
		Size = UDim2.fromScale(0.86, 0.42),
		Position = UDim2.fromScale(0.07, 0.14),
		Color = THEME.TextMain,
		Font = FONTS.Heading,
		TextSize = 14,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 28,
	})

	local subLbl = createText(tile, {
		Text = sub,
		Size = UDim2.fromScale(0.86, 0.30),
		Position = UDim2.fromScale(0.07, 0.58),
		Color = THEME.TextMuted,
		Font = FONTS.Body,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 28,
	})

	local badge = createText(tile, {
		Text = "",
		Size = UDim2.fromOffset(22, 18),
		Position = UDim2.new(1, -26, 0, 5),
		Color = Color3.fromRGB(255, 255, 255),
		Font = FONTS.Arcade,
		TextSize = 10,
		Scaled = true,
		ZIndex = 29,
	})
	badge.BackgroundColor3 = THEME.Danger
	badge.BackgroundTransparency = 0
	badge.Visible = false
	addCorner(badge, 99)

	return tile, subLbl, badge
end

local TileUnits, TileUnitsSub, UnitsBadge = createTier3Tile("TileUnits", 0, "UNITS", "Stars & Traits", Color3.fromRGB(168, 85, 247))
local TileBag, TileBagSub, BagBadge = createTier3Tile("TileBag", 0.341, "BAG", "Inventory", THEME.Gold)
local TileGear, TileGearSub, GearBadge = createTier3Tile("TileGear", 0.683, "GEAR", "Weapons & Relics", THEME.Cyan)
GearBadge.Visible = false

-- ==================== 5. SUB-MODAL OVERLAY SYSTEM (ZIndex = 35) ====================
local OverlayModal = Instance.new("Frame")
OverlayModal.Name = "OverlayModal"
OverlayModal.Size = UDim2.fromScale(1, 1)
OverlayModal.BackgroundColor3 = Color3.fromRGB(5, 7, 14)
OverlayModal.BackgroundTransparency = 0.42
OverlayModal.BorderSizePixel = 0
OverlayModal.Visible = false
OverlayModal.ZIndex = 35
OverlayModal.Parent = Root

local ModalCard = Instance.new("Frame")
ModalCard.Name = "ModalCard"
ModalCard.AnchorPoint = Vector2.new(0.5, 0.5)
ModalCard.Position = UDim2.fromScale(0.5, 0.5)
ModalCard.Size = UDim2.fromScale(0.84, 0.84)
ModalCard.BackgroundColor3 = THEME.Drawer
ModalCard.BackgroundTransparency = 0.06
ModalCard.BorderSizePixel = 0
ModalCard.ZIndex = 36
ModalCard.Parent = OverlayModal
addCorner(ModalCard, 14)
addPixelStroke(ModalCard, THEME.Gold, 1.8, 0.3)

local ModalFrameOrnament = Instance.new("ImageLabel")
ModalFrameOrnament.Size = UDim2.fromScale(1, 1)
ModalFrameOrnament.ImageTransparency = 0.72
ModalFrameOrnament.ZIndex = 36
applyAtlasRect(ModalFrameOrnament, "MainModalFrame", true)
ModalFrameOrnament.Parent = ModalCard

local ModalHeaderBar = Instance.new("Frame")
ModalHeaderBar.Size = UDim2.fromScale(0.95, 0.105)
ModalHeaderBar.Position = UDim2.fromScale(0.025, 0.02)
ModalHeaderBar.BackgroundTransparency = 1
ModalHeaderBar.ZIndex = 38
ModalHeaderBar.Parent = ModalCard

local ModalHeader = createText(ModalHeaderBar, {
	Text = "COMMAND CENTER",
	Size = UDim2.fromScale(0.86, 0.90),
	Position = UDim2.fromScale(0, 0.05),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 22,
	AlignX = Enum.TextXAlignment.Left,
	Scaled = true,
	ZIndex = 39,
})
applyEpicSerifStyle(ModalHeader, "Gold")

local ModalCloseBtn = createGlassButton(ModalHeaderBar, {
	Text = "CLOSE",
	Size = UDim2.fromScale(0.11, 0.82),
	Position = UDim2.fromScale(0.89, 0.09),
	Color = Color3.fromRGB(56, 20, 32),
	BorderColor = THEME.Danger,
	TextColor = THEME.TextMain,
	TextSize = 12,
	ZIndex = 39,
})

local ModalBody = Instance.new("Frame")
ModalBody.Name = "ModalBody"
ModalBody.Size = UDim2.fromScale(0.95, 0.835)
ModalBody.Position = UDim2.fromScale(0.025, 0.14)
ModalBody.BackgroundTransparency = 1
ModalBody.ClipsDescendants = true
ModalBody.ZIndex = 38
ModalBody.Parent = ModalCard

-- ==================== BOSS VICTORY OVERLAY (ZIndex = 60) ====================
local BossVictoryOverlay = Instance.new("Frame")
BossVictoryOverlay.Name = "BossVictoryOverlay"
BossVictoryOverlay.Size = UDim2.fromScale(1, 1)
BossVictoryOverlay.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
BossVictoryOverlay.BackgroundTransparency = 0.35
BossVictoryOverlay.BorderSizePixel = 0
BossVictoryOverlay.Visible = false
BossVictoryOverlay.ZIndex = 60
BossVictoryOverlay.Parent = Root

local BossVictoryCard = Instance.new("Frame")
BossVictoryCard.AnchorPoint = Vector2.new(0.5, 0.5)
BossVictoryCard.Position = UDim2.fromScale(0.5, 0.5)
BossVictoryCard.Size = UDim2.fromScale(0.46, 0.62)
BossVictoryCard.BackgroundColor3 = THEME.Drawer
BossVictoryCard.BackgroundTransparency = 0.08
BossVictoryCard.BorderSizePixel = 0
BossVictoryCard.ZIndex = 61
BossVictoryCard.Parent = BossVictoryOverlay
addCorner(BossVictoryCard, 14)
addPixelStroke(BossVictoryCard, THEME.Gold, 2, 0.2)

local VicFrameArt = Instance.new("ImageLabel")
VicFrameArt.Size = UDim2.fromScale(1, 1)
VicFrameArt.ImageTransparency = 0.68
VicFrameArt.ZIndex = 61
applyAtlasRect(VicFrameArt, "VictoryModalFrame", true)
VicFrameArt.Parent = BossVictoryCard

local VicTitle = createText(BossVictoryCard, {
	Text = "VICTORY",
	Size = UDim2.fromScale(0.9, 0.16),
	Position = UDim2.fromScale(0.05, 0.05),
	Color = THEME.GoldBright,
	Font = FONTS.EpicSerif,
	TextSize = 30,
	Scaled = true,
	ZIndex = 62,
})
applyEpicSerifStyle(VicTitle, "Gold")

local BossVictorySub = createText(BossVictoryCard, {
	Text = "Elemental Raid Cleared",
	Size = UDim2.fromScale(0.9, 0.09),
	Position = UDim2.fromScale(0.05, 0.21),
	Color = THEME.CyanGlow,
	Font = FONTS.Heading,
	TextSize = 14,
	Scaled = true,
	ZIndex = 62,
})

local BossVictoryLootText = createText(BossVictoryCard, {
	Text = "",
	Size = UDim2.fromScale(0.88, 0.36),
	Position = UDim2.fromScale(0.06, 0.33),
	Color = THEME.TextMain,
	Font = FONTS.Body,
	TextSize = 14,
	Wrap = true,
	Scaled = true,
	ZIndex = 62,
})

local NextWaveBtn = createSpriteButton(BossVictoryCard, {
	Text = "Next Wave",
	Style = "Confirm",
	Size = UDim2.fromScale(0.42, 0.16),
	Position = UDim2.fromScale(0.06, 0.76),
	ZIndex = 63,
	TextSize = 13,
})
local NextWaveBtnLabel = NextWaveBtn:FindFirstChild("BtnLabel") :: TextLabel

local RepeatWaveBtn = createSpriteButton(BossVictoryCard, {
	Text = "Repeat Wave",
	Style = "Cancel",
	Size = UDim2.fromScale(0.42, 0.16),
	Position = UDim2.fromScale(0.52, 0.76),
	ZIndex = 63,
	TextSize = 13,
})
local RepeatWaveBtnLabel = RepeatWaveBtn:FindFirstChild("BtnLabel") :: TextLabel

-- ==================== GACHA REVEAL OVERLAY (ZIndex = 90) ====================
local GachaCutsceneOverlay = Instance.new("Frame")
GachaCutsceneOverlay.Name = "GachaCutsceneOverlay"
GachaCutsceneOverlay.Size = UDim2.fromScale(1, 1)
GachaCutsceneOverlay.BackgroundColor3 = Color3.fromRGB(5, 7, 14)
GachaCutsceneOverlay.BackgroundTransparency = 0.06
GachaCutsceneOverlay.BorderSizePixel = 0
GachaCutsceneOverlay.Visible = false
GachaCutsceneOverlay.ZIndex = 90
GachaCutsceneOverlay.Parent = Root

local CutsceneVfxLayer = Instance.new("Frame")
CutsceneVfxLayer.Size = UDim2.fromScale(1, 1)
CutsceneVfxLayer.BackgroundTransparency = 1
CutsceneVfxLayer.ZIndex = 91
CutsceneVfxLayer.Parent = GachaCutsceneOverlay

local GachaResultsHolder = Instance.new("Frame")
GachaResultsHolder.AnchorPoint = Vector2.new(0.5, 0.5)
GachaResultsHolder.Position = UDim2.fromScale(0.5, 0.47)
GachaResultsHolder.Size = UDim2.fromScale(0.86, 0.68)
GachaResultsHolder.BackgroundTransparency = 1
GachaResultsHolder.ZIndex = 95
GachaResultsHolder.Parent = GachaCutsceneOverlay

local GachaCloseBtn = createSpriteButton(GachaCutsceneOverlay, {
	Text = "Confirm",
	Style = "Confirm",
	Size = UDim2.fromScale(0.22, 0.095),
	Position = UDim2.fromScale(0.39, 0.85),
	ZIndex = 97,
	TextSize = 15,
	OnClick = function()
		GachaCutsceneOverlay.Visible = false
	end,
})
GachaCloseBtn.Visible = false

-- ==================== FLOATING TOAST NOTIFICATION (ZIndex = 98) ====================
local ToastFrame = Instance.new("Frame")
ToastFrame.AnchorPoint = Vector2.new(0.5, 0)
ToastFrame.Position = UDim2.fromScale(0.5, 0.17)
ToastFrame.Size = UDim2.fromScale(0.42, 0.062)
ToastFrame.BackgroundColor3 = THEME.Drawer
ToastFrame.BackgroundTransparency = 0.12
ToastFrame.BorderSizePixel = 0
ToastFrame.Visible = false
ToastFrame.ZIndex = 98
ToastFrame.Parent = Root
addCorner(ToastFrame, 10)
addPixelStroke(ToastFrame, THEME.Gold, 1.4, 0.25)

local ToastLabel = createText(ToastFrame, {
	Text = "",
	Size = UDim2.fromScale(0.94, 0.84),
	Position = UDim2.fromScale(0.03, 0.08),
	Color = THEME.GoldBright,
	Font = FONTS.Heading,
	TextSize = 14,
	Scaled = true,
	ZIndex = 99,
})

local toastSerial = 0
local function showToast(msg: string)
	local text = localizeServerMessage(msg)
	if text == "" then return end
	toastSerial += 1
	local mySerial = toastSerial
	ToastLabel.Text = text
	ToastFrame.Visible = true
	playModalPopIn(ToastFrame)
	task.delay(2.4, function()
		if toastSerial == mySerial then
			ToastFrame.Visible = false
		end
	end)
end

-- ==================== CLIENT STATE ====================
local CurrentProfile: any = nil
local ActiveModal: string = "None" -- "None" | "Summon" | "Modes" | "Heroes" | "Bag" | "Settings"
local HeroSubTab: string = "Roster" -- "Roster" | "Gear" | "Traits" | "Stars"
local BagSlotFilter: string = "All"
local SelectedGearHeroId: string? = nil
local SelectedBanner: string = "Limited"
local SelectedRaidWave: number = 1
local LastVictoryElement: string = "Fire"
local LastVictoryWave: number = 1
local CurrentWaveNum: number = 1
local CurrentModeLabel: string = "Expedition"
local IsDrawerOpen: boolean = false
local IsPausedState: boolean = false
local CurrentSpeedState: number = 1
local IsAutoState: boolean = true
local IsMutedState: boolean = false

-- ==================== DRAWER SPRING ANIMATION (NEVER PAUSES COMBAT) ====================
local drawerTween: Tween? = nil
local function setDrawerOpen(open: boolean)
	if IsDrawerOpen == open then return end
	IsDrawerOpen = open
	if drawerTween then
		drawerTween:Cancel()
	end
	if open then
		BentoDrawer.Visible = true
		BentoDrawer.Position = DRAWER_CLOSED_POS
		MenuBtnStroke.Color = THEME.GoldBright
		drawerTween = TweenService:Create(
			BentoDrawer,
			TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = DRAWER_OPEN_POS }
		)
		drawerTween:Play()
	else
		MenuBtnStroke.Color = THEME.CyanGlow
		drawerTween = TweenService:Create(
			BentoDrawer,
			TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = DRAWER_CLOSED_POS }
		)
		drawerTween:Play()
		local currentRef = drawerTween
		currentRef.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not IsDrawerOpen then
				BentoDrawer.Visible = false
			end
		end)
	end
end

-- ==================== HELPER RENDERERS FOR SUB-MODALS ====================
local function createGearIconBox(parent: Instance, size: UDim2, pos: UDim2, borderColor: Color3, offset: Vector2?, rectSize: Vector2?, z: number): Frame
	local box = Instance.new("Frame")
	box.Size = size
	box.Position = pos
	box.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	box.BorderSizePixel = 0
	box.ZIndex = z
	box.Parent = parent
	addCorner(box, 8)
	addPixelStroke(box, borderColor, 1.5, 0.2)

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(1, -6, 1, -6)
	img.Position = UDim2.fromOffset(3, 3)
	img.BackgroundTransparency = 1
	img.Image = GearConfig.ItemSheetId or "rbxassetid://124664729841069"
	img.ImageRectOffset = offset or Vector2.zero
	img.ImageRectSize = rectSize or Vector2.zero
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ZIndex = z + 1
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

local function showGachaCutscene(results: { any })
	if not results or #results == 0 then return end
	for _, c in ipairs(CutsceneVfxLayer:GetChildren()) do c:Destroy() end
	for _, c in ipairs(GachaResultsHolder:GetChildren()) do c:Destroy() end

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
	local rarityColor = HeroConfig.RarityInfo[rarity].Color
	local isUR = rarity == "UR"

	GachaCutsceneOverlay.Visible = true
	GachaCloseBtn.Visible = false
	playUiSfx("SummonChime")

	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(70, 70)
	ring.BackgroundColor3 = rarityColor
	ring.BackgroundTransparency = 0.78
	ring.ZIndex = 92
	ring.Parent = CutsceneVfxLayer
	addCorner(ring, 999)
	addPixelStroke(ring, rarityColor, 4, 0.1)

	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(isUR and 420 or 300, isUR and 420 or 300),
		BackgroundTransparency = 1,
	}):Play()

	if isNumericAssetId(VFX_SHEET_ID) then
		local vfx = Instance.new("ImageLabel")
		vfx.Size = UDim2.fromScale(1, 1)
		vfx.BackgroundTransparency = 1
		vfx.Image = VFX_SHEET_ID
		vfx.ImageTransparency = 0.55
		vfx.ScaleType = Enum.ScaleType.Crop
		vfx.ZIndex = 92
		vfx.Parent = CutsceneVfxLayer
		TweenService:Create(vfx, TweenInfo.new(0.65), { ImageTransparency = 1 }):Play()
	end

	task.delay(0.35, function()
		if not GachaCutsceneOverlay.Visible then return end
		local grid = Instance.new("UIGridLayout")
		local isMulti = #results > 1
		grid.CellSize = isMulti and UDim2.fromScale(0.184, 0.45) or UDim2.fromScale(0.32, 0.80)
		grid.CellPadding = UDim2.fromScale(0.018, 0.04)
		grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
		grid.VerticalAlignment = Enum.VerticalAlignment.Center
		grid.Parent = GachaResultsHolder

		for _, item in ipairs(results) do
			local def = HeroConfig.GetHero(item.HeroId)
			local rCol = (HeroConfig.RarityInfo[item.Rarity] and HeroConfig.RarityInfo[item.Rarity].Color) or THEME.Gold
			local card = Instance.new("Frame")
			card.BackgroundColor3 = THEME.Drawer
			card.BackgroundTransparency = 0.08
			card.BorderSizePixel = 0
			card.ZIndex = 96
			card.Parent = GachaResultsHolder
			addCorner(card, 10)
			addPixelStroke(card, rCol, 2, 0.15)

			local port = Instance.new("ImageLabel")
			port.Size = UDim2.fromScale(0.84, 0.56)
			port.Position = UDim2.fromScale(0.08, 0.08)
			port.ZIndex = 97
			applyHeroPortrait(port, item.HeroId, SpriteConfig.Columns.IDLE)
			port.Parent = card

			createText(card, {
				Text = "[" .. tostring(item.Rarity) .. "] " .. getHeroNameEn(item.HeroId, def and def.NameThai),
				Size = UDim2.fromScale(0.92, 0.18),
				Position = UDim2.fromScale(0.04, 0.66),
				Color = rCol,
				Font = FONTS.Heading,
				TextSize = 12,
				Scaled = true,
				ZIndex = 97,
			})

			local statusStr = item.AutoSalvaged and ("Salvaged +" .. tostring(item.StarFragmentsGained or 0) .. " Frags")
				or (item.IsNew and "NEW HERO!" or "Duplicate Copy")
			createText(card, {
				Text = statusStr,
				Size = UDim2.fromScale(0.92, 0.12),
				Position = UDim2.fromScale(0.04, 0.85),
				Color = item.IsNew and THEME.GoldBright or THEME.TextMuted,
				Font = FONTS.Body,
				TextSize = 10,
				Scaled = true,
				ZIndex = 97,
			})
		end
		GachaCloseBtn.Visible = true
	end)
end

-- ==================== MODAL RENDERING ====================
local renderModal: () -> ()

local function openModal(tabName: string, subTab: string?)
	ActiveModal = tabName
	if subTab then HeroSubTab = subTab end
	setDrawerOpen(false)
	renderModal()
end

local function closeModal()
	ActiveModal = "None"
	OverlayModal.Visible = false
end

local function clearModalBody()
	for _, child in ipairs(ModalBody:GetChildren()) do
		child:Destroy()
	end
end

local function createModalScroll(parent: Instance, size: UDim2, pos: UDim2): ScrollingFrame
	local sf = Instance.new("ScrollingFrame")
	sf.Size = size
	sf.Position = pos
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ScrollBarThickness = 5
	sf.ScrollBarImageColor3 = THEME.Gold
	sf.CanvasSize = UDim2.fromOffset(0, 0)
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.ZIndex = 39
	sf.Parent = parent
	return sf
end

local function renderHeroesModal()
	ModalHeader.Text = "HEROES & TACTICAL SQUAD"
	applyEpicSerifStyle(ModalHeader, "Gold")

	-- Sub-tab Bar
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.fromScale(1, 0.095)
	tabBar.BackgroundTransparency = 1
	tabBar.ZIndex = 40
	tabBar.Parent = ModalBody
	local tbl = Instance.new("UIListLayout")
	tbl.FillDirection = Enum.FillDirection.Horizontal
	tbl.Padding = UDim.new(0.014, 0)
	tbl.Parent = tabBar

	local tabs = {
		{ Id = "Roster", Label = "TEAM ROSTER" },
		{ Id = "Gear", Label = "GEAR LOADOUT" },
		{ Id = "Traits", Label = "TRAITS" },
		{ Id = "Stars", Label = "UNITS & STARS" },
	}
	for _, t in ipairs(tabs) do
		local active = (HeroSubTab == t.Id)
		createGlassButton(tabBar, {
			Text = t.Label,
			Size = UDim2.fromScale(0.185, 0.88),
			Color = active and Color3.fromRGB(48, 38, 86) or THEME.Glass,
			BorderColor = active and THEME.GoldBright or THEME.Border,
			TextColor = active and THEME.GoldBright or THEME.TextMuted,
			TextSize = 12,
			ZIndex = 41,
			OnClick = function()
				HeroSubTab = t.Id
				renderModal()
			end,
		})
	end

	createSpriteButton(tabBar, {
		Text = "Auto Best Squad",
		Style = "Confirm",
		Size = UDim2.fromScale(0.21, 0.92),
		ZIndex = 41,
		TextSize = 12,
		OnClick = function()
			local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestTeam")
			if res and res.Message then showToast(res.Message) end
		end,
	})

	local content = Instance.new("Frame")
	content.Size = UDim2.fromScale(1, 0.88)
	content.Position = UDim2.fromScale(0, 0.115)
	content.BackgroundTransparency = 1
	content.ZIndex = 40
	content.Parent = ModalBody

	local equippedSet: { [string]: boolean } = {}
	for _, hid in ipairs(CurrentProfile.EquippedSquad or {}) do
		equippedSet[hid] = true
	end

	local heroIds = {}
	for hid in pairs(CurrentProfile.OwnedHeroes or {}) do
		table.insert(heroIds, hid)
	end
	table.sort(heroIds, function(a, b)
		local ea, eb = equippedSet[a] and 1 or 0, equippedSet[b] and 1 or 0
		if ea ~= eb then return ea > eb end
		local da, db = HeroConfig.GetHero(a), HeroConfig.GetHero(b)
		local ra = da and (HeroConfig.RarityOrder[da.Rarity] or 1) or 1
		local rb = db and (HeroConfig.RarityOrder[db.Rarity] or 1) or 1
		if ra ~= rb then return ra > rb end
		return a < b
	end)

	if HeroSubTab == "Roster" then
		local scroll = createModalScroll(content, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 8)
		list.Parent = scroll

		for _, heroId in ipairs(heroIds) do
			local owned = CurrentProfile.OwnedHeroes[heroId]
			local def = HeroConfig.GetHero(heroId)
			if owned and def then
				local stats = TeamOptimizer.CalculateHeroStats(owned, CurrentProfile.GearInventory or {})
				local rCol = HeroConfig.RarityInfo[def.Rarity].Color
				local cap = owned.LevelCap or 20
				local btReq = HeroConfig.GetBreakthroughRequirement(cap, def.Element)
				local lvCost = HeroConfig.GetHeroLevelUpGoldCost(owned.Level)
				local isEq = equippedSet[heroId] == true

				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -10, 0, 86)
				row.BackgroundColor3 = THEME.Glass
				row.BackgroundTransparency = 0.16
				row.BorderSizePixel = 0
				row.ZIndex = 41
				row.Parent = scroll
				addCorner(row, 10)
				addPixelStroke(row, isEq and THEME.GoldBright or rCol, isEq and 1.8 or 1.2, 0.3)

				local pBox = Instance.new("Frame")
				pBox.Size = UDim2.fromOffset(68, 68)
				pBox.Position = UDim2.fromOffset(9, 9)
				pBox.BackgroundColor3 = Color3.fromRGB(9, 12, 22)
				pBox.BorderSizePixel = 0
				pBox.ZIndex = 42
				pBox.Parent = row
				addCorner(pBox, 8)
				addPixelStroke(pBox, rCol, 1.5, 0.2)

				local pImg = Instance.new("ImageLabel")
				pImg.Size = UDim2.fromScale(1, 1)
				pImg.ZIndex = 43
				applyHeroPortrait(pImg, heroId, SpriteConfig.Columns.IDLE)
				pImg.Parent = pBox

				createText(row, {
					Text = string.format("[%s] %s  ·  ★%d  ·  Lv.%d/%d%s", def.Rarity, getHeroNameEn(heroId, def.NameThai), owned.Stars or 1, owned.Level or 1, cap, isEq and "  [IN SQUAD]" or ""),
					Size = UDim2.new(0.56, -80, 0, 26),
					Position = UDim2.fromOffset(88, 8),
					Color = rCol,
					Font = FONTS.Heading,
					TextSize = 14,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})

				createText(row, {
					Text = string.format("CP %s  ·  HP %s  ·  ATK %s  ·  DEF %s", formatNumber(stats.CombatPower), formatNumber(stats.MaxHP), formatNumber(stats.ATK), formatNumber(stats.DEF)),
					Size = UDim2.new(0.56, -80, 0, 22),
					Position = UDim2.fromOffset(88, 35),
					Color = THEME.TextMain,
					Font = FONTS.Arcade,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})

				local setStatus = GearConfig.GetHeroSetStatus(heroId, CurrentProfile.GearInventory or {}) or { ActiveSet = nil }
				local setInfo = setStatus.ActiveSet and GEAR_SET_EN[setStatus.ActiveSet]
				createText(row, {
					Text = string.format("%s · %s", (ELEMENT_EN[def.Element] and ELEMENT_EN[def.Element].Name) or def.Element, setInfo and ("Set: " .. setInfo.Name) or "No Active Set Bonus"),
					Size = UDim2.new(0.56, -80, 0, 18),
					Position = UDim2.fromOffset(88, 59),
					Color = THEME.TextMuted,
					Font = FONTS.Body,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})

				local atCap = (owned.Level or 1) >= cap
				createSpriteButton(row, {
					Text = atCap and (btReq and "Breakthrough" or "MAX LV") or ("Lv+ (" .. formatNumber(lvCost) .. "g)"),
					Style = "Confirm",
					Size = UDim2.new(0.20, 0, 0, 38),
					Position = UDim2.new(0.58, 0, 0.5, -19),
					ZIndex = 42,
					TextSize = 11,
					OnClick = function()
						if atCap then
							local res = ManageHeroOrGearFn:InvokeServer("BreakthroughHero", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						else
							local res = ManageHeroOrGearFn:InvokeServer("LevelUpHero", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end
					end,
				})

				createSpriteButton(row, {
					Text = isEq and "Remove" or "Deploy",
					Style = isEq and "Cancel" or "Confirm",
					Size = UDim2.new(0.18, 0, 0, 38),
					Position = UDim2.new(0.80, 0, 0.5, -19),
					ZIndex = 42,
					TextSize = 12,
					OnClick = function()
						local res = ManageHeroOrGearFn:InvokeServer("SetHeroInSquad", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end,
				})
			end
		end

	elseif HeroSubTab == "Gear" then
		if not SelectedGearHeroId or not CurrentProfile.OwnedHeroes[SelectedGearHeroId] then
			SelectedGearHeroId = heroIds[1]
		end

		local leftList = createModalScroll(content, UDim2.fromScale(0.26, 1), UDim2.fromScale(0, 0))
		local ll = Instance.new("UIListLayout")
		ll.Padding = UDim.new(0, 6)
		ll.Parent = leftList

		for _, heroId in ipairs(heroIds) do
			local def = HeroConfig.GetHero(heroId)
			if def then
				local sel = (heroId == SelectedGearHeroId)
				createGlassButton(leftList, {
					Text = string.format("[%s] %s", def.Rarity, getHeroNameEn(heroId, def.NameThai)),
					Size = UDim2.new(1, -6, 0, 44),
					Color = sel and Color3.fromRGB(48, 38, 86) or THEME.Glass,
					BorderColor = sel and THEME.GoldBright or HeroConfig.RarityInfo[def.Rarity].Color,
					TextColor = sel and THEME.GoldBright or THEME.TextMain,
					TextSize = 12,
					ZIndex = 42,
					OnClick = function()
						SelectedGearHeroId = heroId
						renderModal()
					end,
				})
			end
		end

		local rightPane = Instance.new("Frame")
		rightPane.Size = UDim2.fromScale(0.72, 1)
		rightPane.Position = UDim2.fromScale(0.28, 0)
		rightPane.BackgroundTransparency = 1
		rightPane.ZIndex = 40
		rightPane.Parent = content

		local selHeroId = SelectedGearHeroId
		local selOwned = selHeroId and CurrentProfile.OwnedHeroes[selHeroId]
		local selDef = selHeroId and HeroConfig.GetHero(selHeroId)
		if selHeroId and selOwned and selDef then
			local selStats = TeamOptimizer.CalculateHeroStats(selOwned, CurrentProfile.GearInventory or {})
			local setStatus = GearConfig.GetHeroSetStatus(selHeroId, CurrentProfile.GearInventory or {}) or { SlotMap = {}, ActiveSet = nil }

			createText(rightPane, {
				Text = string.format("%s  ·  CP %s", getHeroNameEn(selHeroId, selDef.NameThai), formatNumber(selStats.CombatPower)),
				Size = UDim2.fromScale(0.68, 0.09),
				Color = THEME.GoldBright,
				Font = FONTS.Arcade,
				TextSize = 15,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 41,
			})

			createSpriteButton(rightPane, {
				Text = "Auto Best Gear",
				Style = "Confirm",
				Size = UDim2.fromScale(0.28, 0.10),
				Position = UDim2.fromScale(0.72, 0),
				ZIndex = 42,
				TextSize = 11,
				OnClick = function()
					local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestGear", { HeroId = selHeroId })
					if res and res.Message then showToast(res.Message) end
				end,
			})

			-- 3 Equipped Slots (Weapon, Armor, Relic)
			for idx, slotKey in ipairs(GearConfig.Slots or { "Weapon", "Armor", "Relic" }) do
				local eq = setStatus.SlotMap and setStatus.SlotMap[slotKey]
				local tpl = eq and GearConfig.GetTemplate(eq.TemplateId)
				local rInfo = tpl and (GearConfig.RarityInfo or {})[tpl.Rarity]
				local rCol = (rInfo and rInfo.Color) or THEME.Border

				local slotBox = Instance.new("Frame")
				slotBox.Size = UDim2.fromScale(0.32, 0.34)
				slotBox.Position = UDim2.fromScale((idx - 1) * 0.34, 0.12)
				slotBox.BackgroundColor3 = THEME.Glass
				slotBox.BackgroundTransparency = 0.16
				slotBox.BorderSizePixel = 0
				slotBox.ZIndex = 41
				slotBox.Parent = rightPane
				addCorner(slotBox, 10)
				addPixelStroke(slotBox, rCol, 1.4, 0.3)

				createText(slotBox, {
					Text = string.upper(slotKey),
					Size = UDim2.fromScale(0.9, 0.18),
					Position = UDim2.fromScale(0.05, 0.04),
					Color = THEME.CyanGlow,
					Font = FONTS.Heading,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})

				if eq and tpl then
					local lv = eq.Level or 0
					local needsLB = (lv >= GearConfig.LimitBreakLevel and not eq.LimitBroken)
					createGearIconBox(slotBox, UDim2.fromOffset(38, 38), UDim2.fromOffset(8, 28), rCol, tpl.IconOffset, tpl.IconSize, 42)
					createText(slotBox, {
						Text = string.format("%s +%d", getGearNameEn(eq.TemplateId, tpl.NameThai), lv),
						Size = UDim2.new(1, -56, 0, 26),
						Position = UDim2.fromOffset(52, 24),
						Color = rCol,
						Font = FONTS.Heading,
						TextSize = 11,
						AlignX = Enum.TextXAlignment.Left,
						Wrap = true,
						Scaled = true,
						ZIndex = 42,
					})
					createText(slotBox, {
						Text = formatGearStatsSummary(eq),
						Size = UDim2.new(1, -12, 0, 18),
						Position = UDim2.fromScale(0.04, 0.56),
						Color = THEME.TextMuted,
						Font = FONTS.Body,
						TextSize = 9,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})
					createGlassButton(slotBox, {
						Text = (lv >= GearConfig.MaxGearLevel) and "MAX" or (needsLB and "Limit Break" or "Enhance"),
						Size = UDim2.fromScale(0.46, 0.22),
						Position = UDim2.fromScale(0.04, 0.74),
						Color = Color3.fromRGB(28, 56, 46),
						BorderColor = THEME.HP,
						TextSize = 10,
						ZIndex = 43,
						OnClick = function()
							if lv < GearConfig.MaxGearLevel and needsLB then
								local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = eq.Uid })
								if res and res.Message then showToast(res.Message) end
							elseif lv < GearConfig.MaxGearLevel then
								local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = eq.Uid })
								if res and res.Message then showToast(res.Message) end
							end
						end,
					})
					createGlassButton(slotBox, {
						Text = "Unequip",
						Size = UDim2.fromScale(0.44, 0.22),
						Position = UDim2.fromScale(0.52, 0.74),
						Color = Color3.fromRGB(54, 24, 34),
						BorderColor = THEME.Danger,
						TextSize = 10,
						ZIndex = 43,
						OnClick = function()
							local res = ManageHeroOrGearFn:InvokeServer("UnequipGear", { GearUid = eq.Uid })
							if res and res.Message then showToast(res.Message) end
						end,
					})
				else
					createText(slotBox, {
						Text = "Empty Slot\nSelect gear below",
						Size = UDim2.fromScale(0.88, 0.60),
						Position = UDim2.fromScale(0.06, 0.28),
						Color = THEME.TextMuted,
						Font = FONTS.Body,
						TextSize = 11,
						Wrap = true,
						Scaled = true,
						ZIndex = 42,
					})
				end
			end

			-- Available Inventory Gear to Equip
			local availScroll = createModalScroll(rightPane, UDim2.fromScale(1, 0.50), UDim2.fromScale(0, 0.49))
			local al = Instance.new("UIListLayout")
			al.Padding = UDim.new(0, 6)
			al.Parent = availScroll

			for _, gear in ipairs(CurrentProfile.GearInventory or {}) do
				local tpl = GearConfig.GetTemplate(gear.TemplateId)
				if tpl and gear.EquippedHeroId ~= selHeroId then
					local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity]
					local rCol = (rInfo and rInfo.Color) or THEME.Gold
					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -8, 0, 56)
					row.BackgroundColor3 = THEME.Glass
					row.BackgroundTransparency = 0.2
					row.BorderSizePixel = 0
					row.ZIndex = 41
					row.Parent = availScroll
					addCorner(row, 8)
					addPixelStroke(row, rCol, 1, 0.4)

					createGearIconBox(row, UDim2.fromOffset(42, 42), UDim2.fromOffset(7, 7), rCol, tpl.IconOffset, tpl.IconSize, 42)
					createText(row, {
						Text = string.format("[%s] %s +%d", tpl.Slot, getGearNameEn(gear.TemplateId, tpl.NameThai), gear.Level or 0),
						Size = UDim2.new(0.68, -56, 0, 22),
						Position = UDim2.fromOffset(56, 6),
						Color = rCol,
						Font = FONTS.Heading,
						TextSize = 12,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})
					createText(row, {
						Text = formatGearStatsSummary(gear),
						Size = UDim2.new(0.68, -56, 0, 20),
						Position = UDim2.fromOffset(56, 29),
						Color = THEME.TextMuted,
						Font = FONTS.Body,
						TextSize = 10,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})
					createGlassButton(row, {
						Text = gear.EquippedHeroId and "Swap" or "Equip",
						Size = UDim2.new(0.22, 0, 0, 34),
						Position = UDim2.new(0.75, 0, 0.5, -17),
						Color = Color3.fromRGB(26, 46, 72),
						BorderColor = THEME.Cyan,
						TextSize = 12,
						ZIndex = 43,
						OnClick = function()
							local res = ManageHeroOrGearFn:InvokeServer("EquipGear", { GearUid = gear.Uid, HeroId = selHeroId })
							if res and res.Message then showToast(res.Message) end
						end,
					})
				end
			end
		end

	elseif HeroSubTab == "Traits" then
		createText(content, {
			Text = "Trait Tokens Available: " .. formatNumber(CurrentProfile.TraitTokens or 0),
			Size = UDim2.fromScale(1, 0.08),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 14,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 41,
		})
		local scroll = createModalScroll(content, UDim2.fromScale(1, 0.90), UDim2.fromScale(0, 0.095))
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 8)
		list.Parent = scroll

		for _, heroId in ipairs(heroIds) do
			local owned = CurrentProfile.OwnedHeroes[heroId]
			local def = HeroConfig.GetHero(heroId)
			if owned and def then
				local trait = owned.TraitId and HeroConfig.Traits[owned.TraitId] or nil
				local tEn = owned.TraitId and TRAIT_EN[owned.TraitId] or nil
				local tCol = trait and HeroConfig.TraitRarityInfo[trait.Rarity].Color or THEME.TextMuted

				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -10, 0, 68)
				row.BackgroundColor3 = THEME.Glass
				row.BackgroundTransparency = 0.16
				row.BorderSizePixel = 0
				row.ZIndex = 41
				row.Parent = scroll
				addCorner(row, 10)
				addPixelStroke(row, tCol, 1.2, 0.35)

				createText(row, {
					Text = string.format("[%s] %s", def.Rarity, getHeroNameEn(heroId, def.NameThai)),
					Size = UDim2.new(0.32, 0, 1, 0),
					Position = UDim2.fromOffset(12, 0),
					Color = HeroConfig.RarityInfo[def.Rarity].Color,
					Font = FONTS.Heading,
					TextSize = 13,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				createText(row, {
					Text = tEn and (tEn.Name .. "  ·  " .. tEn.Desc) or "No Trait Assigned",
					Size = UDim2.new(0.42, 0, 1, 0),
					Position = UDim2.fromScale(0.34, 0),
					Color = tCol,
					Font = FONTS.Heading,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				createSpriteButton(row, {
					Text = "Reroll (1 Token)",
					Style = "Confirm",
					Size = UDim2.new(0.20, 0, 0, 38),
					Position = UDim2.new(0.78, 0, 0.5, -19),
					ZIndex = 42,
					TextSize = 11,
					OnClick = function()
						local res = ManageHeroOrGearFn:InvokeServer("RerollTrait", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end,
				})
			end
		end

	elseif HeroSubTab == "Stars" then
		createText(content, {
			Text = "Star Fragments: " .. formatNumber(CurrentProfile.StarFragments or 0),
			Size = UDim2.fromScale(0.55, 0.08),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 14,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 41,
		})
		createGlassButton(content, {
			Text = (CurrentProfile.AutoSalvageCommonDupes and "Auto-Salvage R/SR: ON" or "Auto-Salvage R/SR: OFF"),
			Size = UDim2.fromScale(0.36, 0.085),
			Position = UDim2.fromScale(0.64, 0),
			Color = CurrentProfile.AutoSalvageCommonDupes and Color3.fromRGB(24, 62, 48) or THEME.Glass,
			BorderColor = CurrentProfile.AutoSalvageCommonDupes and THEME.HP or THEME.Border,
			TextSize = 12,
			ZIndex = 42,
			OnClick = function()
				local res = ManageHeroOrGearFn:InvokeServer("ToggleAutoSalvage")
				if res and res.Message then showToast(res.Message) end
			end,
		})

		local scroll = createModalScroll(content, UDim2.fromScale(1, 0.89), UDim2.fromScale(0, 0.10))
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 8)
		list.Parent = scroll

		for _, heroId in ipairs(heroIds) do
			local owned = CurrentProfile.OwnedHeroes[heroId]
			local def = HeroConfig.GetHero(heroId)
			if owned and def then
				local req = HeroConfig.GetStarUpgradeRequirement(owned.Stars or 1, def.Rarity)
				local rCol = HeroConfig.RarityInfo[def.Rarity].Color
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -10, 0, 74)
				row.BackgroundColor3 = THEME.Glass
				row.BackgroundTransparency = 0.16
				row.BorderSizePixel = 0
				row.ZIndex = 41
				row.Parent = scroll
				addCorner(row, 10)
				addPixelStroke(row, rCol, 1.2, 0.35)

				createText(row, {
					Text = string.format("[%s] %s  ·  ★%d  ·  Copies: %d", def.Rarity, getHeroNameEn(heroId, def.NameThai), owned.Stars or 1, owned.Copies or 0),
					Size = UDim2.new(0.54, 0, 0, 28),
					Position = UDim2.fromOffset(12, 8),
					Color = rCol,
					Font = FONTS.Heading,
					TextSize = 14,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				createText(row, {
					Text = req and string.format("Next Star: %d Copies · %d Frags · %s Coins", req.Copies or 0, req.StarFragments or 0, formatNumber(req.Gold or 0)) or "MAX STAR RANK",
					Size = UDim2.new(0.54, 0, 0, 24),
					Position = UDim2.fromOffset(12, 38),
					Color = THEME.TextMuted,
					Font = FONTS.Body,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				createGlassButton(row, {
					Text = "Salvage Copy",
					Size = UDim2.new(0.18, 0, 0, 36),
					Position = UDim2.new(0.58, 0, 0.5, -18),
					Color = Color3.fromRGB(54, 26, 36),
					BorderColor = THEME.Danger,
					TextSize = 11,
					ZIndex = 42,
					OnClick = function()
						local res = ManageHeroOrGearFn:InvokeServer("SalvageHeroCopy", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end,
				})
				createSpriteButton(row, {
					Text = req and "Star Up ★" or "MAX",
					Style = req and "Confirm" or "Cancel",
					Size = UDim2.new(0.20, 0, 0, 38),
					Position = UDim2.new(0.78, 0, 0.5, -19),
					ZIndex = 42,
					TextSize = 12,
					OnClick = function()
						if req then
							local res = ManageHeroOrGearFn:InvokeServer("UpgradeHeroStar", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end
					end,
				})
			end
		end
	end
end

local function renderBagModal()
	ModalHeader.Text = "TACTICAL BAG & RESOURCES"
	applyEpicSerifStyle(ModalHeader, "Gold")

	-- 6 Gold-Trimmed Resource Slots
	local resBar = Instance.new("Frame")
	resBar.Size = UDim2.fromScale(1, 0.16)
	resBar.BackgroundTransparency = 1
	resBar.ZIndex = 40
	resBar.Parent = ModalBody

	local resLayout = Instance.new("UIListLayout")
	resLayout.FillDirection = Enum.FillDirection.Horizontal
	resLayout.Padding = UDim.new(0.012, 0)
	resLayout.Parent = resBar

	local stonesTotal = 0
	for _, v in pairs(CurrentProfile.ElementalStones or {}) do stonesTotal += (v or 0) end
	local resources = {
		{ Label = "Gems", Val = formatNumber(CurrentProfile.Gems or 0) },
		{ Label = "Coins", Val = formatNumber(CurrentProfile.Gold or 0) },
		{ Label = "Tickets", Val = formatNumber(CurrentProfile.SummonTickets or 0) },
		{ Label = "Trait Tok.", Val = formatNumber(CurrentProfile.TraitTokens or 0) },
		{ Label = "Star Frags", Val = formatNumber(CurrentProfile.StarFragments or 0) },
		{ Label = "Elem Stones", Val = formatNumber(stonesTotal) },
	}
	for i, r in ipairs(resources) do
		local slot = Instance.new("Frame")
		slot.Size = UDim2.fromScale(0.156, 1)
		slot.BackgroundColor3 = THEME.Glass
		slot.BackgroundTransparency = 0.2
		slot.BorderSizePixel = 0
		slot.ZIndex = 41
		slot.Parent = resBar
		addCorner(slot, 10)
		addPixelStroke(slot, THEME.Gold, 1.2, 0.4)

		local art = Instance.new("ImageLabel")
		art.Size = UDim2.fromScale(0.32, 0.72)
		art.Position = UDim2.fromScale(0.05, 0.14)
		art.ZIndex = 42
		applyAtlasRect(art, ITEM_SLOT_KEYS[i], false)
		art.Parent = slot

		createText(slot, {
			Text = r.Label,
			Size = UDim2.fromScale(0.58, 0.36),
			Position = UDim2.fromScale(0.39, 0.12),
			Color = THEME.TextMuted,
			Font = FONTS.Heading,
			TextSize = 10,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 42,
		})
		createText(slot, {
			Text = r.Val,
			Size = UDim2.fromScale(0.58, 0.44),
			Position = UDim2.fromScale(0.39, 0.48),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 14,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 42,
		})
	end

	-- Filter Bar
	local fBar = Instance.new("Frame")
	fBar.Size = UDim2.fromScale(1, 0.085)
	fBar.Position = UDim2.fromScale(0, 0.18)
	fBar.BackgroundTransparency = 1
	fBar.ZIndex = 40
	fBar.Parent = ModalBody
	local fl = Instance.new("UIListLayout")
	fl.FillDirection = Enum.FillDirection.Horizontal
	fl.Padding = UDim.new(0.015, 0)
	fl.Parent = fBar

	for _, f in ipairs({ "All", "Weapon", "Armor", "Relic" }) do
		local active = (BagSlotFilter == f)
		createGlassButton(fBar, {
			Text = string.upper(f),
			Size = UDim2.fromScale(0.16, 0.90),
			Color = active and Color3.fromRGB(48, 38, 86) or THEME.Glass,
			BorderColor = active and THEME.GoldBright or THEME.Border,
			TextColor = active and THEME.GoldBright or THEME.TextMuted,
			TextSize = 12,
			ZIndex = 41,
			OnClick = function()
				BagSlotFilter = f
				renderModal()
			end,
		})
	end

	local scroll = createModalScroll(ModalBody, UDim2.fromScale(1, 0.71), UDim2.fromScale(0, 0.285))
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 7)
	list.Parent = scroll

	for _, gear in ipairs(CurrentProfile.GearInventory or {}) do
		local tpl = GearConfig.GetTemplate(gear.TemplateId)
		if tpl and (BagSlotFilter == "All" or tpl.Slot == BagSlotFilter) then
			local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity] or { Color = THEME.Gold }
			local rCol = rInfo.Color
			local lv = gear.Level or 0
			local needsLB = (lv >= GearConfig.LimitBreakLevel and not gear.LimitBroken)
			local eqHero = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 68)
			row.BackgroundColor3 = THEME.Glass
			row.BackgroundTransparency = 0.16
			row.BorderSizePixel = 0
			row.ZIndex = 41
			row.Parent = scroll
			addCorner(row, 10)
			addPixelStroke(row, rCol, 1.2, 0.35)

			createGearIconBox(row, UDim2.fromOffset(50, 50), UDim2.fromOffset(9, 9), rCol, tpl.IconOffset, tpl.IconSize, 42)
			createText(row, {
				Text = string.format("[%s] %s +%d%s", tpl.Slot, getGearNameEn(gear.TemplateId, tpl.NameThai), lv, eqHero and (" · Equipped: " .. getHeroNameEn(eqHero.Id, eqHero.NameThai)) or ""),
				Size = UDim2.new(0.68, -70, 0, 24),
				Position = UDim2.fromOffset(68, 8),
				Color = rCol,
				Font = FONTS.Heading,
				TextSize = 13,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
			createText(row, {
				Text = formatGearStatsSummary(gear),
				Size = UDim2.new(0.68, -70, 0, 22),
				Position = UDim2.fromOffset(68, 36),
				Color = THEME.TextMuted,
				Font = FONTS.Body,
				TextSize = 11,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})

			local btnLabel = "MAX"
			if lv < GearConfig.MaxGearLevel then
				if needsLB then
					btnLabel = string.format("Limit Break (%d Dup)", GearConfig.GetLimitBreakReq(tpl.Rarity))
				else
					btnLabel = string.format("Enhance (%d Gems)", GearConfig.GetEnhanceCostGems(gear))
				end
			end
			createSpriteButton(row, {
				Text = btnLabel,
				Style = (lv < GearConfig.MaxGearLevel) and "Confirm" or "Cancel",
				Size = UDim2.new(0.24, 0, 0, 38),
				Position = UDim2.new(0.74, 0, 0.5, -19),
				ZIndex = 42,
				TextSize = 11,
				OnClick = function()
					if lv < GearConfig.MaxGearLevel and needsLB then
						local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = gear.Uid })
						if res and res.Message then showToast(res.Message) end
					elseif lv < GearConfig.MaxGearLevel then
						local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = gear.Uid })
						if res and res.Message then showToast(res.Message) end
					end
				end,
			})
		end
	end
end

local function renderSummonModal()
	local urPity = CurrentProfile.URPity or 0
	local ssrPity = CurrentProfile.SSRPity or 0
	ModalHeader.Text = string.format("ECLIPSE SUMMON ALTAR  ·  UR PITY %d / %d", urPity, HeroConfig.URPityThreshold)
	applyEpicSerifStyle(ModalHeader, "Gold")

	-- Banner Selector Row
	local bRow = Instance.new("Frame")
	bRow.Size = UDim2.fromScale(1, 0.10)
	bRow.BackgroundTransparency = 1
	bRow.ZIndex = 40
	bRow.Parent = ModalBody
	for i, b in ipairs({ { Id = "Limited", Name = "ECLIPSE LIMITED UR BANNER" }, { Id = "Standard", Name = "STANDARD HERO BANNER" } }) do
		local active = (SelectedBanner == b.Id)
		createGlassButton(bRow, {
			Text = b.Name,
			Size = UDim2.fromScale(0.36, 0.90),
			Position = UDim2.fromScale((i - 1) * 0.38, 0),
			Color = active and Color3.fromRGB(54, 34, 96) or THEME.Glass,
			BorderColor = active and THEME.GoldBright or THEME.Border,
			TextColor = active and THEME.GoldBright or THEME.TextMuted,
			TextSize = 12,
			ZIndex = 41,
			OnClick = function()
				SelectedBanner = b.Id
				renderModal()
			end,
		})
	end

	createGlassButton(bRow, {
		Text = CurrentProfile.AutoSalvageCommonDupes and "Auto-Salvage R/SR: ON" or "Auto-Salvage R/SR: OFF",
		Size = UDim2.fromScale(0.24, 0.90),
		Position = UDim2.fromScale(0.76, 0),
		Color = CurrentProfile.AutoSalvageCommonDupes and Color3.fromRGB(24, 62, 48) or THEME.Glass,
		BorderColor = CurrentProfile.AutoSalvageCommonDupes and THEME.HP or THEME.Border,
		TextSize = 11,
		ZIndex = 41,
		OnClick = function()
			local res = ManageHeroOrGearFn:InvokeServer("ToggleAutoSalvage")
			if res and res.Message then showToast(res.Message) end
		end,
	})

	-- Showcase Portal & Pity Panel
	local stage = Instance.new("Frame")
	stage.Size = UDim2.fromScale(1, 0.62)
	stage.Position = UDim2.fromScale(0, 0.13)
	stage.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
	stage.BackgroundTransparency = 0.14
	stage.BorderSizePixel = 0
	stage.ZIndex = 40
	stage.Parent = ModalBody
	addCorner(stage, 12)
	addPixelStroke(stage, THEME.Gold, 1.5, 0.35)

	local portal = Instance.new("ImageLabel")
	portal.Size = UDim2.fromScale(0.34, 0.90)
	portal.Position = UDim2.fromScale(0.04, 0.05)
	portal.ZIndex = 41
	applyAtlasRect(portal, "CosmicSummonBtn", false)
	portal.Parent = stage

	local bannerTitle = createText(stage, {
		Text = SelectedBanner == "Limited" and "LIMITED UR RATE-UP" or "PERMANENT HERO ALTAR",
		Size = UDim2.fromScale(0.56, 0.20),
		Position = UDim2.fromScale(0.41, 0.10),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 24,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 41,
	})
	applyEpicSerifStyle(bannerTitle, "Gold")

	createText(stage, {
		Text = string.format("UR Pity: %d / %d  ·  SSR Pity: %d / %d\nGems: %s  ·  Summon Tickets: %s", urPity, HeroConfig.URPityThreshold, ssrPity, HeroConfig.SSRPityThreshold, formatNumber(CurrentProfile.Gems or 0), formatNumber(CurrentProfile.SummonTickets or 0)),
		Size = UDim2.fromScale(0.56, 0.28),
		Position = UDim2.fromScale(0.41, 0.32),
		Color = THEME.TextMain,
		Font = FONTS.Heading,
		TextSize = 14,
		AlignX = Enum.TextXAlignment.Left,
		Wrap = true,
		Scaled = true,
		ZIndex = 41,
	})

	local urTrack = Instance.new("Frame")
	urTrack.Size = UDim2.fromScale(0.54, 0.08)
	urTrack.Position = UDim2.fromScale(0.41, 0.68)
	urTrack.BackgroundColor3 = Color3.fromRGB(10, 12, 22)
	urTrack.BorderSizePixel = 0
	urTrack.ZIndex = 41
	urTrack.Parent = stage
	addCorner(urTrack, 99)

	local urFill = Instance.new("Frame")
	urFill.Size = UDim2.fromScale(math.clamp(urPity / math.max(1, HeroConfig.URPityThreshold), 0, 1), 1)
	urFill.BackgroundColor3 = Color3.fromRGB(232, 121, 249)
	urFill.BorderSizePixel = 0
	urFill.ZIndex = 42
	urFill.Parent = urTrack
	addCorner(urFill, 99)

	-- Pull Buttons with Ticket Icons from GearConfig.ItemSheetId
	local ticketIcon = GearConfig.TicketIcon or { Offset = Vector2.new(1238, 1473), Size = Vector2.new(159, 145) }
	local function doSummon(count: number)
		local res = SummonHeroFn:InvokeServer(count, SelectedBanner)
		if res and res.Success and res.Results then
			showGachaCutscene(res.Results)
		elseif res and res.Message then
			showToast(res.Message)
		end
	end

	local pull1 = createSpriteButton(ModalBody, {
		Text = "Summon x1  (100 Gems)",
		Style = "Confirm",
		Size = UDim2.fromScale(0.38, 0.17),
		Position = UDim2.fromScale(0.08, 0.79),
		ZIndex = 42,
		TextSize = 14,
		OnClick = function() doSummon(1) end,
	})
	local t1 = Instance.new("ImageLabel")
	t1.Size = UDim2.fromOffset(26, 26)
	t1.Position = UDim2.new(0, 14, 0.5, -13)
	t1.BackgroundTransparency = 1
	t1.Image = GearConfig.ItemSheetId or "rbxassetid://124664729841069"
	t1.ImageRectOffset = ticketIcon.Offset
	t1.ImageRectSize = ticketIcon.Size
	t1.ScaleType = Enum.ScaleType.Fit
	t1.ZIndex = 44
	t1.Parent = pull1

	local pull10 = createSpriteButton(ModalBody, {
		Text = "Summon x10  (900 Gems)",
		Style = "Confirm",
		Size = UDim2.fromScale(0.38, 0.17),
		Position = UDim2.fromScale(0.54, 0.79),
		ZIndex = 42,
		TextSize = 14,
		OnClick = function() doSummon(10) end,
	})
	local t10 = Instance.new("ImageLabel")
	t10.Size = UDim2.fromOffset(26, 26)
	t10.Position = UDim2.new(0, 14, 0.5, -13)
	t10.BackgroundTransparency = 1
	t10.Image = GearConfig.ItemSheetId or "rbxassetid://124664729841069"
	t10.ImageRectOffset = ticketIcon.Offset
	t10.ImageRectSize = ticketIcon.Size
	t10.ScaleType = Enum.ScaleType.Fit
	t10.ZIndex = 44
	t10.Parent = pull10
end

local function renderModesModal()
	ModalHeader.Text = "STAGE MODES & ELEMENTAL RAIDS"
	applyEpicSerifStyle(ModalHeader, "Cyan")

	-- Top Row: 3 Illustrated Stage Mode Cards
	local modeCards = {
		{ Id = "Campaign", Title = "EXPEDITION", Sub = "Endless Wave Farming", RectKey = "CardExpedition" },
		{ Id = "ElementalTrial", Title = "ELEMENTAL TRIAL", Sub = "Farm Elemental Stones", RectKey = "CardElementalTrial" },
		{ Id = "VoidTower", Title = "VOID TOWER", Sub = "High-Tier Relic Climb", RectKey = "CardVoidTower" },
	}
	for i, mc in ipairs(modeCards) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromScale(0.315, 0.36)
		btn.Position = UDim2.fromScale((i - 1) * 0.342, 0)
		btn.BackgroundColor3 = THEME.Glass
		btn.BackgroundTransparency = 0.18
		btn.BorderSizePixel = 0
		btn.Text = ""
		btn.ZIndex = 41
		btn.Parent = ModalBody
		addCorner(btn, 10)
		addPixelStroke(btn, THEME.Gold, 1.4, 0.35)

		local art = Instance.new("ImageLabel")
		art.Size = UDim2.fromScale(0.36, 0.88)
		art.Position = UDim2.fromScale(0.04, 0.06)
		art.ZIndex = 42
		applyAtlasRect(art, mc.RectKey, false)
		art.Parent = btn

		local titleLbl = createText(btn, {
			Text = mc.Title,
			Size = UDim2.fromScale(0.56, 0.34),
			Position = UDim2.fromScale(0.42, 0.18),
			Color = THEME.GoldBright,
			Font = FONTS.EpicSerif,
			TextSize = 17,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 42,
		})
		applyEpicSerifStyle(titleLbl, "Gold")

		createText(btn, {
			Text = mc.Sub,
			Size = UDim2.fromScale(0.56, 0.28),
			Position = UDim2.fromScale(0.42, 0.54),
			Color = THEME.TextMuted,
			Font = FONTS.Body,
			TextSize = 11,
			AlignX = Enum.TextXAlignment.Left,
			Wrap = true,
			Scaled = true,
			ZIndex = 42,
		})

		btn.MouseButton1Click:Connect(function()
			playUiSfx("ButtonClick")
			CurrentModeLabel = mc.Title
			BattleCommand:FireServer({ Command = "SwitchMode", Mode = mc.Id })
			closeModal()
			showToast("Switched mode to " .. mc.Title)
		end)
	end

	-- Wave Tier Selector for Elemental Raids
	local tierBar = Instance.new("Frame")
	tierBar.Size = UDim2.fromScale(1, 0.09)
	tierBar.Position = UDim2.fromScale(0, 0.385)
	tierBar.BackgroundTransparency = 1
	tierBar.ZIndex = 40
	tierBar.Parent = ModalBody
	local tl = Instance.new("UIListLayout")
	tl.FillDirection = Enum.FillDirection.Horizontal
	tl.Padding = UDim.new(0.012, 0)
	tl.Parent = tierBar

	createText(tierBar, {
		Text = "RAID WAVE:",
		Size = UDim2.fromScale(0.14, 1),
		Color = THEME.GoldBright,
		Font = FONTS.Heading,
		TextSize = 12,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 41,
	})
	for _, tierW in ipairs(BossConfig.WaveTiers or { 1, 5, 10, 15, 20 }) do
		local active = (SelectedRaidWave == tierW)
		createGlassButton(tierBar, {
			Text = "W." .. tostring(tierW),
			Size = UDim2.fromScale(0.10, 0.86),
			Color = active and Color3.fromRGB(58, 30, 68) or THEME.Glass,
			BorderColor = active and THEME.GoldBright or THEME.Border,
			TextColor = active and THEME.GoldBright or THEME.TextMuted,
			TextSize = 12,
			ZIndex = 41,
			OnClick = function()
				SelectedRaidWave = tierW
				renderModal()
			end,
		})
	end

	-- 5 Elemental Raid Boss Cards
	local raidScroll = createModalScroll(ModalBody, UDim2.fromScale(1, 0.50), UDim2.fromScale(0, 0.495))
	local rl = Instance.new("UIListLayout")
	rl.Padding = UDim.new(0, 7)
	rl.Parent = raidScroll

	for _, elem in ipairs(BossConfig.ElementOrder or { "Fire", "Water", "Wind", "Light", "Dark" }) do
		local boss = BossConfig.Bosses[elem]
		local bEn = BOSS_EN[elem]
		if boss and bEn then
			local scaled = BossConfig.GetScaledStats(elem, SelectedRaidWave)
			local loot = BossConfig.GetWaveLoot(elem, SelectedRaidWave)
			local eInfo = HeroConfig.ElementInfo[elem] or HeroConfig.ElementInfo.Fire

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -10, 0, 72)
			row.BackgroundColor3 = THEME.Glass
			row.BackgroundTransparency = 0.16
			row.BorderSizePixel = 0
			row.ZIndex = 41
			row.Parent = raidScroll
			addCorner(row, 10)
			addPixelStroke(row, eInfo.Color, 1.3, 0.35)

			local bossThumb = Instance.new("ImageLabel")
			bossThumb.Size = UDim2.fromOffset(56, 56)
			bossThumb.Position = UDim2.fromOffset(8, 8)
			bossThumb.BackgroundTransparency = 1
			bossThumb.ZIndex = 42
			local rawBossSheet = BossConfig.BossSheets and BossConfig.BossSheets[elem]
			if isNumericAssetId(rawBossSheet) and BossConfig.ApplyBossFrame then
				BossConfig.ApplyBossFrame(bossThumb, elem, 0, "left")
			else
				applyAtlasRect(bossThumb, "Elem" .. elem, false)
			end
			bossThumb.Parent = row

			createText(row, {
				Text = string.format("%s · %s (Wave %d)", bEn.Name, bEn.Raid, SelectedRaidWave),
				Size = UDim2.new(0.64, -74, 0, 24),
				Position = UDim2.fromOffset(74, 8),
				Color = eInfo.Color,
				Font = FONTS.Heading,
				TextSize = 13,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
			createText(row, {
				Text = string.format("HP %s · Loot: +%d %s · +%d Gems", formatNumber(scaled.MaxHP or 0), loot.Stones or 0, (ELEMENT_EN[elem] and ELEMENT_EN[elem].Stone) or "Stones", loot.Gems or 0),
				Size = UDim2.new(0.64, -74, 0, 22),
				Position = UDim2.fromOffset(74, 38),
				Color = THEME.TextMuted,
				Font = FONTS.Body,
				TextSize = 11,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})

			createSpriteButton(row, {
				Text = "Challenge",
				Style = "Confirm",
				Size = UDim2.new(0.20, 0, 0, 40),
				Position = UDim2.new(0.78, 0, 0.5, -20),
				ZIndex = 42,
				TextSize = 12,
				OnClick = function()
					CurrentModeLabel = "Raid: " .. bEn.Raid
					BattleCommand:FireServer({ Command = "StartElementalRaid", Element = elem, Wave = SelectedRaidWave })
					closeModal()
				end,
			})
		end
	end
end

local function renderSettingsModal()
	ModalHeader.Text = "SYSTEM SETTINGS"
	applyEpicSerifStyle(ModalHeader, "Cyan")

	local listHolder = Instance.new("Frame")
	listHolder.Size = UDim2.fromScale(0.86, 0.92)
	listHolder.Position = UDim2.fromScale(0.07, 0.04)
	listHolder.BackgroundTransparency = 1
	listHolder.ZIndex = 40
	listHolder.Parent = ModalBody

	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0.035, 0)
	l.Parent = listHolder

	local function createSettingRow(title: string, desc: string, stateText: string, active: boolean, onClick: () -> ())
		local row = Instance.new("Frame")
		row.Size = UDim2.fromScale(1, 0.21)
		row.BackgroundColor3 = THEME.Glass
		row.BackgroundTransparency = 0.16
		row.BorderSizePixel = 0
		row.ZIndex = 41
		row.Parent = listHolder
		addCorner(row, 12)
		addPixelStroke(row, active and THEME.Cyan or THEME.Border, 1.3, 0.35)

		createText(row, {
			Text = title,
			Size = UDim2.fromScale(0.64, 0.44),
			Position = UDim2.fromScale(0.035, 0.12),
			Color = THEME.TextMain,
			Font = FONTS.Heading,
			TextSize = 15,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 42,
		})
		createText(row, {
			Text = desc,
			Size = UDim2.fromScale(0.64, 0.34),
			Position = UDim2.fromScale(0.035, 0.54),
			Color = THEME.TextMuted,
			Font = FONTS.Body,
			TextSize = 12,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 42,
		})

		createGlassButton(row, {
			Text = stateText,
			Size = UDim2.fromScale(0.24, 0.60),
			Position = UDim2.fromScale(0.73, 0.20),
			Color = active and Color3.fromRGB(24, 62, 54) or Color3.fromRGB(48, 24, 34),
			BorderColor = active and THEME.HP or THEME.Danger,
			TextColor = THEME.TextMain,
			TextSize = 13,
			ZIndex = 42,
			OnClick = onClick,
		})
	end

	-- 1. Audio Mute / Unmute
	createSettingRow(
		"Game Audio (BGM & Combat SFX)",
		"Toggle background music and battle sound effects.",
		IsMutedState and "MUTED" or "AUDIO: ON",
		not IsMutedState,
		function()
			local sm = _G.AnimePixelSound
			if sm and sm.ToggleMute then
				IsMutedState = sm:ToggleMute()
			else
				IsMutedState = not IsMutedState
			end
			renderModal()
		end
	)

	-- 2. Auto-Salvage R/SR Duplicates
	local salvageOn = CurrentProfile and CurrentProfile.AutoSalvageCommonDupes == true
	createSettingRow(
		"Auto-Salvage R / SR Duplicates",
		"Automatically convert duplicate R & SR summons into Star Fragments.",
		salvageOn and "ENABLED" or "DISABLED",
		salvageOn,
		function()
			local res = ManageHeroOrGearFn:InvokeServer("ToggleAutoSalvage")
			if res and res.Message then showToast(res.Message) end
		end
	)

	-- 3. Battle Speed Shortcut (1x / 2x)
	createSettingRow(
		"Combat Speed Shortcut",
		"Switch live battlefield simulation between 1x and 2x speed.",
		"SPEED: " .. tostring(CurrentSpeedState) .. "x",
		CurrentSpeedState >= 2,
		function()
			BattleCommand:FireServer({ Command = "CycleSpeed" })
		end
	)

	-- 4. Auto-Battle Shortcut
	createSettingRow(
		"Auto-Battle Ultimate Casting",
		"Automatically trigger hero skills and ultimates at 100% Energy.",
		IsAutoState and "AUTO: ON" or "AUTO: OFF",
		IsAutoState,
		function()
			BattleCommand:FireServer({ Command = "ToggleAuto" })
		end
	)
end

renderModal = function()
	clearModalBody()
	if ActiveModal == "None" or not CurrentProfile then
		OverlayModal.Visible = false
		return
	end
	local wasHidden = not OverlayModal.Visible
	OverlayModal.Visible = true
	if wasHidden then
		playModalPopIn(ModalCard)
	end

	if ActiveModal == "Heroes" then
		renderHeroesModal()
	elseif ActiveModal == "Bag" then
		renderBagModal()
	elseif ActiveModal == "Summon" then
		renderSummonModal()
	elseif ActiveModal == "Modes" then
		renderModesModal()
	elseif ActiveModal == "Settings" then
		renderSettingsModal()
	end
end

-- ==================== BUTTON CONNECTIONS ====================
PauseBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	BattleCommand:FireServer({ Command = "TogglePause" })
end)

SpeedBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	BattleCommand:FireServer({ Command = "CycleSpeed" })
end)

AutoBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	BattleCommand:FireServer({ Command = "ToggleAuto" })
end)

MenuBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	if ActiveModal ~= "None" then
		closeModal()
	end
	setDrawerOpen(not IsDrawerOpen)
end)

DrawerCloseBtn.MouseButton1Click:Connect(function()
	setDrawerOpen(false)
end)

SettingsBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Settings")
end)

ModalCloseBtn.MouseButton1Click:Connect(function()
	closeModal()
end)

TileSummon.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Summon")
end)

TileModes.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Modes")
end)

TileTeam.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Heroes", "Roster")
end)

TileUnits.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Heroes", "Stars")
end)

TileBag.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Bag")
end)

TileGear.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Heroes", "Gear")
end)

NextWaveBtn.MouseButton1Click:Connect(function()
	BossVictoryOverlay.Visible = false
	SelectedRaidWave = LastVictoryWave + 1
	BattleCommand:FireServer({ Command = "StartElementalRaid", Element = LastVictoryElement, Wave = SelectedRaidWave })
end)

RepeatWaveBtn.MouseButton1Click:Connect(function()
	BossVictoryOverlay.Visible = false
	BattleCommand:FireServer({ Command = "StartElementalRaid", Element = LastVictoryElement, Wave = LastVictoryWave })
end)

-- ==================== LIVE HUD HYDRATION & REMOTE EVENTS ====================
local function updateCardEnergyState(card: SquadCardRefs, energy: number, readyText: string?, isUR: boolean?)
	local clamped = math.clamp((energy or 0) / 100, 0, 1)
	card.EnergyFill.Size = UDim2.fromScale(clamped, 1)
	local isReady = (energy or 0) >= 100
	if isReady then
		card.ReadyHint.Text = readyText or "SKILL READY"
		card.ReadyHint.TextColor3 = isUR and Color3.fromRGB(244, 114, 182) or THEME.GoldBright
		card.EnergyStroke.Color = isUR and Color3.fromRGB(232, 121, 249) or THEME.GoldBright
		card.EnergyStroke.Transparency = 0.1
	else
		card.ReadyHint.Text = string.format("%d%%", math.floor(clamped * 100))
		card.ReadyHint.TextColor3 = THEME.TextMuted
		card.EnergyStroke.Color = THEME.Cyan
		card.EnergyStroke.Transparency = 0.65
	end
end

local function updateProfileHUD(profile: any)
	if not profile then return end
	CurrentProfile = profile

	-- Top Player Pill & Currencies
	local lv = profile.Level or 1
	LevelLabel.Text = "LV. " .. tostring(lv)
	local need = math.floor(100 * (lv ^ 1.35))
	ExpFill.Size = UDim2.fromScale(math.clamp((profile.Exp or 0) / math.max(1, need), 0, 1), 1)
	GemsLabel.Text = formatNumber(profile.Gems or 0)
	GoldLabel.Text = formatNumber(profile.Gold or 0)
	local ticketCount = profile.SummonTickets or 0
	TicketLabel.Text = formatNumber(ticketCount)

	-- Compute Live Total Team CP & Hydrate 4 Bottom-Left Hero Cards
	local totalCP = 0
	local deployedCount = 0
	for slot = 1, 4 do
		local refs = SquadCards[slot]
		local heroId = profile.EquippedSquad and profile.EquippedSquad[slot]
		local owned = heroId and profile.OwnedHeroes and profile.OwnedHeroes[heroId]
		local def = heroId and HeroConfig.GetHero(heroId)
		if refs and owned and def then
			deployedCount += 1
			local stats = TeamOptimizer.CalculateHeroStats(owned, profile.GearInventory or {})
			totalCP += math.floor(stats.CombatPower or 0)

			local rInfo = HeroConfig.RarityInfo[def.Rarity]
			local rCol = (rInfo and rInfo.Color) or THEME.Gold
			local roleKey = resolveHeroRoleKey(def)
			local roleMeta = HERO_ROLE_META[roleKey] or HERO_ROLE_META.Striker

			refs.Portrait.Visible = true
			applyHeroFacePortrait(refs.Portrait, def.Id)
			refs.PortraitStroke.Color = rCol
			refs.CardStroke.Color = rCol
			refs.LevelChip.Text = "Lv." .. tostring(owned.Level or 1)

			refs.NameLabel.Text = getHeroNameEn(def.Id, def.NameThai)
			refs.NameLabel.TextColor3 = THEME.TextMain
			refs.RarityTag.Text = "[" .. tostring(def.Rarity) .. "]"
			refs.RarityTag.TextColor3 = rCol

			refs.ElementBadge.Visible = true
			applyAtlasRect(refs.ElementBadge, "Elem" .. def.Element, false)
			refs.RoleText.Text = roleMeta.NameEN
			refs.RoleText.TextColor3 = THEME.TextMuted

			refs.EnergyFill.BackgroundColor3 = (def.Rarity == "UR") and Color3.fromRGB(232, 121, 249) or THEME.Energy
			refs.Button:SetAttribute("ReadyLabel", RARITY_READY_EN[def.Rarity] or "SKILL READY")
			refs.Button:SetAttribute("IsUR", def.Rarity == "UR")
		elseif refs then
			refs.Portrait.Visible = false
			refs.ElementBadge.Visible = false
			refs.PortraitStroke.Color = THEME.Border
			refs.CardStroke.Color = THEME.Border
			refs.LevelChip.Text = ""
			refs.NameLabel.Text = "Empty"
			refs.NameLabel.TextColor3 = THEME.TextMuted
			refs.RarityTag.Text = ""
			refs.RoleText.Text = "Assign in TEAM"
			refs.ReadyHint.Text = "-"
			refs.ReadyHint.TextColor3 = THEME.TextMuted
		end
	end

	-- Sync Live CP & Bento Drawer Badges
	local cpFormatted = "CP " .. formatNumber(totalCP)
	TeamCpLabel.Text = cpFormatted
	TileTeamCp.Text = cpFormatted
	TileTeamSub.Text = string.format("%d / 4 Heroes Deployed", deployedCount)

	local urPity = profile.URPity or 0
	TileSummonSub.Text = string.format("Eclipse Hero Altar · UR Pity %d/%d", urPity, HeroConfig.URPityThreshold)
	TileSummonBadgeText.Text = "TICKETS: " .. formatNumber(ticketCount)

	local unequippedGear = 0
	for _, g in ipairs(profile.GearInventory or {}) do
		if not g.EquippedHeroId then unequippedGear += 1 end
	end
	BagBadge.Visible = unequippedGear > 0
	BagBadge.Text = tostring(math.min(99, unequippedGear))
	TileBagSub.Text = tostring(#(profile.GearInventory or {})) .. " Items"

	local upgradeableUnits = 0
	local ownedCount = 0
	for hid, owned in pairs(profile.OwnedHeroes or {}) do
		ownedCount += 1
		local def = HeroConfig.GetHero(hid)
		local req = def and HeroConfig.GetStarUpgradeRequirement(owned.Stars or 1, def.Rarity)
		if req and (owned.Copies or 0) >= (req.Copies or 1) and (profile.StarFragments or 0) >= (req.StarFragments or 0) then
			upgradeableUnits += 1
		end
	end
	UnitsBadge.Visible = upgradeableUnits > 0
	UnitsBadge.Text = tostring(math.min(99, upgradeableUnits))
	TileUnitsSub.Text = tostring(ownedCount) .. " Heroes"
	TileGearSub.Text = "Weapons · Relics"

	MenuNotifDot.Visible = (ticketCount > 0 or unequippedGear > 0 or upgradeableUnits > 0)

	if ActiveModal ~= "None" then
		renderModal()
	end
end

SyncProfileEvent.OnClientEvent:Connect(updateProfileHUD)
NotifyClient.OnClientEvent:Connect(function(msg: string) showToast(msg) end)

BattleEvent.OnClientEvent:Connect(function(evt: any)
	if not evt then return end
	if evt.Type == "WaveStart" then
		BossVictoryOverlay.Visible = false
		CurrentWaveNum = evt.Wave or 1
		if evt.Mode == "ElementalRaid" and evt.RaidElement then
			CurrentModeLabel = "Elemental Raid"
			WaveIndicator.Visible = false
			BossHudFrame.Visible = true
			setBgmMode("BossRaid")
		else
			WaveLabel.Text = "WAVE " .. tostring(CurrentWaveNum)
			WaveSubLabel.Text = evt.IsBossWave and "BOSS WAVE INCOMING!" or string.format("Boss in %d waves", evt.BossIn or 1)
			WaveIndicator.Visible = true
			BossHudFrame.Visible = false
			setBgmMode("Campaign")
		end
		TileModesProgress.Text = string.format("Wave %d · %s", CurrentWaveNum, CurrentModeLabel)
		for _, h in ipairs(evt.Heroes or {}) do
			local card = SquadCards[h.SlotIndex]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp((h.HP or 0) / math.max(1, h.MaxHP or 1), 0, 1), 1)
				updateCardEnergyState(card, h.Energy or 0, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		end
	elseif evt.Type == "BossHudSync" then
		BossHudFrame.Visible = true
		local enrageNote = (evt.EnrageTier and evt.EnrageTier > 0) and (" · ENRAGE Lv." .. tostring(evt.EnrageTier)) or ""
		BossHudTitle.Text = string.format("W.%d · %s%s", evt.Wave or 1, getBossNameEn(evt.RaidElement or evt.Element, evt.BossNameThai), enrageNote)
		local shieldSuffix = (evt.ShieldHP and evt.ShieldHP > 0) and (" [Shield " .. formatNumber(evt.ShieldHP) .. "]") or ""
		BossHudHpText.Text = string.format("%s / %s%s", formatNumber(evt.HP or 0), formatNumber(evt.MaxHP or 1), shieldSuffix)
		BossHpFill.Size = UDim2.fromScale(math.clamp((evt.HP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 1)
		BossShieldFill.Size = UDim2.fromScale(math.clamp((evt.ShieldHP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 1)
		local g = math.clamp(evt.BossGauge or 0, 0, 100)
		BossRageText.Text = "RAGE " .. tostring(g) .. "%"
		BossRageFill.Size = UDim2.fromScale(g / 100, 1)
		BossDebuffText.Text = (evt.SquadDebuffs and #evt.SquadDebuffs > 0) and table.concat(evt.SquadDebuffs, " ") or ""
	elseif evt.Type == "BossWarning" then
		playUiSfx("BossWarning")
		local bNameEn = getBossNameEn(evt.Element, evt.BossNameThai)
		local sNameEn = (evt.SkillNameThai and THAI_TO_EN_MAP[evt.SkillNameThai]) or "Calamity Ultimate"
		BossWarningSub.Text = string.format("%s · %s", bNameEn, sNameEn)
		BossWarningBanner.Visible = true
		playModalPopIn(BossWarningBanner)
		task.delay(1.5, function()
			BossWarningBanner.Visible = false
		end)
	elseif evt.Type == "BossVictoryLoot" then
		playUiSfx("VictoryFanfare")
		LastVictoryElement = evt.Element or "Fire"
		LastVictoryWave = evt.Wave or 1
		local eEn = ELEMENT_EN[LastVictoryElement] or { Stone = "Elemental Stones" }
		BossVictorySub.Text = string.format("%s · Wave %d", getBossNameEn(LastVictoryElement, evt.BossNameThai), LastVictoryWave)
		local relicEn = evt.GearDropThai and (THAI_TO_EN_MAP[evt.GearDropThai] or "Elemental Relic") or nil
		local relicLine = relicEn and string.format("\nBonus Relic: [%s] %s", evt.GearDropRarity or "SSR", relicEn) or ""
		BossVictoryLootText.Text = string.format(
			"+%d %s\n+%d Gems · +%d Coins\n+%d Trait Tokens · +%d Star Frags%s",
			evt.Stones or 0,
			eEn.Stone,
			evt.Gems or 0,
			evt.Gold or 0,
			evt.TraitTokens or 0,
			evt.StarFragments or 0,
			relicLine
		)
		if NextWaveBtnLabel then NextWaveBtnLabel.Text = "Wave " .. tostring(LastVictoryWave + 1) end
		if RepeatWaveBtnLabel then RepeatWaveBtnLabel.Text = "Repeat W." .. tostring(LastVictoryWave) end
		BossVictoryOverlay.Visible = true
		playModalPopIn(BossVictoryCard)
	elseif evt.Type == "Attack" then
		if type(evt.AttackerId) == "string" and string.sub(evt.AttackerId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.AttackerId, 6))
			local card = slot and SquadCards[slot]
			if card and evt.AttackerEnergy then
				updateCardEnergyState(card, evt.AttackerEnergy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		elseif type(evt.TargetId) == "string" and string.sub(evt.TargetId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.TargetId, 6))
			local card = slot and SquadCards[slot]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp((evt.RemainingHP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 1)
				if evt.TargetEnergy then
					updateCardEnergyState(card, evt.TargetEnergy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
				end
			end
		end
	elseif evt.Type == "Ultimate" or evt.Type == "ActiveSkill" or evt.Type == "BossSkill" or evt.Type == "BossUltimate" then
		for _, h in ipairs(evt.Heroes or {}) do
			local card = SquadCards[h.SlotIndex]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp((h.HP or 0) / math.max(1, h.MaxHP or 1), 0, 1), 1)
				updateCardEnergyState(card, h.Energy or 0, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		end
	elseif evt.Type == "StateSync" then
		IsPausedState = evt.IsPaused == true
		CurrentSpeedState = evt.Speed or 1
		IsAutoState = evt.AutoBattle == true
		PauseBtn.Text = IsPausedState and "▶" or "II"
		SpeedBtnLabel.Text = tostring(CurrentSpeedState) .. "x"
		AutoBtnLabel.Text = IsAutoState and "ON" or "OFF"
		AutoBtnLabel.TextColor3 = IsAutoState and THEME.GoldBright or THEME.TextMuted
		AutoBtn.ImageColor3 = IsAutoState and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(145, 150, 170)
		AutoBtn.ImageTransparency = IsAutoState and 0 or 0.25
		if ActiveModal == "Settings" then
			renderModal()
		end
	elseif evt.Type == "WaveClear" then
		local gearEn = evt.GearDropThai and (THAI_TO_EN_MAP[evt.GearDropThai] or "Mystic Gear") or nil
		local bonus = gearEn and (" · Drop: " .. gearEn) or ""
		showToast(string.format("Wave %d Cleared! +%d Coins%s", evt.Wave or 1, evt.Gold or 0, bonus))
	end
end)

task.spawn(function()
	local initialProfile = RequestInitialDataFn:InvokeServer()
	if initialProfile then
		updateProfileHUD(initialProfile)
	end
end)

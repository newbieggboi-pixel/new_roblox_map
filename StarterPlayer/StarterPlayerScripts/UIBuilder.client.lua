--!strict
--[[
	StarterPlayer/StarterPlayerScripts/UIBuilder.client.lua
	Modern Floating Dark-Glass Fantasy RPG HUD — 100% English Localization & Category Typography
	- Controls & Summon Sheet (1024x1024): rbxassetid://136673251491201 (frameless sprites, no boxy borders)
	- UI Kit Atlas (1024x576): rbxassetid://138819673915853
	- Full-Height Open Battlefield (Y = 0..0.69) behind frameless floating Top HUD & Left Navigation
	- Category Fonts: BuilderSansBold/GothamMedium (general UI), Antique + Gold Gradient (Victory/Boss/Summon)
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

-- Hide mobile virtual controls & default CoreGui so party cards and Summon portal remain unobstructed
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

-- Enforce 4th party hero (GreenSparkHero) on Row 3 (Y = 768, 256x256) of Hero Sprite Sheet (rbxassetid://75482847292782)
SpriteConfig.HeroRows.GreenSparkHero = 3

local function applyHeroPortrait(img: ImageLabel, heroId: string, col: number?)
	SpriteAnimator.ApplyPortrait(img, heroId, col)
	if heroId == "GreenSparkHero" then
		local c = col or SpriteConfig.Columns.IDLE
		img.Image = SpriteConfig.MasterSheetId or ""
		img.ImageRectOffset = Vector2.new(c * 256, 768)
		img.ImageRectSize = Vector2.new(256, 256)
	end
end

local function isNumericAssetId(id: string?): boolean
	if type(id) ~= "string" then return false end
	return string.match(id, "^rbxassetid://%d+$") ~= nil
end

-- ==================== CATEGORY TYPOGRAPHY & FULL ENGLISH LOCALIZATION ====================
local FONTS = {
	Body = Enum.Font.GothamMedium,
	Heading = Enum.Font.BuilderSansBold,
	EpicSerif = Enum.Font.Antique,
	Arcade = Enum.Font.FredokaOne,
}

local function applyEpicSerifStyle(lbl: TextLabel, goldGradient: boolean?)
	lbl.Font = FONTS.EpicSerif
	lbl.TextStrokeColor3 = Color3.fromRGB(10, 8, 18)
	lbl.TextStrokeTransparency = 0.22
	if goldGradient ~= false then
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		local oldGrad = lbl:FindFirstChildOfClass("UIGradient")
		if oldGrad then oldGrad:Destroy() end
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 210)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(238, 203, 126)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(196, 148, 68)),
		})
		g.Parent = lbl
	end
end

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

local ELEMENT_EN: { [string]: { Name: string, Stone: string } } = {
	Fire = { Name = "Fire", Stone = "Fire Stones" },
	Water = { Name = "Water", Stone = "Water Stones" },
	Wind = { Name = "Wind", Stone = "Wind Stones" },
	Light = { Name = "Light", Stone = "Light Stones" },
	Dark = { Name = "Dark", Stone = "Dark Stones" },
}

local SLOT_EN: { [string]: { Name: string, Short: string, Focus: string } } = {
	Weapon = { Name = "Weapon", Short = "Weapon", Focus = "ATK · ATK% · Crit Rate" },
	Armor = { Name = "Armor", Short = "Armor", Focus = "HP · HP% · DEF" },
	Relic = { Name = "Relic", Short = "Relic", Focus = "Energy% · ASPD% · Crit DMG%" },
}

local RARITY_SKILL_CAT_EN: { [string]: string } = {
	R = "Basic Skill",
	SR = "Active Skill",
	SSR = "Burst Skill",
	UR = "Ultimate",
}

local RARITY_READY_EN: { [string]: string } = {
	R = "Skill Ready",
	SR = "Skill Ready",
	SSR = "Skill Ready",
	UR = "Ultimate Ready",
}

local TRAIT_RARITY_EN: { [string]: string } = {
	Common = "Common",
	Rare = "Rare",
	Epic = "Epic",
	Mythic = "Mythic",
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
	VanguardIron = {
		Name = "Vanguard Iron Set",
		Bonus = "+12% HP · +12% DEF",
		PassiveName = "Opening Bulwark",
		PassiveDesc = "Reduces incoming damage by 10% during the first 10s of each wave.",
	},
	ArcaneMystic = {
		Name = "Arcane Mystic Set",
		Bonus = "+16% ATK · +15% Energy Gain",
		PassiveName = "Arcane Reflow",
		PassiveDesc = "Restores +15% Energy immediately after casting a skill or ultimate.",
	},
	SunfirePaladin = {
		Name = "Sunfire Paladin Set",
		Bonus = "+22% ATK · +20% HP",
		PassiveName = "Solar Scorch",
		PassiveDesc = "Critical hits ignite enemies for bonus burn damage equal to 25% ATK.",
	},
	ShadowMonarch = {
		Name = "Shadow Monarch Set",
		Bonus = "+35% ATK · +18% Crit Rate · +25% Crit DMG",
		PassiveName = "Soul Devourer",
		PassiveDesc = "Ignores 30% DEF and grants 12% lifesteal against enemies below 50% HP.",
	},
	CelestialArchangel = {
		Name = "Celestial Archangel Set",
		Bonus = "+35% HP · +30% DEF · +25% Energy Gain",
		PassiveName = "Divine Aegis",
		PassiveDesc = "Survives lethal damage once per wave with a 35% Max HP shield and 1.5s invulnerability.",
	},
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

local function getHeroUltEn(heroId: string?): string
	if heroId and HERO_ULT_EN[heroId] then return HERO_ULT_EN[heroId] end
	return "Signature Skill"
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
	-- Translate common server notifications into clean English
	if string.find(raw, "เพชรไม่เพียงพอ", 1, true) then return "Not enough Gems!" end
	if string.find(raw, "ทองไม่เพียงพอ", 1, true) then return "Not enough Gold!" end
	if string.find(raw, "หินสุ่มนิสัย", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Trait Tokens!" end
	if string.find(raw, "เศษดาว", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Star Fragments!" end
	if string.find(raw, "ร่างซ้ำ", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Hero Copies!" end
	if string.find(raw, "ชิ้นซ้ำ", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough duplicate gear for Limit Break!" end
	if string.find(raw, "จัดทีมที่ดีที่สุด", 1, true) or string.find(raw, "จัดตัวที่ดีที่สุด", 1, true) then return "Auto-equipped your strongest squad!" end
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
	-- Strip any remaining non-ASCII Thai characters gracefully if an unknown server message arrives
	if string.find(raw, "[\224-\239]") then
		return "Action completed!"
	end
	return raw
end

type KitRect = {
	Atlas: string?,
	Offset: Vector2,
	Size: Vector2,
	SliceCenter: Rect?,
}

local UI_KIT_RECTS: { [string]: KitRect } = {
	-- Section 1: Frames & Modals (Top-Left · 1024x576)
	MainModalFrame = {
		Offset = Vector2.new(30, 129),
		Size = Vector2.new(315, 184),
		SliceCenter = Rect.new(54, 48, 261, 146),
	},
	VictoryModalFrame = {
		Offset = Vector2.new(365, 155),
		Size = Vector2.new(165, 142),
		SliceCenter = Rect.new(28, 48, 137, 118),
	},

	-- Section 2: Mode Selection Cards (Top-Right · 1024x576)
	CardExpedition = { Offset = Vector2.new(563, 131), Size = Vector2.new(138, 189) },
	CardElementalTrial = { Offset = Vector2.new(700, 118), Size = Vector2.new(156, 207) },
	CardVoidTower = { Offset = Vector2.new(855, 131), Size = Vector2.new(138, 189) },

	-- Section 3: Special Buttons & Controls (1024x1024 Square Sheet rbxassetid://136673251491201)
	CosmicSummonBtn = {
		Atlas = ControlsAtlas,
		Offset = Vector2.new(30, 230),
		Size = Vector2.new(455, 545),
	},
	ConfirmBtn = {
		Atlas = ControlsAtlas,
		Offset = Vector2.new(545, 265),
		Size = Vector2.new(425, 120),
	},
	CancelBtn = {
		Atlas = ControlsAtlas,
		Offset = Vector2.new(545, 420),
		Size = Vector2.new(425, 115),
	},
	AutoToggle = {
		Atlas = ControlsAtlas,
		Offset = Vector2.new(545, 575),
		Size = Vector2.new(425, 100),
	},
	SpeedPill = {
		Atlas = ControlsAtlas,
		Offset = Vector2.new(545, 705),
		Size = Vector2.new(425, 100),
	},
	IconGear = { Offset = Vector2.new(338, 381), Size = Vector2.new(22, 22) },
	IconBookmark = { Offset = Vector2.new(338, 412), Size = Vector2.new(22, 21) },
	IconStats = { Offset = Vector2.new(338, 443), Size = Vector2.new(22, 20) },
	IconSpeaker = { Offset = Vector2.new(338, 474), Size = Vector2.new(22, 21) },
	IconQuestion = { Offset = Vector2.new(338, 504), Size = Vector2.new(22, 22) },

	-- Section 4: Health Bars, Gauges & Boss HUD (Bottom-Center)
	DragonBossCrest = { Offset = Vector2.new(404, 372), Size = Vector2.new(52, 61) },
	BossHpBar = {
		Offset = Vector2.new(448, 396),
		Size = Vector2.new(162, 24),
		SliceCenter = Rect.new(12, 6, 150, 18),
	},
	BossHpBarFull = { Offset = Vector2.new(404, 372), Size = Vector2.new(206, 61) },
	HpBarWithHeart = { Offset = Vector2.new(408, 450), Size = Vector2.new(122, 23) },
	HpBarTrack = { Offset = Vector2.new(408, 464), Size = Vector2.new(122, 9) },
	UltimateReadyBar = { Offset = Vector2.new(398, 490), Size = Vector2.new(132, 37) },
	WaveOrbitalGauge = { Offset = Vector2.new(542, 459), Size = Vector2.new(67, 74) },

	-- Section 5: 6 Role Diamond Badges & 5 Glowing Element Orbs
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

	-- Section 6: 3 Currency Pills & 6 Gold-Trimmed Square Item Slot Frames (Bottom-Right)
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
	Arcane = { RectKey = "RoleArcane", NameEN = "ARCANE MAGE" },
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
	Surface1 = Color3.fromRGB(16, 20, 35),
	Surface2 = Color3.fromRGB(24, 30, 52),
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

local function applyAtlasRect(img: ImageLabel | ImageButton, rectKey: string, useSlice: boolean?)
	local rect = UI_KIT_RECTS[rectKey]
	if not rect then return end
	img.BackgroundTransparency = 1
	img.Image = rect.Atlas or UIKitAtlas or ""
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

local function addCorner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addPixelStroke(parent: Instance, color: Color3, thickness: number?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

-- Tactile Spring Bounce (0.90x -> 1.06x -> 1.00x Back overshoot + Sound)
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

-- Modal Pop-in (0.80 -> 1.00 Back overshoot)
local function playModalPopIn(frame: GuiObject, delaySec: number?)
	local uiScale = frame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	uiScale.Scale = 0.80
	uiScale.Parent = frame
	local function trigger()
		if not frame.Parent then return end
		TweenService:Create(uiScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1.00,
		}):Play()
	end
	if delaySec and delaySec > 0 then
		task.delay(delaySec, trigger)
	else
		trigger()
	end
end

-- Periodic 3.2s Champagne-Gold Diagonal Sheen Sweep (used only on non-sprite cards/frames)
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
	lbl.Font = props.Font or FONTS.Heading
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

-- ==================== 1. FRAMELESS FLOATING TOP HUD (ZERO BOXY BORDERS) ====================
-- Image-backed action buttons use pure custom sprites from ControlsAtlas (136673251491201) with zero UIStroke boxes
local function createKitActionButton(parent: Instance, props: {
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	Style: string?, -- "Confirm" | "Cancel"
	TextColor: Color3?,
	MaxTextSize: number?,
	Sfx: string?,
	ZIndex: number?,
}): (ImageButton, TextLabel)
	local isConfirm = (props.Style ~= "Cancel")
	local btn = Instance.new("ImageButton")
	btn.Size = props.Size
	btn.Position = props.Position or UDim2.new(0, 0, 0, 0)
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Image = ControlsAtlas or ""
	btn.ScaleType = Enum.ScaleType.Fit
	if isConfirm then
		btn.ImageRectOffset = Vector2.new(545, 265)
		btn.ImageRectSize = Vector2.new(425, 120)
	else
		btn.ImageRectOffset = Vector2.new(545, 420)
		btn.ImageRectSize = Vector2.new(425, 115)
	end
	if props.ZIndex then
		btn.ZIndex = props.ZIndex
	end
	btn.Parent = parent

	-- Soft inset pill matches sprite interior cleanly without adding any outer border or boxy stroke
	local mask = Instance.new("Frame")
	mask.Name = "LabelInset"
	mask.AnchorPoint = Vector2.new(0.5, 0.5)
	mask.Position = UDim2.fromScale(0.45, 0.5)
	mask.Size = UDim2.fromScale(0.62, 0.48)
	mask.BackgroundColor3 = isConfirm and Color3.fromRGB(94, 76, 52) or Color3.fromRGB(26, 32, 50)
	mask.BackgroundTransparency = 0.08
	mask.BorderSizePixel = 0
	mask.ZIndex = btn.ZIndex + 1
	mask.Parent = btn
	addCorner(mask, 8)

	local lbl = createText(btn, {
		Text = props.Text,
		Size = UDim2.fromScale(0.72, 0.68),
		Position = UDim2.fromScale(0.09, 0.16),
		TextSize = props.MaxTextSize or 13,
		Font = FONTS.Heading,
		Color = props.TextColor or (isConfirm and Color3.fromRGB(255, 248, 228) or THEME.TextMain),
		XAlign = Enum.TextXAlignment.Center,
		Scaled = true,
		MinTextSize = 8,
		MaxTextSize = props.MaxTextSize or 14,
	})
	lbl.TextStrokeColor3 = Color3.fromRGB(10, 12, 22)
	lbl.TextStrokeTransparency = 0.35
	lbl.ZIndex = btn.ZIndex + 2

	attachSpringBounce(btn, props.Sfx or (isConfirm and "SummonChime" or "UIClick"))
	return btn, lbl
end

-- Frameless transparent TopHUD container floating directly over the open battlefield sky
local TopHUD = Instance.new("Frame")
TopHUD.Name = "TopBar"
TopHUD.Size = UDim2.new(1, 0, 0.115, 0)
TopHUD.Position = UDim2.fromScale(0, 0)
TopHUD.BackgroundTransparency = 1
TopHUD.BorderSizePixel = 0
TopHUD.ZIndex = 20
TopHUD.Parent = Root

local TopPad = Instance.new("UIPadding")
TopPad.PaddingTop = UDim.new(0, 8)
TopPad.PaddingBottom = UDim.new(0, 4)
TopPad.PaddingLeft = UDim.new(0, 96) -- Clears top-left Roblox CoreGui menu icon
TopPad.PaddingRight = UDim.new(0, 14)
TopPad.Parent = TopHUD

local TopLayout = Instance.new("UIListLayout")
TopLayout.FillDirection = Enum.FillDirection.Horizontal
TopLayout.VerticalAlignment = Enum.VerticalAlignment.Center
TopLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
TopLayout.SortOrder = Enum.SortOrder.LayoutOrder
TopLayout.Padding = UDim.new(0.008, 0)
TopLayout.Parent = TopHUD

-- Floating dark-glass Level & EXP pill (translucent, no heavy boxy outline)
local LevelBox = Instance.new("Frame")
LevelBox.Name = "LevelBox"
LevelBox.LayoutOrder = 1
LevelBox.Size = UDim2.fromScale(0.17, 0.92)
LevelBox.BackgroundColor3 = Color3.fromRGB(14, 18, 32)
LevelBox.BackgroundTransparency = 0.35
LevelBox.BorderSizePixel = 0
LevelBox.Parent = TopHUD
addCorner(LevelBox, 10)
addPixelStroke(LevelBox, THEME.Gold, 1, 0.45)

local LevelLabel = createText(LevelBox, {
	Text = "★ Level 1",
	Size = UDim2.fromScale(0.90, 0.50),
	Position = UDim2.fromScale(0.06, 0.06),
	TextSize = 14,
	Font = FONTS.Heading,
	Color = THEME.GoldBright,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 15,
})
LevelLabel.TextStrokeColor3 = Color3.fromRGB(8, 10, 18)
LevelLabel.TextStrokeTransparency = 0.35

local ExpTrack = Instance.new("Frame")
ExpTrack.Size = UDim2.fromScale(0.88, 0.22)
ExpTrack.Position = UDim2.fromScale(0.06, 0.65)
ExpTrack.BackgroundColor3 = Color3.fromRGB(8, 10, 20)
ExpTrack.BackgroundTransparency = 0.2
ExpTrack.BorderSizePixel = 0
ExpTrack.Parent = LevelBox
addCorner(ExpTrack, 99)

local ExpFill = Instance.new("Frame")
ExpFill.Size = UDim2.fromScale(0.1, 1)
ExpFill.BackgroundColor3 = THEME.Primary
ExpFill.BorderSizePixel = 0
ExpFill.Parent = ExpTrack
addCorner(ExpFill, 99)

-- Floating Currency Pills (Gems, Gold, Summon Tickets) from UIKitAtlas Section 6
local function createCurrencyPill(rectKey: string, layoutOrder: number, widthScale: number, initialText: string, textColor: Color3): TextLabel
	local holder = Instance.new("Frame")
	holder.Name = rectKey .. "Pill"
	holder.LayoutOrder = layoutOrder
	holder.Size = UDim2.fromScale(widthScale, 0.90)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Parent = TopHUD

	local pillImg = Instance.new("ImageLabel")
	pillImg.Name = "PillArt"
	pillImg.Size = UDim2.fromScale(1, 1)
	pillImg.BackgroundTransparency = 1
	pillImg.ZIndex = 21
	pillImg.Parent = holder
	applyAtlasRect(pillImg, rectKey, false)

	local numCover = Instance.new("Frame")
	numCover.Name = "ValueBackdrop"
	numCover.AnchorPoint = Vector2.new(0, 0.5)
	numCover.Position = UDim2.fromScale(0.28, 0.5)
	numCover.Size = UDim2.fromScale(0.56, 0.54)
	numCover.BackgroundColor3 = Color3.fromRGB(15, 19, 34)
	numCover.BackgroundTransparency = 0.08
	numCover.BorderSizePixel = 0
	numCover.ZIndex = 22
	numCover.Parent = holder
	addCorner(numCover, 6)

	local valueLbl = createText(numCover, {
		Text = initialText,
		Size = UDim2.fromScale(0.94, 0.90),
		Position = UDim2.fromScale(0.03, 0.05),
		TextSize = 13,
		Font = FONTS.Heading,
		Color = textColor,
		XAlign = Enum.TextXAlignment.Center,
		Scaled = true,
		MinTextSize = 8,
		MaxTextSize = 14,
	})
	valueLbl.ZIndex = 23
	return valueLbl
end

local GemsLabel = createCurrencyPill("CurrencyGems", 2, 0.135, "3,600", Color3.fromRGB(186, 230, 253))
local GoldLabel = createCurrencyPill("CurrencyGold", 3, 0.135, "1,500", THEME.GoldBright)
local TicketLabel = createCurrencyPill("CurrencyTicket", 4, 0.12, "36", Color3.fromRGB(233, 213, 255))

-- Frameless Top-Right Sprite Controls (Pause, Speed, Auto) from ControlsAtlas (136673251491201) — ZERO UIStroke borders
local function createTopControlSprite(
	name: string,
	rectOffset: Vector2,
	rectSize: Vector2,
	layoutOrder: number,
	widthScale: number,
	initialText: string,
	maskPosX: number,
	maskWidth: number,
	textColor: Color3
): (ImageButton, TextLabel)
	local btn = Instance.new("ImageButton")
	btn.Name = name .. "Control"
	btn.LayoutOrder = layoutOrder
	btn.Size = UDim2.fromScale(widthScale, 0.92)
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Image = ControlsAtlas or ""
	btn.ImageRectOffset = rectOffset
	btn.ImageRectSize = rectSize
	btn.ScaleType = Enum.ScaleType.Fit
	btn.ZIndex = 21
	btn.Parent = TopHUD

	local cover = Instance.new("Frame")
	cover.AnchorPoint = Vector2.new(0, 0.5)
	cover.Position = UDim2.fromScale(maskPosX, 0.5)
	cover.Size = UDim2.fromScale(maskWidth, 0.48)
	cover.BackgroundColor3 = Color3.fromRGB(18, 23, 38)
	cover.BackgroundTransparency = 0.08
	cover.BorderSizePixel = 0
	cover.ZIndex = 22
	cover.Parent = btn
	addCorner(cover, 8)

	local lbl = createText(cover, {
		Text = initialText,
		Size = UDim2.fromScale(0.96, 0.90),
		Position = UDim2.fromScale(0.02, 0.05),
		TextSize = 12,
		Font = FONTS.Heading,
		Color = textColor,
		XAlign = Enum.TextXAlignment.Center,
		Scaled = true,
		MinTextSize = 7,
		MaxTextSize = 13,
	})
	lbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 18)
	lbl.TextStrokeTransparency = 0.35
	lbl.ZIndex = 23

	attachSpringBounce(btn, "UIClick")
	return btn, lbl
end

local PauseBtn, PauseBtnLabel = createTopControlSprite("CancelBtn", Vector2.new(545, 420), Vector2.new(425, 115), 5, 0.105, "Pause", 0.14, 0.62, THEME.TextMain)
local SpeedBtn, SpeedBtnLabel = createTopControlSprite("SpeedPill", Vector2.new(545, 705), Vector2.new(425, 100), 6, 0.13, "Speed 1x", 0.09, 0.64, THEME.GoldBright)
local AutoBtn, AutoBtnLabel = createTopControlSprite("AutoToggle", Vector2.new(545, 575), Vector2.new(425, 100), 7, 0.145, "Auto: ON", 0.08, 0.58, THEME.GoldBright)

PauseBtn.MouseButton1Click:Connect(function()
	BattleCommand:FireServer({ Command = "TogglePause" })
end)
SpeedBtn.MouseButton1Click:Connect(function()
	BattleCommand:FireServer({ Command = "CycleSpeed" })
end)
AutoBtn.MouseButton1Click:Connect(function()
	BattleCommand:FireServer({ Command = "ToggleAuto" })
end)

-- ==================== 2. FLOATING LEFT NAVIGATION PILLS (NO BOXY OUTER SIDEBAR WALL) ====================
local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.fromScale(0.102, 0.55)
Sidebar.Position = UDim2.fromScale(0.006, 0.125)
Sidebar.BackgroundTransparency = 1
Sidebar.BorderSizePixel = 0
Sidebar.ZIndex = 18
Sidebar.Parent = Root

local SidePad = Instance.new("UIPadding")
SidePad.PaddingTop = UDim.new(0.015, 0)
SidePad.PaddingBottom = UDim.new(0.015, 0)
SidePad.PaddingLeft = UDim.new(0.04, 0)
SidePad.PaddingRight = UDim.new(0.04, 0)
SidePad.Parent = Sidebar

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0.02, 0)
SideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
SideLayout.VerticalAlignment = Enum.VerticalAlignment.Center
SideLayout.SortOrder = Enum.SortOrder.LayoutOrder
SideLayout.Parent = Sidebar

local MenuTabs = {
	{ Key = "Play", IconKey = "IconStats", Label = "Play" },
	{ Key = "Heroes", IconKey = "IconBookmark", Label = "Heroes" },
	{ Key = "Bag", IconKey = "IconGear", Label = "Bag" },
	{ Key = "Summon", IconKey = "CosmicSummonBtn", Label = "Summon" },
	{ Key = "Modes", IconKey = "IconQuestion", Label = "Stages" },
}

local SidebarButtons: { [string]: TextButton } = {}
local SidebarBadges: { [string]: TextLabel } = {}

-- ==================== 3. FULL-HEIGHT OPEN 2D BATTLEFIELD (Y = 0..0.69) ====================
local ArenaContainer = Instance.new("Frame")
ArenaContainer.Name = "BattleArena"
ArenaContainer.Size = UDim2.fromScale(1, 0.69)
ArenaContainer.Position = UDim2.fromScale(0, 0)
ArenaContainer.BackgroundColor3 = Color3.fromRGB(13, 17, 32)
ArenaContainer.ClipsDescendants = true
ArenaContainer.BorderSizePixel = 0
ArenaContainer.ZIndex = 1
ArenaContainer.Parent = Root

-- Single Clean Top-Center Floating Wave Header (below floating TopHUD, well above hero health bars)
local WaveContainer = Instance.new("Frame")
WaveContainer.Name = "WaveIndicator"
WaveContainer.AnchorPoint = Vector2.new(0.5, 0)
WaveContainer.Size = UDim2.fromScale(0.28, 0.115)
WaveContainer.Position = UDim2.new(0.52, 0, 0.168, 0)
WaveContainer.BackgroundColor3 = Color3.fromRGB(14, 18, 34)
WaveContainer.BackgroundTransparency = 0.34
WaveContainer.BorderSizePixel = 0
WaveContainer.ZIndex = 34
WaveContainer.Parent = ArenaContainer
addCorner(WaveContainer, 12)
addPixelStroke(WaveContainer, THEME.Gold, 1, 0.45)
local waveSizeConstraint = Instance.new("UISizeConstraint")
waveSizeConstraint.MinSize = Vector2.new(175, 34)
waveSizeConstraint.MaxSize = Vector2.new(330, 56)
waveSizeConstraint.Parent = WaveContainer

local WaveRingHolder = Instance.new("Frame")
WaveRingHolder.AnchorPoint = Vector2.new(0, 0.5)
WaveRingHolder.Size = UDim2.fromScale(0.18, 0.88)
WaveRingHolder.Position = UDim2.fromScale(0.03, 0.5)
WaveRingHolder.BackgroundTransparency = 1
WaveRingHolder.ZIndex = 35
WaveRingHolder.Parent = WaveContainer
local waveRingRatio = Instance.new("UIAspectRatioConstraint")
waveRingRatio.AspectRatio = 1
waveRingRatio.Parent = WaveRingHolder

local WaveRingImg = Instance.new("ImageLabel")
WaveRingImg.Name = "WaveOrbitalArt"
WaveRingImg.Size = UDim2.fromScale(1, 1)
WaveRingImg.BackgroundTransparency = 1
WaveRingImg.ZIndex = 35
WaveRingImg.Parent = WaveRingHolder
applyAtlasRect(WaveRingImg, "WaveOrbitalGauge", false)

local WaveRingCenter = Instance.new("Frame")
WaveRingCenter.AnchorPoint = Vector2.new(0.5, 0.5)
WaveRingCenter.Position = UDim2.fromScale(0.5, 0.5)
WaveRingCenter.Size = UDim2.fromScale(0.68, 0.68)
WaveRingCenter.BackgroundColor3 = Color3.fromRGB(14, 18, 32)
WaveRingCenter.BorderSizePixel = 0
WaveRingCenter.ZIndex = 36
WaveRingCenter.Parent = WaveRingHolder
addCorner(WaveRingCenter, 999)

local WaveRingNum = createText(WaveRingCenter, {
	Text = "W1",
	Size = UDim2.fromScale(0.92, 0.84),
	Position = UDim2.fromScale(0.04, 0.08),
	TextSize = 12,
	Font = FONTS.Heading,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 13,
})
WaveRingNum.ZIndex = 37

local WaveLabel = createText(WaveContainer, {
	Text = "WAVE 1",
	Size = UDim2.fromScale(0.74, 0.52),
	Position = UDim2.fromScale(0.23, 0.06),
	TextSize = 16,
	Font = FONTS.EpicSerif,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Left,
	Scaled = true,
	MinTextSize = 9,
	MaxTextSize = 18,
})
WaveLabel.ZIndex = 35
applyEpicSerifStyle(WaveLabel, true)

local BossCountdownLabel = createText(WaveContainer, {
	Text = "Boss in 4 waves",
	Size = UDim2.fromScale(0.74, 0.36),
	Position = UDim2.fromScale(0.23, 0.58),
	TextSize = 11,
	Font = FONTS.Body,
	Color = Color3.fromRGB(251, 146, 162),
	XAlign = Enum.TextXAlignment.Left,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 12,
})
BossCountdownLabel.ZIndex = 35

local LeftSpawnZone = Instance.new("Frame")
LeftSpawnZone.Name = "LeftSpawnZone"
LeftSpawnZone.Size = UDim2.fromScale(0.385, 0.64)
LeftSpawnZone.Position = UDim2.fromScale(0.118, 0.32)
LeftSpawnZone.BackgroundTransparency = 1
LeftSpawnZone.ZIndex = 6
LeftSpawnZone.Parent = ArenaContainer

local RightSpawnZone = Instance.new("Frame")
RightSpawnZone.Name = "RightSpawnZone"
RightSpawnZone.Size = UDim2.fromScale(0.42, 0.64)
RightSpawnZone.Position = UDim2.fromScale(0.54, 0.32)
RightSpawnZone.BackgroundTransparency = 1
RightSpawnZone.ZIndex = 6
RightSpawnZone.Parent = ArenaContainer

-- ==================== 3A. TOP-CENTER DRAGON-CREST RAID BOSS HP + SHIELD + RAGE GAUGE HUD ====================
local BossHudFrame = Instance.new("Frame")
BossHudFrame.Name = "BossHudFrame"
BossHudFrame.AnchorPoint = Vector2.new(0.5, 0)
BossHudFrame.Position = UDim2.new(0.52, 0, 0.165, 0)
BossHudFrame.Size = UDim2.fromScale(0.56, 0.21)
BossHudFrame.BackgroundColor3 = Color3.fromRGB(13, 16, 28)
BossHudFrame.BackgroundTransparency = 0.22
BossHudFrame.Visible = false
BossHudFrame.ZIndex = 36
BossHudFrame.Parent = ArenaContainer
local bossHudConstraint = Instance.new("UISizeConstraint")
bossHudConstraint.MinSize = Vector2.new(260, 52)
bossHudConstraint.MaxSize = Vector2.new(520, 78)
bossHudConstraint.Parent = BossHudFrame
addCorner(BossHudFrame, 12)
addPixelStroke(BossHudFrame, THEME.Gold, 1.5, 0.25)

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
	Text = "BOSS W.1 · Inferno Dragon Emperor",
	Size = UDim2.fromScale(0.49, 0.34),
	Position = UDim2.fromScale(0.15, 0.06),
	TextSize = 15,
	Font = FONTS.EpicSerif,
	Color = THEME.GoldBright,
	Scaled = true,
	MinTextSize = 9,
	MaxTextSize = 17,
})
applyEpicSerifStyle(BossHudTitle, true)

local BossHudHpText = createText(BossHudFrame, {
	Text = "3,400 / 3,400",
	Size = UDim2.fromScale(0.32, 0.30),
	Position = UDim2.fromScale(0.65, 0.08),
	TextSize = 12,
	Font = FONTS.Heading,
	Color = Color3.fromRGB(254, 205, 211),
	XAlign = Enum.TextXAlignment.Right,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 13,
})

local BossHpTrack = Instance.new("Frame")
BossHpTrack.Size = UDim2.fromScale(0.82, 0.25)
BossHpTrack.Position = UDim2.fromScale(0.15, 0.42)
BossHpTrack.BackgroundColor3 = Color3.fromRGB(9, 6, 17)
BossHpTrack.BorderSizePixel = 0
BossHpTrack.ClipsDescendants = true
BossHpTrack.Parent = BossHudFrame
addCorner(BossHpTrack, 4)

local BossHpFrameArt = Instance.new("ImageLabel")
BossHpFrameArt.Name = "BossHpBarArt"
BossHpFrameArt.Size = UDim2.fromScale(1, 1)
BossHpFrameArt.BackgroundTransparency = 1
BossHpFrameArt.ImageTransparency = 0.25
BossHpFrameArt.ZIndex = 39
BossHpFrameArt.Parent = BossHpTrack
applyAtlasRect(BossHpFrameArt, "BossHpBar", true)

local BossHpFill = Instance.new("Frame")
BossHpFill.Size = UDim2.fromScale(1, 0.72)
BossHpFill.Position = UDim2.fromScale(0, 0.14)
BossHpFill.BackgroundColor3 = Color3.fromRGB(225, 29, 72)
BossHpFill.BorderSizePixel = 0
BossHpFill.ZIndex = 37
BossHpFill.Parent = BossHpTrack
addCorner(BossHpFill, 3)

local BossShieldFill = Instance.new("Frame")
BossShieldFill.AnchorPoint = Vector2.new(1, 0)
BossShieldFill.Position = UDim2.fromScale(1, 0.14)
BossShieldFill.Size = UDim2.fromScale(0, 0.72)
BossShieldFill.BackgroundColor3 = THEME.GoldBright
BossShieldFill.BorderSizePixel = 0
BossShieldFill.ZIndex = 38
BossShieldFill.Parent = BossHpTrack
addCorner(BossShieldFill, 3)

local BossRageText = createText(BossHudFrame, {
	Text = "RAGE 0%",
	Size = UDim2.fromScale(0.16, 0.24),
	Position = UDim2.fromScale(0.15, 0.71),
	TextSize = 11,
	Font = FONTS.Heading,
	Color = THEME.Gold,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 12,
})

local BossRageTrack = Instance.new("Frame")
BossRageTrack.Size = UDim2.fromScale(0.46, 0.14)
BossRageTrack.Position = UDim2.fromScale(0.32, 0.76)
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
	Position = UDim2.fromScale(0.79, 0.71),
	TextSize = 10,
	Font = FONTS.Body,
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
BossWarningBanner.Position = UDim2.new(0.52, 0, 0.36, 0)
BossWarningBanner.Size = UDim2.fromScale(0.50, 0.16)
BossWarningBanner.BackgroundColor3 = Color3.fromRGB(88, 10, 26)
BossWarningBanner.BackgroundTransparency = 0.12
BossWarningBanner.Visible = false
BossWarningBanner.ZIndex = 58
BossWarningBanner.Parent = ArenaContainer
addCorner(BossWarningBanner, 10)
addPixelStroke(BossWarningBanner, THEME.GoldBright, 1.5, 0.15)

local BossWarningTitle = createText(BossWarningBanner, {
	Text = "WARNING: BOSS ULTIMATE INCOMING!",
	Size = UDim2.fromScale(0.94, 0.50),
	Position = UDim2.fromScale(0.03, 0.06),
	TextSize = 18,
	Font = FONTS.EpicSerif,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 10,
	MaxTextSize = 20,
})
applyEpicSerifStyle(BossWarningTitle, true)

local BossWarningSub = createText(BossWarningBanner, {
	Text = "",
	Size = UDim2.fromScale(0.94, 0.38),
	Position = UDim2.fromScale(0.03, 0.56),
	TextSize = 13,
	Font = FONTS.Body,
	Color = THEME.TextMain,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 14,
})

-- ==================== 3A-3. WINGED OBSIDIAN-GOLD BOSS VICTORY LOOT MODAL ====================
local BossVictoryOverlay = Instance.new("Frame")
BossVictoryOverlay.Name = "BossVictoryOverlay"
BossVictoryOverlay.Size = UDim2.fromScale(1, 1)
BossVictoryOverlay.BackgroundColor3 = Color3.fromRGB(4, 6, 14)
BossVictoryOverlay.BackgroundTransparency = 0.25
BossVictoryOverlay.Visible = false
BossVictoryOverlay.ZIndex = 62
BossVictoryOverlay.Parent = ArenaContainer

local BossVictoryCard = Instance.new("Frame")
BossVictoryCard.AnchorPoint = Vector2.new(0.5, 0.5)
BossVictoryCard.Position = UDim2.fromScale(0.5, 0.54)
BossVictoryCard.Size = UDim2.fromScale(0.76, 0.80)
BossVictoryCard.BackgroundTransparency = 1
BossVictoryCard.ClipsDescendants = false
BossVictoryCard.ZIndex = 63
BossVictoryCard.Parent = BossVictoryOverlay
local victorySizeCon = Instance.new("UISizeConstraint")
victorySizeCon.MaxSize = Vector2.new(510, 326)
victorySizeCon.Parent = BossVictoryCard

local VictoryArtFrame = Instance.new("ImageLabel")
VictoryArtFrame.Name = "VictoryModalFrameArt"
VictoryArtFrame.Size = UDim2.fromScale(1, 1)
VictoryArtFrame.Position = UDim2.fromScale(0, 0)
VictoryArtFrame.BackgroundTransparency = 1
VictoryArtFrame.ZIndex = 63
VictoryArtFrame.Parent = BossVictoryCard
applyAtlasRect(VictoryArtFrame, "VictoryModalFrame", true)

local VictoryInnerPanel = Instance.new("Frame")
VictoryInnerPanel.Size = UDim2.fromScale(0.88, 0.68)
VictoryInnerPanel.Position = UDim2.fromScale(0.06, 0.26)
VictoryInnerPanel.BackgroundColor3 = Color3.fromRGB(16, 20, 35)
VictoryInnerPanel.BackgroundTransparency = 0.14
VictoryInnerPanel.BorderSizePixel = 0
VictoryInnerPanel.ZIndex = 64
VictoryInnerPanel.Parent = BossVictoryCard
addCorner(VictoryInnerPanel, 10)

local BossVictoryHeader = createText(BossVictoryCard, {
	Text = "RAID BOSS VANQUISHED!",
	Size = UDim2.fromScale(0.84, 0.12),
	Position = UDim2.fromScale(0.08, 0.27),
	TextSize = 22,
	Font = FONTS.EpicSerif,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 11,
	MaxTextSize = 24,
})
BossVictoryHeader.ZIndex = 65
applyEpicSerifStyle(BossVictoryHeader, true)

local BossVictorySub = createText(BossVictoryCard, {
	Text = "",
	Size = UDim2.fromScale(0.84, 0.08),
	Position = UDim2.fromScale(0.08, 0.38),
	TextSize = 12,
	Font = FONTS.Body,
	Color = THEME.TextMuted,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 13,
})
BossVictorySub.ZIndex = 65

local BossVictoryLootText = createText(BossVictoryCard, {
	Text = "",
	Size = UDim2.fromScale(0.84, 0.29),
	Position = UDim2.fromScale(0.08, 0.46),
	TextSize = 13,
	Font = FONTS.Body,
	Color = THEME.TextMain,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 8,
	MaxTextSize = 14,
})
BossVictoryLootText.TextWrapped = true
BossVictoryLootText.ZIndex = 65

local LastVictoryElement: string = "Fire"
local LastVictoryWave: number = 1

local NextWaveBtn, NextWaveBtnLabel = createKitActionButton(BossVictoryCard, {
	Text = "Next Wave",
	Size = UDim2.fromScale(0.285, 0.145),
	Position = UDim2.fromScale(0.07, 0.77),
	Style = "Confirm",
	MaxTextSize = 12,
	ZIndex = 66,
})
local RepeatWaveBtn, RepeatWaveBtnLabel = createKitActionButton(BossVictoryCard, {
	Text = "Repeat Wave",
	Size = UDim2.fromScale(0.285, 0.145),
	Position = UDim2.fromScale(0.36, 0.77),
	Style = "Cancel",
	MaxTextSize = 12,
	ZIndex = 66,
})
local BackModesBtn = createKitActionButton(BossVictoryCard, {
	Text = "Other Bosses",
	Size = UDim2.fromScale(0.28, 0.145),
	Position = UDim2.fromScale(0.65, 0.77),
	Style = "Cancel",
	MaxTextSize = 12,
	ZIndex = 66,
})

-- ==================== 3B. LEFT-SIDE ANIME SKILL CUT-IN PANEL ====================
local LeftSkillCutIn = Instance.new("Frame")
LeftSkillCutIn.Name = "LeftSkillCutIn"
LeftSkillCutIn.AnchorPoint = Vector2.new(0, 0.5)
LeftSkillCutIn.Position = UDim2.new(0, -230, 0.56, 0)
LeftSkillCutIn.Size = UDim2.fromOffset(210, 190)
LeftSkillCutIn.BackgroundColor3 = Color3.fromRGB(10, 13, 24)
LeftSkillCutIn.BorderSizePixel = 0
LeftSkillCutIn.ClipsDescendants = true
LeftSkillCutIn.Visible = false
LeftSkillCutIn.ZIndex = 65
LeftSkillCutIn.Parent = ArenaContainer
addCorner(LeftSkillCutIn, 8)

local CutInStroke = Instance.new("UIStroke")
CutInStroke.Name = "CutInStroke"
CutInStroke.Color = THEME.Primary
CutInStroke.Thickness = 2.5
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
CutInPortrait.Image = SpriteConfig.MasterSheetId or ""
CutInPortrait.ResampleMode = Enum.ResamplerMode.Pixelated
CutInPortrait.ScaleType = Enum.ScaleType.Fit
CutInPortrait.ZIndex = 68
CutInPortrait.Parent = LeftSkillCutIn

local CutInHeroTag = createText(LeftSkillCutIn, {
	Text = "✦ Hero",
	Size = UDim2.new(1, -18, 0, 20),
	Position = UDim2.fromOffset(10, 6),
	TextSize = 12,
	Font = FONTS.Heading,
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
	Text = "UR ULTIMATE",
	Size = UDim2.new(1, -16, 0, 14),
	Position = UDim2.fromOffset(10, 4),
	TextSize = 10,
	Font = FONTS.Heading,
	Color = Color3.fromRGB(244, 63, 94),
})
CutInSkillTag.Name = "SkillTagLabel"
CutInSkillTag.ZIndex = 70

local CutInSkillName = createText(CutInBottomShade, {
	Text = "Ultimate Finisher",
	Size = UDim2.new(1, -16, 0, 28),
	Position = UDim2.fromOffset(10, 18),
	TextSize = 17,
	Font = FONTS.EpicSerif,
	Color = Color3.fromRGB(255, 255, 255),
})
CutInSkillName.Name = "SkillNameLabel"
CutInSkillName.ZIndex = 70
applyEpicSerifStyle(CutInSkillName, true)

-- ==================== 4. DARK-GLASS BOTTOM PARTY DOCK & FRAMELESS SUMMON PORTAL ====================
local BottomBar = Instance.new("Frame")
BottomBar.Name = "BottomSquadBar"
BottomBar.Size = UDim2.fromScale(1, 0.31)
BottomBar.Position = UDim2.fromScale(0, 0.69)
BottomBar.BackgroundColor3 = Color3.fromRGB(11, 14, 24)
BottomBar.BackgroundTransparency = 0.16
BottomBar.BorderSizePixel = 0
BottomBar.ZIndex = 20
BottomBar.Parent = Root

local BottomTopLine = Instance.new("Frame")
BottomTopLine.Size = UDim2.new(1, 0, 0, 1)
BottomTopLine.Position = UDim2.fromScale(0, 0)
BottomTopLine.BackgroundColor3 = THEME.Gold
BottomTopLine.BackgroundTransparency = 0.65
BottomTopLine.BorderSizePixel = 0
BottomTopLine.ZIndex = 21
BottomTopLine.Parent = BottomBar

local BottomPad = Instance.new("UIPadding")
BottomPad.PaddingTop = UDim.new(0, 8)
BottomPad.PaddingBottom = UDim.new(0, 8)
BottomPad.PaddingLeft = UDim.new(0, 10)
BottomPad.PaddingRight = UDim.new(0, 10)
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
	ElementBadge: ImageLabel,
	RoleBadge: ImageLabel,
	NameLabel: TextLabel,
	MetaLabel: TextLabel,
	HPFill: Frame,
	EnergyFill: Frame,
	UltimateBtnArt: ImageLabel,
	ReadyHint: TextLabel,
}

local SquadCards: { SquadCardRefs } = {}

for slot = 1, 4 do
	local card = Instance.new("TextButton")
	card.Name = "HeroSlot_" .. tostring(slot)
	card.LayoutOrder = slot
	card.Size = UDim2.fromScale(0.186, 1)
	card.BackgroundColor3 = Color3.fromRGB(17, 22, 38)
	card.BackgroundTransparency = 0.25
	card.Text = ""
	card.AutoButtonColor = false
	card.ClipsDescendants = true
	card.Parent = BottomBar
	addCorner(card, 10)
	addPixelStroke(card, THEME.Gold, 1, 0.55)

	local portraitSlot = Instance.new("Frame")
	portraitSlot.Name = "PortraitSlot"
	portraitSlot.AnchorPoint = Vector2.new(0, 0.5)
	portraitSlot.Size = UDim2.fromScale(0.32, 0.72)
	portraitSlot.Position = UDim2.fromScale(0.04, 0.5)
	portraitSlot.BackgroundTransparency = 1
	portraitSlot.Parent = card
	local pRatio = Instance.new("UIAspectRatioConstraint")
	pRatio.AspectRatio = 1
	pRatio.Parent = portraitSlot

	local portraitBox = Instance.new("Frame")
	portraitBox.Name = "PortraitBox"
	portraitBox.Size = UDim2.fromScale(1, 1)
	portraitBox.BackgroundColor3 = Color3.fromRGB(10, 13, 24)
	portraitBox.BackgroundTransparency = 0.2
	portraitBox.BorderSizePixel = 0
	portraitBox.ClipsDescendants = true
	portraitBox.Parent = portraitSlot
	addCorner(portraitBox, 8)

	local portraitStroke = Instance.new("UIStroke")
	portraitStroke.Color = THEME.Gold
	portraitStroke.Thickness = 1.5
	portraitStroke.Transparency = 0.25
	portraitStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	portraitStroke.Parent = portraitBox

	local portrait = Instance.new("ImageLabel")
	portrait.Name = "Portrait"
	portrait.Size = UDim2.fromScale(1, 1)
	portrait.BackgroundTransparency = 1
	portrait.Image = SpriteConfig.MasterSheetId or ""
	portrait.ResampleMode = Enum.ResamplerMode.Pixelated
	portrait.ScaleType = Enum.ScaleType.Fit
	portrait.Visible = false
	portrait.Parent = portraitBox

	local elemBadge = Instance.new("ImageLabel")
	elemBadge.Name = "ElementOrbBadge"
	elemBadge.Size = UDim2.fromScale(0.36, 0.36)
	elemBadge.Position = UDim2.fromScale(-0.08, -0.08)
	elemBadge.BackgroundTransparency = 1
	elemBadge.Visible = false
	elemBadge.ZIndex = 24
	elemBadge.Parent = portraitSlot
	local elemRatio = Instance.new("UIAspectRatioConstraint")
	elemRatio.AspectRatio = 1
	elemRatio.Parent = elemBadge

	local roleBadge = Instance.new("ImageLabel")
	roleBadge.Name = "RoleDiamondBadge"
	roleBadge.Size = UDim2.fromScale(0.40, 0.40)
	roleBadge.Position = UDim2.fromScale(0.66, 0.64)
	roleBadge.BackgroundTransparency = 1
	roleBadge.Visible = false
	roleBadge.ZIndex = 24
	roleBadge.Parent = portraitSlot
	local roleRatio = Instance.new("UIAspectRatioConstraint")
	roleRatio.AspectRatio = 1
	roleRatio.Parent = roleBadge

	local nameLbl = createText(card, {
		Text = "Empty",
		Size = UDim2.fromScale(0.56, 0.19),
		Position = UDim2.fromScale(0.40, 0.05),
		TextSize = 14,
		Font = FONTS.Heading,
		Scaled = true,
		MinTextSize = 8,
		MaxTextSize = 15,
	})

	local metaLbl = createText(card, {
		Text = "— · ★1 · Lv.1",
		Size = UDim2.fromScale(0.56, 0.14),
		Position = UDim2.fromScale(0.40, 0.24),
		TextSize = 11,
		Font = FONTS.Body,
		Color = THEME.TextMuted,
		Scaled = true,
		MinTextSize = 7,
		MaxTextSize = 11,
	})

	local hpRow = Instance.new("Frame")
	hpRow.Name = "HeartHpBar"
	hpRow.Size = UDim2.fromScale(0.56, 0.18)
	hpRow.Position = UDim2.fromScale(0.40, 0.39)
	hpRow.BackgroundTransparency = 1
	hpRow.Parent = card

	local hpBarArt = Instance.new("ImageLabel")
	hpBarArt.Name = "HpBarWithHeartArt"
	hpBarArt.Size = UDim2.fromScale(1, 1)
	hpBarArt.BackgroundTransparency = 1
	hpBarArt.ZIndex = 21
	hpBarArt.Parent = hpRow
	applyAtlasRect(hpBarArt, "HpBarWithHeart", false)

	local hpTrack = Instance.new("Frame")
	hpTrack.Size = UDim2.fromScale(0.92, 0.34)
	hpTrack.Position = UDim2.fromScale(0.04, 0.58)
	hpTrack.BackgroundColor3 = THEME.Canvas
	hpTrack.BorderSizePixel = 0
	hpTrack.ZIndex = 22
	hpTrack.Parent = hpRow
	addCorner(hpTrack, 3)

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = THEME.GoldBright
	hpFill.BorderSizePixel = 0
	hpFill.ZIndex = 23
	hpFill.Parent = hpTrack
	addCorner(hpFill, 3)

	local enTrack = Instance.new("Frame")
	enTrack.Size = UDim2.fromScale(0.56, 0.08)
	enTrack.Position = UDim2.fromScale(0.40, 0.60)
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

	local ultReadyWrap = Instance.new("Frame")
	ultReadyWrap.Name = "UltimateReadySlot"
	ultReadyWrap.Size = UDim2.fromScale(0.56, 0.25)
	ultReadyWrap.Position = UDim2.fromScale(0.40, 0.71)
	ultReadyWrap.BackgroundTransparency = 1
	ultReadyWrap.Parent = card

	local ultBtnArt = Instance.new("ImageLabel")
	ultBtnArt.Name = "UltimateReadyArt"
	ultBtnArt.Size = UDim2.fromScale(1, 1)
	ultBtnArt.BackgroundTransparency = 1
	ultBtnArt.ImageTransparency = 0.62
	ultBtnArt.ZIndex = 21
	ultBtnArt.Parent = ultReadyWrap
	applyAtlasRect(ultBtnArt, "UltimateReadyBar", false)

	local ultMask = Instance.new("Frame")
	ultMask.AnchorPoint = Vector2.new(0.5, 0.5)
	ultMask.Position = UDim2.fromScale(0.5, 0.5)
	ultMask.Size = UDim2.fromScale(0.76, 0.54)
	ultMask.BackgroundColor3 = Color3.fromRGB(16, 20, 35)
	ultMask.BackgroundTransparency = 0.08
	ultMask.BorderSizePixel = 0
	ultMask.ZIndex = 22
	ultMask.Parent = ultReadyWrap
	addCorner(ultMask, 4)

	local readyHint = createText(ultMask, {
		Text = "Charging",
		Size = UDim2.fromScale(0.96, 0.90),
		Position = UDim2.fromScale(0.02, 0.05),
		TextSize = 11,
		Font = FONTS.Heading,
		Color = THEME.TextMuted,
		XAlign = Enum.TextXAlignment.Center,
		Scaled = true,
		MinTextSize = 6,
		MaxTextSize = 12,
	})
	readyHint.ZIndex = 23

	card.MouseButton1Click:Connect(function()
		BattleCommand:FireServer({ Command = "CastUltimate", SlotIndex = slot })
	end)

	SquadCards[slot] = {
		Button = card,
		PortraitBox = portraitBox,
		Portrait = portrait,
		PortraitStroke = portraitStroke,
		ElementBadge = elemBadge,
		RoleBadge = roleBadge,
		NameLabel = nameLbl,
		MetaLabel = metaLbl,
		HPFill = hpFill,
		EnergyFill = enFill,
		UltimateBtnArt = ultBtnArt,
		ReadyHint = readyHint,
	}
end

-- Frameless transparent bottom-right SUMMON Portal (NO UIStroke, NO solid box, NO redundant text below)
local QuickSummonBtn = Instance.new("ImageButton")
QuickSummonBtn.Name = "QuickSummonButton"
QuickSummonBtn.LayoutOrder = 5
QuickSummonBtn.Size = UDim2.fromScale(0.20, 1)
QuickSummonBtn.BackgroundTransparency = 1
QuickSummonBtn.BorderSizePixel = 0
QuickSummonBtn.AutoButtonColor = false
QuickSummonBtn.Image = ""
QuickSummonBtn.Parent = BottomBar
attachSpringBounce(QuickSummonBtn, "SummonChime")

local SummonOrbitalImg = Instance.new("ImageLabel")
SummonOrbitalImg.Name = "CosmicSummonEmblem"
SummonOrbitalImg.AnchorPoint = Vector2.new(0.5, 0.5)
SummonOrbitalImg.Position = UDim2.fromScale(0.5, 0.5)
SummonOrbitalImg.Size = UDim2.fromScale(1, 1)
SummonOrbitalImg.BackgroundTransparency = 1
SummonOrbitalImg.Image = ControlsAtlas or ""
SummonOrbitalImg.ImageRectOffset = Vector2.new(30, 230)
SummonOrbitalImg.ImageRectSize = Vector2.new(455, 545)
SummonOrbitalImg.ScaleType = Enum.ScaleType.Fit
SummonOrbitalImg.ZIndex = 22
SummonOrbitalImg.Parent = QuickSummonBtn

-- Continuous orbital spin on Wave Gauge ring
RunService.RenderStepped:Connect(function(dt: number)
	WaveRingImg.Rotation = (WaveRingImg.Rotation - dt * 14) % 360
end)

-- ==================== 5. 30-FRAME FLIPBOOK GACHA CUTSCENE OVERLAY ====================
local VFX_SHEET_ID = "rbxassetid://100180332817277" -- หรือ ID แผ่น VFX Flipbook ของคุณ
local FRAMES_X = 6  -- 6 เฟรมต่อแถว
local FRAMES_Y = 5  -- 5 แถว (รวม 30 เฟรม)
local CELL_W = 320  -- ขนาดเฟรมกว้าง
local CELL_H = 180  -- ขนาดเฟรมสูง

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
SkipCutsceneBtn.Text = "Skip >>"
SkipCutsceneBtn.TextColor3 = THEME.GoldBright
SkipCutsceneBtn.Font = FONTS.Heading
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
	flipbookImg.Image = VFX_SHEET_ID or ""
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
			Text = string.format("%s ELEMENT", string.upper(heroDef.Element)),
			Size = UDim2.new(1, 0, 0, 38),
			Position = UDim2.new(0, 0, 0.63, 0),
			TextSize = 24,
			Font = FONTS.EpicSerif,
			Color = elem.Color,
			XAlign = Enum.TextXAlignment.Center,
		})
		preludeLabel.ZIndex = 96
		applyEpicSerifStyle(preludeLabel, false)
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

		preludeLabel.Text = string.format("CLASS: %s", roleMeta.NameEN)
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
		applyHeroPortrait(silSprite, heroDef.Id, SpriteConfig.Columns.IDLE)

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
		applyHeroPortrait(heroRevealImg, heroDef.Id, SpriteConfig.Columns.IDLE)

		local revealScale = Instance.new("UIScale")
		revealScale.Scale = 0.85
		revealScale.Parent = heroRevealImg
		TweenService:Create(revealScale, TweenInfo.new(0.44, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 2.3,
		}):Play()

		-- Hero reveal name (Epic Fantasy Serif + Gold Gradient) & Element/Class subtitle
		local revealNameLbl = createText(revealContainer, {
			Text = getHeroNameEn(heroDef.Id, heroDef.NameThai),
			Size = UDim2.new(1, 0, 0, 42),
			Position = UDim2.new(0, 0, 0.78, 0),
			TextSize = 34,
			Font = FONTS.EpicSerif,
			Color = THEME.TextMain,
			XAlign = Enum.TextXAlignment.Center,
		})
		revealNameLbl.ZIndex = 98
		applyEpicSerifStyle(revealNameLbl, true)

		local elemEn = ELEMENT_EN[heroDef.Element] and ELEMENT_EN[heroDef.Element].Name or heroDef.Element
		createText(revealContainer, {
			Text = string.format("[%s] · %s Element · %s", rarity, elemEn, roleMeta.NameEN),
			Size = UDim2.new(1, 0, 0, 26),
			Position = UDim2.new(0, 0, 0.89, 0),
			TextSize = 15,
			Font = FONTS.Heading,
			Color = THEME.GoldBright,
			XAlign = Enum.TextXAlignment.Center,
		}).ZIndex = 98

		waitCutscene(isUR and 1.85 or 1.35)
	end

	GachaCutsceneOverlay.Visible = false
end

-- ==================== 6. MODAL OVERLAY (SECTION 1: ORNATE ELEMENTAL RAID FRAME) ====================
local OverlayModal = Instance.new("Frame")
OverlayModal.Name = "OverlayModal"
OverlayModal.Size = UDim2.fromScale(0.875, 0.53)
OverlayModal.Position = UDim2.fromScale(0.115, 0.14)
OverlayModal.BackgroundColor3 = Color3.fromRGB(13, 17, 30)
OverlayModal.BackgroundTransparency = 0.04
OverlayModal.Visible = false
OverlayModal.ZIndex = 40
OverlayModal.Parent = Root
addCorner(OverlayModal, 12)

-- Section 1: กรอบหน้าต่าง Ornate ELEMENTAL RAID (9-Slice) สำหรับ Hero Roster, Bag, Summon และ Modes
local ModalFrameArt = Instance.new("ImageLabel")
ModalFrameArt.Name = "MainModalFrameArt"
ModalFrameArt.Size = UDim2.fromScale(1, 1)
ModalFrameArt.BackgroundTransparency = 1
ModalFrameArt.ZIndex = 40
ModalFrameArt.Parent = OverlayModal
applyAtlasRect(ModalFrameArt, "MainModalFrame", true)

-- ป้ายหัวข้อทึบด้านบนบังชื่อตัวอย่าง "ELEMENTAL RAID" เพื่อให้ ModalHeader ชัดเจนทุกหน้าต่าง
local ModalHeaderBar = Instance.new("Frame")
ModalHeaderBar.Size = UDim2.new(1, -138, 0, 34)
ModalHeaderBar.Position = UDim2.new(0, 22, 0, 10)
ModalHeaderBar.BackgroundColor3 = Color3.fromRGB(17, 22, 38)
ModalHeaderBar.BorderSizePixel = 0
ModalHeaderBar.ZIndex = 41
ModalHeaderBar.Parent = OverlayModal
addCorner(ModalHeaderBar, 8)
addPixelStroke(ModalHeaderBar, THEME.Gold, 1.5)

local ModalHeader = createText(ModalHeaderBar, {
	Text = "MENU",
	Size = UDim2.new(1, -20, 1, 0),
	Position = UDim2.new(0, 12, 0, 0),
	TextSize = 20,
	Font = FONTS.EpicSerif,
	Color = THEME.GoldBright,
	Scaled = true,
	MinTextSize = 11,
	MaxTextSize = 22,
})
ModalHeader.ZIndex = 42
applyEpicSerifStyle(ModalHeader, true)

local CloseModalBtn = createKitActionButton(OverlayModal, {
	Text = "Close",
	Size = UDim2.new(0, 96, 0, 34),
	Position = UDim2.new(1, -110, 0, 10),
	Style = "Cancel",
	MaxTextSize = 13,
	ZIndex = 42,
})

local ModalBody = Instance.new("ScrollingFrame")
ModalBody.Size = UDim2.new(1, -36, 1, -66)
ModalBody.Position = UDim2.new(0, 18, 0, 52)
ModalBody.BackgroundTransparency = 1
ModalBody.BorderSizePixel = 0
ModalBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
ModalBody.CanvasSize = UDim2.new(0, 0, 0, 0)
ModalBody.ScrollBarThickness = 6
ModalBody.ZIndex = 42
ModalBody.Parent = OverlayModal

-- Floating Toast Notification positioned below top-center wave badge
local ToastLabel = Instance.new("TextLabel")
ToastLabel.Name = "WaveRewardBanner"
ToastLabel.AnchorPoint = Vector2.new(0.5, 0)
ToastLabel.Size = UDim2.new(0.54, 0, 0.085, 0)
ToastLabel.Position = UDim2.new(0.52, 0, 0.295, 0)
ToastLabel.BackgroundColor3 = Color3.fromRGB(16, 20, 36)
ToastLabel.BackgroundTransparency = 0.22
ToastLabel.TextColor3 = THEME.GoldBright
ToastLabel.Font = FONTS.Heading
ToastLabel.TextSize = 13
ToastLabel.Visible = false
ToastLabel.ZIndex = 60
ToastLabel.Parent = ArenaContainer
applyScaledConstraint(ToastLabel, 9, 14)
addCorner(ToastLabel, 10)
addPixelStroke(ToastLabel, THEME.Gold, 1, 0.35)

local function showToast(msg: string)
	local cleanMsg = localizeServerMessage(msg)
	ToastLabel.Text = cleanMsg
	ToastLabel.Visible = true
	task.delay(3.0, function()
		if ToastLabel.Text == cleanMsg then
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

-- Section 6: Gold-Trimmed Square Item Slot Frame (ItemSlot1..ItemSlot6) สำหรับหน้ากระเป๋าและอุปกรณ์
local function createItemSheetIcon(parent: Instance, offset: Vector2, size: Vector2, borderColor: Color3, iconSizePx: number, pos: UDim2, slotIndex: number?): Frame
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(iconSizePx, iconSizePx)
	box.Position = pos
	box.BackgroundTransparency = 1
	box.BorderSizePixel = 0
	box.Parent = parent

	-- กรอบช่องไอเทมขอบทองจาก Section 6 ของ UIKitAtlas
	local slotKey = ITEM_SLOT_KEYS[((math.max(1, slotIndex or 1) - 1) % #ITEM_SLOT_KEYS) + 1]
	local slotFrameArt = Instance.new("ImageLabel")
	slotFrameArt.Name = "GoldItemSlotFrame"
	slotFrameArt.Size = UDim2.fromScale(1, 1)
	slotFrameArt.BackgroundTransparency = 1
	slotFrameArt.ZIndex = 43
	slotFrameArt.Parent = box
	applyAtlasRect(slotFrameArt, slotKey, false)

	-- ฉากหลังด้านในสำหรับวางไอเทมจริงของอุปกรณ์
	local inner = Instance.new("Frame")
	inner.Size = UDim2.fromScale(0.76, 0.76)
	inner.Position = UDim2.fromScale(0.12, 0.12)
	inner.BackgroundColor3 = THEME.Canvas
	inner.BackgroundTransparency = 0.08
	inner.BorderSizePixel = 0
	inner.ZIndex = 44
	inner.Parent = box
	addCorner(inner, 6)
	addPixelStroke(inner, borderColor, 1.5)

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(1, -4, 1, -4)
	img.Position = UDim2.fromOffset(2, 2)
	img.BackgroundTransparency = 1
	img.Image = GearConfig.ItemSheetId or ""
	img.ImageRectOffset = offset or Vector2.zero
	img.ImageRectSize = size or Vector2.zero
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Pixelated
	img.ZIndex = 45
	img.Parent = inner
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
		ModalHeader.Font = FONTS.Heading
		ModalHeader.Text = "HERO ROSTER · GEAR · TRAITS · STARS"

		local subBar = Instance.new("Frame")
		subBar.Size = UDim2.new(1, -12, 0, 42)
		subBar.BackgroundTransparency = 1
		subBar.Parent = ModalBody
		local subLayout = Instance.new("UIListLayout")
		subLayout.FillDirection = Enum.FillDirection.Horizontal
		subLayout.Padding = UDim.new(0, 8)
		subLayout.Parent = subBar

		local subTabs = {
			{ Key = "Roster", Text = "Squad & Level" },
			{ Key = "Gear", Text = "Equipment (3 Slots)" },
			{ Key = "Traits", Text = string.format("Traits (%d)", CurrentProfile.TraitTokens or 0) },
			{ Key = "Stars", Text = string.format("Star Rank 1-6★ (%d)", CurrentProfile.StarFragments or 0) },
		}
		for _, st in ipairs(subTabs) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(0, 145, 0, 38)
			b.BackgroundColor3 = (HeroSubTab == st.Key) and THEME.Primary or THEME.Surface2
			b.Text = st.Text
			b.TextColor3 = THEME.TextMain
			b.Font = FONTS.Heading
			b.TextSize = 12
			b.Parent = subBar
			addCorner(b, 6)
			b.MouseButton1Click:Connect(function()
				HeroSubTab = st.Key
				renderModal()
			end)
		end

		local bestBtn = createKitActionButton(subBar, {
			Text = "Auto Best Squad",
			Size = UDim2.new(0, 168, 0, 38),
			Style = "Confirm",
			MaxTextSize = 12,
			ZIndex = 44,
		})
		bestBtn.MouseButton1Click:Connect(function()
			local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestTeam")
			if res and res.Message then showToast(res.Message) end
		end)

		if HeroSubTab == "Roster" then
			local stones = CurrentProfile.ElementalStones or {}
			createText(ModalBody, {
				Text = string.format(
					"Elemental Stones: Fire %d · Water %d · Wind %d · Light %d · Dark %d",
					stones.Fire or 0, stones.Water or 0, stones.Wind or 0, stones.Light or 0, stones.Dark or 0
				),
				Size = UDim2.new(1, -12, 0, 24),
				TextSize = 13,
				Font = FONTS.Body,
				Color = THEME.Gold,
			})

			for heroId, owned in pairs(CurrentProfile.OwnedHeroes) do
				local def = HeroConfig.GetHero(heroId)
				if def then
					local stats = TeamOptimizer.CalculateHeroStats(owned, CurrentProfile.GearInventory)
					local inSquad = table.find(CurrentProfile.EquippedSquad, heroId) ~= nil
					local traitEn = owned.TraitId and TRAIT_EN[owned.TraitId] or nil
					local cap = owned.LevelCap or 20
					local isAtCap = owned.Level >= cap
					local btReq = HeroConfig.GetBreakthroughRequirement(cap, def.Element)
					local lvCost = HeroConfig.GetHeroLevelUpGoldCost(owned.Level)

					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -12, 0, 88)
					row.BackgroundColor3 = THEME.Surface2
					row.Parent = ModalBody
					addCorner(row, 8)
					addPixelStroke(row, inSquad and THEME.Primary or THEME.PixelBorder, 1.5)

					local rowPortraitBox = Instance.new("Frame")
					rowPortraitBox.Size = UDim2.fromOffset(62, 62)
					rowPortraitBox.Position = UDim2.new(0, 12, 0.5, -31)
					rowPortraitBox.BackgroundColor3 = THEME.Canvas
					rowPortraitBox.BorderSizePixel = 0
					rowPortraitBox.Parent = row
					addCorner(rowPortraitBox, 6)
					addPixelStroke(rowPortraitBox, HeroConfig.RarityInfo[def.Rarity].Color, 1.5)

					local rowPortrait = Instance.new("ImageLabel")
					rowPortrait.Size = UDim2.fromScale(1, 1)
					rowPortrait.BackgroundTransparency = 1
					rowPortrait.Parent = rowPortraitBox
					applyHeroPortrait(rowPortrait, def.Id, SpriteConfig.Columns.IDLE)

					createText(row, {
						Text = string.format("[%s] %s · ★%d · Lv.%d/%d", def.Rarity, getHeroNameEn(def.Id, def.NameThai), owned.Stars, owned.Level, cap),
						Size = UDim2.new(0.48, 0, 0, 24),
						Position = UDim2.new(0, 84, 0, 8),
						TextSize = 15,
						Font = FONTS.Heading,
						Color = HeroConfig.RarityInfo[def.Rarity].Color,
					})
					createText(row, {
						Text = string.format(
							"Trait: %s · CP %s · ATK %s · HP %s",
							traitEn and (traitEn.Name .. " (" .. traitEn.Desc .. ")") or "None",
							formatNumber(stats.CombatPower),
							formatNumber(stats.ATK),
							formatNumber(stats.HP)
						),
						Size = UDim2.new(0.50, 0, 0, 20),
						Position = UDim2.new(0, 84, 0, 34),
						TextSize = 12,
						Font = FONTS.Body,
						Color = THEME.TextMuted,
					})
					local setStatus = GearConfig.GetHeroSetStatus(heroId, CurrentProfile.GearInventory or {}) or { SlotMap = {}, ActiveSet = nil }
					local eqCount = 0
					for _ in pairs(setStatus.SlotMap or {}) do
						eqCount += 1
					end
					local skillCat = RARITY_SKILL_CAT_EN[def.Rarity] or "Skill"
					local skillSummary = (def.Rarity == "UR")
						and string.format("Ultimate (5.5x AoE · 25%% DEF Ignore): %s", getHeroUltEn(def.Id))
						or string.format("%s (%.1fx): %s", skillCat, def.UltimateMultiplier, getHeroUltEn(def.Id))
					local activeSetEn = setStatus.ActiveSet and GEAR_SET_EN[setStatus.ActiveSet.Id]
					local setNote = activeSetEn and (" · [3/3 Set: " .. activeSetEn.Name .. "]") or ""
					local elemName = ELEMENT_EN[def.Element] and ELEMENT_EN[def.Element].Name or def.Element
					createText(row, {
						Text = string.format("%s · Gear %d/3%s · %s", elemName, eqCount, setNote, skillSummary),
						Size = UDim2.new(0.50, 0, 0, 18),
						Position = UDim2.new(0, 84, 0, 58),
						TextSize = 11,
						Font = FONTS.Body,
						Color = setStatus.ActiveSet and THEME.GoldBright or ((def.Rarity == "UR") and Color3.fromRGB(232, 121, 249) or THEME.Energy),
					})

					local lvText = "Max Lv.80"
					if not isAtCap then
						lvText = string.format("Level +1 (%s Gold)", formatNumber(lvCost))
					elseif btReq then
						lvText = string.format("Ascend Lv.%d (%sG + %d)", btReq.ToCap, formatNumber(btReq.GoldCost), btReq.StonesCost)
					end
					local lvBtn = createKitActionButton(row, {
						Text = lvText,
						Size = UDim2.new(0, 200, 0, 34),
						Position = UDim2.new(1, -326, 0, 9),
						Style = (not isAtCap or btReq) and "Confirm" or "Cancel",
						MaxTextSize = 11,
						ZIndex = 44,
					})
					if not isAtCap then
						lvBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("LevelUpHero", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end)
					elseif btReq then
						lvBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("BreakthroughHero", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end)
					end

					local gearBtn = createKitActionButton(row, {
						Text = "Equip Gear (3)",
						Size = UDim2.new(0, 150, 0, 32),
						Position = UDim2.new(1, -276, 0, 48),
						Style = "Confirm",
						MaxTextSize = 11,
						ZIndex = 44,
					})
					gearBtn.MouseButton1Click:Connect(function()
						SelectedGearHeroId = heroId
						HeroSubTab = "Gear"
						renderModal()
					end)

					local squadBtn = createKitActionButton(row, {
						Text = inSquad and "Remove" or "Deploy",
						Size = UDim2.new(0, 112, 0, 40),
						Position = UDim2.new(1, -120, 0.5, -20),
						Style = inSquad and "Cancel" or "Confirm",
						MaxTextSize = 12,
						ZIndex = 44,
					})
					squadBtn.MouseButton1Click:Connect(function()
						local res = ManageHeroOrGearFn:InvokeServer("SetHeroInSquad", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end)
				end
			end
		elseif HeroSubTab == "Gear" then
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
					hChip.Size = UDim2.new(0, 178, 0, 60)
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
					applyHeroPortrait(pBox, def.Id, SpriteConfig.Columns.IDLE)

					createText(hChip, {
						Text = getHeroNameEn(def.Id, def.NameThai),
						Size = UDim2.new(1, -60, 0, 20),
						Position = UDim2.fromOffset(58, 8),
						TextSize = 11,
						Font = FONTS.Heading,
						Color = HeroConfig.RarityInfo[def.Rarity].Color,
					})
					local hStatus = GearConfig.GetHeroSetStatus(heroId, CurrentProfile.GearInventory or {}) or { SlotMap = {}, ActiveSet = nil }
					local cnt = 0
					for _ in pairs(hStatus.SlotMap or {}) do cnt += 1 end
					createText(hChip, {
						Text = string.format("Lv.%d · Gear %d/3", owned.Level, cnt),
						Size = UDim2.new(1, -60, 0, 18),
						Position = UDim2.fromOffset(58, 30),
						TextSize = 10,
						Font = FONTS.Body,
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
				local selStats = TeamOptimizer.CalculateHeroStats(selOwned, CurrentProfile.GearInventory or {})
				local setStatus = GearConfig.GetHeroSetStatus(selHeroId, CurrentProfile.GearInventory or {}) or { SlotMap = {}, ActiveSet = nil }

				local statBar = Instance.new("Frame")
				statBar.Size = UDim2.new(1, -12, 0, 56)
				statBar.BackgroundColor3 = THEME.Surface2
				statBar.Parent = ModalBody
				addCorner(statBar, 8)
				addPixelStroke(statBar, THEME.Gold, 1.5)

				createText(statBar, {
					Text = string.format("[%s] %s · CP %s", selDef.Rarity, getHeroNameEn(selDef.Id, selDef.NameThai), formatNumber(selStats.CombatPower)),
					Size = UDim2.new(0.68, 0, 0, 22),
					Position = UDim2.fromOffset(12, 6),
					TextSize = 13,
					Font = FONTS.Heading,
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
					Font = FONTS.Body,
					Color = THEME.TextMain,
				})

				local autoGearBtn = createKitActionButton(statBar, {
					Text = "Auto Best Gear",
					Size = UDim2.new(0, 156, 0, 38),
					Position = UDim2.new(1, -166, 0.5, -19),
					Style = "Confirm",
					MaxTextSize = 11,
					ZIndex = 44,
				})
				autoGearBtn.MouseButton1Click:Connect(function()
					local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestGear", { HeroId = selHeroId })
					if res and res.Message then showToast(res.Message) end
				end)

				for slotIdx, slotKey in ipairs(GearConfig.Slots or {}) do
					local slotMeta = SLOT_EN[slotKey] or { Name = slotKey, Short = slotKey, Focus = "" }
					local equippedGear = (setStatus.SlotMap or {})[slotKey]
					local tpl = equippedGear and GearConfig.GetTemplate(equippedGear.TemplateId) or nil
					local rInfo = tpl and (GearConfig.RarityInfo or {})[tpl.Rarity] or nil

					local slotCard = Instance.new("Frame")
					slotCard.Size = UDim2.new(1, -12, 0, 86)
					slotCard.BackgroundColor3 = THEME.Surface2
					slotCard.Parent = ModalBody
					addCorner(slotCard, 8)
					addPixelStroke(slotCard, rInfo and rInfo.Color or THEME.PixelBorder, equippedGear and 1.5 or 1)

					if equippedGear and tpl and rInfo then
						createItemSheetIcon(slotCard, tpl.IconOffset, tpl.IconSize, rInfo.Color, 64, UDim2.new(0, 12, 0.5, -32), slotIdx)
						local dupCnt = GearConfig.CountDuplicates(equippedGear, CurrentProfile.GearInventory or {})
						local setInfoEn = GEAR_SET_EN[tpl.SetId]
						createText(slotCard, {
							Text = string.format("%s: [%s] %s +%d", slotMeta.Short, tpl.Rarity, getGearNameEn(tpl.TemplateId, tpl.NameThai), equippedGear.Level or 0),
							Size = UDim2.new(0.55, 0, 0, 22),
							Position = UDim2.fromOffset(88, 8),
							TextSize = 13,
							Font = FONTS.Heading,
							Color = rInfo.Color,
						})
						createText(slotCard, {
							Text = formatGearStatsSummary(equippedGear),
							Size = UDim2.new(0.56, 0, 0, 18),
							Position = UDim2.fromOffset(88, 32),
							TextSize = 11,
							Font = FONTS.Body,
							Color = THEME.TextMain,
						})
						createText(slotCard, {
							Text = string.format("%s · Duplicates: %d%s", setInfoEn and setInfoEn.Name or "", dupCnt, equippedGear.LimitBroken and " · Limit Broken" or ""),
							Size = UDim2.new(0.56, 0, 0, 18),
							Position = UDim2.fromOffset(88, 54),
							TextSize = 10,
							Font = FONTS.Body,
							Color = THEME.Gold,
						})

						local lv = equippedGear.Level or 0
						local needsLB = (lv >= GearConfig.LimitBreakLevel and not equippedGear.LimitBroken)
						local actText = "MAX +10"
						if lv < GearConfig.MaxGearLevel then
							if needsLB then
								local reqDup = GearConfig.GetLimitBreakReq(tpl.Rarity)
								actText = string.format("Limit Break (%d/%d)", dupCnt, reqDup)
							else
								local gemCost = GearConfig.GetEnhanceCostGems(equippedGear)
								local rate = GearConfig.GetEnhanceSuccessRate(equippedGear)
								actText = string.format("Enhance +%d (%dG · %d%%)", lv + 1, gemCost, rate)
							end
						end

						local actBtn = createKitActionButton(slotCard, {
							Text = actText,
							Size = UDim2.new(0, 174, 0, 36),
							Position = UDim2.new(1, -256, 0.5, -18),
							Style = (lv < GearConfig.MaxGearLevel) and "Confirm" or "Cancel",
							MaxTextSize = 11,
							ZIndex = 44,
						})

						if lv < GearConfig.MaxGearLevel and needsLB then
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
						elseif lv < GearConfig.MaxGearLevel then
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

						local uneqBtn = createKitActionButton(slotCard, {
							Text = "Unequip",
							Size = UDim2.new(0, 68, 0, 36),
							Position = UDim2.new(1, -76, 0.5, -18),
							Style = "Cancel",
							MaxTextSize = 11,
							ZIndex = 44,
						})
						uneqBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("UnequipGear", { GearUid = equippedGear.Uid })
							if res and res.Message then showToast(res.Message) end
						end)
					else
						createText(slotCard, {
							Text = string.format("%s Slot — Empty", slotMeta.Name),
							Size = UDim2.new(0.85, 0, 0, 24),
							Position = UDim2.fromOffset(16, 16),
							TextSize = 13,
							Font = FONTS.Heading,
							Color = THEME.TextMuted,
						})
						createText(slotCard, {
							Text = string.format("Main Stats: %s · Select gear below to equip", slotMeta.Focus),
							Size = UDim2.new(0.85, 0, 0, 20),
							Position = UDim2.fromOffset(16, 44),
							TextSize = 11,
							Font = FONTS.Body,
							Color = THEME.Energy,
						})
					end
				end

				local setCard = Instance.new("Frame")
				setCard.Size = UDim2.new(1, -12, 0, 74)
				setCard.BackgroundColor3 = THEME.Surface1
				setCard.Parent = ModalBody
				addCorner(setCard, 8)
				addPixelStroke(setCard, setStatus.ActiveSet and setStatus.ActiveSet.Color or THEME.PixelBorder, setStatus.ActiveSet and 1.5 or 1)

				if setStatus.ActiveSet then
					local activeEn = GEAR_SET_EN[setStatus.ActiveSet.Id]
					createText(setCard, {
						Text = string.format("Active 3-Piece Set: %s (%s)", activeEn and activeEn.Name or setStatus.ActiveSet.Id, activeEn and activeEn.Bonus or ""),
						Size = UDim2.new(1, -24, 0, 22),
						Position = UDim2.fromOffset(12, 10),
						TextSize = 13,
						Font = FONTS.Heading,
						Color = setStatus.ActiveSet.Color,
					})
					createText(setCard, {
						Text = string.format("Passive [%s]: %s", activeEn and activeEn.PassiveName or "Set Passive", activeEn and activeEn.PassiveDesc or ""),
						Size = UDim2.new(1, -24, 0, 26),
						Position = UDim2.fromOffset(12, 36),
						TextSize = 11,
						Font = FONTS.Body,
						Color = THEME.TextMain,
					})
				else
					createText(setCard, {
						Text = "3-Piece Set Bonus (0/3): Inactive",
						Size = UDim2.new(1, -24, 0, 22),
						Position = UDim2.fromOffset(12, 10),
						TextSize = 13,
						Font = FONTS.Heading,
						Color = THEME.Gold,
					})
					createText(setCard, {
						Text = "Equip a matching Weapon, Armor, and Relic from the same set to unlock its passive.",
						Size = UDim2.new(1, -24, 0, 24),
						Position = UDim2.fromOffset(12, 36),
						TextSize = 11,
						Font = FONTS.Body,
						Color = THEME.TextMuted,
					})
				end

				createText(ModalBody, {
					Text = "Available Gear for " .. getHeroNameEn(selDef.Id, selDef.NameThai),
					Size = UDim2.new(1, -12, 0, 24),
					TextSize = 13,
					Font = FONTS.Heading,
					Color = THEME.GoldBright,
				})

				for gearIdx, gear in ipairs(CurrentProfile.GearInventory or {}) do
					if gear.EquippedHeroId ~= selHeroId then
						local tpl = GearConfig.GetTemplate(gear.TemplateId)
						if tpl then
							local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity]
							local setInfoEn = GEAR_SET_EN[tpl.SetId]
							local slotEn = SLOT_EN[tpl.Slot] and SLOT_EN[tpl.Slot].Short or tpl.Slot
							local gRow = Instance.new("Frame")
							gRow.Size = UDim2.new(1, -12, 0, 68)
							gRow.BackgroundColor3 = THEME.Surface2
							gRow.Parent = ModalBody
							addCorner(gRow, 8)
							addPixelStroke(gRow, rInfo.Color, 1.5)

							createItemSheetIcon(gRow, tpl.IconOffset, tpl.IconSize, rInfo.Color, 48, UDim2.new(0, 10, 0.5, -24), gearIdx)
							local eqOwner = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)
							createText(gRow, {
								Text = string.format("[%s] %s +%d (%s)", tpl.Rarity, getGearNameEn(tpl.TemplateId, tpl.NameThai), gear.Level or 0, slotEn),
								Size = UDim2.new(0.62, 0, 0, 20),
								Position = UDim2.fromOffset(68, 8),
								TextSize = 12,
								Font = FONTS.Heading,
								Color = rInfo.Color,
							})
							createText(gRow, {
								Text = string.format("%s · %s%s", setInfoEn and setInfoEn.Name or "", formatGearStatsSummary(gear), eqOwner and (" · Equipped by " .. getHeroNameEn(eqOwner.Id, eqOwner.NameThai)) or ""),
								Size = UDim2.new(0.66, 0, 0, 22),
								Position = UDim2.fromOffset(68, 32),
								TextSize = 10,
								Font = FONTS.Body,
								Color = THEME.TextMuted,
							})

							local eqBtn = createKitActionButton(gRow, {
								Text = eqOwner and "Swap" or "Equip",
								Size = UDim2.new(0, 112, 0, 36),
								Position = UDim2.new(1, -124, 0.5, -18),
								Style = "Confirm",
								MaxTextSize = 11,
								ZIndex = 44,
							})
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
					"Trait Tokens: %d · Rates: Common 60%% · Rare 25%% · Epic 12%% · Mythic 3%% (Undefeated King / God of War)",
					CurrentProfile.TraitTokens or 0
				),
				Size = UDim2.new(1, -12, 0, 28),
				TextSize = 12,
				Font = FONTS.Body,
				Color = THEME.Gold,
			})

			for heroId, owned in pairs(CurrentProfile.OwnedHeroes) do
				local def = HeroConfig.GetHero(heroId)
				if def then
					local trait = owned.TraitId and HeroConfig.Traits[owned.TraitId] or nil
					local traitEn = owned.TraitId and TRAIT_EN[owned.TraitId] or nil
					local tColor = trait and HeroConfig.TraitRarityInfo[trait.Rarity].Color or THEME.TextMuted
					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -12, 0, 72)
					row.BackgroundColor3 = THEME.Surface2
					row.Parent = ModalBody
					addCorner(row, 8)
					addPixelStroke(row, tColor, 1.5)

					createText(row, {
						Text = string.format("[%s] %s", def.Rarity, getHeroNameEn(def.Id, def.NameThai)),
						Size = UDim2.new(0.55, 0, 0, 24),
						Position = UDim2.new(0, 14, 0, 10),
						TextSize = 15,
						Font = FONTS.Heading,
						Color = HeroConfig.RarityInfo[def.Rarity].Color,
					})
					createText(row, {
						Text = (trait and traitEn) and string.format("Current Trait: [%s] %s — %s", TRAIT_RARITY_EN[trait.Rarity] or trait.Rarity, traitEn.Name, traitEn.Desc) or "No Trait Assigned",
						Size = UDim2.new(0.66, 0, 0, 20),
						Position = UDim2.new(0, 14, 0, 38),
						TextSize = 12,
						Font = FONTS.Body,
						Color = tColor,
					})

					local rerollBtn = createKitActionButton(row, {
						Text = "Reroll Trait (1 Token)",
						Size = UDim2.new(0, 184, 0, 38),
						Position = UDim2.new(1, -196, 0, 17),
						Style = "Confirm",
						MaxTextSize = 11,
						ZIndex = 44,
					})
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
				"Auto-Salvage R/SR Dupes: %s · Star Fragments: %d · Soul Shards: %d",
				autoSalvage and "ON (Keep 1 Copy)" or "OFF",
				CurrentProfile.StarFragments or 0,
				CurrentProfile.SoulShards or 0
			)
			toggleBtn.TextColor3 = THEME.TextMain
			toggleBtn.Font = FONTS.Heading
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
					addPixelStroke(row, rInfo.Color, 1.5)

					createText(row, {
						Text = string.format("[%s] %s · ★%d / 6★ · Copies: %d", def.Rarity, getHeroNameEn(def.Id, def.NameThai), owned.Stars, owned.Copies or 0),
						Size = UDim2.new(0.58, 0, 0, 24),
						Position = UDim2.new(0, 14, 0, 10),
						TextSize = 14,
						Font = FONTS.Heading,
						Color = rInfo.Color,
					})
					createText(row, {
						Text = req and string.format("Upgrade to ★%d: %d Copies + %d Star Fragments", req.NextStar, req.CopiesNeeded, req.StarFragmentsNeeded) or "✦ Max 6★ Awakening Reached!",
						Size = UDim2.new(0.58, 0, 0, 20),
						Position = UDim2.new(0, 14, 0, 40),
						TextSize = 12,
						Font = FONTS.Body,
						Color = THEME.TextMuted,
					})

					local salvageBtn = createKitActionButton(row, {
						Text = string.format("Salvage 1 (+%d Frags)", rInfo.SalvageStarFragments),
						Size = UDim2.new(0, 148, 0, 36),
						Position = UDim2.new(1, -290, 0, 20),
						Style = "Cancel",
						MaxTextSize = 11,
						ZIndex = 44,
					})
					salvageBtn.MouseButton1Click:Connect(function()
						local res = ManageHeroOrGearFn:InvokeServer("SalvageHeroCopy", { HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
					end)

					if req then
						local starBtn = createKitActionButton(row, {
							Text = string.format("★ Upgrade %d★", req.NextStar),
							Size = UDim2.new(0, 128, 0, 36),
							Position = UDim2.new(1, -136, 0, 20),
							Style = "Confirm",
							MaxTextSize = 12,
							ZIndex = 44,
						})
						starBtn.MouseButton1Click:Connect(function()
							local res = ManageHeroOrGearFn:InvokeServer("UpgradeHeroStar", { HeroId = heroId })
							if res and res.Message then showToast(res.Message) end
						end)
					end
				end
			end
		end
	elseif ActiveTab == "Bag" then
		ModalHeader.Font = FONTS.Heading
		ModalHeader.Text = "EQUIPMENT BAG  ·  Enhance (+0 to +10) & Limit Break (+5)"

		local filterBar = Instance.new("Frame")
		filterBar.Size = UDim2.new(1, -12, 0, 38)
		filterBar.BackgroundTransparency = 1
		filterBar.Parent = ModalBody
		local fLayout = Instance.new("UIListLayout")
		fLayout.FillDirection = Enum.FillDirection.Horizontal
		fLayout.Padding = UDim.new(0, 8)
		fLayout.Parent = filterBar

		for _, fOpt in ipairs({
			{ Key = "All", Label = "All Gear" },
			{ Key = "Weapon", Label = "Weapons" },
			{ Key = "Armor", Label = "Armor" },
			{ Key = "Relic", Label = "Relics" },
		}) do
			local fBtn = Instance.new("TextButton")
			fBtn.Size = UDim2.new(0, 146, 0, 34)
			fBtn.BackgroundColor3 = (BagSlotFilter == fOpt.Key) and THEME.Primary or THEME.Surface2
			fBtn.Text = fOpt.Label
			fBtn.TextColor3 = THEME.TextMain
			fBtn.Font = FONTS.Heading
			fBtn.TextSize = 12
			fBtn.Parent = filterBar
			addCorner(fBtn, 6)
			fBtn.MouseButton1Click:Connect(function()
				BagSlotFilter = fOpt.Key
				renderModal()
			end)
		end

		-- Section 6: 6-slot gold resource & inventory summary strip (ItemSlot1..ItemSlot6)
		local slotGridHeader = Instance.new("Frame")
		slotGridHeader.Name = "KitItemSlotsGrid"
		slotGridHeader.Size = UDim2.new(1, -12, 0, 64)
		slotGridHeader.BackgroundColor3 = THEME.Surface1
		slotGridHeader.BackgroundTransparency = 0.2
		slotGridHeader.Parent = ModalBody
		addCorner(slotGridHeader, 8)
		addPixelStroke(slotGridHeader, THEME.Gold, 1)

		local slotGridLayout = Instance.new("UIListLayout")
		slotGridLayout.FillDirection = Enum.FillDirection.Horizontal
		slotGridLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		slotGridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		slotGridLayout.Padding = UDim.new(0, 10)
		slotGridLayout.Parent = slotGridHeader

		local slotGridPad = Instance.new("UIPadding")
		slotGridPad.PaddingLeft = UDim.new(0, 10)
		slotGridPad.Parent = slotGridHeader

		local bagQuickLabels = {
			string.format("Gems %s", formatNumber(CurrentProfile.Gems or 0)),
			string.format("Traits %d", CurrentProfile.TraitTokens or 0),
			string.format("Tickets %d", math.floor((CurrentProfile.Gems or 0) / 100)),
			string.format("Frags %d", CurrentProfile.StarFragments or 0),
			string.format("Gear %d", #(CurrentProfile.GearInventory or {})),
			string.format("Gold %s", formatNumber(CurrentProfile.Gold or 0)),
		}
		for sIdx, sKey in ipairs(ITEM_SLOT_KEYS) do
			local slotTile = Instance.new("Frame")
			slotTile.Size = UDim2.fromOffset(116, 52)
			slotTile.BackgroundColor3 = THEME.Surface2
			slotTile.BackgroundTransparency = 0.2
			slotTile.Parent = slotGridHeader
			addCorner(slotTile, 6)
			addPixelStroke(slotTile, THEME.PixelBorder, 1)

			local slotArt = Instance.new("ImageLabel")
			slotArt.Size = UDim2.fromOffset(44, 44)
			slotArt.Position = UDim2.new(0, 4, 0.5, -22)
			slotArt.BackgroundTransparency = 1
			slotArt.Parent = slotTile
			applyAtlasRect(slotArt, sKey, false)

			createText(slotTile, {
				Text = bagQuickLabels[sIdx] or "",
				Size = UDim2.new(1, -54, 1, -8),
				Position = UDim2.fromOffset(50, 4),
				TextSize = 11,
				Font = FONTS.Heading,
				Color = THEME.GoldBright,
				Scaled = true,
				MinTextSize = 7,
				MaxTextSize = 12,
			})
		end

		for bagIdx, gear in ipairs(CurrentProfile.GearInventory or {}) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl and (BagSlotFilter == "All" or tpl.Slot == BagSlotFilter) then
				local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity] or { Color = THEME.Gold }
				local setEn = GEAR_SET_EN[tpl.SetId]
				local slotEn = SLOT_EN[tpl.Slot] or { Short = tpl.Slot }
				local dupCnt = GearConfig.CountDuplicates(gear, CurrentProfile.GearInventory or {})
				local eqHero = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)
				local lv = gear.Level or 0
				local needsLB = (lv >= GearConfig.LimitBreakLevel and not gear.LimitBroken)

				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -12, 0, 82)
				row.BackgroundColor3 = THEME.Surface2
				row.BackgroundTransparency = 0.18
				row.Parent = ModalBody
				addCorner(row, 8)
				addPixelStroke(row, rInfo.Color, 1.5)

				createItemSheetIcon(row, tpl.IconOffset, tpl.IconSize, rInfo.Color, 58, UDim2.new(0, 12, 0.5, -29), bagIdx)

				createText(row, {
					Text = string.format("[%s] %s +%d (%s)", tpl.Rarity, getGearNameEn(tpl.Id, tpl.NameThai), lv, slotEn.Short),
					Size = UDim2.new(0.56, 0, 0, 22),
					Position = UDim2.fromOffset(82, 8),
					TextSize = 14,
					Font = FONTS.Heading,
					Color = rInfo.Color,
				})
				createText(row, {
					Text = formatGearStatsSummary(gear),
					Size = UDim2.new(0.56, 0, 0, 18),
					Position = UDim2.fromOffset(82, 32),
					TextSize = 11,
					Font = FONTS.Body,
					Color = THEME.TextMain,
				})
				createText(row, {
					Text = string.format(
						"%s · Dupes: %d%s%s",
						setEn and setEn.Name or "",
						dupCnt,
						eqHero and (" · Equipped: " .. getHeroNameEn(eqHero.Id, eqHero.NameThai)) or "",
						gear.LimitBroken and " · Limit Broken" or ""
					),
					Size = UDim2.new(0.56, 0, 0, 18),
					Position = UDim2.fromOffset(82, 54),
					TextSize = 10,
					Font = FONTS.Body,
					Color = THEME.Gold,
				})

				local upText = "MAX +10"
				if lv < GearConfig.MaxGearLevel then
					if needsLB then
						local reqDup = GearConfig.GetLimitBreakReq(tpl.Rarity)
						upText = string.format("Limit Break (%d/%d)", dupCnt, reqDup)
					else
						local gemCost = GearConfig.GetEnhanceCostGems(gear)
						local rate = GearConfig.GetEnhanceSuccessRate(gear)
						upText = string.format("Enhance +%d (%dG · %d%%)", lv + 1, gemCost, rate)
					end
				end

				local upBtn = createKitActionButton(row, {
					Text = upText,
					Size = UDim2.new(0, 198, 0, 38),
					Position = UDim2.new(1, -212, 0.5, -19),
					Style = (lv < GearConfig.MaxGearLevel) and "Confirm" or "Cancel",
					MaxTextSize = 11,
					ZIndex = 44,
				})

				if lv < GearConfig.MaxGearLevel and needsLB then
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
				elseif lv < GearConfig.MaxGearLevel then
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
		ModalHeader.Font = FONTS.EpicSerif
		ModalHeader.Text = string.format("ECLIPSE SUMMON ALTAR  ·  UR PITY %d / %d", urPity, HeroConfig.URPityThreshold)

		local bannerBar = Instance.new("Frame")
		bannerBar.Size = UDim2.new(1, -12, 0, 40)
		bannerBar.BackgroundTransparency = 1
		bannerBar.Parent = ModalBody
		local bannerLayout = Instance.new("UIListLayout")
		bannerLayout.FillDirection = Enum.FillDirection.Horizontal
		bannerLayout.Padding = UDim.new(0, 8)
		bannerLayout.Parent = bannerBar

		for _, bOpt in ipairs({
			{ Key = "Limited", Label = "Limited Banner: 5 UR Monarchs (Rate-Up)" },
			{ Key = "Standard", Label = "Standard Banner: All 15 Heroes" },
		}) do
			local bBtn = Instance.new("TextButton")
			bBtn.Size = UDim2.new(0, 275, 0, 36)
			bBtn.BackgroundColor3 = (SelectedBanner == bOpt.Key)
				and ((bOpt.Key == "Limited") and Color3.fromRGB(168, 85, 247) or THEME.Gold)
				or THEME.Surface2
			bBtn.Text = bOpt.Label
			bBtn.TextColor3 = (SelectedBanner == bOpt.Key and bOpt.Key == "Standard") and THEME.Canvas or THEME.TextMain
			bBtn.Font = FONTS.Heading
			bBtn.TextSize = 12
			bBtn.Parent = bannerBar
			addCorner(bBtn, 6)
			addPixelStroke(bBtn, (bOpt.Key == "Limited") and Color3.fromRGB(244, 63, 94) or THEME.Gold, 1.5)
			bBtn.MouseButton1Click:Connect(function()
				SelectedBanner = bOpt.Key
				renderModal()
			end)
		end

		local info = createText(ModalBody, {
			Text = "Rates: UR 1.50% (Shadow Monarch · Slime Sovereign · Limitless Sorcerer · Godspeed Assassin · Thunder Avenger) · SSR 13.50% · SR 35.00% · R 50.00% · Guaranteed UR at 150 pulls",
			Size = UDim2.new(1, -12, 0, 30),
			TextSize = 11,
			Font = FONTS.Body,
			Color = THEME.TextMuted,
		})
		info.TextWrapped = true

		local pityCard = Instance.new("Frame")
		pityCard.Size = UDim2.new(1, -12, 0, 56)
		pityCard.BackgroundColor3 = THEME.Surface2
		pityCard.BackgroundTransparency = 0.18
		pityCard.Parent = ModalBody
		addCorner(pityCard, 6)
		addPixelStroke(pityCard, Color3.fromRGB(244, 63, 94), 1.5)

		createText(pityCard, {
			Text = string.format("UR Pity: %d / %d  ·  SSR Pity: %d / %d", urPity, HeroConfig.URPityThreshold, ssrPity, HeroConfig.SSRPityThreshold),
			Size = UDim2.new(1, -20, 0, 22),
			Position = UDim2.new(0, 12, 0, 6),
			TextSize = 13,
			Font = FONTS.Heading,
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

		local autoSalvage = CurrentProfile.Settings.AutoSalvageRSR ~= false
		local autoSalvageBtn = Instance.new("TextButton")
		autoSalvageBtn.Size = UDim2.new(0, 340, 0, 34)
		autoSalvageBtn.BackgroundColor3 = autoSalvage and THEME.HP or THEME.Surface2
		autoSalvageBtn.Text = "Auto-Salvage R/SR Duplicates: " .. (autoSalvage and "ON" or "OFF")
		autoSalvageBtn.TextColor3 = THEME.TextMain
		autoSalvageBtn.Font = FONTS.Heading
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
				showToast(res.Message or "Summon failed!")
				return
			end
			playGachaCutscene(res.Results)
			local names = {}
			for _, item in ipairs(res.Results) do
				local tag = item.IsNew and " NEW!" or (item.WasSalvaged and string.format(" (+%d Frags)", item.StarFragmentsGained) or " (Copy +1)")
				table.insert(names, string.format("[%s] %s%s", item.Rarity, getHeroNameEn(item.HeroId, item.NameThai), tag))
			end
			showToast("Summoned: " .. table.concat(names, ", "))
		end

		local ticketIcon = GearConfig.TicketIcon or { Offset = Vector2.new(1238, 1473), Size = Vector2.new(159, 145) }

		local pull1 = createKitActionButton(ModalBody, {
			Text = "Summon x1 (100 Gems)",
			Size = UDim2.new(0, 310, 0, 48),
			Style = "Confirm",
			MaxTextSize = 14,
			Sfx = "SummonChime",
			ZIndex = 44,
		})
		local ticket1 = Instance.new("ImageLabel")
		ticket1.Size = UDim2.fromOffset(24, 24)
		ticket1.Position = UDim2.new(0, 10, 0.5, -12)
		ticket1.BackgroundTransparency = 1
		ticket1.Image = GearConfig.ItemSheetId or ""
		ticket1.ImageRectOffset = ticketIcon.Offset
		ticket1.ImageRectSize = ticketIcon.Size
		ticket1.ScaleType = Enum.ScaleType.Fit
		ticket1.ZIndex = 47
		ticket1.Parent = pull1
		pull1.MouseButton1Click:Connect(function() doPull(1) end)

		local pull10 = createKitActionButton(ModalBody, {
			Text = "Summon x10 (900 Gems · SR+ Guaranteed)",
			Size = UDim2.new(0, 370, 0, 52),
			Style = "Confirm",
			MaxTextSize = 14,
			Sfx = "SummonChime",
			ZIndex = 44,
		})
		local ticket10 = Instance.new("ImageLabel")
		ticket10.Size = UDim2.fromOffset(26, 26)
		ticket10.Position = UDim2.new(0, 10, 0.5, -13)
		ticket10.BackgroundTransparency = 1
		ticket10.Image = GearConfig.ItemSheetId or ""
		ticket10.ImageRectOffset = ticketIcon.Offset
		ticket10.ImageRectSize = ticketIcon.Size
		ticket10.ScaleType = Enum.ScaleType.Fit
		ticket10.ZIndex = 47
		ticket10.Parent = pull10
		pull10.MouseButton1Click:Connect(function() doPull(10) end)
	elseif ActiveTab == "Modes" then
		if ModesSubView == "Main" then
			-- ==================== VIEW 1: ILLUSTRATED 3-CARD CENTER MODE SHOWCASE ====================
			ModalHeader.Font = FONTS.Heading
			ModalHeader.Text = "BATTLE STAGES  ·  SELECT GAME MODE"
			local gridHolder = Instance.new("Frame")
			gridHolder.Size = UDim2.new(1, -12, 0, 340)
			gridHolder.BackgroundTransparency = 1
			gridHolder.Parent = ModalBody

			local modeCards = {
				{
					Id = "Campaign",
					AtlasRect = "CardExpedition",
					Featured = false,
					Title = "EXPEDITION",
					Subtitle = "Story Campaign · Eclipse Frontier",
					Progress = "Highest Stage: " .. tostring(CurrentProfile.CampaignStage or 1),
					Reward = "Drops: Gems · Gold · Equipment",
					BtnText = "Enter Expedition",
					BgColor = Color3.fromRGB(20, 26, 48),
					Accent = Color3.fromRGB(96, 165, 250),
				},
				{
					Id = "ElementalRaid",
					AtlasRect = "CardElementalTrial",
					Featured = true,
					Title = "ELEMENTAL TRIAL",
					Subtitle = "5 Elemental Raid Bosses · Scaling Waves",
					Progress = "5 Bosses · Enrage Every 5 Waves",
					Reward = "Drops: Elemental Stones · Trait Tokens · Relics",
					BtnText = "Select Raid Boss",
					BgColor = Color3.fromRGB(36, 20, 32),
					Accent = THEME.Gold,
				},
				{
					Id = "Endless",
					AtlasRect = "CardVoidTower",
					Featured = false,
					Title = "VOID TOWER",
					Subtitle = "Endless Wave Climb · Boss Rush",
					Progress = "Best Record: Wave " .. tostring(CurrentProfile.HighestWave or 1),
					Reward = "Drops: Gems · Star Frags · Mythic Gear",
					BtnText = "Climb Void Tower",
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
				addPixelStroke(card, mc.Featured and THEME.GoldBright or mc.Accent, mc.Featured and 2 or 1.2)
				playModalPopIn(card, (idx - 1) * 0.055)

				local artImg = Instance.new("ImageLabel")
				artImg.Name = mc.AtlasRect .. "Art"
				artImg.Size = UDim2.fromScale(1, 0.78)
				artImg.Position = UDim2.fromScale(0, 0)
				artImg.BackgroundTransparency = 1
				artImg.Parent = card
				applyAtlasRect(artImg, mc.AtlasRect, false)

				local bottomScrim = Instance.new("Frame")
				bottomScrim.Size = UDim2.fromScale(1, 0.56)
				bottomScrim.Position = UDim2.fromScale(0, 0.44)
				bottomScrim.BackgroundColor3 = Color3.fromRGB(10, 13, 24)
				bottomScrim.BackgroundTransparency = 0.08
				bottomScrim.BorderSizePixel = 0
				bottomScrim.ZIndex = 43
				bottomScrim.Parent = card

				local grad = Instance.new("UIGradient")
				grad.Rotation = 90
				grad.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.24, 0.14),
					NumberSequenceKeypoint.new(1, 0),
				})
				grad.Parent = bottomScrim

				if mc.Featured then
					attachGoldSheen(card)
				end

				local progressBadge = Instance.new("Frame")
				progressBadge.Size = UDim2.new(1, -20, 0, 22)
				progressBadge.Position = UDim2.new(0, 10, 0, 10)
				progressBadge.BackgroundColor3 = Color3.fromRGB(11, 14, 23)
				progressBadge.BackgroundTransparency = 0.22
				progressBadge.BorderSizePixel = 0
				progressBadge.ZIndex = 44
				progressBadge.Parent = card
				addCorner(progressBadge, 6)

				createText(progressBadge, {
					Text = mc.Progress,
					Size = UDim2.new(1, -10, 1, 0),
					Position = UDim2.new(0, 6, 0, 0),
					TextSize = 11,
					Font = FONTS.Heading,
					Color = mc.Featured and THEME.GoldBright or mc.Accent,
					Scaled = true,
					MinTextSize = 7,
					MaxTextSize = 11,
				}).ZIndex = 45

				createText(card, {
					Text = mc.Title,
					Size = UDim2.new(1, -20, 0, 30),
					Position = UDim2.new(0, 10, 0, 166),
					TextSize = 19,
					Font = FONTS.EpicSerif,
					Color = THEME.TextMain,
					Scaled = true,
					MinTextSize = 10,
					MaxTextSize = 20,
				}).ZIndex = 45
				createText(card, {
					Text = mc.Subtitle,
					Size = UDim2.new(1, -20, 0, 20),
					Position = UDim2.new(0, 10, 0, 198),
					TextSize = 11,
					Font = FONTS.Body,
					Color = THEME.TextMuted,
					Scaled = true,
					MinTextSize = 7,
					MaxTextSize = 11,
				}).ZIndex = 45
				local rwLbl = createText(card, {
					Text = mc.Reward,
					Size = UDim2.new(1, -20, 0, 34),
					Position = UDim2.new(0, 10, 0, 222),
					TextSize = 11,
					Font = FONTS.Body,
					Color = THEME.Gold,
				})
				rwLbl.TextWrapped = true
				rwLbl.ZIndex = 45

				local goBtn = createKitActionButton(card, {
					Text = mc.BtnText,
					Size = UDim2.new(1, -20, 0, 44),
					Position = UDim2.new(0, 10, 1, -54),
					Style = mc.Featured and "Confirm" or "Cancel",
					MaxTextSize = 13,
					ZIndex = 46,
				})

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
			ModalHeader.Font = FONTS.EpicSerif
			ModalHeader.Text = "ELEMENTAL RAID BOSSES  ·  SELECT TIER"

			local topCtrl = Instance.new("Frame")
			topCtrl.Size = UDim2.new(1, -12, 0, 42)
			topCtrl.BackgroundTransparency = 1
			topCtrl.Parent = ModalBody
			local topLayout = Instance.new("UIListLayout")
			topLayout.FillDirection = Enum.FillDirection.Horizontal
			topLayout.Padding = UDim.new(0, 8)
			topLayout.Parent = topCtrl

			local backBtn = createKitActionButton(topCtrl, {
				Text = "← Back to Stages",
				Size = UDim2.new(0, 134, 0, 36),
				Style = "Cancel",
				MaxTextSize = 12,
				ZIndex = 44,
			})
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
				wBtn.Font = FONTS.Heading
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
			minusBtn.Font = FONTS.Heading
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
			plusBtn.Font = FONTS.Heading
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
					"Selected Tier: Wave %d · Enrage Lv.%d (+%d%% SPD) · Defeat to earn Elemental Stones, Gems, Trait Tokens & Relics",
					SelectedRaidWave,
					enrageTier,
					enrageTier * 10
				),
				Size = UDim2.new(1, -12, 0, 22),
				TextSize = 12,
				Font = FONTS.Body,
				Color = THEME.Gold,
			})

			local FALLBACK_BOSS_ROW: { [string]: number } = {
				Fire = 0,
				Light = 1,
				Dark = 2,
				Water = 3,
				Wind = 3,
			}

			for _, elem in ipairs(BossConfig.ElementOrder) do
				local boss = BossConfig.Bosses[elem]
				local bossEn = BOSS_EN[elem] or { Name = elem .. " Boss", Raid = "Elemental Raid", S1 = "Strike", S2 = "Surge", S3 = "Calamity" }
				local eEn = ELEMENT_EN[elem] or { Name = elem, Stone = elem .. " Stones" }
				local counterEn = ELEMENT_EN[boss.CounterElement] or { Name = boss.CounterElement }
				local scaled = BossConfig.GetScaledStats(elem, SelectedRaidWave)
				local loot = BossConfig.GetWaveLoot(elem, SelectedRaidWave)
				local ownedStones = (CurrentProfile.ElementalStones and CurrentProfile.ElementalStones[elem]) or 0

				local rCard = Instance.new("Frame")
				rCard.Size = UDim2.new(1, -12, 0, 114)
				rCard.BackgroundColor3 = THEME.Surface2
				rCard.BackgroundTransparency = 0.18
				rCard.Parent = ModalBody
				addCorner(rCard, 10)
				addPixelStroke(rCard, boss.AccentColor, 1.5)

				local bossImg = Instance.new("ImageLabel")
				bossImg.Size = UDim2.fromOffset(92, 92)
				bossImg.Position = UDim2.new(0, 10, 0, 11)
				bossImg.BackgroundColor3 = Color3.fromRGB(10, 14, 26)
				bossImg.BackgroundTransparency = 0.25
				bossImg.BorderSizePixel = 0
				bossImg.ScaleType = Enum.ScaleType.Fit
				bossImg.Parent = rCard
				addCorner(bossImg, 8)
				local rawBossSheet = BossConfig.BossSheets and BossConfig.BossSheets[elem]
				if isNumericAssetId(rawBossSheet) then
					BossConfig.ApplyBossFrame(bossImg, elem, 0, "left")
				else
					local fRow = FALLBACK_BOSS_ROW[elem] or 2
					bossImg.Image = SpriteConfig.MasterSheetId or ""
					bossImg.ImageRectOffset = Vector2.new(768, fRow * 256)
					bossImg.ImageRectSize = Vector2.new(256, 256)
					bossImg.ImageColor3 = boss.AccentColor:Lerp(Color3.fromRGB(32, 24, 46), 0.35)
				end

				createText(rCard, {
					Text = string.format("%s (%s) · Weak to %s", bossEn.Name, bossEn.Raid, counterEn.Name),
					Size = UDim2.new(1, -240, 0, 22),
					Position = UDim2.new(0, 114, 0, 10),
					TextSize = 15,
					Font = FONTS.EpicSerif,
					Color = boss.AccentColor,
				})
				createText(rCard, {
					Text = string.format("HP %s · ATK %s · DEF %d · SPD %d (Owned: %d %s)", formatNumber(scaled.HP), formatNumber(scaled.ATK), scaled.DEF, scaled.SPD, ownedStones, eEn.Stone),
					Size = UDim2.new(1, -240, 0, 20),
					Position = UDim2.new(0, 114, 0, 34),
					TextSize = 12,
					Font = FONTS.Body,
					Color = THEME.TextMain,
				})
				createText(rCard, {
					Text = string.format("Skills: %s / %s · Ult: %s", bossEn.S1, bossEn.S2, bossEn.S3),
					Size = UDim2.new(1, -240, 0, 18),
					Position = UDim2.new(0, 114, 0, 56),
					TextSize = 11,
					Font = FONTS.Body,
					Color = THEME.TextMuted,
				})
				createText(rCard, {
					Text = string.format(
						"Wave %d Loot: +%d %s · +%d Gems · +%d Gold · +%d Traits · Relic %d%%",
						SelectedRaidWave,
						loot.Stones,
						eEn.Stone,
						loot.Gems,
						loot.Gold,
						loot.TraitTokens,
						math.floor(loot.RelicDropChance * 100)
					),
					Size = UDim2.new(1, -240, 0, 20),
					Position = UDim2.new(0, 114, 0, 80),
					TextSize = 11,
					Font = FONTS.Body,
					Color = THEME.Gold,
				})

				local fightBtn = createKitActionButton(rCard, {
					Text = "Challenge W" .. tostring(SelectedRaidWave),
					Size = UDim2.new(0, 128, 0, 44),
					Position = UDim2.new(1, -138, 0.5, -22),
					Style = "Confirm",
					MaxTextSize = 13,
					Sfx = "SummonChime",
					ZIndex = 44,
				})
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
		local isSelected = (key == tabKey)
		btn.BackgroundColor3 = isSelected and THEME.Primary or THEME.Surface2
		btn.BackgroundTransparency = isSelected and 0.14 or 0.28
		local st = btn:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = isSelected and THEME.Gold or THEME.PixelBorder
			st.Transparency = isSelected and 0.15 or 0.45
		end
	end
	renderModal()
end

for idx, tab in ipairs(MenuTabs) do
	local isInitial = (tab.Key == "Play")
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = idx
	btn.Size = UDim2.fromScale(1, 0.145)
	btn.BackgroundColor3 = isInitial and THEME.Primary or THEME.Surface2
	btn.BackgroundTransparency = isInitial and 0.14 or 0.28
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.Parent = Sidebar
	addCorner(btn, 10)
	local bStroke = addPixelStroke(btn, isInitial and THEME.Gold or THEME.PixelBorder, 1)
	bStroke.Transparency = isInitial and 0.15 or 0.45
	attachSpringBounce(btn, "UIClick")

	local iconImg = Instance.new("ImageLabel")
	iconImg.Name = "TabIcon"
	iconImg.AnchorPoint = Vector2.new(0.5, 0)
	iconImg.Size = UDim2.fromScale(0.42, 0.46)
	iconImg.Position = UDim2.fromScale(0.5, 0.10)
	iconImg.BackgroundTransparency = 1
	iconImg.Parent = btn
	local iconRatio = Instance.new("UIAspectRatioConstraint")
	iconRatio.AspectRatio = 1
	iconRatio.Parent = iconImg
	applyAtlasRect(iconImg, tab.IconKey, false)

	createText(btn, {
		Text = tab.Label,
		Size = UDim2.fromScale(0.92, 0.34),
		Position = UDim2.fromScale(0.04, 0.60),
		TextSize = 11,
		Font = FONTS.Heading,
		Color = THEME.TextMain,
		XAlign = Enum.TextXAlignment.Center,
		Scaled = true,
		MinTextSize = 7,
		MaxTextSize = 12,
	})

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.fromScale(0.28, 0.38)
	badge.Position = UDim2.fromScale(0.76, -0.08)
	badge.BackgroundColor3 = THEME.Danger
	badge.Text = ""
	badge.TextColor3 = THEME.TextMain
	badge.Font = FONTS.Heading
	badge.TextSize = 10
	badge.TextScaled = true
	badge.Visible = false
	badge.ZIndex = 18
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

local MuteAudioBtn = Instance.new("TextButton")
MuteAudioBtn.Name = "MuteAudioBtn"
MuteAudioBtn.LayoutOrder = 6
MuteAudioBtn.Size = UDim2.fromScale(1, 0.145)
MuteAudioBtn.BackgroundColor3 = THEME.Surface2
MuteAudioBtn.BackgroundTransparency = 0.28
MuteAudioBtn.Text = ""
MuteAudioBtn.AutoButtonColor = false
MuteAudioBtn.Parent = Sidebar
addCorner(MuteAudioBtn, 10)
local muteStroke = addPixelStroke(MuteAudioBtn, THEME.Gold, 1)
muteStroke.Transparency = 0.35
attachSpringBounce(MuteAudioBtn, "UIClick")

local SpeakerIconImg = Instance.new("ImageLabel")
SpeakerIconImg.Name = "SpeakerIcon"
SpeakerIconImg.AnchorPoint = Vector2.new(0.5, 0)
SpeakerIconImg.Size = UDim2.fromScale(0.42, 0.46)
SpeakerIconImg.Position = UDim2.fromScale(0.5, 0.10)
SpeakerIconImg.BackgroundTransparency = 1
SpeakerIconImg.Parent = MuteAudioBtn
local spkRatio = Instance.new("UIAspectRatioConstraint")
spkRatio.AspectRatio = 1
spkRatio.Parent = SpeakerIconImg
applyAtlasRect(SpeakerIconImg, "IconSpeaker", false)

local MuteAudioLabel = createText(MuteAudioBtn, {
	Text = "Audio: ON",
	Size = UDim2.fromScale(0.92, 0.34),
	Position = UDim2.fromScale(0.04, 0.60),
	TextSize = 10,
	Font = FONTS.Heading,
	Color = THEME.GoldBright,
	XAlign = Enum.TextXAlignment.Center,
	Scaled = true,
	MinTextSize = 7,
	MaxTextSize = 11,
})

MuteAudioBtn.MouseButton1Click:Connect(function()
	local sm = _G.AnimePixelSound
	local muted = (sm and sm.ToggleMute) and sm:ToggleMute() or false
	MuteAudioLabel.Text = muted and "Audio: OFF" or "Audio: ON"
	MuteAudioLabel.TextColor3 = muted and THEME.TextMuted or THEME.GoldBright
	SpeakerIconImg.ImageTransparency = muted and 0.55 or 0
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

local function updateCardEnergyState(card: SquadCardRefs, energy: number, readyText: string?, isUR: boolean?)
	local clamped = math.clamp(energy / 100, 0, 1)
	card.EnergyFill.Size = UDim2.fromScale(clamped, 1)
	local isReady = energy >= 100
	card.UltimateBtnArt.ImageTransparency = isReady and 0 or 0.65
	if isReady then
		card.ReadyHint.Text = readyText or "Skill Ready"
		card.ReadyHint.TextColor3 = isUR and Color3.fromRGB(244, 114, 182) or THEME.GoldBright
	else
		card.ReadyHint.Text = string.format("%d%%", math.floor(clamped * 100))
		card.ReadyHint.TextColor3 = THEME.TextMuted
	end
end

local function updateProfileHUD(profile: any)
	CurrentProfile = profile
	LevelLabel.Text = "★ Lv. " .. tostring(profile.Level)
	local need = math.floor(100 * (profile.Level ^ 1.35))
	ExpFill.Size = UDim2.fromScale(math.clamp(profile.Exp / math.max(1, need), 0, 1), 1)
	GemsLabel.Text = formatNumber(profile.Gems or 0)
	GoldLabel.Text = formatNumber(profile.Gold or 0)
	local summonCount = profile.SummonTickets or math.floor((profile.Gems or 0) / 100)
	TicketLabel.Text = formatNumber(summonCount)

	SidebarBadges.Summon.Visible = summonCount > 0
	SidebarBadges.Summon.Text = summonCount > 9 and "9+" or tostring(summonCount)

	local unequippedGear = 0
	for _, g in ipairs(profile.GearInventory or {}) do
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
			local elemEn = ELEMENT_EN[def.Element] or { Name = def.Element }
			local rInfo = HeroConfig.RarityInfo[def.Rarity]
			local rColor = rInfo.Color
			local roleKey = resolveHeroRoleKey(def)
			local roleMeta = HERO_ROLE_META[roleKey] or HERO_ROLE_META.Striker
			local traitEn = owned.TraitId and TRAIT_EN[owned.TraitId] or nil
			refs.Portrait.Visible = true
			refs.PortraitStroke.Color = rColor
			-- Slice hero portrait from Col 0 (IDLE); GreenSparkHero uses Row 3 (Y = 768, 256x256)
			applyHeroPortrait(refs.Portrait, def.Id, SpriteConfig.Columns.IDLE)

			refs.ElementBadge.Visible = true
			applyAtlasRect(refs.ElementBadge, "Elem" .. def.Element, false)
			refs.RoleBadge.Visible = true
			applyAtlasRect(refs.RoleBadge, roleMeta.RectKey, false)

			refs.NameLabel.Text = string.format("[%s] %s", def.Rarity, getHeroNameEn(def.Id, def.NameThai))
			refs.NameLabel.TextColor3 = rColor
			refs.MetaLabel.Text = string.format(
				"%s · ★%d · Lv.%d/%d%s",
				elemEn.Name,
				owned.Stars,
				owned.Level,
				owned.LevelCap or 20,
				traitEn and (" · " .. traitEn.Name) or ""
			)
			refs.EnergyFill.BackgroundColor3 = (def.Rarity == "UR") and Color3.fromRGB(232, 121, 249) or THEME.Energy
			refs.Button:SetAttribute("ReadyLabel", RARITY_READY_EN[def.Rarity] or "Skill Ready")
			refs.Button:SetAttribute("IsUR", def.Rarity == "UR")
		else
			refs.Portrait.Visible = false
			refs.ElementBadge.Visible = false
			refs.RoleBadge.Visible = false
			refs.PortraitStroke.Color = THEME.PixelBorder
			refs.NameLabel.Text = "Empty Slot"
			refs.NameLabel.TextColor3 = THEME.TextMuted
			refs.MetaLabel.Text = "Assign in Heroes"
			refs.UltimateBtnArt.ImageTransparency = 0.8
			refs.ReadyHint.Text = "-"
			refs.ReadyHint.TextColor3 = THEME.TextMuted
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
		WaveRingNum.Text = "W" .. tostring(evt.Wave or 1)
		if evt.Mode == "ElementalRaid" and evt.RaidElement then
			local enrageTier = math.floor((evt.Wave or 1) / 5)
			WaveLabel.Text = string.format("RAID W.%d · %s", evt.Wave, getBossNameEn(evt.RaidElement, nil))
			BossCountdownLabel.Text = enrageTier > 0 and ("Enrage Lv." .. tostring(enrageTier)) or "Elemental Raid"
			WaveContainer.Visible = false
			BossHudFrame.Visible = true
			setBgmMode("BossRaid")
		else
			WaveLabel.Text = string.format("WAVE %d", evt.Wave or 1)
			BossCountdownLabel.Text = evt.IsBossWave
				and "BOSS WAVE INCOMING!"
				or string.format("Boss in %d waves", evt.BossIn or 1)
			WaveContainer.Visible = true
			BossHudFrame.Visible = false
			setBgmMode("Campaign")
		end
		for _, h in ipairs(evt.Heroes or {}) do
			local card = SquadCards[h.SlotIndex]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp(h.HP / math.max(1, h.MaxHP), 0, 1), 1)
				updateCardEnergyState(card, h.Energy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		end
	elseif evt.Type == "BossHudSync" then
		BossHudFrame.Visible = true
		local enrageNote = (evt.EnrageTier and evt.EnrageTier > 0) and (" · ENRAGE Lv." .. tostring(evt.EnrageTier)) or ""
		local bossTitleEn = getBossNameEn(evt.RaidElement or evt.Element, evt.BossNameThai)
		BossHudTitle.Text = string.format("BOSS W.%d · %s%s", evt.Wave or 1, bossTitleEn, enrageNote)
		local shieldSuffix = (evt.ShieldHP and evt.ShieldHP > 0) and (" [Shield " .. formatNumber(evt.ShieldHP) .. "]") or ""
		BossHudHpText.Text = string.format("%s / %s%s", formatNumber(evt.HP or 0), formatNumber(evt.MaxHP or 1), shieldSuffix)
		BossHpFill.Size = UDim2.fromScale(math.clamp((evt.HP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 0.72)
		BossShieldFill.Size = UDim2.fromScale(math.clamp((evt.ShieldHP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 0.72)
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
		playModalPopIn(BossWarningBanner, 0)
		task.delay(1.5, function()
			BossWarningBanner.Visible = false
		end)
	elseif evt.Type == "BossVictoryLoot" then
		playUiSfx("VictoryFanfare")
		LastVictoryElement = evt.Element or "Fire"
		LastVictoryWave = evt.Wave or 1
		local eEn = ELEMENT_EN[LastVictoryElement] or { Stone = "Elemental Stones" }
		local bNameEn = getBossNameEn(LastVictoryElement, evt.BossNameThai)
		BossVictorySub.Text = string.format("%s · Wave %d", bNameEn, LastVictoryWave)
		local relicEn = evt.GearDropThai and (THAI_TO_EN_MAP[evt.GearDropThai] or "Elemental Relic") or nil
		local relicLine = relicEn and string.format("\nBonus Relic: [%s] %s", evt.GearDropRarity or "SSR", relicEn) or ""
		BossVictoryLootText.Text = string.format(
			"+%d %s\n+%d Gems · +%d Gold\n+%d Trait Tokens · +%d Star Frags%s",
			evt.Stones or 0,
			eEn.Stone,
			evt.Gems or 0,
			evt.Gold or 0,
			evt.TraitTokens or 0,
			evt.StarFragments or 0,
			relicLine
		)
		NextWaveBtnLabel.Text = "Challenge Wave " .. tostring(LastVictoryWave + 1)
		RepeatWaveBtnLabel.Text = "Repeat Wave " .. tostring(LastVictoryWave)
		BossVictoryOverlay.Visible = true
		playModalPopIn(BossVictoryCard, 0)
	elseif evt.Type == "Attack" then
		if string.sub(evt.AttackerId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.AttackerId, 6))
			local card = slot and SquadCards[slot]
			if card and evt.AttackerEnergy then
				updateCardEnergyState(card, evt.AttackerEnergy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		elseif string.sub(evt.TargetId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.TargetId, 6))
			local card = slot and SquadCards[slot]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp(evt.RemainingHP / math.max(1, evt.MaxHP), 0, 1), 1)
				if evt.TargetEnergy then
					updateCardEnergyState(card, evt.TargetEnergy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
				end
			end
		end
	elseif evt.Type == "Ultimate" or evt.Type == "ActiveSkill" or evt.Type == "BossSkill" or evt.Type == "BossUltimate" then
		for _, h in ipairs(evt.Heroes or {}) do
			local card = SquadCards[h.SlotIndex]
			if card then
				card.HPFill.Size = UDim2.fromScale(math.clamp(h.HP / math.max(1, h.MaxHP), 0, 1), 1)
				updateCardEnergyState(card, h.Energy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		end
	elseif evt.Type == "StateSync" then
		PauseBtnLabel.Text = evt.IsPaused and "Resume" or "Pause"
		SpeedBtnLabel.Text = "Speed " .. tostring(evt.Speed) .. "x"
		AutoBtnLabel.Text = evt.AutoBattle and "Auto: ON" or "Auto: OFF"
		AutoBtnLabel.TextColor3 = evt.AutoBattle and THEME.GoldBright or THEME.TextMuted
		AutoBtn.ImageColor3 = evt.AutoBattle and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(145, 150, 170)
		AutoBtn.ImageTransparency = evt.AutoBattle and 0 or 0.22
	elseif evt.Type == "WaveClear" then
		local gearEn = evt.GearDropThai and (THAI_TO_EN_MAP[evt.GearDropThai] or "Mystic Gear") or nil
		local bonus = gearEn and (" · Drop: " .. gearEn) or ""
		showToast(string.format("Wave %d Cleared! +%d Gold%s", evt.Wave or 1, evt.Gold or 0, bonus))
	end
end)

task.spawn(function()
	local initialProfile = RequestInitialDataFn:InvokeServer()
	if initialProfile then
		updateProfileHUD(initialProfile)
	end
end)

--!strict
--[[
	ReplicatedStorage/Modules/HeroConfig.lua
	ฐานข้อมูลฮีโร่ 15 ตัวหลักที่ผูกตรงกับ 4x4 Transparent Master Sprite Sheet (rbxassetid://75482847292782)
	ธีม: แฟนตาซีอนิเมะพิกเซล (Dark Mystic Anime Legends) — ภาษาไทยทั้งหมด
]]

local SpriteConfig = require(script.Parent:WaitForChild("SpriteConfig"))

export type ElementType = "Fire" | "Water" | "Wind" | "Light" | "Dark"
export type RarityType = "R" | "SR" | "SSR" | "UR"
export type AttackType = "Melee" | "Ranged"
export type HeroRole = "Fighter" | "Marksman" | "Assassin" | "Mage" | "Magic" | "Tank" | "Support"
export type ProjectileStyle = "None" | "Arrow" | "Fireball" | "WindBlade" | "EnergyOrb" | "LightningBolt"
export type UltimateVfxType =
	"FireDragonWave"
	| "EmeraldSmashBurst"
	| "ChidoriLightningBeam"
	| "ShadowMonarchSlash"
	| "ChainsawCrimsonBurst"
	| "GodspeedLightningBeam"
	| "StarburstSlashWave"
	| "MegiddoWaterBeam"
	| "AntiMagicSlash"
	| "BloodSpearBurst"
	| "GoldenKamehamehaBeam"
	| "HollowPurpleSphere"
	| "RedHawkFlameBurst"
	| "EmeraldDragonTornado"
	| "RengokuFlameDragon"

export type UniquePassiveInfo = {
	Id: string,
	Name: string,
	Description: string,
}

export type HeroDefinition = {
	Id: string,
	SpriteKey: string?, -- Exact key matching SpriteConfig.Characters
	SpriteRow: number, -- 0-based row index on assigned character sprite sheet
	NameThai: string,
	TitleThai: string,
	Rarity: RarityType,
	Element: ElementType,
	AttackType: AttackType, -- Basic attack range: "Melee" or "Ranged"
	SkillAttackType: AttackType?, -- Skill/Ultimate range: "Melee" or "Ranged"
	ProjectileStyle: ProjectileStyle,
	Role: HeroRole,
	RoleThai: string,
	UniquePassive: UniquePassiveInfo?,
	BaseHP: number,
	BaseATK: number,
	BaseDEF: number,
	BaseSPD: number,
	CritRate: number,
	CritDamage: number,
	UltimateNameThai: string,
	UltimateDescThai: string,
	UltimateMultiplier: number,
	UltimateTargetType: "Single" | "LinePierce" | "AllEnemies" | "TeamHealAndStrike",
	UltimateVfx: UltimateVfxType,
	AccentColor: Color3,
	MasterSheetId: string,
}

export type RaidDifficulty = "Normal" | "Hard" | "Hell"
export type TraitRarity = "Common" | "Rare" | "Epic" | "Mythic"

export type TraitDefinition = {
	Id: string,
	NameThai: string,
	Rarity: TraitRarity,
	DescThai: string,
	AtkPct: number?,
	HpPct: number?,
	DefPct: number?,
	SpdPct: number?,
	AllStatsPct: number?,
	CritRateAdd: number?,
	CritDmgAdd: number?,
	UltDmgPct: number?,
	EnergyRegenPct: number?,
}

local HeroConfig = {}

HeroConfig.URPityThreshold = 150
HeroConfig.SSRPityThreshold = 50
HeroConfig.MaxStars = 6
HeroConfig.MaxLevel = 100

HeroConfig.RarityOrder = {
	R = 1,
	SR = 2,
	SSR = 3,
	UR = 4,
}

-- รายชื่อฮีโร่ UR ตู้ลิมิเต็ด (รวม 5 UR ใหม่ + 3 UR เดิม พร้อม True Ultimate Cut-in)
HeroConfig.LimitedURPool = {
	"Goju",
	"Makimi",
	"Narito",
	"Goko",
	"Frierem",
	"Rimuru",
	"SungJinWoo",
	"Kenpachi",
}

HeroConfig.StarterSquad = {
	"Rimuru",
	"Gohan",
	"Ichigo",
	"Shizue",
}

HeroConfig.LegacyHeroMap = {
	FireDragonFighter = "Shizue",
	FlameDragonFighter = "Shizue",
	StrawHatFighter = "Shizue",
	FlameHashira = "Shizue",
	GoldenWarrior = "Gohan",
	ShadowAvenger = "Gohan",
	GodspeedAssassin = "Gohan",
	BlackSwordsman = "Ichigo",
	OneEyedGhoul = "Ichigo",
	ShadowMonarch = "SungJinWoo",
	SlimeMonarch = "Rimuru",
	GreenSparkHero = "Rimuru",
	BlindfoldedSorcerer = "Kenpachi",
	ChainsawDevil = "Kenpachi",
	ThreeBladeSwordsman = "Kenpachi",
	AntiMagicKnight = "Kenpachi",
}

function HeroConfig.ResolveHeroId(heroId: string): string
	if HeroConfig.Heroes and HeroConfig.Heroes[heroId] then
		return heroId
	end
	return HeroConfig.LegacyHeroMap[heroId] or "Shizue"
end

HeroConfig.RarityInfo = {
	R = {
		Label = "R",
		NameThai = "ระดับ R",
		Color = Color3.fromRGB(148, 163, 184), -- Slate Silver
		AccentColor = Color3.fromRGB(203, 213, 225),
		BaseStars = 1,
		LevelGrowth = 0.07, -- +7%/เลเวล
		GachaWeight = 50.0, -- 50%
		SkillMultiplier = 1.6,
		DefIgnore = 0,
		ReadyLabelThai = "สกิลพร้อม",
		SkillCategoryThai = "สกิลพื้นฐาน",
		FragmentScale = 1.0,
		SalvageSoulShards = 15,
		SalvageStarFragments = 12,
	},
	SR = {
		Label = "SR",
		NameThai = "ระดับ SR",
		Color = Color3.fromRGB(16, 185, 129), -- Emerald / Blue
		AccentColor = Color3.fromRGB(56, 189, 248),
		BaseStars = 1,
		LevelGrowth = 0.085, -- +8.5%/เลเวล
		GachaWeight = 35.0, -- 35%
		SkillMultiplier = 2.1,
		DefIgnore = 0,
		ReadyLabelThai = "สกิลพร้อม",
		SkillCategoryThai = "สกิลใช้งาน",
		FragmentScale = 1.25,
		SalvageSoulShards = 35,
		SalvageStarFragments = 28,
	},
	SSR = {
		Label = "SSR",
		NameThai = "ระดับ SSR",
		Color = Color3.fromRGB(245, 158, 11), -- Radiant Gold
		AccentColor = Color3.fromRGB(253, 224, 71),
		BaseStars = 1,
		LevelGrowth = 0.105, -- +10.5%/เลเวล
		GachaWeight = 13.5, -- 13.5%
		SkillMultiplier = 2.8,
		DefIgnore = 0,
		ReadyLabelThai = "สกิลพร้อม",
		SkillCategoryThai = "สกิลขั้นสูง",
		FragmentScale = 1.6,
		SalvageSoulShards = 80,
		SalvageStarFragments = 65,
	},
	UR = {
		Label = "UR",
		NameThai = "ระดับ UR",
		Color = Color3.fromRGB(244, 63, 94), -- Prismatic Crimson-Violet
		AccentColor = Color3.fromRGB(168, 85, 247),
		BaseStars = 1,
		LevelGrowth = 0.14, -- +14%/เลเวล
		GachaWeight = 1.5, -- 1.5% + การันตี UR ที่ 150 โรล
		SkillMultiplier = 5.5,
		DefIgnore = 0.25, -- เจาะเกราะ 25%
		ReadyLabelThai = "อัลติเมทพร้อม",
		SkillCategoryThai = "ท่าอัลติเมท",
		FragmentScale = 2.0,
		SalvageSoulShards = 180,
		SalvageStarFragments = 140,
	},
}

HeroConfig.ElementInfo = {
	Fire = {
		NameThai = "ไฟ",
		StoneNameThai = "หินธาตุไฟ",
		Symbol = "🔥",
		Color = Color3.fromRGB(239, 68, 68),
	},
	Water = {
		NameThai = "น้ำ",
		StoneNameThai = "หินธาตุน้ำ",
		Symbol = "💧",
		Color = Color3.fromRGB(56, 189, 248),
	},
	Wind = {
		NameThai = "ลม",
		StoneNameThai = "หินธาตุลม",
		Symbol = "🌪",
		Color = Color3.fromRGB(52, 211, 153),
	},
	Light = {
		NameThai = "แสง",
		StoneNameThai = "หินธาตุแสง",
		Symbol = "✦",
		Color = Color3.fromRGB(250, 204, 21),
	},
	Dark = {
		NameThai = "มืด",
		StoneNameThai = "หินธาตุมืด",
		Symbol = "☾",
		Color = Color3.fromRGB(192, 132, 252),
	},
}

-- ==================== ระบบนิสัยตัวละคร (Hero Traits / Personalities) ====================
HeroConfig.TraitRarityInfo = {
	Common = { NameThai = "ธรรมดา", RatePct = 60, Color = Color3.fromRGB(148, 163, 184) },
	Rare = { NameThai = "หายาก", RatePct = 25, Color = Color3.fromRGB(56, 189, 248) },
	Epic = { NameThai = "มหากาพย์", RatePct = 12, Color = Color3.fromRGB(192, 132, 252) },
	Mythic = { NameThai = "ตำนานเทพ", RatePct = 3, Color = Color3.fromRGB(245, 158, 11) },
}

HeroConfig.Traits = {
	-- Common (60%)
	strong = { Id = "strong", NameThai = "แข็งแกร่ง", Rarity = "Common", DescThai = "+8% ATK", AtkPct = 0.08 },
	tough = { Id = "tough", NameThai = "อึดถึก", Rarity = "Common", DescThai = "+10% HP", HpPct = 0.10 },
	swift = { Id = "swift", NameThai = "ว่องไว", Rarity = "Common", DescThai = "+8% SPD", SpdPct = 0.08 },
	-- Rare (25%)
	berserk = { Id = "berserk", NameThai = "บ้าคลั่ง", Rarity = "Rare", DescThai = "+15% ATK, -5% DEF", AtkPct = 0.15, DefPct = -0.05 },
	precise = { Id = "precise", NameThai = "แม่นยำ", Rarity = "Rare", DescThai = "+12% CRIT Rate", CritRateAdd = 0.12 },
	iron_fortress = { Id = "iron_fortress", NameThai = "ปราการเหล็ก", Rarity = "Rare", DescThai = "+18% DEF", DefPct = 0.18 },
	-- Epic (12%)
	destroyer = { Id = "destroyer", NameThai = "จอมทำลายล้าง", Rarity = "Epic", DescThai = "+22% ATK, +15% CRIT DMG", AtkPct = 0.22, CritDmgAdd = 0.15 },
	arcane_emperor = { Id = "arcane_emperor", NameThai = "จักรพรรดิเวทย์", Rarity = "Epic", DescThai = "+20% Ultimate DMG & +15% Energy Regen", UltDmgPct = 0.20, EnergyRegenPct = 0.15 },
	-- Mythic (3%)
	undefeated_king = { Id = "undefeated_king", NameThai = "ราชันย์ไร้พ่าย", Rarity = "Mythic", DescThai = "+30% All Stats", AllStatsPct = 0.30 },
	god_of_war = { Id = "god_of_war", NameThai = "เทพเจ้าแห่งสงคราม", Rarity = "Mythic", DescThai = "+40% ATK & +25% CRIT DMG", AtkPct = 0.40, CritDmgAdd = 0.25 },
} :: { [string]: TraitDefinition }

HeroConfig.TraitsByRarity = {
	Common = { "strong", "tough", "swift" },
	Rare = { "berserk", "precise", "iron_fortress" },
	Epic = { "destroyer", "arcane_emperor" },
	Mythic = { "undefeated_king", "god_of_war" },
}

function HeroConfig.RollRandomTrait(rng: Random?): TraitDefinition
	local random = rng or Random.new()
	local roll = random:NextNumber() * 100
	local tier: TraitRarity = "Common"
	if roll < 3 then
		tier = "Mythic"
	elseif roll < 15 then
		tier = "Epic"
	elseif roll < 40 then
		tier = "Rare"
	end
	local pool = HeroConfig.TraitsByRarity[tier]
	local pickedId = pool[random:NextInteger(1, #pool)]
	return HeroConfig.Traits[pickedId]
end

-- ==================== ระบบอัปดาว 1★ -> 6★ & ปลดลิมิตเลเวล 20/40/60 -> 80 ====================
local BASE_STAR_TABLE = {
	[2] = { Copies = 1, Fragments = 20 },
	[3] = { Copies = 1, Fragments = 50 },
	[4] = { Copies = 2, Fragments = 120 },
	[5] = { Copies = 3, Fragments = 250 },
	[6] = { Copies = 4, Fragments = 500 },
}

function HeroConfig.GetStarUpgradeRequirement(currentStars: number, rarity: RarityType): { NextStar: number, CopiesNeeded: number, StarFragmentsNeeded: number }?
	if currentStars >= HeroConfig.MaxStars then
		return nil
	end
	local nextStar = currentStars + 1
	local base = BASE_STAR_TABLE[nextStar]
	if not base then
		return nil
	end
	local mult = HeroConfig.RarityInfo[rarity].FragmentScale
	return {
		NextStar = nextStar,
		CopiesNeeded = base.Copies,
		StarFragmentsNeeded = math.floor(base.Fragments * mult + 0.5),
	}
end

function HeroConfig.GetHeroLevelUpGoldCost(level: number): number
	return math.floor(85 * (math.max(1, level) ^ 1.25))
end

function HeroConfig.GetBreakthroughRequirement(levelCap: number, element: ElementType): { FromCap: number, ToCap: number, GoldCost: number, StonesCost: number, Element: ElementType, StoneNameThai: string }?
	local stoneName = HeroConfig.ElementInfo[element].StoneNameThai
	if levelCap == 20 then
		return { FromCap = 20, ToCap = 50, GoldCost = 2000, StonesCost = 10, Element = element, StoneNameThai = stoneName }
	elseif levelCap == 50 then
		return { FromCap = 50, ToCap = 80, GoldCost = 6000, StonesCost = 25, Element = element, StoneNameThai = stoneName }
	elseif levelCap == 80 then
		return { FromCap = 80, ToCap = 100, GoldCost = 15000, StonesCost = 50, Element = element, StoneNameThai = stoneName }
	end
	return nil
end

-- ==================== โหมดเรดธาตุ (Elemental Raid Bosses & 3 ระดับความยาก) ====================
HeroConfig.ElementalRaidBosses = {
	Fire = { Element = "Fire", RaidNameThai = "เรดเพลิงอเวจี", BossNameThai = "จ้าวอสูรเพลิงอเวจี อิฟริต", AttackType = "Melee", ProjectileStyle = "None", SpriteRow = 0, SpriteId = SpriteConfig.MasterSheetId },
	Water = { Element = "Water", RaidNameThai = "เรดสมุทรต้องสาป", BossNameThai = "จักรพรรดิวารี ลิเวียธาน", AttackType = "Ranged", ProjectileStyle = "EnergyOrb", SpriteRow = 1, SpriteId = SpriteConfig.MasterSheetId },
	Wind = { Element = "Wind", RaidNameThai = "เรดพายุทมิฬ", BossNameThai = "ราชันย์วายุคลั่ง ฟูจิน", AttackType = "Melee", ProjectileStyle = "None", SpriteRow = 2, SpriteId = SpriteConfig.MasterSheetId },
	Light = { Element = "Light", RaidNameThai = "เรดแสงพิพากษา", BossNameThai = "เทวทูตสุริยัน เซราฟิม", AttackType = "Ranged", ProjectileStyle = "EnergyOrb", SpriteRow = 1, SpriteId = SpriteConfig.MasterSheetId },
	Dark = { Element = "Dark", RaidNameThai = "เรดจันทราทมิฬ", BossNameThai = "มหาเทพสุริยุปราคา คาออส", AttackType = "Melee", ProjectileStyle = "None", SpriteRow = 3, SpriteId = SpriteConfig.MasterSheetId },
}

HeroConfig.RaidDifficulties = {
	Normal = { Id = "Normal", NameThai = "ธรรมดา (Normal)", HPMult = 1.4, ATKMult = 1.1, StonesMin = 5, StonesMax = 8, TraitTokens = 1, GoldReward = 650, GemReward = 25 },
	Hard = { Id = "Hard", NameThai = "ยาก (Hard)", HPMult = 3.0, ATKMult = 1.85, StonesMin = 12, StonesMax = 16, TraitTokens = 2, GoldReward = 1600, GemReward = 45 },
	Hell = { Id = "Hell", NameThai = "นรก (Hell)", HPMult = 6.2, ATKMult = 2.8, StonesMin = 24, StonesMax = 32, TraitTokens = 4, GoldReward = 3800, GemReward = 80 },
}

-- Element Advantage Triangle: Fire > Wind > Water > Fire (1.35x / 0.80x) | Light <-> Dark (1.30x)
function HeroConfig.GetElementMultiplier(attacker: ElementType, defender: ElementType): (number, string?)
	if attacker == "Fire" and defender == "Wind" then
		return 1.35, "ได้เปรียบธาตุ!"
	elseif attacker == "Wind" and defender == "Water" then
		return 1.35, "ได้เปรียบธาตุ!"
	elseif attacker == "Water" and defender == "Fire" then
		return 1.35, "ได้เปรียบธาตุ!"
	elseif attacker == "Fire" and defender == "Water" then
		return 0.80, "เสียเปรียบธาตุ"
	elseif attacker == "Water" and defender == "Wind" then
		return 0.80, "เสียเปรียบธาตุ"
	elseif attacker == "Wind" and defender == "Fire" then
		return 0.80, "เสียเปรียบธาตุ"
	elseif (attacker == "Light" and defender == "Dark") or (attacker == "Dark" and defender == "Light") then
		return 1.30, "ธาตุขั้วตรงข้าม!"
	end
	return 1.0, nil
end

-- Active 6-Hero Roster Only (Sheet 1: Rimuru, Gohan, Ichigo, SungJinWoo | Sheet 2: Shizue, Kenpachi)
HeroConfig.Heroes = {
	Rimuru = {
		Id = "Rimuru",
		SpriteRow = SpriteConfig.HeroRows.Rimuru,
		NameThai = "Lord Slime",
		TitleThai = "Ruler of Tempest",
		Rarity = "UR",
		Element = "Water",
		AttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Fighter",
		RoleThai = "Melee · Fighter",
		UniquePassive = {
			Id = "predators_gluttony",
			Name = "Predator's Gluttony",
			Description = "When HP drops below 50%, gains +25% Lifesteal and +35% ATK Speed.",
		},
		BaseHP = 3680,
		BaseATK = 362,
		BaseDEF = 150,
		BaseSPD = 132,
		CritRate = 0.31,
		CritDamage = 2.05,
		UltimateNameThai = "Tempest Water Vortex",
		UltimateDescThai = "Dashes into melee range with a swirling water-blade vortex hitting all enemies (550% ATK, 25% DEF Ignore) and heals squad for 20% Max HP.",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "TeamHealAndStrike",
		UltimateVfx = "MegiddoWaterBeam",
		AccentColor = Color3.fromRGB(56, 189, 248),
		MasterSheetId = SpriteConfig.CharacterSheets.Sheet1,
	},
	Gohan = {
		Id = "Gohan",
		SpriteRow = SpriteConfig.HeroRows.Gohan,
		NameThai = "Half-Saiyan Prodigy",
		TitleThai = "Hidden Potential",
		Rarity = "SSR",
		Element = "Light",
		AttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Marksman",
		RoleThai = "Ranged · Marksman",
		UniquePassive = {
			Id = "hidden_saiyan_fury",
			Name = "Hidden Saiyan Fury",
			Description = "Every 3rd basic attack fires an empowered ki blast dealing +45% Bonus Light DMG and granting +15% CRIT Rate for 4s.",
		},
		BaseHP = 1900,
		BaseATK = 188,
		BaseDEF = 74,
		BaseSPD = 128,
		CritRate = 0.27,
		CritDamage = 1.94,
		UltimateNameThai = "Beast Golden Kamehameha",
		UltimateDescThai = "Fires a long-range piercing energy beam from the backline striking front and back targets for 280% ATK.",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "GoldenKamehamehaBeam",
		AccentColor = Color3.fromRGB(250, 204, 21),
		MasterSheetId = SpriteConfig.CharacterSheets.Sheet1,
	},
	Ichigo = {
		Id = "Ichigo",
		SpriteRow = SpriteConfig.HeroRows.Ichigo,
		NameThai = "Substitute Shinigami",
		TitleThai = "Soul Reaper of Karakura",
		Rarity = "SSR",
		Element = "Dark",
		AttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Assassin",
		RoleThai = "Melee · Assassin",
		UniquePassive = {
			Id = "hollow_mask_awakening",
			Name = "Hollow Mask Awakening",
			Description = "Gains +30% CRIT DMG and +20% ATK against targets above 60% HP; basic attacks apply Bleed DoT.",
		},
		BaseHP = 1880,
		BaseATK = 192,
		BaseDEF = 72,
		BaseSPD = 130,
		CritRate = 0.29,
		CritDamage = 1.96,
		UltimateNameThai = "Getsuga Tensho",
		UltimateDescThai = "Dashes forward with a crimson-black crescent slash striking front & back lines for 280% ATK.",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "StarburstSlashWave",
		AccentColor = Color3.fromRGB(168, 85, 247),
		MasterSheetId = SpriteConfig.CharacterSheets.Sheet1,
	},
	SungJinWoo = {
		Id = "SungJinWoo",
		SpriteRow = SpriteConfig.HeroRows.SungJinWoo,
		NameThai = "Shadow Monarch",
		TitleThai = "Sovereign of Endless Shadows",
		Rarity = "UR",
		Element = "Dark",
		AttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Assassin",
		RoleThai = "Melee · Assassin",
		UniquePassive = {
			Id = "rulers_authority",
			Name = "Ruler's Authority",
			Description = "On killing or hitting a Boss, stacks +8% ATK & +5% SPD (up to 5 stacks) and inflicts Armor Break (-20% DEF).",
		},
		BaseHP = 3650,
		BaseATK = 376,
		BaseDEF = 148,
		BaseSPD = 138,
		CritRate = 0.34,
		CritDamage = 2.12,
		UltimateNameThai = "Monarch's Shadow Fang",
		UltimateDescThai = "Unleashes a rapid shadow-dash multi-slash storm hitting all enemies for 550% ATK (ignores 25% DEF).",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "ShadowMonarchSlash",
		AccentColor = Color3.fromRGB(147, 51, 234),
		MasterSheetId = SpriteConfig.CharacterSheets.Sheet1,
	},
	Shizue = {
		Id = "Shizue",
		SpriteRow = SpriteConfig.HeroRows.Shizue,
		NameThai = "Conqueror of Flames",
		TitleThai = "Masked Flame Hero",
		Rarity = "SSR",
		Element = "Fire",
		AttackType = "Ranged",
		ProjectileStyle = "Fireball",
		Role = "Mage",
		RoleThai = "Ranged · Mage",
		UniquePassive = {
			Id = "ifrits_ember_veil",
			Name = "Ifrit's Ember Veil",
			Description = "Basic attacks & skills inflict Burn (35% ATK Fire DoT/s for 3s) and boost squad Fire/Skill DMG by +15%.",
		},
		BaseHP = 1860,
		BaseATK = 188,
		BaseDEF = 74,
		BaseSPD = 126,
		CritRate = 0.27,
		CritDamage = 1.92,
		UltimateNameThai = "Crimson Flame Vortex",
		UltimateDescThai = "Channels a ranged crimson fire vortex blast from backline striking front and back targets for 280% ATK + Burn.",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "RengokuFlameDragon",
		AccentColor = Color3.fromRGB(249, 115, 22),
		MasterSheetId = SpriteConfig.CharacterSheets.Sheet2,
	},
	Kenpachi = {
		Id = "Kenpachi",
		SpriteKey = "Kenpachi",
		SpriteRow = SpriteConfig.HeroRows.Kenpachi,
		NameThai = "Battle Demon",
		TitleThai = "Berserk Captain",
		Rarity = "UR",
		Element = "Fire",
		AttackType = "Melee",
		SkillAttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Tank",
		RoleThai = "Melee · Tank",
		UniquePassive = {
			Id = "unsealed_spiritual_pressure",
			Name = "Unsealed Spiritual Pressure",
			Description = "Gains +1% ATK and +1% DMG Reduction per 2% missing HP, plus +25% Max HP and Taunt priority.",
		},
		BaseHP = 4200,
		BaseATK = 372,
		BaseDEF = 175,
		BaseSPD = 128,
		CritRate = 0.33,
		CritDamage = 2.15,
		UltimateNameThai = "Nozarashi: Earth Splitter",
		UltimateDescThai = "Leaps forward to slam his notched blade down in a massive golden spiritual shockwave hitting all enemies for 550% ATK (25% DEF Ignore).",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "FireDragonWave",
		AccentColor = Color3.fromRGB(239, 68, 68),
		MasterSheetId = SpriteConfig.CharacterSheets.Sheet2,
	},

	-- ==================== ชุดที่ 1: rbxassetid://121451152733839 ====================
	Sazuke = {
		Id = "Sazuke",
		SpriteKey = "Sazuke",
		SpriteRow = SpriteConfig.HeroRows.Sazuke,
		NameThai = "Sazuke",
		TitleThai = "เนตรวงแหวนสายฟ้าทมิฬ",
		Rarity = "SSR",
		Element = "Dark",
		AttackType = "Ranged",
		SkillAttackType = "Ranged",
		ProjectileStyle = "LightningBolt",
		Role = "Marksman",
		RoleThai = "Ranged · Marksman",
		UniquePassive = {
			Id = "sharingan_precision",
			Name = "เนตรวงแหวนเล็งจุดตาย",
			Description = "การโจมตีปกติทุกครั้งที่ 3 ยิงสายฟ้าทมิฬแรงขึ้น +45% และเพิ่ม CRIT Rate +15% นาน 4 วินาที",
		},
		BaseHP = 1860,
		BaseATK = 198,
		BaseDEF = 70,
		BaseSPD = 134,
		CritRate = 0.30,
		CritDamage = 2.00,
		UltimateNameThai = "พันปักษาศรอัสนี",
		UltimateDescThai = "ยิงศรสายฟ้าทมิฬระยะไกลเจาะทะลุศัตรูแนวหน้าและแนวหลัง 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "ChidoriLightningBeam",
		AccentColor = Color3.fromRGB(129, 140, 248),
		MasterSheetId = SpriteConfig.Characters.Sazuke.TextureId,
	},
	Tanjiri = {
		Id = "Tanjiri",
		SpriteKey = "Tanjiri",
		SpriteRow = SpriteConfig.HeroRows.Tanjiri,
		NameThai = "Tanjiri",
		TitleThai = "นักดาบปราณวารีตะวัน",
		Rarity = "SR",
		Element = "Water",
		AttackType = "Melee",
		SkillAttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Fighter",
		RoleThai = "Melee · Fighter",
		UniquePassive = {
			Id = "water_breathing_flow",
			Name = "กระแสปราณวารี",
			Description = "เมื่อ HP ต่ำกว่า 50% ดูดเลือด +25% จากความเสียหายและเพิ่มความเร็วโจมตี +35%",
		},
		BaseHP = 1680,
		BaseATK = 152,
		BaseDEF = 74,
		BaseSPD = 124,
		CritRate = 0.23,
		CritDamage = 1.80,
		UltimateNameThai = "มังกรวารีผันแปร",
		UltimateDescThai = "พุ่งฟันคลื่นดาบวารีระยะประชิดทะลุศัตรูแนวหน้าและแนวหลัง 210% ATK",
		UltimateMultiplier = 2.1,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "MegiddoWaterBeam",
		AccentColor = Color3.fromRGB(56, 189, 248),
		MasterSheetId = SpriteConfig.Characters.Tanjiri.TextureId,
	},
	Zenitso = {
		Id = "Zenitso",
		SpriteKey = "Zenitso",
		SpriteRow = SpriteConfig.HeroRows.Zenitso,
		NameThai = "Zenitso",
		TitleThai = "คมดาบอัสนีชั่วพริบตา",
		Rarity = "SR",
		Element = "Light",
		AttackType = "Melee",
		SkillAttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Assassin",
		RoleThai = "Melee · Assassin",
		UniquePassive = {
			Id = "thunderclap_ambush",
			Name = "อัสนีจู่โจมสายฟ้าแลบ",
			Description = "โจมตีศัตรูที่มี HP มากกว่า 60% แรงขึ้น +20% ATK และ +30% CRIT DMG พร้อมทำให้ติดเลือดไหล",
		},
		BaseHP = 1480,
		BaseATK = 162,
		BaseDEF = 58,
		BaseSPD = 138,
		CritRate = 0.27,
		CritDamage = 1.90,
		UltimateNameThai = "ปราณอัสนี กระบวนท่าที่หนึ่ง",
		UltimateDescThai = "พุ่งฟันสายฟ้าความเร็วแสงระยะประชิดทะลุแนวศัตรู 210% ATK",
		UltimateMultiplier = 2.1,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "GodspeedLightningBeam",
		AccentColor = Color3.fromRGB(250, 204, 21),
		MasterSheetId = SpriteConfig.Characters.Zenitso.TextureId,
	},
	Goju = {
		Id = "Goju",
		SpriteKey = "Goju",
		SpriteRow = SpriteConfig.HeroRows.Goju,
		NameThai = "Goju",
		TitleThai = "จอมเวทเนตรไร้ขีดจำกัด",
		Rarity = "UR",
		Element = "Light",
		AttackType = "Ranged",
		SkillAttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Magic",
		RoleThai = "Ranged · Magic",
		UniquePassive = {
			Id = "limitless_infinity",
			Name = "ม่านอนันต์ไร้ขีดจำกัด",
			Description = "ลดความเสียหายที่ได้รับ 18% พร้อมลดเกราะศัตรู (-20% DEF) และสะสมพลังเวท +8% ATK / +5% SPD (สูงสุด 5 ขั้น)",
		},
		BaseHP = 3620,
		BaseATK = 382,
		BaseDEF = 152,
		BaseSPD = 136,
		CritRate = 0.33,
		CritDamage = 2.12,
		UltimateNameThai = "ไสยเวทสีม่วง: มหาสุญญากาศ",
		UltimateDescThai = "ปลดปล่อยทรงกลมสีม่วงจากแนวหลังถล่มศัตรูทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "HollowPurpleSphere",
		AccentColor = Color3.fromRGB(168, 85, 247),
		MasterSheetId = SpriteConfig.Characters.Goju.TextureId,
	},

	-- ==================== ชุดที่ 2: rbxassetid://90448315235831 ====================
	Makimi = {
		Id = "Makimi",
		SpriteKey = "Makimi",
		SpriteRow = SpriteConfig.HeroRows.Makimi,
		NameThai = "Makimi",
		TitleThai = "ผู้บงการพันธสัญญาปีศาจ",
		Rarity = "UR",
		Element = "Dark",
		AttackType = "Ranged",
		SkillAttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Magic",
		RoleThai = "Ranged · Magic",
		UniquePassive = {
			Id = "dominion_contract",
			Name = "พันธสัญญาบงการ",
			Description = "ทุกการโจมตีทำลายเกราะเป้าหมาย (-20% DEF นาน 4 วิ) และสะสมพลังควบคุม +8% ATK / +5% SPD สูงสุด 5 ขั้น",
		},
		BaseHP = 3660,
		BaseATK = 378,
		BaseDEF = 150,
		BaseSPD = 134,
		CritRate = 0.32,
		CritDamage = 2.10,
		UltimateNameThai = "คำสั่งบดขยี้แห่งพันธสัญญา",
		UltimateDescThai = "บีบอัดแรงโน้มถ่วงทมิฬถล่มศัตรูทั้งสนาม 550% ATK (เจาะเกราะ 25%) พร้อมฟื้นฟูทีม 20% Max HP",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "TeamHealAndStrike",
		UltimateVfx = "BloodSpearBurst",
		AccentColor = Color3.fromRGB(244, 63, 94),
		MasterSheetId = SpriteConfig.Characters.Makimi.TextureId,
	},
	Megumim = {
		Id = "Megumim",
		SpriteKey = "Megumim",
		SpriteRow = SpriteConfig.HeroRows.Megumim,
		NameThai = "Megumim",
		TitleThai = "จอมเวทมหาเบิ้มเพลิงแดง",
		Rarity = "SSR",
		Element = "Fire",
		AttackType = "Ranged",
		SkillAttackType = "Ranged",
		ProjectileStyle = "Fireball",
		Role = "Magic",
		RoleThai = "Ranged · Magic",
		UniquePassive = {
			Id = "crimson_explosion_resonance",
			Name = "มนตราเปลวเพลิงแดงฉาน",
			Description = "การโจมตีและสกิลเผาไหม้เป้าหมาย (35% ATK/วิ นาน 3 วิ) และเพิ่มดาเมจไฟ/สกิลให้ทั้งทีม +15%",
		},
		BaseHP = 1780,
		BaseATK = 204,
		BaseDEF = 66,
		BaseSPD = 122,
		CritRate = 0.29,
		CritDamage = 2.02,
		UltimateNameThai = "เอ็กซ์โพลชัน! กัมปนาทเพลิงอเวจี",
		UltimateDescThai = "ร่ายมหาเวทระเบิดเพลิงจากแนวหลังทะลุศัตรูแนวหน้าและแนวหลัง 280% ATK + เผาไหม้",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "RengokuFlameDragon",
		AccentColor = Color3.fromRGB(239, 68, 68),
		MasterSheetId = SpriteConfig.Characters.Megumim.TextureId,
	},
	Ayanokoju = {
		Id = "Ayanokoju",
		SpriteKey = "Ayanokoju",
		SpriteRow = SpriteConfig.HeroRows.Ayanokoju,
		NameThai = "Ayanokoju",
		TitleThai = "อัจฉริยะแห่งห้องสีขาว",
		Rarity = "SR",
		Element = "Water",
		AttackType = "Melee",
		SkillAttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Support",
		RoleThai = "Melee/Ranged · Support",
		UniquePassive = {
			Id = "white_room_tactics",
			Name = "กลยุทธ์ห้องสีขาว",
			Description = "เพิ่มดาเมจสกิลให้ทั้งทีม +15% ขณะมีชีวิตอยู่ และลดเกราะเป้าหมายที่ถูกโจมตี -20% DEF",
		},
		BaseHP = 1760,
		BaseATK = 140,
		BaseDEF = 78,
		BaseSPD = 130,
		CritRate = 0.21,
		CritDamage = 1.75,
		UltimateNameThai = "หมากพิฆาตบงการสนามรบ",
		UltimateDescThai = "สั่งการจู่โจมระยะไกล 210% ATK พร้อมฟื้นฟูพลังชีวิตทั้งทีม 15% Max HP",
		UltimateMultiplier = 2.1,
		UltimateTargetType = "TeamHealAndStrike",
		UltimateVfx = "MegiddoWaterBeam",
		AccentColor = Color3.fromRGB(148, 163, 184),
		MasterSheetId = SpriteConfig.Characters.Ayanokoju.TextureId,
	},
	Kaneko = {
		Id = "Kaneko",
		SpriteKey = "Kaneko",
		SpriteRow = SpriteConfig.HeroRows.Kaneko,
		NameThai = "Kaneko",
		TitleThai = "ราชันย์กูลตาเดียว",
		Rarity = "SSR",
		Element = "Dark",
		AttackType = "Melee",
		SkillAttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Tank",
		RoleThai = "Melee · Tank",
		UniquePassive = {
			Id = "kagune_regeneration",
			Name = "การฟื้นฟูคาคุเนะ",
			Description = "ยั่วยุศัตรู (Taunt) และยิ่ง HP ลดลงยิ่งได้ +1% ATK และ +1% ลดดาเมจ ต่อทุก 2% HP ที่หายไป",
		},
		BaseHP = 2380,
		BaseATK = 178,
		BaseDEF = 104,
		BaseSPD = 124,
		CritRate = 0.25,
		CritDamage = 1.90,
		UltimateNameThai = "หนวดคาคุจะพิฆาตสีเลือด",
		UltimateDescThai = "พุ่งเข้ากระหน่ำฟาดคาคุจะสีเลือดระยะประชิดทะลุศัตรู 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "BloodSpearBurst",
		AccentColor = Color3.fromRGB(220, 38, 38),
		MasterSheetId = SpriteConfig.Characters.Kaneko.TextureId,
	},

	-- ==================== ชุดที่ 3: rbxassetid://132148869649405 ====================
	Narito = {
		Id = "Narito",
		SpriteKey = "Narito",
		SpriteRow = SpriteConfig.HeroRows.Narito,
		NameThai = "Narito",
		TitleThai = "โฮคาเงะเซียนวายุเก้าหาง",
		Rarity = "UR",
		Element = "Wind",
		AttackType = "Melee",
		SkillAttackType = "Ranged",
		ProjectileStyle = "WindBlade",
		Role = "Fighter",
		RoleThai = "Melee/Ranged · Fighter",
		UniquePassive = {
			Id = "nine_tails_chakra",
			Name = "จักระเก้าหางฟื้นฟู",
			Description = "เมื่อ HP ต่ำกว่า 50% ดูดเลือด +25% และเพิ่มความเร็วโจมตี +35% ต่อเนื่อง",
		},
		BaseHP = 3820,
		BaseATK = 374,
		BaseDEF = 158,
		BaseSPD = 135,
		CritRate = 0.32,
		CritDamage = 2.08,
		UltimateNameThai = "ดาวกระจายวงจักรวายุเก้าหาง",
		UltimateDescThai = "ขว้างดาวกระจายวงจักรวายุยักษ์ระยะไกลถล่มศัตรูทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "EmeraldDragonTornado",
		AccentColor = Color3.fromRGB(251, 146, 60),
		MasterSheetId = SpriteConfig.Characters.Narito.TextureId,
	},
	Goko = {
		Id = "Goko",
		SpriteKey = "Goko",
		SpriteRow = SpriteConfig.HeroRows.Goko,
		NameThai = "Goko",
		TitleThai = "นักรบไซย่าไร้ขีดจำกัด",
		Rarity = "UR",
		Element = "Light",
		AttackType = "Melee",
		SkillAttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Fighter",
		RoleThai = "Melee/Ranged · Fighter",
		UniquePassive = {
			Id = "saiyan_limit_breaker",
			Name = "พลังไซย่าไร้ขีดจำกัด",
			Description = "การโจมตีปกติทุกครั้งที่ 3 เสริมพลัง +45% Light DMG และเพิ่ม CRIT Rate +15% นาน 4 วินาที",
		},
		BaseHP = 3860,
		BaseATK = 384,
		BaseDEF = 156,
		BaseSPD = 137,
		CritRate = 0.34,
		CritDamage = 2.14,
		UltimateNameThai = "คลื่นเต่าสะท้านฟ้าขั้นสูงสุด",
		UltimateDescThai = "ยิงคลื่นเต่ายักษ์สีทองระยะไกลถล่มศัตรูทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "GoldenKamehamehaBeam",
		AccentColor = Color3.fromRGB(250, 204, 21),
		MasterSheetId = SpriteConfig.Characters.Goko.TextureId,
	},
	Kenpach = {
		Id = "Kenpach",
		SpriteKey = "Kenpach",
		SpriteRow = SpriteConfig.HeroRows.Kenpach,
		NameThai = "Kenpach",
		TitleThai = "หัวหน้าหน่วยดาบคลั่งเพลิง",
		Rarity = "SSR",
		Element = "Fire",
		AttackType = "Melee",
		SkillAttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Tank",
		RoleThai = "Melee · Tank",
		UniquePassive = {
			Id = "battle_frenzy_pressure",
			Name = "แรงกดดันวิญญาณบ้าคลั่ง",
			Description = "ยั่วยุศัตรู (Taunt) พร้อมเพิ่ม +1% ATK และ +1% ลดดาเมจ ต่อทุก 2% HP ที่หายไป",
		},
		BaseHP = 2460,
		BaseATK = 186,
		BaseDEF = 106,
		BaseSPD = 120,
		CritRate = 0.27,
		CritDamage = 1.95,
		UltimateNameThai = "ดาบผ่าปฐพีคลั่งเพลิง",
		UltimateDescThai = "กระโดดฟันคลื่นดาบเพลิงระยะประชิดทะลุศัตรูแนวหน้าและแนวหลัง 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "FireDragonWave",
		AccentColor = Color3.fromRGB(239, 68, 68),
		MasterSheetId = SpriteConfig.Characters.Kenpach.TextureId,
	},
	Goni = {
		Id = "Goni",
		SpriteKey = "Goni",
		SpriteRow = SpriteConfig.HeroRows.Goni,
		NameThai = "Goni",
		TitleThai = "นักล่าเน็นสายเสริมพลัง",
		Rarity = "R",
		Element = "Wind",
		AttackType = "Melee",
		SkillAttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Fighter",
		RoleThai = "Melee/Ranged · Fighter",
		UniquePassive = {
			Id = "nen_rock_paper",
			Name = "เน็นเสริมพลังเป่ายิ้งฉุบ",
			Description = "การโจมตีปกติทุกครั้งที่ 3 ชาร์จพลังเน็นแรงขึ้น +45% และเพิ่ม CRIT Rate +15% นาน 4 วินาที",
		},
		BaseHP = 1380,
		BaseATK = 120,
		BaseDEF = 60,
		BaseSPD = 120,
		CritRate = 0.18,
		CritDamage = 1.68,
		UltimateNameThai = "จาจังเคน: กระดาษคลื่นพลัง",
		UltimateDescThai = "ปล่อยลูกบอลออร่าเน็นระยะไกลพุ่งชนเป้าหมาย 160% ATK",
		UltimateMultiplier = 1.6,
		UltimateTargetType = "Single",
		UltimateVfx = "EmeraldSmashBurst",
		AccentColor = Color3.fromRGB(34, 197, 94),
		MasterSheetId = SpriteConfig.Characters.Goni.TextureId,
	},

	-- ==================== ชุดที่ 4: rbxassetid://102616935462542 ====================
	Ichigu = {
		Id = "Ichigu",
		SpriteKey = "Ichigu",
		SpriteRow = SpriteConfig.HeroRows.Ichigu,
		NameThai = "Ichigu",
		TitleThai = "ยมทูตจันทราทมิฬบังไค",
		Rarity = "SSR",
		Element = "Dark",
		AttackType = "Melee",
		SkillAttackType = "Melee",
		ProjectileStyle = "None",
		Role = "Tank",
		RoleThai = "Melee · Tank",
		UniquePassive = {
			Id = "bankai_resolve_guard",
			Name = "เกราะวิญญาณบังไค",
			Description = "ยั่วยุศัตรู (Taunt) รับ +1% ATK และ +1% ลดดาเมจ ต่อทุก 2% HP ที่หายไป พร้อมตีปกติติดเลือดไหล",
		},
		BaseHP = 2420,
		BaseATK = 182,
		BaseDEF = 102,
		BaseSPD = 126,
		CritRate = 0.26,
		CritDamage = 1.94,
		UltimateNameThai = "เขี้ยวจันทราทมิฬผ่าวิญญาณ",
		UltimateDescThai = "พุ่งฟันคลื่นดาบจันทราทมิฬระยะประชิดทะลุแนวศัตรู 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "StarburstSlashWave",
		AccentColor = Color3.fromRGB(168, 85, 247),
		MasterSheetId = SpriteConfig.Characters.Ichigu.TextureId,
	},
	Cido = {
		Id = "Cido",
		SpriteKey = "Cido",
		SpriteRow = SpriteConfig.HeroRows.Cido,
		NameThai = "Cido",
		TitleThai = "พลซุ่มยิงเงาม่วง",
		Rarity = "R",
		Element = "Dark",
		AttackType = "Ranged",
		SkillAttackType = "Ranged",
		ProjectileStyle = "Arrow",
		Role = "Marksman",
		RoleThai = "Ranged · Marksman",
		UniquePassive = {
			Id = "phantom_violet_shot",
			Name = "กระสุนเงาสีม่วง",
			Description = "โจมตีเป้าหมายที่ HP สูงกว่า 60% แรงขึ้น +20% ATK และ +30% CRIT DMG พร้อมทำให้ติดเลือดไหล",
		},
		BaseHP = 1220,
		BaseATK = 124,
		BaseDEF = 50,
		BaseSPD = 126,
		CritRate = 0.19,
		CritDamage = 1.70,
		UltimateNameThai = "ศรเงาม่วงเจาะทะลวง",
		UltimateDescThai = "ยิงกระสุนพลังงานสีม่วงระยะไกลเจาะทะลุศัตรูแนวหน้าและแนวหลัง 160% ATK",
		UltimateMultiplier = 1.6,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "ShadowMonarchSlash",
		AccentColor = Color3.fromRGB(168, 85, 247),
		MasterSheetId = SpriteConfig.Characters.Cido.TextureId,
	},
	Frierem = {
		Id = "Frierem",
		SpriteKey = "Frierem",
		SpriteRow = SpriteConfig.HeroRows.Frierem,
		NameThai = "Frierem",
		TitleThai = "มหาจอมเวทเอลฟ์พันปี",
		Rarity = "UR",
		Element = "Water",
		AttackType = "Ranged",
		SkillAttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Magic",
		RoleThai = "Ranged · Magic",
		UniquePassive = {
			Id = "millennium_mana_suppression",
			Name = "ผนึกมานาพันปี",
			Description = "เพิ่มดาเมจสกิลให้ทั้งทีม +15% และทุกการโจมตีปกติครั้งที่ 3 ยิงเวทเสริมพลัง +45% DMG & +15% CRIT Rate",
		},
		BaseHP = 3640,
		BaseATK = 386,
		BaseDEF = 148,
		BaseSPD = 132,
		CritRate = 0.33,
		CritDamage = 2.14,
		UltimateNameThai = "มหาเวทโซลแทร็คพิพากษา",
		UltimateDescThai = "ร่ายวงเวทโบราณยิงลำแสงมานาฟ้าครามระยะไกลถล่มศัตรูทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "MegiddoWaterBeam",
		AccentColor = Color3.fromRGB(96, 165, 250),
		MasterSheetId = SpriteConfig.Characters.Frierem.TextureId,
	},
	Himmek = {
		Id = "Himmek",
		SpriteKey = "Himmek",
		SpriteRow = SpriteConfig.HeroRows.Himmek,
		NameThai = "Himmek",
		TitleThai = "ผู้กล้าดาบแสงอรุณ",
		Rarity = "SR",
		Element = "Light",
		AttackType = "Melee",
		SkillAttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		Role = "Fighter",
		RoleThai = "Melee/Ranged · Fighter",
		UniquePassive = {
			Id = "heros_radiant_oath",
			Name = "คำสาบานแห่งผู้กล้า",
			Description = "การโจมตีทำลายเกราะเป้าหมาย (-20% DEF นาน 4 วิ) และสะสมพลังผู้กล้า +8% ATK / +5% SPD สูงสุด 5 ขั้น",
		},
		BaseHP = 1720,
		BaseATK = 154,
		BaseDEF = 76,
		BaseSPD = 128,
		CritRate = 0.24,
		CritDamage = 1.82,
		UltimateNameThai = "คลื่นดาบแสงพิชิตอธรรม",
		UltimateDescThai = "ปลดปล่อยคลื่นดาบแสงสีทองระยะไกลทะลุแนวศัตรู 210% ATK",
		UltimateMultiplier = 2.1,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "GoldenKamehamehaBeam",
		AccentColor = Color3.fromRGB(56, 189, 248),
		MasterSheetId = SpriteConfig.Characters.Himmek.TextureId,
	},
}

HeroConfig.PoolByRarity = {
	R = {},
	SR = {},
	SSR = {},
	UR = {},
}

for heroId, def in pairs(HeroConfig.Heroes) do
	if HeroConfig.PoolByRarity[def.Rarity] then
		table.insert(HeroConfig.PoolByRarity[def.Rarity], heroId)
	end
end

-- Sort rarity pools deterministically so gacha debugging/auditing stays clean
for _, list in pairs(HeroConfig.PoolByRarity) do
	table.sort(list)
end

function HeroConfig.GetHero(heroId: string): HeroDefinition?
	if HeroConfig.Heroes[heroId] then
		return HeroConfig.Heroes[heroId]
	end
	local mapped = HeroConfig.LegacyHeroMap and HeroConfig.LegacyHeroMap[heroId]
	if mapped then
		return HeroConfig.Heroes[mapped]
	end
	return nil
end

return HeroConfig

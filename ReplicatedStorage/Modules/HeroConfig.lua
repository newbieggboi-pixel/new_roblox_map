--!strict
--[[
	ReplicatedStorage/Modules/HeroConfig.lua
	ฐานข้อมูลฮีโร่ 15 ตัวหลักที่ผูกตรงกับ 15x5 Master Sprite Sheet (rbxassetid://76534252804516)
	ธีม: แฟนตาซีอนิเมะพิกเซล (Dark Mystic Anime Legends) — ภาษาไทยทั้งหมด
]]

local SpriteConfig = require(script.Parent:WaitForChild("SpriteConfig"))

export type ElementType = "Fire" | "Water" | "Wind" | "Light" | "Dark"
export type RarityType = "R" | "SR" | "SSR" | "UR"
export type AttackType = "Melee" | "Ranged"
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

export type HeroDefinition = {
	Id: string,
	SpriteRow: number, -- แถวใน Master Sprite Sheet (0 - 14)
	NameThai: string,
	TitleThai: string,
	Rarity: RarityType,
	Element: ElementType,
	AttackType: AttackType,
	ProjectileStyle: ProjectileStyle,
	RoleThai: string,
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

HeroConfig.RarityOrder = {
	R = 1,
	SR = 2,
	SSR = 3,
	UR = 4,
}

-- รายชื่อฮีโร่ UR ทั้ง 5 ตัวเท่านั้น (Limited Rate-Up & True Ultimate Cut-in)
HeroConfig.LimitedURPool = {
	"ShadowMonarch",
	"SlimeMonarch",
	"BlindfoldedSorcerer",
	"GodspeedAssassin",
	"ShadowAvenger",
}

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
		return { FromCap = 20, ToCap = 40, GoldCost = 2000, StonesCost = 10, Element = element, StoneNameThai = stoneName }
	elseif levelCap == 40 then
		return { FromCap = 40, ToCap = 60, GoldCost = 6000, StonesCost = 25, Element = element, StoneNameThai = stoneName }
	elseif levelCap == 60 then
		return { FromCap = 60, ToCap = 80, GoldCost = 15000, StonesCost = 50, Element = element, StoneNameThai = stoneName }
	end
	return nil
end

-- ==================== โหมดเรดธาตุ (Elemental Raid Bosses & 3 ระดับความยาก) ====================
HeroConfig.ElementalRaidBosses = {
	Fire = { Element = "Fire", RaidNameThai = "เรดเพลิงอเวจี", BossNameThai = "จ้าวอสูรเพลิงอเวจี อิฟริต", AttackType = "Melee", ProjectileStyle = "None", SpriteRow = 14, SpriteId = SpriteConfig.MasterSheetId },
	Water = { Element = "Water", RaidNameThai = "เรดสมุทรต้องสาป", BossNameThai = "จักรพรรดิวารี ลิเวียธาน", AttackType = "Ranged", ProjectileStyle = "EnergyOrb", SpriteRow = 7, SpriteId = SpriteConfig.MasterSheetId },
	Wind = { Element = "Wind", RaidNameThai = "เรดพายุทมิฬ", BossNameThai = "ราชันย์วายุคลั่ง ฟูจิน", AttackType = "Melee", ProjectileStyle = "None", SpriteRow = 13, SpriteId = SpriteConfig.MasterSheetId },
	Light = { Element = "Light", RaidNameThai = "เรดแสงพิพากษา", BossNameThai = "เทวทูตสุริยัน เซราฟิม", AttackType = "Ranged", ProjectileStyle = "EnergyOrb", SpriteRow = 10, SpriteId = SpriteConfig.MasterSheetId },
	Dark = { Element = "Dark", RaidNameThai = "เรดจันทราทมิฬ", BossNameThai = "มหาเทพสุริยุปราคา คาออส", AttackType = "Melee", ProjectileStyle = "None", SpriteRow = 3, SpriteId = SpriteConfig.MasterSheetId },
}

HeroConfig.RaidDifficulties = {
	Normal = { Id = "Normal", NameThai = "ธรรมดา (Normal)", HPMult = 1.4, ATKMult = 1.1, StonesMin = 5, StonesMax = 8, TraitTokens = 1, GoldReward = 650, GemReward = 25 },
	Hard = { Id = "Hard", NameThai = "ยาก (Hard)", HPMult = 3.0, ATKMult = 1.85, StonesMin = 12, StonesMax = 16, TraitTokens = 2, GoldReward = 1600, GemReward = 45 },
	Hell = { Id = "Hell", NameThai = "นรก (Hell)", HPMult = 6.2, ATKMult = 2.8, StonesMin = 24, StonesMax = 32, TraitTokens = 4, GoldReward = 3800, GemReward = 80 },
}

-- ตารางความได้เปรียบธาตุ: ไฟ > ลม > น้ำ > ไฟ (+30% / -15%) | แสง <-> มืด (+25%)
function HeroConfig.GetElementMultiplier(attacker: ElementType, defender: ElementType): (number, string?)
	if attacker == "Fire" and defender == "Wind" then
		return 1.30, "ได้เปรียบธาตุ!"
	elseif attacker == "Wind" and defender == "Water" then
		return 1.30, "ได้เปรียบธาตุ!"
	elseif attacker == "Water" and defender == "Fire" then
		return 1.30, "ได้เปรียบธาตุ!"
	elseif attacker == "Fire" and defender == "Water" then
		return 0.85, "เสียเปรียบธาตุ"
	elseif attacker == "Water" and defender == "Wind" then
		return 0.85, "เสียเปรียบธาตุ"
	elseif attacker == "Wind" and defender == "Fire" then
		return 0.85, "เสียเปรียบธาตุ"
	elseif (attacker == "Light" and defender == "Dark") or (attacker == "Dark" and defender == "Light") then
		return 1.25, "ธาตุขั้วตรงข้าม!"
	end
	return 1.0, nil
end

-- ฮีโร่ 15 ตัวหลักผูกตรงกับแถว 0 - 14 ของ Master Sprite Sheet (rbxassetid://76534252804516)
-- แบ่งระดับชัดเจน: UR 5 ตัวเท่านั้น (จินอู, ริมุรุ, โกโจ, คิรัว, ซาซึเกะ) | SSR 6 ตัว | SR 3 ตัว | R 1 ตัว
HeroConfig.Heroes = {
	-- Row 0: FireDragonFighter — นักสู้มังกรเพลิง (SR | Fire | Melee)
	FireDragonFighter = {
		Id = "FireDragonFighter",
		SpriteRow = 0,
		NameThai = "นักสู้มังกรเพลิง",
		TitleThai = "จอมเวทปราบมังกรอัคคี",
		Rarity = "SR",
		Element = "Fire",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · มังกรเพลิง",
		BaseHP = 1050,
		BaseATK = 95,
		BaseDEF = 38,
		BaseSPD = 114,
		CritRate = 0.18,
		CritDamage = 1.65,
		UltimateNameThai = "หมัดเหล็กมังกรเพลิง",
		UltimateDescThai = "ปล่อยสกิลหมัดเพลิงกระแทกเป้าหมายเดี่ยวอย่างรุนแรง 210% ATK",
		UltimateMultiplier = 2.1,
		UltimateTargetType = "Single",
		UltimateVfx = "FireDragonWave",
		AccentColor = Color3.fromRGB(249, 115, 22),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 1: GreenSparkHero — ฮีโร่ประกายมรกต (SR | Wind | Melee)
	GreenSparkHero = {
		Id = "GreenSparkHero",
		SpriteRow = 1,
		NameThai = "ฮีโร่ประกายมรกต",
		TitleThai = "ผู้สืบทอดพลังสายฟ้ามรกต",
		Rarity = "SR",
		Element = "Wind",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · หมัดอัดอากาศ",
		BaseHP = 1050,
		BaseATK = 95,
		BaseDEF = 38,
		BaseSPD = 118,
		CritRate = 0.18,
		CritDamage = 1.65,
		UltimateNameThai = "ดีทรอยต์สแมช",
		UltimateDescThai = "พุ่งชกพลังลมมรกตอัดใส่เป้าหมายเดี่ยว 210% ATK",
		UltimateMultiplier = 2.1,
		UltimateTargetType = "Single",
		UltimateVfx = "EmeraldSmashBurst",
		AccentColor = Color3.fromRGB(16, 185, 129),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 2: ShadowAvenger — ผู้ล้างแค้นสายฟ้า (ซาซึเกะ) (UR | Light | Melee)
	ShadowAvenger = {
		Id = "ShadowAvenger",
		SpriteRow = 2,
		NameThai = "ผู้ล้างแค้นสายฟ้า (ซาซึเกะ)",
		TitleThai = "เนตรวงแหวนอัสนีพิฆาต",
		Rarity = "UR",
		Element = "Light",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · อัสนีทะลวง",
		BaseHP = 3600,
		BaseATK = 360,
		BaseDEF = 145,
		BaseSPD = 132,
		CritRate = 0.32,
		CritDamage = 2.05,
		UltimateNameThai = "พันปักษาทลายนภา",
		UltimateDescThai = "อัลติเมทเรียกหอกสายฟ้าพันปักษาและอัสนีกิเลนผ่าล้างทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "ChidoriLightningBeam",
		AccentColor = Color3.fromRGB(56, 189, 248),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 3: ShadowMonarch — จักรพรรดิเงา (จินอู) (UR | Dark | Melee)
	ShadowMonarch = {
		Id = "ShadowMonarch",
		SpriteRow = 3,
		NameThai = "จักรพรรดิเงา (จินอู)",
		TitleThai = "ราชันย์แห่งกองทัพเงาไร้สิ้นสุด",
		Rarity = "UR",
		Element = "Dark",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · มีดสั้นเงาทมิฬ",
		BaseHP = 3600,
		BaseATK = 360,
		BaseDEF = 145,
		BaseSPD = 134,
		CritRate = 0.34,
		CritDamage = 2.10,
		UltimateNameThai = "คมเขี้ยวราชันย์เงา",
		UltimateDescThai = "อัลติเมทปลดปล่อยคลื่นมังกรเงาและเสาอเวจีสีม่วงดำกวาดทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "ShadowMonarchSlash",
		AccentColor = Color3.fromRGB(168, 85, 247),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 4: ChainsawDevil — ปีศาจเลื่อยยนต์ (SSR | Fire | Melee)
	ChainsawDevil = {
		Id = "ChainsawDevil",
		SpriteRow = 4,
		NameThai = "ปีศาจเลื่อยยนต์",
		TitleThai = "คมเลื่อยคลั่งผ่าอเวจี",
		Rarity = "SSR",
		Element = "Fire",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · ทะลวงแนว",
		BaseHP = 1850,
		BaseATK = 175,
		BaseDEF = 70,
		BaseSPD = 122,
		CritRate = 0.25,
		CritDamage = 1.88,
		UltimateNameThai = "เลื่อยคลั่งผ่าอสูร",
		UltimateDescThai = "เร่งเลื่อยยนต์ฟันทะลวงศัตรูแนวหน้าและด้านหลัง 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "ChainsawCrimsonBurst",
		AccentColor = Color3.fromRGB(239, 68, 68),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 5: GodspeedAssassin — นักฆ่าความเร็วแสง (คิรัว) (UR | Light | Melee)
	GodspeedAssassin = {
		Id = "GodspeedAssassin",
		SpriteRow = 5,
		NameThai = "นักฆ่าความเร็วแสง (คิรัว)",
		TitleThai = "อัสนีสีเงินแห่งตระกูลนักฆ่า",
		Rarity = "UR",
		Element = "Light",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · สายฟ้าความเร็วแสง",
		BaseHP = 3600,
		BaseATK = 360,
		BaseDEF = 145,
		BaseSPD = 142,
		CritRate = 0.34,
		CritDamage = 2.06,
		UltimateNameThai = "กันมุล: สายฟ้าเทพความเร็ว",
		UltimateDescThai = "อัลติเมทระเบิดพายุสายฟ้าความเร็วแสงช็อตศัตรูทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "GodspeedLightningBeam",
		AccentColor = Color3.fromRGB(125, 211, 252),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 6: BlackSwordsman — นักดาบดำ (SR | Water | Melee)
	BlackSwordsman = {
		Id = "BlackSwordsman",
		SpriteRow = 6,
		NameThai = "นักดาบดำ",
		TitleThai = "นักดาบคู่แห่งปราสาทลอยฟ้า",
		Rarity = "SR",
		Element = "Water",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · ดาบคู่คอมโบ",
		BaseHP = 1050,
		BaseATK = 95,
		BaseDEF = 38,
		BaseSPD = 120,
		CritRate = 0.20,
		CritDamage = 1.68,
		UltimateNameThai = "ดาบคู่จู่โจม",
		UltimateDescThai = "ฟันคอมโบดาบคู่สีครามใส่เป้าหมายเดี่ยว 210% ATK",
		UltimateMultiplier = 2.1,
		UltimateTargetType = "Single",
		UltimateVfx = "StarburstSlashWave",
		AccentColor = Color3.fromRGB(56, 189, 248),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 7: SlimeMonarch — จอมมารสไลม์ (ริมุรุ) (UR | Water | Ranged)
	SlimeMonarch = {
		Id = "SlimeMonarch",
		SpriteRow = 7,
		NameThai = "จอมมารสไลม์ (ริมุรุ)",
		TitleThai = "มหาจอมมารผู้ปกครองเทมเพสต์",
		Rarity = "UR",
		Element = "Water",
		AttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		RoleThai = "ยิงไกล · ลำแสงเมกิดโด",
		BaseHP = 3600,
		BaseATK = 360,
		BaseDEF = 145,
		BaseSPD = 128,
		CritRate = 0.31,
		CritDamage = 2.04,
		UltimateNameThai = "เมกิดโด: ลำแสงพิพากษา",
		UltimateDescThai = "อัลติเมทโปรยลำแสงพิพากษาจากฟากฟ้าใส่ศัตรูทั้งสนาม 550% ATK (เจาะเกราะ 25%) + ฟื้นฟูทีม 20% HP",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "TeamHealAndStrike",
		UltimateVfx = "MegiddoWaterBeam",
		AccentColor = Color3.fromRGB(56, 189, 248),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 8: AntiMagicKnight — อัศวินไร้เวท (R | Dark | Melee)
	AntiMagicKnight = {
		Id = "AntiMagicKnight",
		SpriteRow = 8,
		NameThai = "อัศวินไร้เวท",
		TitleThai = "ผู้ถือดาบยักษ์ลบล้างเวทมนตร์",
		Rarity = "R",
		Element = "Dark",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · ดาบยักษ์ทมิฬ",
		BaseHP = 600,
		BaseATK = 55,
		BaseDEF = 20,
		BaseSPD = 108,
		CritRate = 0.14,
		CritDamage = 1.55,
		UltimateNameThai = "ดาบสะบั้นเวท",
		UltimateDescThai = "ฟาดดาบยักษ์ทมิฬใส่เป้าหมายเดี่ยว 160% ATK",
		UltimateMultiplier = 1.6,
		UltimateTargetType = "Single",
		UltimateVfx = "AntiMagicSlash",
		AccentColor = Color3.fromRGB(148, 163, 184),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 9: OneEyedGhoul — กูลตาเดียว (SSR | Dark | Melee)
	OneEyedGhoul = {
		Id = "OneEyedGhoul",
		SpriteRow = 9,
		NameThai = "กูลตาเดียว",
		TitleThai = "ราชันย์ตาเดียวแห่งโตเกียว",
		Rarity = "SSR",
		Element = "Dark",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · ทะลวงแนว",
		BaseHP = 1850,
		BaseATK = 175,
		BaseDEF = 70,
		BaseSPD = 124,
		CritRate = 0.25,
		CritDamage = 1.88,
		UltimateNameThai = "คาคุยะ: หอกโลหิต",
		UltimateDescThai = "แทงหอกคาคุยะสีชาดทะลุเป้าหมายแนวหน้าและแถวหลัง 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "BloodSpearBurst",
		AccentColor = Color3.fromRGB(225, 29, 72),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 10: GoldenWarrior — นักรบผมทอง (SSR | Light | Ranged)
	GoldenWarrior = {
		Id = "GoldenWarrior",
		SpriteRow = 10,
		NameThai = "นักรบผมทอง",
		TitleThai = "เปลวออร่าสีทองเหนือขีดจำกัด",
		Rarity = "SSR",
		Element = "Light",
		AttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		RoleThai = "ยิงไกล · ทะลวงแนว",
		BaseHP = 1850,
		BaseATK = 175,
		BaseDEF = 70,
		BaseSPD = 124,
		CritRate = 0.26,
		CritDamage = 1.90,
		UltimateNameThai = "พลังคลื่นเต่า",
		UltimateDescThai = "ยิงลำแสงพลังคลื่นเต่าทะลวงเป้าหมายแนวหน้าและแถวหลัง 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "GoldenKamehamehaBeam",
		AccentColor = Color3.fromRGB(250, 204, 21),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 11: BlindfoldedSorcerer — จอมเวทย์ปิดตา (โกโจ) (UR | Dark | Ranged)
	BlindfoldedSorcerer = {
		Id = "BlindfoldedSorcerer",
		SpriteRow = 11,
		NameThai = "จอมเวทย์ปิดตา (โกโจ)",
		TitleThai = "ผู้ควบคุมมิติไร้ขีดจำกัด",
		Rarity = "UR",
		Element = "Dark",
		AttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		RoleThai = "ยิงไกล · สีม่วงกลืนมิติ",
		BaseHP = 3600,
		BaseATK = 360,
		BaseDEF = 145,
		BaseSPD = 130,
		CritRate = 0.34,
		CritDamage = 2.10,
		UltimateNameThai = "ไสยเวทหมุนทวน: สีม่วง",
		UltimateDescThai = "อัลติเมทผสานสีแดง-สีฟ้าเป็นลูกแก้วสูญญากาศสีม่วงยักษ์บดขยี้ทั้งสนาม 550% ATK (เจาะเกราะ 25%)",
		UltimateMultiplier = 5.5,
		UltimateTargetType = "AllEnemies",
		UltimateVfx = "HollowPurpleSphere",
		AccentColor = Color3.fromRGB(168, 85, 247),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 12: StrawHatFighter — โจรสลัดหมวกฟาง (SSR | Fire | Melee)
	StrawHatFighter = {
		Id = "StrawHatFighter",
		SpriteRow = 12,
		NameThai = "โจรสลัดหมวกฟาง",
		TitleThai = "ว่าที่ราชาโจรสลัดแห่งท้องทะเล",
		Rarity = "SSR",
		Element = "Fire",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · ทะลวงแนว",
		BaseHP = 1850,
		BaseATK = 175,
		BaseDEF = 70,
		BaseSPD = 120,
		CritRate = 0.25,
		CritDamage = 1.88,
		UltimateNameThai = "หมัดปืนกลเรดฮอว์ก",
		UltimateDescThai = "รัวหมัดเพลิงเรดฮอว์กทะลวงแนวศัตรู 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "RedHawkFlameBurst",
		AccentColor = Color3.fromRGB(239, 68, 68),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 13: ThreeBladeSwordsman — นักดาบสามดาบ (SSR | Wind | Melee)
	ThreeBladeSwordsman = {
		Id = "ThreeBladeSwordsman",
		SpriteRow = 13,
		NameThai = "นักดาบสามดาบ",
		TitleThai = "จ้าววิถีดาบมรกต",
		Rarity = "SSR",
		Element = "Wind",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · ทะลวงแนว",
		BaseHP = 1850,
		BaseATK = 175,
		BaseDEF = 70,
		BaseSPD = 122,
		CritRate = 0.26,
		CritDamage = 1.90,
		UltimateNameThai = "วิชาสามดาบ: พายุมังกร",
		UltimateDescThai = "หมุนฟันสามดาบสร้างพายุมังกรมรกตทะลวงแนวศัตรู 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "EmeraldDragonTornado",
		AccentColor = Color3.fromRGB(16, 185, 129),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
	-- Row 14: FlameHashira — เสาหลักเพลิง (SSR | Fire | Melee)
	FlameHashira = {
		Id = "FlameHashira",
		SpriteRow = 14,
		NameThai = "เสาหลักเพลิง",
		TitleThai = "ผู้พิทักษ์หัวใจอันลุกโชน",
		Rarity = "SSR",
		Element = "Fire",
		AttackType = "Melee",
		ProjectileStyle = "None",
		RoleThai = "ตีใกล้ · ทะลวงแนว",
		BaseHP = 1850,
		BaseATK = 175,
		BaseDEF = 70,
		BaseSPD = 124,
		CritRate = 0.26,
		CritDamage = 1.90,
		UltimateNameThai = "ปราณเพลิง: พยัคฆ์เพลิงคำราม",
		UltimateDescThai = "ปลดปล่อยคลื่นปราณเพลิงพยัคฆ์ทะลวงแนวศัตรู 280% ATK",
		UltimateMultiplier = 2.8,
		UltimateTargetType = "LinePierce",
		UltimateVfx = "RengokuFlameDragon",
		AccentColor = Color3.fromRGB(249, 115, 22),
		MasterSheetId = SpriteConfig.MasterSheetId,
	},
}

HeroConfig.PoolByRarity = {
	R = {},
	SR = {},
	SSR = {},
	UR = {},
}

for heroId, def in pairs(HeroConfig.Heroes) do
	table.insert(HeroConfig.PoolByRarity[def.Rarity], heroId)
end

function HeroConfig.GetHero(heroId: string): HeroDefinition?
	return HeroConfig.Heroes[heroId]
end

return HeroConfig

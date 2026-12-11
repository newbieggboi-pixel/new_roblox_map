--!strict
--[[
	ReplicatedStorage/Modules/GearConfig.lua
	ระบบอุปกรณ์สวมใส่ 3 ช่อง (อาวุธโจมตี, ชุดเกราะป้องกัน, เครื่องประดับ)
	รองรับไอคอนจาก Fantasy RPG Item Icon Collection, การตีบวกด้วยเพชร (+0..+10),
	การปลดลิมิตด้วยชิ้นซ้ำที่ +5 และโบนัสเซ็ท 3 ชิ้นทั้ง 5 เซ็ท
]]

export type GearSlot = "Weapon" | "Armor" | "Relic"
export type GearCategory = "Offense" | "Tank" | "Accessory"
export type GearRarity = "R" | "SR" | "SSR" | "UR"
export type GearSetId = "VanguardIron" | "ArcaneMystic" | "SunfirePaladin" | "ShadowMonarch" | "CelestialArchangel"

export type GearTemplate = {
	TemplateId: string,
	NameThai: string,
	DescriptionThai: string,
	Slot: GearSlot,
	Category: GearCategory,
	Rarity: GearRarity,
	SetId: GearSetId,
	IconOffset: Vector2,
	IconSize: Vector2,
	BaseHP: number,
	HpPct: number,
	BaseATK: number,
	AtkPct: number,
	BaseDEF: number,
	DmgReduction: number,
	CritRateAdd: number,
	CritDmgAdd: number,
	EnergyGainPct: number,
	SpdPct: number,
	SkillDmgPct: number,
	StatusResist: number,
}

export type GearInstance = {
	Uid: string,
	TemplateId: string,
	Level: number, -- +0 to +15
	LimitBroken: boolean, -- Limit break at +5 with duplicates to enhance up to +15
	EquippedHeroId: string?,
}

local GearConfig = {}

-- แผ่นรวมไอคอนอุปกรณ์และตั๋วอัญเชิญ (Gear & Ticket Item Icon Collection)
GearConfig.ItemSheetId = "rbxassetid://124664729841069"
GearConfig.TicketIcon = {
	Offset = Vector2.new(1238, 1473),
	Size = Vector2.new(159, 145),
}

GearConfig.Slots = { "Weapon", "Armor", "Relic" }

GearConfig.SlotInfo = {
	Weapon = { Category = "Offense", NameThai = "Offense (Weapon)", ShortThai = "Offense", FocusThai = "ATK · ATK% · CRIT Rate · CRIT DMG" },
	Armor = { Category = "Tank", NameThai = "Tank (Armor)", ShortThai = "Tank", FocusThai = "HP · HP% · DEF · DMG Reduction" },
	Relic = { Category = "Accessory", NameThai = "Accessory (Relic)", ShortThai = "Accessory", FocusThai = "Energy · SPD · Skill DMG · Status Resist" },
}

GearConfig.MaxGearLevel = 15
GearConfig.LimitBreakLevel = 5

GearConfig.EnhanceRates = {
	[1] = 100,
	[2] = 90,
	[3] = 80,
	[4] = 70,
	[5] = 60,
	[6] = 52,
	[7] = 46,
	[8] = 40,
	[9] = 35,
	[10] = 30,
	[11] = 26,
	[12] = 22,
	[13] = 18,
	[14] = 15,
	[15] = 12,
}

GearConfig.LimitBreakDuplicates = {
	UR = 1,
	SSR = 2,
	SR = 3,
	R = 5,
}

GearConfig.RarityInfo = {
	R = {
		NameThai = "R (Blue)",
		Color = Color3.fromRGB(56, 189, 248),
		BaseGemCost = 25,
		ScoreMultiplier = 1.0,
		ChestOffset = Vector2.new(293, 1276),
		ChestSize = Vector2.new(262, 159),
	},
	SR = {
		NameThai = "SR (Purple)",
		Color = Color3.fromRGB(192, 132, 252),
		BaseGemCost = 45,
		ScoreMultiplier = 1.7,
		ChestOffset = Vector2.new(628, 1276),
		ChestSize = Vector2.new(246, 159),
	},
	SSR = {
		NameThai = "SSR (Gold)",
		Color = Color3.fromRGB(251, 191, 36),
		BaseGemCost = 80,
		ScoreMultiplier = 2.8,
		ChestOffset = Vector2.new(1296, 1275),
		ChestSize = Vector2.new(245, 169),
	},
	UR = {
		NameThai = "UR (Prismatic)",
		Color = Color3.fromRGB(244, 114, 182),
		BaseGemCost = 130,
		ScoreMultiplier = 4.4,
		ChestOffset = Vector2.new(2024, 1271),
		ChestSize = Vector2.new(303, 173),
	},
}

GearConfig.Sets = {
	VanguardIron = {
		Id = "VanguardIron",
		NameThai = "เซ็ทอัศวินเริ่มต้น",
		Rarity = "R",
		Color = Color3.fromRGB(56, 189, 248),
		HpPct = 0.12,
		AtkPct = 0,
		DefPct = 0.12,
		CritRateAdd = 0,
		CritDmgAdd = 0,
		EnergyGainPct = 0,
		BonusDescThai = "+12% HP · +12% DEF",
		PassiveNameThai = "ปราการเริ่มต้น",
		PassiveDescThai = "ลดดาเมจที่ได้รับ -10% ในช่วง 10 วินาทีแรกของแต่ละคลื่น",
	},
	ArcaneMystic = {
		Id = "ArcaneMystic",
		NameThai = "เซ็ทจอมเวทลึกลับ",
		Rarity = "SR",
		Color = Color3.fromRGB(192, 132, 252),
		HpPct = 0,
		AtkPct = 0.16,
		DefPct = 0,
		CritRateAdd = 0,
		CritDmgAdd = 0,
		EnergyGainPct = 0.15,
		BonusDescThai = "+16% ATK · +15% Energy Gain",
		PassiveNameThai = "มนตราหวนคืน",
		PassiveDescThai = "คืนพลังงาน +15% ทันทีหลังใช้สกิลหรือท่าอัลติเมท",
	},
	SunfirePaladin = {
		Id = "SunfirePaladin",
		NameThai = "เซ็ทพาลาดินสุริยัน",
		Rarity = "SSR",
		Color = Color3.fromRGB(251, 191, 36),
		HpPct = 0.20,
		AtkPct = 0.22,
		DefPct = 0,
		CritRateAdd = 0,
		CritDmgAdd = 0,
		EnergyGainPct = 0,
		BonusDescThai = "+22% ATK · +20% HP",
		PassiveNameThai = "เพลิงคริติคอลสุริยัน",
		PassiveDescThai = "การโจมตีติดคริติคอลสร้างดาเมจเผาไหม้เพิ่มอีก 25% ของ ATK",
	},
	ShadowMonarch = {
		Id = "ShadowMonarch",
		NameThai = "เซ็ทจักรพรรดิเงาทมิฬ",
		Rarity = "UR",
		Color = Color3.fromRGB(232, 121, 249),
		HpPct = 0,
		AtkPct = 0.35,
		DefPct = 0,
		CritRateAdd = 0.18,
		CritDmgAdd = 0.25,
		EnergyGainPct = 0,
		BonusDescThai = "+35% ATK · +18% Crit Rate · +25% Crit DMG",
		PassiveNameThai = "คมเขี้ยวกลืนวิญญาณ",
		PassiveDescThai = "เจาะเกราะศัตรู 30% DEF และดูดเลือด 12% เมื่อศัตรูมี HP ต่ำกว่า 50%",
	},
	CelestialArchangel = {
		Id = "CelestialArchangel",
		NameThai = "เซ็ทเทวทูตสวรรค์",
		Rarity = "UR",
		Color = Color3.fromRGB(103, 232, 249),
		HpPct = 0.35,
		AtkPct = 0,
		DefPct = 0.30,
		CritRateAdd = 0,
		CritDmgAdd = 0,
		EnergyGainPct = 0.25,
		BonusDescThai = "+35% HP · +30% DEF · +25% Energy Gain",
		PassiveNameThai = "ปีกพิทักษ์สวรรค์",
		PassiveDescThai = "รอดจากดาเมจถึงตายครั้งแรกในคลื่น พร้อมโล่ 35% Max HP และอมตะ 1.5 วินาที",
	},
}

GearConfig.Templates = {
	-- 1. VanguardIron (R — Blue)
	wpn_vanguard_iron = {
		TemplateId = "wpn_vanguard_iron",
		NameThai = "Vanguard Iron Blade",
		DescriptionThai = "Offense gear forged for frontline warriors. Grants ATK, ATK%, CRIT Rate & CRIT DMG.",
		Slot = "Weapon",
		Category = "Offense",
		Rarity = "R",
		SetId = "VanguardIron",
		IconOffset = Vector2.new(287, 284),
		IconSize = Vector2.new(152, 166),
		BaseHP = 0, HpPct = 0, BaseATK = 48, AtkPct = 0.06, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0.04, CritDmgAdd = 0.08, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	arm_vanguard_iron = {
		TemplateId = "arm_vanguard_iron",
		NameThai = "Vanguard Iron Plate",
		DescriptionThai = "Tank armor forged of tempered steel. Grants HP, HP%, DEF & Damage Reduction.",
		Slot = "Armor",
		Category = "Tank",
		Rarity = "R",
		SetId = "VanguardIron",
		IconOffset = Vector2.new(287, 491),
		IconSize = Vector2.new(153, 164),
		BaseHP = 240, HpPct = 0.06, BaseATK = 0, AtkPct = 0, BaseDEF = 28, DmgReduction = 0.04, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	rel_vanguard_iron = {
		TemplateId = "rel_vanguard_iron",
		NameThai = "Vanguard Crest",
		DescriptionThai = "Accessory emblem boosting Energy Regen, SPD, Skill DMG & Status Resist.",
		Slot = "Relic",
		Category = "Accessory",
		Rarity = "R",
		SetId = "VanguardIron",
		IconOffset = Vector2.new(288, 695),
		IconSize = Vector2.new(154, 152),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0, CritDmgAdd = 0.05, EnergyGainPct = 0.08, SpdPct = 0.06, SkillDmgPct = 0.06, StatusResist = 0.06,
	},

	-- 2. ArcaneMystic (SR — Purple)
	wpn_arcane_mystic = {
		TemplateId = "wpn_arcane_mystic",
		NameThai = "Arcane Mystic Staff",
		DescriptionThai = "Offense arcane weapon amplifying ATK, CRIT Rate & CRIT DMG.",
		Slot = "Weapon",
		Category = "Offense",
		Rarity = "SR",
		SetId = "ArcaneMystic",
		IconOffset = Vector2.new(973, 285),
		IconSize = Vector2.new(144, 165),
		BaseHP = 0, HpPct = 0, BaseATK = 96, AtkPct = 0.10, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0.07, CritDmgAdd = 0.14, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	arm_arcane_mystic = {
		TemplateId = "arm_arcane_mystic",
		NameThai = "Arcane Mystic Robe",
		DescriptionThai = "Tank enchanted mantle reinforcing HP, DEF & Damage Reduction.",
		Slot = "Armor",
		Category = "Tank",
		Rarity = "SR",
		SetId = "ArcaneMystic",
		IconOffset = Vector2.new(974, 492),
		IconSize = Vector2.new(145, 163),
		BaseHP = 460, HpPct = 0.10, BaseATK = 0, AtkPct = 0, BaseDEF = 52, DmgReduction = 0.07, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	rel_arcane_mystic = {
		TemplateId = "rel_arcane_mystic",
		NameThai = "Arcane Grimoire",
		DescriptionThai = "Accessory tome accelerating Energy Regen, SPD, Skill DMG & Status Resist.",
		Slot = "Relic",
		Category = "Accessory",
		Rarity = "SR",
		SetId = "ArcaneMystic",
		IconOffset = Vector2.new(974, 695),
		IconSize = Vector2.new(146, 151),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0, CritDmgAdd = 0.10, EnergyGainPct = 0.15, SpdPct = 0.10, SkillDmgPct = 0.12, StatusResist = 0.10,
	},

	-- 3. SunfirePaladin (SSR — Gold)
	wpn_sunfire_paladin = {
		TemplateId = "wpn_sunfire_paladin",
		NameThai = "Sunfire Paladin Blade",
		DescriptionThai = "Radiant SSR Offense sword granting heavy ATK, CRIT Rate & CRIT DMG.",
		Slot = "Weapon",
		Category = "Offense",
		Rarity = "SSR",
		SetId = "SunfirePaladin",
		IconOffset = Vector2.new(1565, 285),
		IconSize = Vector2.new(139, 166),
		BaseHP = 0, HpPct = 0, BaseATK = 180, AtkPct = 0.15, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0.11, CritDmgAdd = 0.22, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	arm_sunfire_paladin = {
		TemplateId = "arm_sunfire_paladin",
		NameThai = "Sunfire Paladin Plate",
		DescriptionThai = "Radiant SSR Tank armor granting high HP, DEF & Damage Reduction.",
		Slot = "Armor",
		Category = "Tank",
		Rarity = "SSR",
		SetId = "SunfirePaladin",
		IconOffset = Vector2.new(1568, 492),
		IconSize = Vector2.new(140, 163),
		BaseHP = 880, HpPct = 0.15, BaseATK = 0, AtkPct = 0, BaseDEF = 96, DmgReduction = 0.11, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	rel_sunfire_paladin = {
		TemplateId = "rel_sunfire_paladin",
		NameThai = "Sunfire Signet",
		DescriptionThai = "Radiant SSR Accessory boosting Energy Regen, SPD, Skill DMG & Status Resist.",
		Slot = "Relic",
		Category = "Accessory",
		Rarity = "SSR",
		SetId = "SunfirePaladin",
		IconOffset = Vector2.new(1569, 695),
		IconSize = Vector2.new(141, 152),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0, CritDmgAdd = 0.16, EnergyGainPct = 0.22, SpdPct = 0.15, SkillDmgPct = 0.18, StatusResist = 0.16,
	},

	-- 4. ShadowMonarch (UR — Prismatic)
	wpn_shadow_monarch = {
		TemplateId = "wpn_shadow_monarch",
		NameThai = "Shadow Monarch Fang",
		DescriptionThai = "UR Offense weapon forged in abyssal shadow. Massive ATK, CRIT Rate & CRIT DMG.",
		Slot = "Weapon",
		Category = "Offense",
		Rarity = "UR",
		SetId = "ShadowMonarch",
		IconOffset = Vector2.new(2022, 285),
		IconSize = Vector2.new(126, 166),
		BaseHP = 0, HpPct = 0, BaseATK = 320, AtkPct = 0.22, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0.16, CritDmgAdd = 0.32, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	arm_shadow_monarch = {
		TemplateId = "arm_shadow_monarch",
		NameThai = "Shadow Monarch Mail",
		DescriptionThai = "UR Tank armor woven from sovereign aura. High HP, DEF & Damage Reduction.",
		Slot = "Armor",
		Category = "Tank",
		Rarity = "UR",
		SetId = "ShadowMonarch",
		IconOffset = Vector2.new(2022, 492),
		IconSize = Vector2.new(128, 160),
		BaseHP = 1550, HpPct = 0.20, BaseATK = 0, AtkPct = 0, BaseDEF = 165, DmgReduction = 0.15, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	rel_shadow_monarch = {
		TemplateId = "rel_shadow_monarch",
		NameThai = "Shadow Monarch Stone",
		DescriptionThai = "UR Accessory relic maximizing Energy Regen, SPD, Skill DMG & Status Resist.",
		Slot = "Relic",
		Category = "Accessory",
		Rarity = "UR",
		SetId = "ShadowMonarch",
		IconOffset = Vector2.new(2024, 696),
		IconSize = Vector2.new(128, 152),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0, CritDmgAdd = 0.24, EnergyGainPct = 0.30, SpdPct = 0.20, SkillDmgPct = 0.25, StatusResist = 0.22,
	},

	-- 5. CelestialArchangel (UR — Prismatic)
	wpn_celestial_archangel = {
		TemplateId = "wpn_celestial_archangel",
		NameThai = "Celestial Archangel Spear",
		DescriptionThai = "UR Offense holy spear radiating judgmental ATK, CRIT Rate & CRIT DMG.",
		Slot = "Weapon",
		Category = "Offense",
		Rarity = "UR",
		SetId = "CelestialArchangel",
		IconOffset = Vector2.new(2268, 289),
		IconSize = Vector2.new(105, 158),
		BaseHP = 0, HpPct = 0, BaseATK = 295, AtkPct = 0.18, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0.14, CritDmgAdd = 0.28, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	arm_celestial_archangel = {
		TemplateId = "arm_celestial_archangel",
		NameThai = "Celestial Archangel Aegis",
		DescriptionThai = "UR Tank divine armor providing peak Max HP, DEF & Damage Reduction.",
		Slot = "Armor",
		Category = "Tank",
		Rarity = "UR",
		SetId = "CelestialArchangel",
		IconOffset = Vector2.new(2275, 496),
		IconSize = Vector2.new(94, 156),
		BaseHP = 1850, HpPct = 0.25, BaseATK = 0, AtkPct = 0, BaseDEF = 195, DmgReduction = 0.18, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
	},
	rel_celestial_archangel = {
		TemplateId = "rel_celestial_archangel",
		NameThai = "Celestial Crown",
		DescriptionThai = "UR Accessory diadem empowering Energy Regen, SPD, Skill DMG & Status Resist.",
		Slot = "Relic",
		Category = "Accessory",
		Rarity = "UR",
		SetId = "CelestialArchangel",
		IconOffset = Vector2.new(2275, 698),
		IconSize = Vector2.new(94, 146),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, DmgReduction = 0, CritRateAdd = 0, CritDmgAdd = 0.20, EnergyGainPct = 0.32, SpdPct = 0.18, SkillDmgPct = 0.24, StatusResist = 0.26,
	},
}

GearConfig.LegacyTemplateMap = {
	wpn_iron_katana = "wpn_vanguard_iron",
	wpn_rune_sabre = "wpn_arcane_mystic",
	wpn_crimson_reaver = "wpn_sunfire_paladin",
	wpn_eclipse_sovereign = "wpn_shadow_monarch",
	arm_night_cloak = "arm_vanguard_iron",
	arm_obsidian_mail = "arm_arcane_mystic",
	arm_astral_plate = "arm_sunfire_paladin",
	arm_immortal_aegis = "arm_celestial_archangel",
	acc_silver_ring = "rel_vanguard_iron",
	acc_amethyst_pendant = "rel_arcane_mystic",
	acc_bloodmoon_earring = "rel_sunfire_paladin",
	acc_crown_of_void = "rel_shadow_monarch",
	rel_lantern_shard = "rel_vanguard_iron",
	rel_grimoire_page = "rel_arcane_mystic",
	rel_hourglass_dusk = "rel_sunfire_paladin",
	rel_heart_of_eclipse = "rel_celestial_archangel",
}

GearConfig.TemplatesByRarity = {
	R = {},
	SR = {},
	SSR = {},
	UR = {},
}

for templateId, tpl in pairs(GearConfig.Templates) do
	table.insert(GearConfig.TemplatesByRarity[tpl.Rarity], templateId)
end

function GearConfig.GetTemplate(templateId: string): GearTemplate?
	return GearConfig.Templates[templateId]
end

function GearConfig.GetScaleMultiplier(level: number): number
	local lv = math.clamp(math.floor(level), 0, GearConfig.MaxGearLevel)
	if lv <= GearConfig.LimitBreakLevel then
		return 1 + lv * 0.12 -- +0 = 1.00x .. +5 = 1.60x
	end
	return 1.60 + (lv - GearConfig.LimitBreakLevel) * 0.20 -- +6..+15 = 1.80x..3.60x
end

function GearConfig.GetGearStats(gear: GearInstance)
	local tpl = GearConfig.Templates[gear.TemplateId]
	if not tpl then
		return {
			HP = 0, HpPct = 0, ATK = 0, AtkPct = 0, DEF = 0, DmgReduction = 0,
			CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0, SkillDmgPct = 0, StatusResist = 0,
		}
	end
	local mult = GearConfig.GetScaleMultiplier(gear.Level or 0)
	local rateMult = 1 + (mult - 1) * 0.65
	return {
		HP = math.floor((tpl.BaseHP or 0) * mult),
		HpPct = (tpl.HpPct or 0) * mult,
		ATK = math.floor((tpl.BaseATK or 0) * mult),
		AtkPct = (tpl.AtkPct or 0) * mult,
		DEF = math.floor((tpl.BaseDEF or 0) * mult),
		DmgReduction = math.min(0.45, (tpl.DmgReduction or 0) * rateMult),
		CritRateAdd = (tpl.CritRateAdd or 0) * rateMult,
		CritDmgAdd = (tpl.CritDmgAdd or 0) * mult,
		EnergyGainPct = (tpl.EnergyGainPct or 0) * rateMult,
		SpdPct = (tpl.SpdPct or 0) * rateMult,
		SkillDmgPct = (tpl.SkillDmgPct or 0) * mult,
		StatusResist = math.min(0.60, (tpl.StatusResist or 0) * rateMult),
	}
end

function GearConfig.GetGearScore(gear: GearInstance): number
	local s = GearConfig.GetGearStats(gear)
	return math.floor(
		(s.HP or 0) * 0.28
		+ (s.HpPct or 0) * 1200
		+ (s.ATK or 0) * 2.5
		+ (s.AtkPct or 0) * 2400
		+ (s.DEF or 0) * 1.8
		+ (s.DmgReduction or 0) * 2200
		+ (s.CritRateAdd or 0) * 2200
		+ (s.CritDmgAdd or 0) * 900
		+ (s.EnergyGainPct or 0) * 1400
		+ (s.SpdPct or 0) * 1200
		+ (s.SkillDmgPct or 0) * 1600
		+ (s.StatusResist or 0) * 1100
	)
end

function GearConfig.GetEnhanceCostGems(gear: GearInstance): number
	local tpl = GearConfig.Templates[gear.TemplateId]
	if not tpl then
		return 999999
	end
	local info = GearConfig.RarityInfo[tpl.Rarity]
	local lv = math.max(0, math.floor(gear.Level or 0))
	return math.floor(info.BaseGemCost * (1 + lv * 0.42))
end

GearConfig.GetUpgradeCost = GearConfig.GetEnhanceCostGems

function GearConfig.GetEnhanceSuccessRate(gear: GearInstance): number
	local nextLv = math.clamp(math.floor(gear.Level or 0) + 1, 1, GearConfig.MaxGearLevel)
	return GearConfig.EnhanceRates[nextLv] or 12
end

function GearConfig.GetLimitBreakReq(rarity: GearRarity): number
	return GearConfig.LimitBreakDuplicates[rarity] or 3
end

function GearConfig.CountDuplicates(gear: GearInstance, gearInventory: { GearInstance }): number
	local count = 0
	for _, g in ipairs(gearInventory or {}) do
		if g.Uid ~= gear.Uid and g.TemplateId == gear.TemplateId and g.EquippedHeroId == nil then
			count += 1
		end
	end
	return count
end

function GearConfig.GetHeroSetStatus(heroId: string, gearInventory: { GearInstance }?)
	local slotMap: { [GearSlot]: GearInstance } = {}
	local setCounts: { [GearSetId]: number } = {}
	local templates = GearConfig.Templates or {}
	local sets = GearConfig.Sets or {}
	for _, gear in ipairs(gearInventory or {}) do
		if gear and gear.EquippedHeroId == heroId then
			local tpl = templates[gear.TemplateId]
			if tpl then
				slotMap[tpl.Slot] = gear
				setCounts[tpl.SetId] = (setCounts[tpl.SetId] or 0) + 1
			end
		end
	end
	local activeSetId: GearSetId? = nil
	for setId, cnt in pairs(setCounts) do
		if cnt >= 3 then
			activeSetId = setId
			break
		end
	end
	return {
		SlotMap = slotMap,
		SetCounts = setCounts,
		ActiveSetId = activeSetId,
		ActiveSet = activeSetId and sets[activeSetId] or nil,
	}
end

-- Dungeon-Only Gear Drops: Regular Expedition/Campaign/Endless waves NEVER drop gear!
function GearConfig.RollWaveDrop(wave: number, isBoss: boolean, mode: string, rng: Random?): string?
	local isDungeonMode = (mode == "Dungeon" or mode == "ElementalTrial" or mode == "VoidTower" or mode == "ElementalRaid")
	if not isDungeonMode then
		return nil
	end

	local random = rng or Random.new()
	local dropChance = isBoss and 1.0 or (mode == "VoidTower" and 0.80 or 0.65)
	if random:NextNumber() > dropChance then
		return nil
	end

	local roll = random:NextNumber() * 100
	local tierBonus = math.min(35, math.max(0, wave) * 1.15)
	local bossBonus = isBoss and 18 or 0
	local modeBonus = (mode == "VoidTower" or mode == "ElementalRaid") and 14 or 8
	local totalBonus = tierBonus + bossBonus + modeBonus

	local urRate = math.min(24, 3 + totalBonus * 0.30)
	local ssrRate = math.min(38, 14 + totalBonus * 0.42)
	local srRate = math.min(42, 30 + totalBonus * 0.20)

	local chosenRarity: GearRarity = "R"
	if roll <= urRate then
		chosenRarity = "UR"
	elseif roll <= urRate + ssrRate then
		chosenRarity = "SSR"
	elseif roll <= urRate + ssrRate + srRate then
		chosenRarity = "SR"
	end

	local pool = GearConfig.TemplatesByRarity[chosenRarity]
	if #pool == 0 then
		return "wpn_vanguard_iron"
	end
	return pool[random:NextInteger(1, #pool)]
end

return GearConfig

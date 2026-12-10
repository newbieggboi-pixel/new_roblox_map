--!strict
--[[
	ReplicatedStorage/Modules/GearConfig.lua
	ระบบอุปกรณ์สวมใส่ 3 ช่อง (อาวุธโจมตี, ชุดเกราะป้องกัน, เครื่องประดับ)
	รองรับไอคอนจาก Fantasy RPG Item Icon Collection, การตีบวกด้วยเพชร (+0..+10),
	การปลดลิมิตด้วยชิ้นซ้ำที่ +5 และโบนัสเซ็ท 3 ชิ้นทั้ง 5 เซ็ท
]]

export type GearSlot = "Weapon" | "Armor" | "Relic"
export type GearRarity = "R" | "SR" | "SSR" | "UR"
export type GearSetId = "VanguardIron" | "ArcaneMystic" | "SunfirePaladin" | "ShadowMonarch" | "CelestialArchangel"

export type GearTemplate = {
	TemplateId: string,
	NameThai: string,
	DescriptionThai: string,
	Slot: GearSlot,
	Rarity: GearRarity,
	SetId: GearSetId,
	IconOffset: Vector2,
	IconSize: Vector2,
	BaseHP: number,
	HpPct: number,
	BaseATK: number,
	AtkPct: number,
	BaseDEF: number,
	CritRateAdd: number,
	CritDmgAdd: number,
	EnergyGainPct: number,
	SpdPct: number,
}

export type GearInstance = {
	Uid: string,
	TemplateId: string,
	Level: number, -- +0 ถึง +10
	LimitBroken: boolean, -- ปลดลิมิตที่ +5 ด้วยชิ้นซ้ำเพื่อตีบวกถึง +10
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
	Weapon = { NameThai = "อาวุธโจมตี", ShortThai = "อาวุธ", FocusThai = "ATK · ATK% · Crit Rate" },
	Armor = { NameThai = "ชุดเกราะป้องกัน", ShortThai = "ชุดเกราะ", FocusThai = "HP · HP% · DEF" },
	Relic = { NameThai = "เครื่องประดับ", ShortThai = "เครื่องประดับ", FocusThai = "Energy% · ASPD% · Crit DMG%" },
}

GearConfig.MaxGearLevel = 10
GearConfig.LimitBreakLevel = 5

GearConfig.EnhanceRates = {
	[1] = 100,
	[2] = 85,
	[3] = 70,
	[4] = 55,
	[5] = 40,
	[6] = 35,
	[7] = 30,
	[8] = 25,
	[9] = 20,
	[10] = 15,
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
		NameThai = "ดาบเหล็กอัศวินเริ่มต้น",
		DescriptionThai = "ดาบเหล็กกล้าประจำเซ็ทอัศวินเริ่มต้น เพิ่มพลังโจมตีและโอกาสคริติคอล",
		Slot = "Weapon",
		Rarity = "R",
		SetId = "VanguardIron",
		IconOffset = Vector2.new(287, 284),
		IconSize = Vector2.new(152, 166),
		BaseHP = 0, HpPct = 0, BaseATK = 48, AtkPct = 0.06, BaseDEF = 0, CritRateAdd = 0.04, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	arm_vanguard_iron = {
		TemplateId = "arm_vanguard_iron",
		NameThai = "เกราะเหล็กอัศวินเริ่มต้น",
		DescriptionThai = "เกราะอกเหล็กกล้าประจำเซ็ทอัศวินเริ่มต้น เพิ่มพลังชีวิตและเกราะป้องกัน",
		Slot = "Armor",
		Rarity = "R",
		SetId = "VanguardIron",
		IconOffset = Vector2.new(287, 491),
		IconSize = Vector2.new(153, 164),
		BaseHP = 240, HpPct = 0.06, BaseATK = 0, AtkPct = 0, BaseDEF = 28, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	rel_vanguard_iron = {
		TemplateId = "rel_vanguard_iron",
		NameThai = "ตราอัศวินเริ่มต้น",
		DescriptionThai = "เครื่องประดับตราอัศวิน เร่งพลังงาน สปีด และดาเมจคริติคอล",
		Slot = "Relic",
		Rarity = "R",
		SetId = "VanguardIron",
		IconOffset = Vector2.new(288, 695),
		IconSize = Vector2.new(154, 152),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, CritRateAdd = 0, CritDmgAdd = 0.10, EnergyGainPct = 0.08, SpdPct = 0.06,
	},

	-- 2. ArcaneMystic (SR — Purple)
	wpn_arcane_mystic = {
		TemplateId = "wpn_arcane_mystic",
		NameThai = "คทาอาร์เคนลึกลับ",
		DescriptionThai = "ศาสตราเวทมนตร์สีม่วงของเซ็ทจอมเวทลึกลับ เพิ่ม ATK และคริเรตสูง",
		Slot = "Weapon",
		Rarity = "SR",
		SetId = "ArcaneMystic",
		IconOffset = Vector2.new(973, 285),
		IconSize = Vector2.new(144, 165),
		BaseHP = 0, HpPct = 0, BaseATK = 96, AtkPct = 0.10, BaseDEF = 0, CritRateAdd = 0.07, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	arm_arcane_mystic = {
		TemplateId = "arm_arcane_mystic",
		NameThai = "เสื้อคลุมจอมเวทลึกลับ",
		DescriptionThai = "เสื้อคลุมอาคมทอด้วยด้ายพลังเวท ปกป้องผู้สวมใส่พร้อมเพิ่ม Max HP",
		Slot = "Armor",
		Rarity = "SR",
		SetId = "ArcaneMystic",
		IconOffset = Vector2.new(974, 492),
		IconSize = Vector2.new(145, 163),
		BaseHP = 460, HpPct = 0.10, BaseATK = 0, AtkPct = 0, BaseDEF = 52, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	rel_arcane_mystic = {
		TemplateId = "rel_arcane_mystic",
		NameThai = "คัมภีร์จอมเวทลึกลับ",
		DescriptionThai = "เครื่องรางเวทโบราณที่เร่งความเร็วร่ายและฟื้นฟูพลังงานมหาศาล",
		Slot = "Relic",
		Rarity = "SR",
		SetId = "ArcaneMystic",
		IconOffset = Vector2.new(974, 695),
		IconSize = Vector2.new(146, 151),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, CritRateAdd = 0, CritDmgAdd = 0.18, EnergyGainPct = 0.15, SpdPct = 0.10,
	},

	-- 3. SunfirePaladin (SSR — Gold)
	wpn_sunfire_paladin = {
		TemplateId = "wpn_sunfire_paladin",
		NameThai = "ดาบสุริยันพาลาดิน",
		DescriptionThai = "ดาบศักดิ์สิทธิ์อาบเปลวเพลิงสุริยัน มอบพลังโจมตีและคริติคอลอันรุนแรง",
		Slot = "Weapon",
		Rarity = "SSR",
		SetId = "SunfirePaladin",
		IconOffset = Vector2.new(1565, 285),
		IconSize = Vector2.new(139, 166),
		BaseHP = 0, HpPct = 0, BaseATK = 180, AtkPct = 0.15, BaseDEF = 0, CritRateAdd = 0.11, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	arm_sunfire_paladin = {
		TemplateId = "arm_sunfire_paladin",
		NameThai = "เกราะทองคำพาลาดินสุริยัน",
		DescriptionThai = "เกราะอัศวินทองคำบริสุทธิ์ เสริมความอึดระดับแนวหน้าของสนามรบ",
		Slot = "Armor",
		Rarity = "SSR",
		SetId = "SunfirePaladin",
		IconOffset = Vector2.new(1568, 492),
		IconSize = Vector2.new(140, 163),
		BaseHP = 880, HpPct = 0.15, BaseATK = 0, AtkPct = 0, BaseDEF = 96, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	rel_sunfire_paladin = {
		TemplateId = "rel_sunfire_paladin",
		NameThai = "แหวนเพลิงสุริยัน",
		DescriptionThai = "เครื่องประดับทองคำแห่งพาลาดิน เร่งสปีด พลังงาน และความแรงคริติคอล",
		Slot = "Relic",
		Rarity = "SSR",
		SetId = "SunfirePaladin",
		IconOffset = Vector2.new(1569, 695),
		IconSize = Vector2.new(141, 152),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, CritRateAdd = 0, CritDmgAdd = 0.28, EnergyGainPct = 0.22, SpdPct = 0.15,
	},

	-- 4. ShadowMonarch (UR — Prismatic)
	wpn_shadow_monarch = {
		TemplateId = "wpn_shadow_monarch",
		NameThai = "คมเขี้ยวราชันย์เงาทมิฬ",
		DescriptionThai = "ศาสตราวุธระดับ UR แห่งจักรพรรดิเงาทมิฬ มอบ ATK และ Crit Rate ขั้นสุด",
		Slot = "Weapon",
		Rarity = "UR",
		SetId = "ShadowMonarch",
		IconOffset = Vector2.new(2022, 285),
		IconSize = Vector2.new(126, 166),
		BaseHP = 0, HpPct = 0, BaseATK = 320, AtkPct = 0.22, BaseDEF = 0, CritRateAdd = 0.16, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	arm_shadow_monarch = {
		TemplateId = "arm_shadow_monarch",
		NameThai = "เกราะอเวจีจักรพรรดิเงา",
		DescriptionThai = "เกราะเงาทมิฬระดับ UR ที่หลอมขึ้นจากออร่าวิญญาณราชันย์",
		Slot = "Armor",
		Rarity = "UR",
		SetId = "ShadowMonarch",
		IconOffset = Vector2.new(2022, 492),
		IconSize = Vector2.new(128, 160),
		BaseHP = 1550, HpPct = 0.20, BaseATK = 0, AtkPct = 0, BaseDEF = 165, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	rel_shadow_monarch = {
		TemplateId = "rel_shadow_monarch",
		NameThai = "ศิลาวิญญาณจักรพรรดิเงา",
		DescriptionThai = "เครื่องประดับระดับ UR เร่ง Energy Gain, ASPD และ Crit DMG มหาศาล",
		Slot = "Relic",
		Rarity = "UR",
		SetId = "ShadowMonarch",
		IconOffset = Vector2.new(2024, 696),
		IconSize = Vector2.new(128, 152),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, CritRateAdd = 0, CritDmgAdd = 0.40, EnergyGainPct = 0.30, SpdPct = 0.20,
	},

	-- 5. CelestialArchangel (UR — Prismatic)
	wpn_celestial_archangel = {
		TemplateId = "wpn_celestial_archangel",
		NameThai = "หอกแสงเทวทูตสวรรค์",
		DescriptionThai = "อาวุธศักดิ์สิทธิ์ระดับ UR แห่งสรวงสวรรค์ เปล่งแสงพิพากษา",
		Slot = "Weapon",
		Rarity = "UR",
		SetId = "CelestialArchangel",
		IconOffset = Vector2.new(2268, 289),
		IconSize = Vector2.new(105, 158),
		BaseHP = 0, HpPct = 0, BaseATK = 295, AtkPct = 0.18, BaseDEF = 0, CritRateAdd = 0.14, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	arm_celestial_archangel = {
		TemplateId = "arm_celestial_archangel",
		NameThai = "เกราะปีกเทวทูตสวรรค์",
		DescriptionThai = "เกราะศักดิ์สิทธิ์ระดับ UR มอบพลังชีวิตและค่าป้องกันสูงสุดในปฐพี",
		Slot = "Armor",
		Rarity = "UR",
		SetId = "CelestialArchangel",
		IconOffset = Vector2.new(2275, 496),
		IconSize = Vector2.new(94, 156),
		BaseHP = 1850, HpPct = 0.25, BaseATK = 0, AtkPct = 0, BaseDEF = 195, CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
	},
	rel_celestial_archangel = {
		TemplateId = "rel_celestial_archangel",
		NameThai = "มงกุฎเทวทูตสวรรค์",
		DescriptionThai = "เครื่องประดับระดับ UR เร่งการฟื้นฟูพลังงานและคุ้มครองผู้สวมใส่",
		Slot = "Relic",
		Rarity = "UR",
		SetId = "CelestialArchangel",
		IconOffset = Vector2.new(2275, 698),
		IconSize = Vector2.new(94, 146),
		BaseHP = 0, HpPct = 0, BaseATK = 0, AtkPct = 0, BaseDEF = 0, CritRateAdd = 0, CritDmgAdd = 0.35, EnergyGainPct = 0.32, SpdPct = 0.18,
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
	return 1.60 + (lv - GearConfig.LimitBreakLevel) * 0.25 -- +6..+10 = 1.85x..2.85x
end

function GearConfig.GetGearStats(gear: GearInstance)
	local tpl = GearConfig.Templates[gear.TemplateId]
	if not tpl then
		return {
			HP = 0, HpPct = 0, ATK = 0, AtkPct = 0, DEF = 0,
			CritRateAdd = 0, CritDmgAdd = 0, EnergyGainPct = 0, SpdPct = 0,
		}
	end
	local mult = GearConfig.GetScaleMultiplier(gear.Level or 0)
	return {
		HP = math.floor(tpl.BaseHP * mult),
		HpPct = tpl.HpPct * mult,
		ATK = math.floor(tpl.BaseATK * mult),
		AtkPct = tpl.AtkPct * mult,
		DEF = math.floor(tpl.BaseDEF * mult),
		CritRateAdd = tpl.CritRateAdd * mult,
		CritDmgAdd = tpl.CritDmgAdd * mult,
		EnergyGainPct = tpl.EnergyGainPct * mult,
		SpdPct = tpl.SpdPct * mult,
	}
end

function GearConfig.GetGearScore(gear: GearInstance): number
	local s = GearConfig.GetGearStats(gear)
	return math.floor(
		s.HP * 0.28
		+ s.HpPct * 1200
		+ s.ATK * 2.5
		+ s.AtkPct * 2400
		+ s.DEF * 1.8
		+ s.CritRateAdd * 2200
		+ s.CritDmgAdd * 900
		+ s.EnergyGainPct * 1400
		+ s.SpdPct * 1200
	)
end

function GearConfig.GetEnhanceCostGems(gear: GearInstance): number
	local tpl = GearConfig.Templates[gear.TemplateId]
	if not tpl then
		return 999999
	end
	local info = GearConfig.RarityInfo[tpl.Rarity]
	local lv = math.max(0, math.floor(gear.Level or 0))
	return math.floor(info.BaseGemCost * (1 + lv * 0.45))
end

GearConfig.GetUpgradeCost = GearConfig.GetEnhanceCostGems

function GearConfig.GetEnhanceSuccessRate(gear: GearInstance): number
	local nextLv = math.clamp(math.floor(gear.Level or 0) + 1, 1, GearConfig.MaxGearLevel)
	return GearConfig.EnhanceRates[nextLv] or 15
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

function GearConfig.RollWaveDrop(wave: number, isBoss: boolean, mode: string, rng: Random?): string?
	local random = rng or Random.new()
	local dropChance = isBoss and 1.0 or ((mode == "Dungeon" or mode == "ElementalRaid") and 0.68 or 0.35)
	if random:NextNumber() > dropChance then
		return nil
	end

	local roll = random:NextNumber() * 100
	local waveBonus = math.min(25, wave * 0.8)
	local bossBonus = isBoss and 18 or 0
	local dungeonBonus = (mode == "Dungeon" or mode == "ElementalRaid") and 12 or 0
	local totalBonus = waveBonus + bossBonus + dungeonBonus

	local urRate = math.min(18, 2 + totalBonus * 0.25)
	local ssrRate = math.min(34, 10 + totalBonus * 0.42)
	local srRate = math.min(44, 28 + totalBonus * 0.25)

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

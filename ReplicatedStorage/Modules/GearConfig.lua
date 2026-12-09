--!strict
--[[
	ReplicatedStorage/Modules/GearConfig.lua
	ระบบอุปกรณ์สวมใส่ 4 ช่อง (อาวุธ, ชุดเกราะ, เครื่องประดับ, วัตถุโบราณ)
	รองรับการดรอปจากคลื่น/บอส การอัปเกรดด้วยทอง และคำนวณค่าพลัง
]]

export type GearSlot = "Weapon" | "Armor" | "Accessory" | "Relic"
export type GearRarity = "Common" | "Rare" | "Epic" | "Legendary"

export type GearTemplate = {
	TemplateId: string,
	NameThai: string,
	DescriptionThai: string,
	Slot: GearSlot,
	Rarity: GearRarity,
	BaseHP: number,
	BaseATK: number,
	BaseDEF: number,
	BaseSPD: number,
}

export type GearInstance = {
	Uid: string,
	TemplateId: string,
	Level: number,
	EquippedHeroId: string?,
}

local GearConfig = {}

GearConfig.Slots = { "Weapon", "Armor", "Accessory", "Relic" }

GearConfig.SlotInfo = {
	Weapon = { NameThai = "อาวุธ", Icon = "⚔" },
	Armor = { NameThai = "ชุดเกราะ", Icon = "🛡" },
	Accessory = { NameThai = "เครื่องประดับ", Icon = "💍" },
	Relic = { NameThai = "วัตถุโบราณ", Icon = "◈" },
}

GearConfig.RarityInfo = {
	Common = {
		NameThai = "ธรรมดา",
		Color = Color3.fromRGB(148, 163, 184),
		BaseUpgradeCost = 120,
		ScoreMultiplier = 1.0,
	},
	Rare = {
		NameThai = "หายาก",
		Color = Color3.fromRGB(56, 189, 248),
		BaseUpgradeCost = 240,
		ScoreMultiplier = 1.6,
	},
	Epic = {
		NameThai = "มหากาพย์",
		Color = Color3.fromRGB(168, 85, 247),
		BaseUpgradeCost = 420,
		ScoreMultiplier = 2.5,
	},
	Legendary = {
		NameThai = "ตำนาน",
		Color = Color3.fromRGB(245, 158, 11),
		BaseUpgradeCost = 700,
		ScoreMultiplier = 4.0,
	},
}

GearConfig.MaxGearLevel = 30

GearConfig.Templates = {
	wpn_iron_katana = {
		TemplateId = "wpn_iron_katana",
		NameThai = "ดาบเหล็กกล้าแห่งยามค่ำ",
		DescriptionThai = "ดาบมาตรฐานของนักล่าปีศาจ เพิ่มพลังโจมตีพื้นฐานอย่างมั่นคง",
		Slot = "Weapon",
		Rarity = "Common",
		BaseHP = 40,
		BaseATK = 34,
		BaseDEF = 5,
		BaseSPD = 2,
	},
	wpn_rune_sabre = {
		TemplateId = "wpn_rune_sabre",
		NameThai = "กระบี่อักขระจันทรา",
		DescriptionThai = "ใบดาบสลักอักขระเวทมนตร์ เปล่งแสงสีม่วงเมื่อฟาดฟัน",
		Slot = "Weapon",
		Rarity = "Rare",
		BaseHP = 80,
		BaseATK = 68,
		BaseDEF = 10,
		BaseSPD = 5,
	},
	wpn_crimson_reaver = {
		TemplateId = "wpn_crimson_reaver",
		NameThai = "ดาบใหญ่เพลิงโลหิต",
		DescriptionThai = "อาวุธต้องสาปที่ดูดซับพลังแห่งความมืด เพิ่มพลังโจมตีมหาศาล",
		Slot = "Weapon",
		Rarity = "Epic",
		BaseHP = 150,
		BaseATK = 125,
		BaseDEF = 18,
		BaseSPD = 8,
	},
	wpn_eclipse_sovereign = {
		TemplateId = "wpn_eclipse_sovereign",
		NameThai = "ดาบราชันสุริยุปราคา",
		DescriptionThai = "ศาสตราวุธในตำนานที่สร้างขึ้นจากเศษเสี้ยวจันทราทมิฬ",
		Slot = "Weapon",
		Rarity = "Legendary",
		BaseHP = 280,
		BaseATK = 235,
		BaseDEF = 32,
		BaseSPD = 14,
	},
	arm_night_cloak = {
		TemplateId = "arm_night_cloak",
		NameThai = "ผ้าคลุมเงารัตติกาล",
		DescriptionThai = "เสื้อคลุมทอแน่นช่วยลดแรงปะทะจากการโจมตีของอสูร",
		Slot = "Armor",
		Rarity = "Common",
		BaseHP = 165,
		BaseATK = 4,
		BaseDEF = 24,
		BaseSPD = 1,
	},
	arm_obsidian_mail = {
		TemplateId = "arm_obsidian_mail",
		NameThai = "เกราะเกล็ดออบซิเดียน",
		DescriptionThai = "ชุดเกราะหินภูเขาไฟสีดำ ทนทานต่อทั้งคมดาบและเวทมนตร์",
		Slot = "Armor",
		Rarity = "Rare",
		BaseHP = 340,
		BaseATK = 10,
		BaseDEF = 48,
		BaseSPD = 2,
	},
	arm_astral_plate = {
		TemplateId = "arm_astral_plate",
		NameThai = "เกราะอัศวินดาราจักร",
		DescriptionThai = "เกราะโลหะเวทมนตร์ที่ห่อหุ้มผู้สวมใส่ด้วยม่านพลังดารา",
		Slot = "Armor",
		Rarity = "Epic",
		BaseHP = 640,
		BaseATK = 22,
		BaseDEF = 88,
		BaseSPD = 4,
	},
	arm_immortal_aegis = {
		TemplateId = "arm_immortal_aegis",
		NameThai = "เกราะอมตะแห่งเทพจันทรา",
		DescriptionThai = "เกราะระดับตำนานที่มอบพลังชีวิตและเกราะป้องกันเหนือมนุษย์",
		Slot = "Armor",
		Rarity = "Legendary",
		BaseHP = 1220,
		BaseATK = 42,
		BaseDEF = 160,
		BaseSPD = 8,
	},
	acc_silver_ring = {
		TemplateId = "acc_silver_ring",
		NameThai = "แหวนเงินนำทาง",
		DescriptionThai = "แหวนเครื่องรางช่วยเพิ่มความคล่องตัวในการต่อสู้",
		Slot = "Accessory",
		Rarity = "Common",
		BaseHP = 70,
		BaseATK = 16,
		BaseDEF = 10,
		BaseSPD = 8,
	},
	acc_amethyst_pendant = {
		TemplateId = "acc_amethyst_pendant",
		NameThai = "จี้อเมทิสต์สะท้อนเงา",
		DescriptionThai = "อัญมณีสีม่วงเข้มที่เร่งความเร็วในการร่ายพลัง",
		Slot = "Accessory",
		Rarity = "Rare",
		BaseHP = 145,
		BaseATK = 32,
		BaseDEF = 18,
		BaseSPD = 14,
	},
	acc_bloodmoon_earring = {
		TemplateId = "acc_bloodmoon_earring",
		NameThai = "ต่างหูจันทราสีเลือด",
		DescriptionThai = "เครื่องประดับต้องมนต์ที่ปลุกสัญชาตญาณการโจมตีอันเฉียบคม",
		Slot = "Accessory",
		Rarity = "Epic",
		BaseHP = 270,
		BaseATK = 64,
		BaseDEF = 32,
		BaseSPD = 22,
	},
	acc_crown_of_void = {
		TemplateId = "acc_crown_of_void",
		NameThai = "มงกุฎแห่งห้วงมิติ",
		DescriptionThai = "เครื่องประดับในตำนานของจอมเวทโบราณ เร่งความเร็วและพลังโจมตีขั้นสุด",
		Slot = "Accessory",
		Rarity = "Legendary",
		BaseHP = 520,
		BaseATK = 122,
		BaseDEF = 58,
		BaseSPD = 36,
	},
	rel_lantern_shard = {
		TemplateId = "rel_lantern_shard",
		NameThai = "เศษตะเกียงวิญญาณ",
		DescriptionThai = "ชิ้นส่วนตะเกียงโบราณที่ยังหลงเหลือไอเวทมนตร์จางๆ",
		Slot = "Relic",
		Rarity = "Common",
		BaseHP = 110,
		BaseATK = 20,
		BaseDEF = 14,
		BaseSPD = 4,
	},
	rel_grimoire_page = {
		TemplateId = "rel_grimoire_page",
		NameThai = "หน้าคัมภีร์ต้องห้าม",
		DescriptionThai = "บันทึกเวทมนตร์โบราณที่เสริมพลังรอบด้านแก่ผู้ครอบครอง",
		Slot = "Relic",
		Rarity = "Rare",
		BaseHP = 220,
		BaseATK = 42,
		BaseDEF = 28,
		BaseSPD = 8,
	},
	rel_hourglass_dusk = {
		TemplateId = "rel_hourglass_dusk",
		NameThai = "นาฬิกาทรายสนธยา",
		DescriptionThai = "วัตถุโบราณที่บิดเบือนกาลเวลา เพิ่มค่าพลังทุกด้านอย่างมาก",
		Slot = "Relic",
		Rarity = "Epic",
		BaseHP = 430,
		BaseATK = 82,
		BaseDEF = 54,
		BaseSPD = 15,
	},
	rel_heart_of_eclipse = {
		TemplateId = "rel_heart_of_eclipse",
		NameThai = "หัวใจแห่งจันทราทมิฬ",
		DescriptionThai = "แก่นพลังโบราณระดับตำนานที่หลอมรวมพลังชีวิต โจมตี และความเร็วสูงสุด",
		Slot = "Relic",
		Rarity = "Legendary",
		BaseHP = 860,
		BaseATK = 158,
		BaseDEF = 98,
		BaseSPD = 24,
	},
}

GearConfig.TemplatesByRarity = {
	Common = {},
	Rare = {},
	Epic = {},
	Legendary = {},
}

for templateId, tpl in pairs(GearConfig.Templates) do
	table.insert(GearConfig.TemplatesByRarity[tpl.Rarity], templateId)
end

function GearConfig.GetTemplate(templateId: string): GearTemplate?
	return GearConfig.Templates[templateId]
end

function GearConfig.GetGearStats(gear: GearInstance): { HP: number, ATK: number, DEF: number, SPD: number }
	local tpl = GearConfig.Templates[gear.TemplateId]
	if not tpl then
		return { HP = 0, ATK = 0, DEF = 0, SPD = 0 }
	end
	local levelMult = 1 + ((math.max(1, gear.Level) - 1) * 0.14)
	return {
		HP = math.floor(tpl.BaseHP * levelMult),
		ATK = math.floor(tpl.BaseATK * levelMult),
		DEF = math.floor(tpl.BaseDEF * levelMult),
		SPD = math.floor(tpl.BaseSPD * levelMult),
	}
end

function GearConfig.GetGearScore(gear: GearInstance): number
	local stats = GearConfig.GetGearStats(gear)
	return math.floor(stats.HP * 0.25 + stats.ATK * 2.4 + stats.DEF * 1.6 + stats.SPD * 1.8)
end

function GearConfig.GetUpgradeCost(gear: GearInstance): number
	local tpl = GearConfig.Templates[gear.TemplateId]
	if not tpl then
		return 999999
	end
	local info = GearConfig.RarityInfo[tpl.Rarity]
	return math.floor(info.BaseUpgradeCost * (math.max(1, gear.Level) ^ 1.35))
end

function GearConfig.RollWaveDrop(wave: number, isBoss: boolean, mode: string, rng: Random?): string?
	local random = rng or Random.new()
	local dropChance = isBoss and 1.0 or (mode == "Dungeon" and 0.65 or 0.35)
	if random:NextNumber() > dropChance then
		return nil
	end

	local roll = random:NextNumber() * 100
	local waveBonus = math.min(25, wave * 0.8)
	local bossBonus = isBoss and 18 or 0
	local dungeonBonus = (mode == "Dungeon") and 12 or 0
	local totalBonus = waveBonus + bossBonus + dungeonBonus

	local legendRate = math.min(28, 2 + totalBonus * 0.35)
	local epicRate = math.min(40, 10 + totalBonus * 0.55)
	local rareRate = math.min(45, 32 + totalBonus * 0.25)

	local chosenRarity: GearRarity = "Common"
	if roll <= legendRate then
		chosenRarity = "Legendary"
	elseif roll <= legendRate + epicRate then
		chosenRarity = "Epic"
	elseif roll <= legendRate + epicRate + rareRate then
		chosenRarity = "Rare"
	end

	local pool = GearConfig.TemplatesByRarity[chosenRarity]
	if #pool == 0 then
		return "wpn_iron_katana"
	end
	return pool[random:NextInteger(1, #pool)]
end

return GearConfig

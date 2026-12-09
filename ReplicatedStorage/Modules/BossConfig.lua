--!strict
--[[
	ReplicatedStorage/Modules/BossConfig.lua
	ฐานข้อมูลบอสเรดธาตุทั้ง 5 (1x5 Boss Sprite Sheets) พร้อมสูตรสเกลพลังและดรอปรางวัลตาม Wave W
	- สัดส่วนภาพชีตบอสแต่ละธาตุ: 1 แถว x 5 คอลัมน์แนวนอน (3061x1312)
	  Col 0: IDLE (ท่ายืนเตรียมสู้)
	  Col 1: WINDUP (ชาร์จพลัง / ร่ายวงเวท)
	  Col 2: STRIKE (ปล่อยสกิล / ท่าไม้ตาย)
	  Col 3: FOLLOW_THROUGH (จังหวะสะท้อนหลังโจมตี)
	  Col 4: DASH (พุ่งทะยานโจมตี)
	- หันซ้ายเข้าหาฝั่งผู้เล่นด้วย ImageRectSize.X เป็นค่าลบ (-CellW)
]]

export type ElementType = "Fire" | "Water" | "Wind" | "Light" | "Dark"

export type BossSkillDef = {
	NameThai: string,
	DescThai: string,
	StatusTagThai: string?,
}

export type ElementalBossDef = {
	Element: ElementType,
	BossNameThai: string,
	BossTitleThai: string,
	RaidNameThai: string,
	SheetAssetId: string,
	SheetWidth: number,
	SheetHeight: number,
	ScaleMultiplier: number,
	CounterElement: ElementType,
	AttackType: "Melee" | "Ranged",
	ProjectileStyle: "None" | "EnergyOrb" | "SlashWave",
	AccentColor: Color3,
	BaseHP: number,
	BaseATK: number,
	BaseDEF: number,
	BaseSPD: number,
	Skill1: BossSkillDef,
	Skill2: BossSkillDef,
	Skill3: BossSkillDef,
}

local BossConfig = {}

BossConfig.WaveTiers = { 1, 5, 10, 20, 50 }
BossConfig.ElementOrder = { "Fire", "Water", "Wind", "Light", "Dark" }
BossConfig.Columns = {
	IDLE = 0,
	WINDUP = 1,
	STRIKE = 2,
	FOLLOW_THROUGH = 3,
	DASH = 4,
}

-- เปลี่ยนรหัส rbxassetid:// ของชีตบอส 1x5 ทั้ง 5 ธาตุได้ที่ตารางนี้จุดเดียว
BossConfig.BossSheets = {
	Fire = "rbxassetid://BOSS_FIRE_ID",
	Water = "rbxassetid://BOSS_WATER_ID",
	Wind = "rbxassetid://BOSS_WIND_ID",
	Light = "rbxassetid://BOSS_LIGHT_ID",
	Dark = "rbxassetid://BOSS_DARK_ID",
}

BossConfig.Bosses = {
	Fire = {
		Element = "Fire",
		BossNameThai = "จักรพรรดิมังกรเพลิง",
		BossTitleThai = "ราชันย์แห่งเปลวเพลิงอเวจี",
		RaidNameThai = "วิหารมังกรเพลิง",
		SheetAssetId = BossConfig.BossSheets.Fire,
		SheetWidth = 3061,
		SheetHeight = 1312,
		ScaleMultiplier = 2.45,
		CounterElement = "Water",
		AttackType = "Melee",
		ProjectileStyle = "None",
		AccentColor = Color3.fromRGB(249, 115, 22),
		BaseHP = 3400,
		BaseATK = 148,
		BaseDEF = 58,
		BaseSPD = 92,
		Skill1 = {
			NameThai = "ดาบคู่เพลิงอเวจี",
			DescThai = "พุ่งฟันดาบคู่ลาวาใส่เป้าหมายเดี่ยวอย่างรุนแรง",
		},
		Skill2 = {
			NameThai = "พายุอุกกาบาตเผาผลาญ",
			DescThai = "เรียกอุกกาบาตเพลิง 3 ลูกถล่มทีมและติดสถานะเผาไหม้ (Burn) 3 วินาที",
			StatusTagThai = "เผาไหม้ 3 วิ",
		},
		Skill3 = {
			NameThai = "มังกรเพลิงกัมปนาท",
			DescThai = "ปลดปล่อยคลื่นหัวมังกรเพลิงเผาผลาญทั้งสนามรบ!",
			StatusTagThai = "เผาไหม้รุนแรง",
		},
	},
	Water = {
		Element = "Water",
		BossNameThai = "ราชันย์สมุทรเลเวียธาน",
		BossTitleThai = "เจ้าแห่งเกลียวคลื่นอเวจี",
		RaidNameThai = "หุบเหวมหาสมุทร",
		SheetAssetId = BossConfig.BossSheets.Water,
		SheetWidth = 3061,
		SheetHeight = 1312,
		ScaleMultiplier = 2.45,
		CounterElement = "Wind",
		AttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		AccentColor = Color3.fromRGB(56, 189, 248),
		BaseHP = 3650,
		BaseATK = 140,
		BaseDEF = 66,
		BaseSPD = 88,
		Skill1 = {
			NameThai = "หอกตรีศูลวารี",
			DescThai = "ซัดคลื่นน้ำแรงดันสูงจากตรีศูลใส่เป้าหมายแนวหน้า",
		},
		Skill2 = {
			NameThai = "คุกวังวนน้ำลึก",
			DescThai = "สร้างน้ำวนดูดกลืนแนวหน้าและลดความเร็วการโจมตี 25% นาน 3.5 วินาที",
			StatusTagThai = "ช้าลง -25%",
		},
		Skill3 = {
			NameThai = "มหาสึนามิกลืนพิภพ",
			DescThai = "เรียคคลื่นยักษ์สึนามิถล่มทั้งสนามพร้อมกระแทกและหน่วงความเร็ว!",
			StatusTagThai = "ช้าลง 25%",
		},
	},
	Wind = {
		Element = "Wind",
		BossNameThai = "ราชันย์ครุฑวายุ",
		BossTitleThai = "พญาครุฑแห่งพายุเขียวมรกต",
		RaidNameThai = "ยอดเขาวายุคลั่ง",
		SheetAssetId = BossConfig.BossSheets.Wind,
		SheetWidth = 3061,
		SheetHeight = 1312,
		ScaleMultiplier = 2.45,
		CounterElement = "Fire",
		AttackType = "Melee",
		ProjectileStyle = "None",
		AccentColor = Color3.fromRGB(16, 185, 129),
		BaseHP = 3150,
		BaseATK = 152,
		BaseDEF = 52,
		BaseSPD = 108,
		Skill1 = {
			NameThai = "เคียวคู่ตัดสายลม",
			DescThai = "โฉบพุ่งฟันเคียวคู่มรกตความเร็วสูงใส่เป้าหมายเดี่ยว",
		},
		Skill2 = {
			NameThai = "กรงเล็บพายุหมุน",
			DescThai = "ปล่อยพายุทอร์นาโดมรกตคู่ใส่แนวหลังทำให้ตาบอด (ลดแม่นยำ -25%) นาน 3 วินาที",
			StatusTagThai = "ตาบอด -25%",
		},
		Skill3 = {
			NameThai = "มหาพายุเฮอริเคนครุฑ",
			DescThai = "เรียกพายุทอร์นาโดยักษ์คู่และคมดาบลมกวาดล้างทั้งสนาม!",
			StatusTagThai = "ตาบอด 3 วิ",
		},
	},
	Light = {
		Element = "Light",
		BossNameThai = "อัครเทวทูตแห่งแสง",
		BossTitleThai = "ผู้พิพากษาแห่งสรวงสวรรค์",
		RaidNameThai = "วิหารแสงพิพากษา",
		SheetAssetId = BossConfig.BossSheets.Light,
		SheetWidth = 3061,
		SheetHeight = 1312,
		ScaleMultiplier = 2.45,
		CounterElement = "Dark",
		AttackType = "Ranged",
		ProjectileStyle = "EnergyOrb",
		AccentColor = Color3.fromRGB(250, 204, 21),
		BaseHP = 3550,
		BaseATK = 146,
		BaseDEF = 68,
		BaseSPD = 94,
		Skill1 = {
			NameThai = "ดาบแสงพิพากษา",
			DescThai = "ฟาดคลื่นลำแสงสีทองจากดาบศักดิ์สิทธิ์ใส่เป้าหมายเดี่ยว",
		},
		Skill2 = {
			NameThai = "วงแหวนผนึกศักดิ์สิทธิ์",
			DescThai = "ใบ้ฮีโร่ที่ ATK สูงสุด 2.5 วินาที และสร้างโล่แสง 15% MaxHP ให้บอส",
			StatusTagThai = "ใบ้ 2.5 วิ + โล่ 15%",
		},
		Skill3 = {
			NameThai = "ลำแสงพิพากษาจากฟากฟ้า",
			DescThai = "ปลดปล่อยเสาลำแสงสีทองผ่าฟากฟ้ากวาดล้างทั้งสนามรบ!",
			StatusTagThai = "ใบ้ + โล่แสง",
		},
	},
	Dark = {
		Element = "Dark",
		BossNameThai = "จักรพรรดิปีศาจสุริยคราส",
		BossTitleThai = "จอมอสูรผู้กลืนกินดวงตะวัน",
		RaidNameThai = "บัลลังก์สุริยคราส",
		SheetAssetId = BossConfig.BossSheets.Dark,
		SheetWidth = 3061,
		SheetHeight = 1312,
		ScaleMultiplier = 2.45,
		CounterElement = "Light",
		AttackType = "Melee",
		ProjectileStyle = "None",
		AccentColor = Color3.fromRGB(168, 85, 247),
		BaseHP = 3750,
		BaseATK = 158,
		BaseDEF = 62,
		BaseSPD = 96,
		Skill1 = {
			NameThai = "คมเคียวสุริยคราส",
			DescThai = "ฟาดคลื่นความมืดรูปกากบาทใส่เป้าหมายแนวหน้า",
		},
		Skill2 = {
			NameThai = "คำสาปสุริยคราส",
			DescThai = "ปล่อยหมอกมืดลดเกราะ 30% และลดการฟื้นฟู 50% นาน 4 วินาที",
			StatusTagThai = "เกราะแตก -30% + ตัดฮีล -50%",
		},
		Skill3 = {
			NameThai = "หลุมดำสุริยคราสกลืนมิติ",
			DescThai = "เปิดหลุมดำยักษ์ใจกลางสนามพร้อมหนามเงาปะทุทั่วทั้งสนาม!",
			StatusTagThai = "เกราะแตก + ตัดฮีล",
		},
	},
}

-- สูตรสเกลพลังบอสตาม Wave W (ตรงกัน 100% ระหว่าง Web Preview และ Roblox Luau)
function BossConfig.GetScaledStats(element: ElementType, wave: number)
	local b = BossConfig.Bosses[element] or BossConfig.Bosses.Fire
	local w = math.max(1, math.floor(wave))
	local enrageTier = math.floor(w / 5)
	return {
		Wave = w,
		EnrageTier = enrageTier,
		HP = math.floor(b.BaseHP * (1 + (w - 1) * 0.45) * (1.08 ^ (w - 1))),
		ATK = math.floor(b.BaseATK * (1 + (w - 1) * 0.25)),
		DEF = math.floor(b.BaseDEF * (1 + (w - 1) * 0.20)),
		SPD = math.floor(b.BaseSPD * (1 + enrageTier * 0.10)),
	}
end

-- สูตรรางวัลสเกลตาม Wave W
function BossConfig.GetWaveLoot(element: ElementType, wave: number)
	local w = math.max(1, math.floor(wave))
	return {
		Element = element,
		Wave = w,
		Stones = math.floor(3 + w * 1.8),
		Gems = math.floor(40 + w * 15),
		Gold = math.floor(500 + w * 250),
		TraitTokens = 1 + math.floor(w / 3),
		StarFragments = 2 + math.floor(w / 2),
		RelicDropChance = math.min(0.85, 0.15 + w * 0.03),
	}
end

-- ตัดเฟรมจาก 1x5 Boss Sprite Sheet พร้อมกลับด้านหันซ้ายเมื่อ facing == "left"
function BossConfig.ApplyBossFrame(imageLabel: ImageLabel, element: ElementType, col: number, facing: ("left" | "right")?)
	local b = BossConfig.Bosses[element] or BossConfig.Bosses.Fire
	local clampedCol = math.clamp(math.floor(col), 0, 4)
	local cellW = b.SheetWidth / 5
	local cellH = b.SheetHeight
	local offsetX = clampedCol * cellW

	imageLabel.Image = BossConfig.BossSheets[element] or b.SheetAssetId
	imageLabel.ResampleMode = Enum.ResamplerMode.Pixelated
	imageLabel.ScaleType = Enum.ScaleType.Fit

	if facing == "left" then
		imageLabel.ImageRectOffset = Vector2.new(offsetX + cellW, 0)
		imageLabel.ImageRectSize = Vector2.new(-cellW, cellH)
	else
		imageLabel.ImageRectOffset = Vector2.new(offsetX, 0)
		imageLabel.ImageRectSize = Vector2.new(cellW, cellH)
	end
end

-- ตัวควบคุมแอนิเมชัน 1x5 สำหรับบอสเรดธาตุ (สเกลยักษ์ 2.45x ยึดพื้นด้านขวา)
function BossConfig.CreateBossAnimator(imageLabel: ImageLabel, element: ElementType, facing: ("left" | "right")?)
	local resolvedFacing: "left" | "right" = facing or "left"
	local baseSize = imageLabel.Size
	local baseYOffset = imageLabel.Position.Y.Offset

	local anim = {
		ImageLabel = imageLabel,
		Element = element,
		Facing = resolvedFacing,
		State = "IDLE",
		Elapsed = 0,
		BusyElapsed = 0,
		Playing = true,
	}

	local function stateToCol(state: string): number
		if state == "WINDUP" then return 1
		elseif state == "STRIKE" then return 2
		elseif state == "FOLLOW_THROUGH" then return 3
		elseif state == "DASH_IN" then return 4
		end
		return 0
	end

	function anim:SetState(state: string)
		self.State = state
		self.Elapsed = 0
		if state == "IDLE" or state == "VICTORY" then
			self.BusyElapsed = 0
		end
		self.ImageLabel.Size = baseSize
		self.ImageLabel.Rotation = (state == "WINDUP") and 3 or ((state == "DASH_IN") and -4 or 0)
		BossConfig.ApplyBossFrame(self.ImageLabel, self.Element, stateToCol(state), self.Facing)
	end

	function anim:Update(dt: number)
		if not self.Playing or not self.ImageLabel.Parent then return end
		self.Elapsed += dt
		if self.State == "IDLE" then
			self.BusyElapsed = 0
			-- หายใจช้าอย่างน่าเกรงขามสำหรับบอสขนาดยักษ์ 2.45x
			local breath = math.sin(self.Elapsed * 2.2)
			self.ImageLabel.Position = UDim2.new(
				self.ImageLabel.Position.X.Scale,
				self.ImageLabel.Position.X.Offset,
				self.ImageLabel.Position.Y.Scale,
				baseYOffset + math.floor(breath * 4)
			)
		else
			self.BusyElapsed += dt
		end
	end

	function anim:Stop()
		self.Playing = false
	end

	BossConfig.ApplyBossFrame(imageLabel, element, 0, resolvedFacing)
	return anim
end

return BossConfig

--!strict
--[[
	ReplicatedStorage/Modules/TeamOptimizer.lua
	คำนวณค่าพลังรวม (CP) ของฮีโร่ พร้อมระบบ:
	- จัดตัวที่ดีที่สุด (Auto-Equip Best Team)
	- สวมใส่อุปกรณ์ที่ดีที่สุด (Auto-Equip Best Gear)
]]

local HeroConfig = require(script.Parent.HeroConfig)
local GearConfig = require(script.Parent.GearConfig)

export type OwnedHeroData = {
	Id: string,
	Level: number,
	LevelCap: number, -- 20, 40, 60, 80
	Stars: number, -- 1 ถึง 6 ดาว
	Copies: number, -- ร่างซ้ำสำหรับอัปดาว (Hero Awakening Copies)
	TraitId: string?, -- นิสัยติดตัว (Hero Trait)
}

export type EffectiveHeroStats = {
	HP: number,
	ATK: number,
	DEF: number,
	SPD: number,
	CritRate: number,
	CritDamage: number,
	UltDmgBonus: number,
	EnergyRegenMult: number,
	CombatPower: number,
}

local TeamOptimizer = {}

function TeamOptimizer.GetHeroEquippedGear(heroId: string, gearInventory: { GearConfig.GearInstance }): { [GearConfig.GearSlot]: GearConfig.GearInstance }
	local equipped: { [GearConfig.GearSlot]: GearConfig.GearInstance } = {}
	for _, gear in ipairs(gearInventory) do
		if gear.EquippedHeroId == heroId then
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl then
				equipped[tpl.Slot] = gear
			end
		end
	end
	return equipped
end

function TeamOptimizer.CalculateHeroStats(ownedHero: OwnedHeroData, gearInventory: { GearConfig.GearInstance }): EffectiveHeroStats
	local def = HeroConfig.GetHero(ownedHero.Id)
	if not def then
		return {
			HP = 100,
			ATK = 10,
			DEF = 5,
			SPD = 50,
			CritRate = 0.05,
			CritDamage = 1.5,
			UltDmgBonus = 0,
			EnergyRegenMult = 1.0,
			CombatPower = 0,
		}
	end

	local rInfo = HeroConfig.RarityInfo[def.Rarity]
	local growthPerLvl = (rInfo and rInfo.LevelGrowth) or 0.085
	local levelCap = ownedHero.LevelCap or 20
	local level = math.clamp(ownedHero.Level, 1, levelCap)
	local stars = math.clamp(ownedHero.Stars, 1, HeroConfig.MaxStars)
	local breakthroughTier = (levelCap >= 80 and 3) or (levelCap >= 60 and 2) or (levelCap >= 40 and 1) or 0
	local levelMult = 1 + ((level - 1) * growthPerLvl) + (breakthroughTier * 0.14)
	local starMult = 1 + ((stars - 1) * 0.22)
	local totalMult = levelMult * starMult

	local hp = math.floor(def.BaseHP * totalMult)
	local atk = math.floor(def.BaseATK * totalMult)
	local defStat = math.floor(def.BaseDEF * totalMult)
	local spd = math.floor(def.BaseSPD * (1 + ((stars - 1) * 0.05)))
	local critRate = def.CritRate
	local critDamage = def.CritDamage
	local ultDmgBonus = 0
	local energyRegenMult = 1.0

	local equipped = TeamOptimizer.GetHeroEquippedGear(ownedHero.Id, gearInventory)
	for _, gear in pairs(equipped) do
		local gStats = GearConfig.GetGearStats(gear)
		hp += gStats.HP
		atk += gStats.ATK
		defStat += gStats.DEF
		spd += gStats.SPD
	end

	-- คำนวณโบนัสจากนิสัยตัวละคร (Hero Traits)
	local trait = ownedHero.TraitId and HeroConfig.Traits[ownedHero.TraitId] or nil
	if trait then
		local allPct = trait.AllStatsPct or 0
		hp = math.floor(hp * (1 + allPct + (trait.HpPct or 0)))
		atk = math.floor(atk * (1 + allPct + (trait.AtkPct or 0)))
		defStat = math.max(1, math.floor(defStat * (1 + allPct + (trait.DefPct or 0))))
		spd = math.floor(spd * (1 + allPct + (trait.SpdPct or 0)))
		critRate = math.min(0.95, critRate + (trait.CritRateAdd or 0))
		critDamage += (trait.CritDmgAdd or 0)
		ultDmgBonus += (trait.UltDmgPct or 0)
		energyRegenMult += (trait.EnergyRegenPct or 0)
	end

	local cp = math.floor(
		hp * 0.25
		+ atk * 2.4
		+ defStat * 1.6
		+ spd * 1.8
		+ (def.UltimateMultiplier + ultDmgBonus) * 120
		+ critRate * 400
		+ critDamage * 120
	)

	return {
		HP = hp,
		ATK = atk,
		DEF = defStat,
		SPD = spd,
		CritRate = critRate,
		CritDamage = critDamage,
		UltDmgBonus = ultDmgBonus,
		EnergyRegenMult = energyRegenMult,
		CombatPower = cp,
	}
end

function TeamOptimizer.AutoEquipBestGearForHero(
	heroId: string,
	gearInventory: { GearConfig.GearInstance },
	allowSwapFromOthers: boolean
): number
	local changedCount = 0

	for _, slot in ipairs(GearConfig.Slots) do
		local bestGear: GearConfig.GearInstance? = nil
		local bestScore = -1
		local currentEquipped: GearConfig.GearInstance? = nil

		for _, gear in ipairs(gearInventory) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl and tpl.Slot == slot then
				if gear.EquippedHeroId == heroId then
					currentEquipped = gear
				end
				local canUse = (gear.EquippedHeroId == nil)
					or (gear.EquippedHeroId == heroId)
					or allowSwapFromOthers
				if canUse then
					local score = GearConfig.GetGearScore(gear)
					if score > bestScore then
						bestScore = score
						bestGear = gear
					end
				end
			end
		end

		if bestGear and bestGear ~= currentEquipped then
			if currentEquipped then
				currentEquipped.EquippedHeroId = nil
			end
			bestGear.EquippedHeroId = heroId
			changedCount += 1
		end
	end

	return changedCount
end

function TeamOptimizer.AutoEquipBestTeam(
	ownedHeroes: { [string]: OwnedHeroData },
	gearInventory: { GearConfig.GearInstance }
): ({ string }, number)
	local ranked: { { Id: string, BaseCP: number } } = {}

	for heroId, data in pairs(ownedHeroes) do
		local baseStats = TeamOptimizer.CalculateHeroStats(data, {})
		table.insert(ranked, {
			Id = heroId,
			BaseCP = baseStats.CombatPower,
		})
	end

	table.sort(ranked, function(a, b)
		if a.BaseCP == b.BaseCP then
			return a.Id < b.Id
		end
		return a.BaseCP > b.BaseCP
	end)

	local bestSquad: { string } = {}
	for i = 1, math.min(4, #ranked) do
		table.insert(bestSquad, ranked[i].Id)
	end

	for _, gear in ipairs(gearInventory) do
		gear.EquippedHeroId = nil
	end

	for _, heroId in ipairs(bestSquad) do
		TeamOptimizer.AutoEquipBestGearForHero(heroId, gearInventory, false)
	end

	local totalTeamCP = 0
	for _, heroId in ipairs(bestSquad) do
		local heroData = ownedHeroes[heroId]
		if heroData then
			totalTeamCP += TeamOptimizer.CalculateHeroStats(heroData, gearInventory).CombatPower
		end
	end

	return bestSquad, totalTeamCP
end

return TeamOptimizer

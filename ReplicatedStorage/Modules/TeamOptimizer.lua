--!strict
--[[
	ReplicatedStorage/Modules/TeamOptimizer.lua
	คำนวณค่าพลังรวม (CP) ของฮีโร่ พร้อมระบบ:
	- อุปกรณ์ 3 ช่อง (Weapon, Armor, Relic) และโบนัสเซ็ท 3 ชิ้น (5 Sets)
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
	ActiveSetId: string?,
}

local TeamOptimizer = {}

function TeamOptimizer.GetHeroEquippedGear(heroId: string, gearInventory: { GearConfig.GearInstance }?): { [GearConfig.GearSlot]: GearConfig.GearInstance }
	local equipped: { [GearConfig.GearSlot]: GearConfig.GearInstance } = {}
	for _, gear in ipairs(gearInventory or {}) do
		if gear and gear.EquippedHeroId == heroId then
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl then
				equipped[tpl.Slot] = gear
			end
		end
	end
	return equipped
end

function TeamOptimizer.CalculateHeroStats(ownedHero: OwnedHeroData, gearInventory: { GearConfig.GearInstance }?): EffectiveHeroStats
	local def = ownedHero and HeroConfig.GetHero(ownedHero.Id) or nil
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
			ActiveSetId = nil,
		}
	end

	local rInfo = HeroConfig.RarityInfo and HeroConfig.RarityInfo[def.Rarity]
	local growthPerLvl = (rInfo and rInfo.LevelGrowth) or 0.085
	local levelCap = ownedHero.LevelCap or 20
	local maxStars = HeroConfig.MaxStars or 6
	local level = math.clamp(ownedHero.Level or 1, 1, levelCap)
	local stars = math.clamp(ownedHero.Stars or 1, 1, maxStars)
	local breakthroughTier = (levelCap >= 80 and 3) or (levelCap >= 60 and 2) or (levelCap >= 40 and 1) or 0
	local levelMult = 1 + ((level - 1) * growthPerLvl) + (breakthroughTier * 0.14)
	local starMult = 1 + ((stars - 1) * 0.22)
	local totalMult = levelMult * starMult

	local hp = math.floor((def.BaseHP or 100) * totalMult)
	local atk = math.floor((def.BaseATK or 10) * totalMult)
	local defStat = math.floor((def.BaseDEF or 5) * totalMult)
	local spd = math.floor((def.BaseSPD or 50) * (1 + ((stars - 1) * 0.05)))
	local critRate = def.CritRate or 0.05
	local critDamage = def.CritDamage or 1.5
	local ultDmgBonus = 0
	local energyRegenMult = 1.0

	local gearHpPct = 0
	local gearAtkPct = 0
	local gearSpdPct = 0

	local inventory = gearInventory or {}
	local equipped = TeamOptimizer.GetHeroEquippedGear(ownedHero.Id, inventory)
	for _, gear in pairs(equipped) do
		local gStats = GearConfig.GetGearStats(gear) :: any
		if gStats then
			hp += (gStats.HP or 0)
			atk += (gStats.ATK or 0)
			defStat += (gStats.DEF or 0)
			spd += (gStats.SPD or 0)
			gearHpPct += (gStats.HpPct or 0)
			gearAtkPct += (gStats.AtkPct or 0)
			gearSpdPct += (gStats.SpdPct or 0)
			critRate += (gStats.CritRateAdd or 0)
			critDamage += (gStats.CritDmgAdd or 0)
			energyRegenMult += (gStats.EnergyGainPct or 0)
		end
	end

	local setStatus = GearConfig.GetHeroSetStatus and GearConfig.GetHeroSetStatus(ownedHero.Id, inventory) or nil
	local activeSet = (setStatus and setStatus.ActiveSet) :: any
	local setDefPct = (activeSet and activeSet.DefPct) or 0
	if activeSet then
		gearHpPct += (activeSet.HpPct or 0)
		gearAtkPct += (activeSet.AtkPct or 0)
		gearSpdPct += (activeSet.SpdPct or 0)
		critRate += (activeSet.CritRateAdd or 0)
		critDamage += (activeSet.CritDmgAdd or 0)
		energyRegenMult += (activeSet.EnergyGainPct or 0)
	end

	hp = math.floor((hp or 0) * (1 + (gearHpPct or 0)))
	atk = math.floor((atk or 0) * (1 + (gearAtkPct or 0)))
	defStat = math.max(1, math.floor((defStat or 0) * (1 + (setDefPct or 0))))
	spd = math.floor((spd or 0) * (1 + (gearSpdPct or 0)))

	local trait = (ownedHero.TraitId and HeroConfig.Traits and HeroConfig.Traits[ownedHero.TraitId]) or nil
	if trait then
		local allPct = trait.AllStatsPct or 0
		hp = math.floor((hp or 0) * (1 + allPct + (trait.HpPct or 0)))
		atk = math.floor((atk or 0) * (1 + allPct + (trait.AtkPct or 0)))
		defStat = math.max(1, math.floor((defStat or 0) * (1 + allPct + (trait.DefPct or 0))))
		spd = math.floor((spd or 0) * (1 + allPct + (trait.SpdPct or 0)))
		critRate += (trait.CritRateAdd or 0)
		critDamage += (trait.CritDmgAdd or 0)
		ultDmgBonus += (trait.UltDmgPct or 0)
		energyRegenMult += (trait.EnergyRegenPct or 0)
	end

	critRate = math.min(0.95, critRate or 0)

	local ultMult = def.UltimateMultiplier or 1.0
	local cp = math.floor(
		(hp or 0) * 0.25
		+ (atk or 0) * 2.4
		+ (defStat or 0) * 1.6
		+ (spd or 0) * 1.8
		+ (ultMult + (ultDmgBonus or 0)) * 120
		+ (critRate or 0) * 400
		+ (critDamage or 0) * 120
		+ (activeSet and 320 or 0)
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
		ActiveSetId = setStatus and setStatus.ActiveSetId or nil,
	}
end

function TeamOptimizer.AutoEquipBestGearForHero(
	heroId: string,
	gearInventory: { GearConfig.GearInstance },
	allowSwapFromOthers: boolean
): number
	local changedCount = 0
	local usable: { GearConfig.GearInstance } = {}
	for _, gear in ipairs(gearInventory or {}) do
		if gear and (gear.EquippedHeroId == nil or gear.EquippedHeroId == heroId or allowSwapFromOthers) then
			table.insert(usable, gear)
		end
	end

	local bestSetLoadout: { [GearConfig.GearSlot]: GearConfig.GearInstance }? = nil
	local bestSetScore = -1
	for setId, _ in pairs(GearConfig.Sets or {}) do
		local loadout: { [GearConfig.GearSlot]: GearConfig.GearInstance } = {}
		local complete = true
		local scoreSum = 950
		for _, slot in ipairs(GearConfig.Slots or {}) do
			local bestPiece: GearConfig.GearInstance? = nil
			local pieceScore = -1
			for _, g in ipairs(usable) do
				local tpl = GearConfig.GetTemplate(g.TemplateId)
				if tpl and tpl.Slot == slot and tpl.SetId == setId then
					local sc = GearConfig.GetGearScore(g) or 0
					if sc > pieceScore then
						pieceScore = sc
						bestPiece = g
					end
				end
			end
			if bestPiece then
				loadout[slot] = bestPiece
				scoreSum += (pieceScore or 0)
			else
				complete = false
				break
			end
		end
		if complete and scoreSum > bestSetScore then
			bestSetScore = scoreSum
			bestSetLoadout = loadout
		end
	end

	local bestIndividual: { [GearConfig.GearSlot]: GearConfig.GearInstance } = {}
	local individualScore = 0
	for _, slot in ipairs(GearConfig.Slots or {}) do
		local bestPiece: GearConfig.GearInstance? = nil
		local pieceScore = -1
		for _, g in ipairs(usable) do
			local tpl = GearConfig.GetTemplate(g.TemplateId)
			if tpl and tpl.Slot == slot then
				local sc = GearConfig.GetGearScore(g) or 0
				if sc > pieceScore then
					pieceScore = sc
					bestPiece = g
				end
			end
		end
		if bestPiece then
			bestIndividual[slot] = bestPiece
			individualScore += (pieceScore or 0)
		end
	end

	local chosenBySlot = (bestSetLoadout and bestSetScore >= individualScore) and bestSetLoadout or bestIndividual

	for _, slot in ipairs(GearConfig.Slots or {}) do
		local bestGear = chosenBySlot[slot]
		local currentEquipped: GearConfig.GearInstance? = nil
		for _, g in ipairs(gearInventory or {}) do
			local tpl = GearConfig.GetTemplate(g.TemplateId)
			if g.EquippedHeroId == heroId and tpl and tpl.Slot == slot then
				currentEquipped = g
				break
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
	local heroes = ownedHeroes or {}
	local inventory = gearInventory or {}
	local ranked: { { Id: string, BaseCP: number } } = {}

	for heroId, data in pairs(heroes) do
		local baseStats = TeamOptimizer.CalculateHeroStats(data, {})
		table.insert(ranked, {
			Id = heroId,
			BaseCP = baseStats.CombatPower or 0,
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

	for _, gear in ipairs(inventory) do
		if gear then
			gear.EquippedHeroId = nil
		end
	end

	for _, heroId in ipairs(bestSquad) do
		TeamOptimizer.AutoEquipBestGearForHero(heroId, inventory, false)
	end

	local totalTeamCP = 0
	for _, heroId in ipairs(bestSquad) do
		local heroData = heroes[heroId]
		if heroData then
			totalTeamCP += (TeamOptimizer.CalculateHeroStats(heroData, inventory).CombatPower or 0)
		end
	end

	return bestSquad, totalTeamCP
end

return TeamOptimizer

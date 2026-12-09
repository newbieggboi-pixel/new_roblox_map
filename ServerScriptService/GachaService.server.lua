--!strict
--[[
	ServerScriptService/GachaService.server.lua
	ระบบอัญเชิญฮีโร่ฝั่งเซิร์ฟเวอร์ 100% พร้อมส่ง TitleThai และ Element ให้ Client แสดงคัตซีนกาชาตามระดับความหายาก
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local HeroConfig = require(Modules:WaitForChild("HeroConfig"))

local function getOrCreateRemotes(): Folder
	local remotes = ReplicatedStorage:FindFirstChild("Remotes") :: Folder?
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	if not remotes:FindFirstChild("SummonHero") then
		local rf = Instance.new("RemoteFunction")
		rf.Name = "SummonHero"
		rf.Parent = remotes
	end
	if not remotes:FindFirstChild("NotifyClient") then
		local re = Instance.new("RemoteEvent")
		re.Name = "NotifyClient"
		re.Parent = remotes
	end
	return remotes
end

local Remotes = getOrCreateRemotes()
local SummonHeroFn = Remotes:WaitForChild("SummonHero") :: RemoteFunction
local NotifyClientEvent = Remotes:WaitForChild("NotifyClient") :: RemoteEvent

local COST_SINGLE = 100
local COST_TEN = 900
local SSR_PITY_THRESHOLD = HeroConfig.SSRPityThreshold -- 50 โรล การันตี SSR+
local UR_PITY_THRESHOLD = HeroConfig.URPityThreshold -- 150 โรล การันตี UR (13,500 เพชร เมื่อสุ่ม x10)
local MAX_STARS = HeroConfig.MaxStars -- อัปดาวสูงสุด 6★

local rng = Random.new()

-- เรทสมดุล: UR = 1.50% | SSR = 13.50% | SR = 35.00% | R = 50.00%
local function rollRarity(forceMinSR: boolean, hitSSRPity: boolean, hitURPity: boolean): HeroConfig.RarityType
	if hitURPity then
		return "UR"
	end
	if hitSSRPity then
		return (rng:NextNumber() <= 0.10) and "UR" or "SSR"
	end

	if forceMinSR then
		local roll = rng:NextNumber() * 50.0
		if roll <= 1.5 then
			return "UR"
		elseif roll <= 15.0 then
			return "SSR"
		else
			return "SR"
		end
	end

	local roll = rng:NextNumber() * 100.0
	if roll <= 1.5 then
		return "UR"
	elseif roll <= 15.0 then
		return "SSR"
	elseif roll <= 50.0 then
		return "SR"
	else
		return "R"
	end
end

local function pickRandomHeroId(rarity: HeroConfig.RarityType, bannerType: string): string
	if rarity == "UR" and bannerType == "Limited" and HeroConfig.LimitedURPool and #HeroConfig.LimitedURPool > 0 then
		return HeroConfig.LimitedURPool[rng:NextInteger(1, #HeroConfig.LimitedURPool)]
	end
	local pool = HeroConfig.PoolByRarity[rarity]
	if not pool or #pool == 0 then
		pool = HeroConfig.PoolByRarity.SR
	end
	if not pool or #pool == 0 then
		return "FireDragonFighter"
	end
	return pool[rng:NextInteger(1, #pool)]
end

local function getDataAPI()
	local elapsed = 0
	while not (_G :: any).AnimePixelData and elapsed < 10 do
		task.wait(0.05)
		elapsed += 0.05
	end
	return (_G :: any).AnimePixelData
end

export type SummonResultItem = {
	HeroId: string,
	NameThai: string,
	TitleThai: string,
	Rarity: HeroConfig.RarityType,
	Element: HeroConfig.ElementType,
	IsNew: boolean,
	KeptAsCopy: boolean,
	WasSalvaged: boolean,
	SoulShardsGained: number,
	StarFragmentsGained: number,
}

SummonHeroFn.OnServerInvoke = function(player: Player, pullCount: any, bannerTypeArg: any)
	local DataAPI = getDataAPI()
	if not DataAPI then
		return { Success = false, Message = "ระบบข้อมูลยังไม่พร้อม กรุณาลองใหม่อีกครั้ง" }
	end

	local profile = DataAPI.WaitForProfile(player)
	if not profile then
		return { Success = false, Message = "ไม่พบข้อมูลผู้เล่น" }
	end

	local count = (pullCount == 10) and 10 or 1
	local bannerType = (bannerTypeArg == "Standard") and "Standard" or "Limited"
	local cost = (count == 10) and COST_TEN or COST_SINGLE

	if profile.Gems < cost then
		return {
			Success = false,
			Message = string.format("เพชรไม่เพียงพอ (ต้องการ %d เพชร)", cost),
		}
	end

	profile.Gems -= cost

	local results: { SummonResultItem } = {}
	local gotSRorHigher = false
	local autoSalvage = profile.Settings.AutoSalvageRSR ~= false

	for i = 1, count do
		profile.PityCount += 1
		profile.URPityCount = (profile.URPityCount or 0) + 1
		profile.TotalPulls += 1

		local hitURPity = profile.URPityCount >= UR_PITY_THRESHOLD
		local hitSSRPity = profile.PityCount >= SSR_PITY_THRESHOLD
		local forceSR = (count == 10 and i == 10 and not gotSRorHigher)
		local rarity = rollRarity(forceSR, hitSSRPity, hitURPity)

		if rarity == "UR" then
			profile.URPityCount = 0
			profile.PityCount = 0
			gotSRorHigher = true
		elseif rarity == "SSR" then
			profile.PityCount = 0
			gotSRorHigher = true
		elseif rarity == "SR" then
			gotSRorHigher = true
		end

		local heroId = pickRandomHeroId(rarity, bannerType)
		local heroDef = HeroConfig.GetHero(heroId)
		assert(heroDef ~= nil, "Hero definition missing for " .. heroId)

		local resolvedRarity: HeroConfig.RarityType = heroDef.Rarity
		local rInfo = HeroConfig.RarityInfo[resolvedRarity]
		local existing = profile.OwnedHeroes[heroId]
		local isNew = false
		local keptAsCopy = false
		local wasSalvaged = false
		local soulGained = 0
		local fragGained = 0

		if not existing then
			isNew = true
			local rolledTrait = HeroConfig.RollRandomTrait(rng)
			profile.OwnedHeroes[heroId] = {
				Id = heroId,
				Level = math.min(20, math.max(1, profile.Level)),
				LevelCap = 20,
				Stars = rInfo.BaseStars,
				Copies = 0,
				TraitId = rolledTrait.Id,
			}
		else
			local isMaxStar = existing.Stars >= MAX_STARS
			local shouldAutoSalvage = isMaxStar
				or (autoSalvage and (resolvedRarity == "R" or resolvedRarity == "SR") and (existing.Copies or 0) >= 1)

			if shouldAutoSalvage then
				wasSalvaged = true
				soulGained = rInfo.SalvageSoulShards
				fragGained = rInfo.SalvageStarFragments
				profile.SoulShards = (profile.SoulShards or 0) + soulGained
				profile.StarFragments = (profile.StarFragments or 0) + fragGained
			else
				keptAsCopy = true
				existing.Copies = (existing.Copies or 0) + 1
			end
		end

		table.insert(results, {
			HeroId = heroId,
			NameThai = heroDef.NameThai,
			TitleThai = heroDef.TitleThai,
			Rarity = resolvedRarity,
			Element = heroDef.Element,
			IsNew = isNew,
			KeptAsCopy = keptAsCopy,
			WasSalvaged = wasSalvaged,
			SoulShardsGained = soulGained,
			StarFragmentsGained = fragGained,
		})
	end

	DataAPI.Sync(player)

	for _, item in ipairs(results) do
		if item.Rarity == "UR" or item.Rarity == "SSR" then
			local suffix = item.IsNew and " (ฮีโร่ใหม่!)" or (item.KeptAsCopy and " (ร่างซ้ำ +1 สำหรับอัปดาว!)" or " (ย่อยเป็นเศษดาว)")
			NotifyClientEvent:FireClient(
				player,
				string.format("ยินดีด้วย! อัญเชิญ [%s] %s%s", item.Rarity, item.NameThai, suffix),
				item.Rarity
			)
		end
	end

	return {
		Success = true,
		Results = results,
		RemainingGems = profile.Gems,
		PityCount = profile.PityCount,
		URPityCount = profile.URPityCount,
	}
end

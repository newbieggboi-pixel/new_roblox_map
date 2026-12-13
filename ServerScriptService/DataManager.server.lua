--!strict
--[[
	ServerScriptService/DataManager.server.lua
	ระบบจัดเก็บข้อมูลผู้เล่นด้วย DataStoreService (มี pcall, Retry, Auto-Save และ BindToClose)
	พร้อมสร้างโฟลเดอร์ Remotes (RemoteEvent / RemoteFunction) ใน ReplicatedStorage อัตโนมัติ
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local HeroConfig = require(Modules:WaitForChild("HeroConfig"))
local GearConfig = require(Modules:WaitForChild("GearConfig"))
local TeamOptimizer = require(Modules:WaitForChild("TeamOptimizer"))

local DATASTORE_NAME = "AnimePixelMoonLegends_v5"
local AUTO_SAVE_INTERVAL = 90
local MAX_RETRIES = 3

local playerStore = DataStoreService:GetDataStore(DATASTORE_NAME)

-- ==================== สร้าง Remotes อัตโนมัติ ====================
local function ensureRemotes(): Folder
	local remotes = ReplicatedStorage:FindFirstChild("Remotes") :: Folder?
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end

	local function ensureRemote(className: "RemoteEvent" | "RemoteFunction", name: string)
		if not remotes:FindFirstChild(name) then
			local inst = Instance.new(className)
			inst.Name = name
			inst.Parent = remotes
		end
	end

	ensureRemote("RemoteEvent", "BattleEvent")
	ensureRemote("RemoteEvent", "SyncProfile")
	ensureRemote("RemoteEvent", "BattleCommand")
	ensureRemote("RemoteEvent", "NotifyClient")

	ensureRemote("RemoteFunction", "RequestInitialData")
	ensureRemote("RemoteFunction", "SummonHero")
	ensureRemote("RemoteFunction", "ManageHeroOrGear")

	return remotes
end

local Remotes = ensureRemotes()
local SyncProfileEvent = Remotes:WaitForChild("SyncProfile") :: RemoteEvent
local NotifyClientEvent = Remotes:WaitForChild("NotifyClient") :: RemoteEvent
local RequestInitialDataFn = Remotes:WaitForChild("RequestInitialData") :: RemoteFunction

export type PlayerProfile = {
	Gems: number,
	Gold: number,
	Level: number,
	Exp: number,
	PityCount: number, -- การันตี SSR ครบ 50 ครั้ง
	URPityCount: number, -- การันตี UR ครบ 150 ครั้ง
	TotalPulls: number,
	HighestWave: number,
	CampaignStage: number,
	LastActiveTime: number, -- Unix timestamp for Offline AFK rewards
	TraitTokens: number, -- หินสุ่มนิสัย
	SoulShards: number, -- เศษวิญญาณ
	StarFragments: number, -- เศษดาว
	ElementalStones: { [HeroConfig.ElementType]: number }, -- หินธาตุ 5 ธาตุ
	OwnedHeroes: { [string]: TeamOptimizer.OwnedHeroData },
	GearInventory: { GearConfig.GearInstance },
	EquippedSquad: { string },
	Settings: {
		Speed: number,
		AutoBattle: boolean,
		AutoSalvageRSR: boolean, -- ย่อยตัวซ้ำ R/SR อัตโนมัติ
	},
}

local function createDefaultProfile(): PlayerProfile
	local starterGear: { GearConfig.GearInstance } = {
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "wpn_vanguard_iron",
			Level = 0,
			LimitBroken = false,
			EquippedHeroId = "Tanjiri",
		},
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "arm_vanguard_iron",
			Level = 0,
			LimitBroken = false,
			EquippedHeroId = "Tanjiri",
		},
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "rel_vanguard_iron",
			Level = 0,
			LimitBroken = false,
			EquippedHeroId = "Tanjiri",
		},
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "wpn_arcane_mystic",
			Level = 0,
			LimitBroken = false,
			EquippedHeroId = "Cido",
		},
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "arm_arcane_mystic",
			Level = 0,
			LimitBroken = false,
			EquippedHeroId = "Goni",
		},
	}

	return {
		Gems = 900, -- เพชรเริ่มต้น 900 เพชร (พอสุ่ม 10x ได้ 1 รอบ)
		Gold = 1500,
		Level = 1,
		Exp = 0,
		PityCount = 0,
		URPityCount = 0,
		TotalPulls = 0,
		HighestWave = 1,
		CampaignStage = 1,
		LastActiveTime = os.time(),
		TraitTokens = 5,
		SoulShards = 20,
		StarFragments = 20,
		ElementalStones = {
			Fire = 4,
			Water = 4,
			Wind = 4,
			Light = 4,
			Dark = 4,
		},
		-- ทีมเริ่มต้นระดับ R/SR ล้วน เริ่มที่ Lv.1 ทุกตัว (ไม่แจก SSR/UR ตั้งแต่เริ่มเกม)
		OwnedHeroes = {
			Tanjiri = { Id = "Tanjiri", Level = 1, LevelCap = 20, Stars = 1, Copies = 0, TraitId = "tough" },
			Ayanokoju = { Id = "Ayanokoju", Level = 1, LevelCap = 20, Stars = 1, Copies = 0, TraitId = "swift" },
			Goni = { Id = "Goni", Level = 1, LevelCap = 20, Stars = 1, Copies = 0, TraitId = "strong" },
			Cido = { Id = "Cido", Level = 1, LevelCap = 20, Stars = 1, Copies = 0, TraitId = "precise" },
		},
		GearInventory = starterGear,
		EquippedSquad = {
			"Tanjiri",
			"Ayanokoju",
			"Goni",
			"Cido",
		},
		Settings = {
			Speed = 1,
			AutoBattle = true,
			AutoSalvageRSR = true,
		},
	}
end

local function normalizeLevelCap(cap: any): number
	local n = tonumber(cap) or 20
	if n >= 100 then
		return 100
	elseif n >= 80 then
		return 80
	elseif n >= 50 then
		return 50
	end
	return 20
end

local function reconcileProfile(loaded: any): PlayerProfile
	local defaults = createDefaultProfile()
	if type(loaded) ~= "table" then
		return defaults
	end

	defaults.Gems = tonumber(loaded.Gems) or defaults.Gems
	defaults.Gold = tonumber(loaded.Gold) or defaults.Gold
	defaults.Level = math.max(1, tonumber(loaded.Level) or defaults.Level)
	defaults.Exp = math.max(0, tonumber(loaded.Exp) or defaults.Exp)
	defaults.PityCount = math.max(0, tonumber(loaded.PityCount) or 0)
	defaults.URPityCount = math.max(0, tonumber(loaded.URPityCount) or 0)
	defaults.TotalPulls = math.max(0, tonumber(loaded.TotalPulls) or 0)
	defaults.HighestWave = math.max(1, tonumber(loaded.HighestWave) or 1)
	defaults.CampaignStage = math.max(1, tonumber(loaded.CampaignStage) or 1)
	defaults.LastActiveTime = tonumber(loaded.LastActiveTime) or os.time()
	defaults.TraitTokens = math.max(0, tonumber(loaded.TraitTokens) or defaults.TraitTokens)
	defaults.SoulShards = math.max(0, tonumber(loaded.SoulShards) or defaults.SoulShards)
	defaults.StarFragments = math.max(0, tonumber(loaded.StarFragments) or defaults.StarFragments)

	if type(loaded.ElementalStones) == "table" then
		for _, elem in ipairs({ "Fire", "Water", "Wind", "Light", "Dark" }) do
			defaults.ElementalStones[elem] = math.max(0, tonumber(loaded.ElementalStones[elem]) or 0)
		end
	end

	if type(loaded.OwnedHeroes) == "table" and next(loaded.OwnedHeroes) ~= nil then
		local validHeroes: { [string]: TeamOptimizer.OwnedHeroData } = {}
		for heroId, hData in pairs(loaded.OwnedHeroes) do
			if type(heroId) == "string" and type(hData) == "table" then
				local resolvedId = HeroConfig.ResolveHeroId(heroId)
				if HeroConfig.GetHero(resolvedId) then
					local cap = normalizeLevelCap(hData.LevelCap)
					local validTrait = (type(hData.TraitId) == "string" and HeroConfig.Traits[hData.TraitId]) and hData.TraitId or "strong"
					local lv = math.clamp(tonumber(hData.Level) or 1, 1, cap)
					local stars = math.clamp(tonumber(hData.Stars) or 1, 1, HeroConfig.MaxStars)
					local copies = math.max(0, tonumber(hData.Copies) or 0)
					local existing = validHeroes[resolvedId]
					if existing then
						existing.Level = math.max(existing.Level, lv)
						existing.LevelCap = math.max(existing.LevelCap, cap)
						existing.Stars = math.max(existing.Stars, stars)
						existing.Copies += copies + 1
					else
						validHeroes[resolvedId] = {
							Id = resolvedId,
							Level = lv,
							LevelCap = cap,
							Stars = stars,
							Copies = copies,
							TraitId = validTrait,
						}
					end
				end
			end
		end
		if next(validHeroes) ~= nil then
			defaults.OwnedHeroes = validHeroes
		end
	end

	if type(loaded.GearInventory) == "table" then
		local validGear: { GearConfig.GearInstance } = {}
		local usedSlotsByHero: { [string]: { [string]: boolean } } = {}
		for _, g in ipairs(loaded.GearInventory) do
			if type(g) == "table" and type(g.TemplateId) == "string" then
				local mappedId = GearConfig.LegacyTemplateMap[g.TemplateId] or g.TemplateId
				local tpl = GearConfig.GetTemplate(mappedId)
				if tpl then
					local lv = math.clamp(math.floor(tonumber(g.Level) or 0), 0, GearConfig.MaxGearLevel)
					local limitBroken = (g.LimitBroken == true) or (lv > GearConfig.LimitBreakLevel)
					local resolvedHeroId = (type(g.EquippedHeroId) == "string") and HeroConfig.ResolveHeroId(g.EquippedHeroId) or nil
					local equippedHeroId: string? = (resolvedHeroId and defaults.OwnedHeroes[resolvedHeroId]) and resolvedHeroId or nil
					if equippedHeroId then
						local heroSlots = usedSlotsByHero[equippedHeroId]
						if not heroSlots then
							heroSlots = {}
							usedSlotsByHero[equippedHeroId] = heroSlots
						end
						if heroSlots[tpl.Slot] then
							equippedHeroId = nil
						else
							heroSlots[tpl.Slot] = true
						end
					end
					table.insert(validGear, {
						Uid = type(g.Uid) == "string" and g.Uid or HttpService:GenerateGUID(false),
						TemplateId = mappedId,
						Level = lv,
						LimitBroken = limitBroken,
						EquippedHeroId = equippedHeroId,
					})
				end
			end
		end
		defaults.GearInventory = validGear
	end

	if type(loaded.EquippedSquad) == "table" then
		local validSquad: { string } = {}
		local seen: { [string]: boolean } = {}
		for _, heroId in ipairs(loaded.EquippedSquad) do
			if type(heroId) == "string" and #validSquad < 4 then
				local resolvedId = HeroConfig.ResolveHeroId(heroId)
				if defaults.OwnedHeroes[resolvedId] and not seen[resolvedId] then
					seen[resolvedId] = true
					table.insert(validSquad, resolvedId)
				end
			end
		end
		if #validSquad > 0 then
			defaults.EquippedSquad = validSquad
		end
	end

	if type(loaded.Settings) == "table" then
		local spd = tonumber(loaded.Settings.Speed) or 1
		defaults.Settings.Speed = (spd == 2 or spd == 3) and spd or 1
		defaults.Settings.AutoBattle = loaded.Settings.AutoBattle ~= false
		defaults.Settings.AutoSalvageRSR = loaded.Settings.AutoSalvageRSR ~= false
	end

	return defaults
end

local Profiles: { [number]: PlayerProfile } = {}
local LoadedFlags: { [number]: boolean } = {}

local function getStoreKey(userId: number): string
	return "Player_" .. tostring(userId)
end

local function loadPlayerProfile(player: Player): PlayerProfile
	local key = getStoreKey(player.UserId)
	local loadedData: any = nil

	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(function()
			return playerStore:GetAsync(key)
		end)
		if ok then
			loadedData = result
			break
		else
			warn(string.format("[DataManager] โหลดข้อมูลไม่สำเร็จ (ครั้งที่ %d) สำหรับ %s: %s", attempt, player.Name, tostring(result)))
			task.wait(attempt * 0.5)
		end
	end

	local profile = reconcileProfile(loadedData)
	Profiles[player.UserId] = profile
	LoadedFlags[player.UserId] = true
	return profile
end

local function savePlayerProfile(player: Player): boolean
	if not LoadedFlags[player.UserId] then
		return false
	end
	local profile = Profiles[player.UserId]
	if not profile then
		return false
	end

	profile.LastActiveTime = os.time()
	local key = getStoreKey(player.UserId)
	for attempt = 1, MAX_RETRIES do
		local ok, err = pcall(function()
			playerStore:SetAsync(key, profile)
		end)
		if ok then
			return true
		else
			warn(string.format("[DataManager] บันทึกข้อมูลไม่สำเร็จ (ครั้งที่ %d) สำหรับ %s: %s", attempt, player.Name, tostring(err)))
			task.wait(attempt * 0.5)
		end
	end
	return false
end

local function syncToClient(player: Player)
	local profile = Profiles[player.UserId]
	if profile then
		SyncProfileEvent:FireClient(player, profile)
	end
end

local function getExpNeeded(level: number): number
	return math.floor(100 * (level ^ 1.35))
end

local function addExpAndCheckLevelUp(profile: PlayerProfile, amount: number): boolean
	profile.Exp += amount
	local leveledUp = false
	while profile.Exp >= getExpNeeded(profile.Level) do
		profile.Exp -= getExpNeeded(profile.Level)
		profile.Level += 1
		profile.Gems += 50
		for _, heroData in pairs(profile.OwnedHeroes) do
			-- เคารพเพดานปลดลิมิตเลเวลของฮีโร่แต่ละตัว (20 / 50 / 80 / 100)
			heroData.Level = math.min(heroData.LevelCap or 20, math.max(heroData.Level, profile.Level))
		end
		leveledUp = true
	end
	return leveledUp
end

local ServerDataAPI = {}

function ServerDataAPI.GetProfile(player: Player): PlayerProfile?
	return Profiles[player.UserId]
end

function ServerDataAPI.WaitForProfile(player: Player): PlayerProfile?
	local elapsed = 0
	while not LoadedFlags[player.UserId] and player.Parent == Players and elapsed < 15 do
		task.wait(0.1)
		elapsed += 0.1
	end
	return Profiles[player.UserId]
end

function ServerDataAPI.Sync(player: Player)
	syncToClient(player)
end

function ServerDataAPI.AddRewards(player: Player, gold: number, gems: number, exp: number): boolean
	local profile = Profiles[player.UserId]
	if not profile then
		return false
	end
	profile.Gold += math.max(0, math.floor(gold))
	profile.Gems += math.max(0, math.floor(gems))
	local leveledUp = addExpAndCheckLevelUp(profile, math.max(0, math.floor(exp)))
	syncToClient(player)
	return leveledUp
end

function ServerDataAPI.AddProgressionDrops(player: Player, element: HeroConfig.ElementType?, stonesAmount: number, traitTokensAmount: number)
	local profile = Profiles[player.UserId]
	if not profile then
		return
	end
	if element and stonesAmount > 0 then
		profile.ElementalStones[element] = (profile.ElementalStones[element] or 0) + math.floor(stonesAmount)
	end
	if traitTokensAmount > 0 then
		profile.TraitTokens += math.floor(traitTokensAmount)
	end
	syncToClient(player)
end

function ServerDataAPI.AddGearDrop(player: Player, templateId: string): GearConfig.GearInstance?
	local profile = Profiles[player.UserId]
	if not profile or not GearConfig.GetTemplate(templateId) then
		return nil
	end
	local item: GearConfig.GearInstance = {
		Uid = HttpService:GenerateGUID(false),
		TemplateId = templateId,
		Level = 0,
		LimitBroken = false,
		EquippedHeroId = nil,
	}
	table.insert(profile.GearInventory, item)
	syncToClient(player)
	return item
end

function ServerDataAPI.Save(player: Player): boolean
	return savePlayerProfile(player)
end

(_G :: any).AnimePixelData = ServerDataAPI

Players.PlayerAdded:Connect(function(player: Player)
	local profile = loadPlayerProfile(player)
	-- Offline AFK Rewards (60s minimum, up to 12 hours max)
	local now = os.time()
	local elapsed = math.clamp(now - (profile.LastActiveTime or now), 0, 43200)
	if elapsed >= 60 then
		local mins = math.floor(elapsed / 60)
		local waveScale = math.max(1, profile.HighestWave or 1)
		local afkGold = math.floor(mins * (18 + waveScale * 6))
		local afkExp = math.floor(mins * (8 + waveScale * 3))
		profile.Gold += afkGold
		addExpAndCheckLevelUp(profile, afkExp)
		profile.LastActiveTime = now
		task.delay(1.8, function()
			if player.Parent == Players then
				NotifyClientEvent:FireClient(
					player,
					string.format("Offline AFK Rewards (%dm): +%d Coins · +%d EXP", mins, afkGold, afkExp),
					"Info"
				)
			end
		end)
	else
		profile.LastActiveTime = now
	end
	SyncProfileEvent:FireClient(player, profile)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	savePlayerProfile(player)
	Profiles[player.UserId] = nil
	LoadedFlags[player.UserId] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayerProfile(player)
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTO_SAVE_INTERVAL)
		for _, player in ipairs(Players:GetPlayers()) do
			savePlayerProfile(player)
		end
	end
end)

for _, player in ipairs(Players:GetPlayers()) do
	if not LoadedFlags[player.UserId] then
		task.spawn(function()
			local profile = loadPlayerProfile(player)
			SyncProfileEvent:FireClient(player, profile)
		end)
	end
end

RequestInitialDataFn.OnServerInvoke = function(player: Player)
	return ServerDataAPI.WaitForProfile(player)
end

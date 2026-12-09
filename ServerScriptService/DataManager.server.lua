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
			TemplateId = "wpn_rune_sabre",
			Level = 1,
			EquippedHeroId = "FireDragonFighter",
		},
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "arm_night_cloak",
			Level = 1,
			EquippedHeroId = "GoldenWarrior",
		},
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "acc_silver_ring",
			Level = 1,
			EquippedHeroId = "BlackSwordsman",
		},
		{
			Uid = HttpService:GenerateGUID(false),
			TemplateId = "rel_lantern_shard",
			Level = 1,
			EquippedHeroId = "GreenSparkHero",
		},
	}

	return {
		Gems = 3600, -- แจกเพชรเริ่มต้น 3,600 เพชร (สุ่ม 10x ได้ 4 รอบทันที)
		Gold = 4500,
		Level = 1,
		Exp = 0,
		PityCount = 0,
		URPityCount = 0,
		TotalPulls = 0,
		HighestWave = 1,
		CampaignStage = 1,
		TraitTokens = 12,
		SoulShards = 60,
		StarFragments = 80,
		ElementalStones = {
			Fire = 12,
			Water = 12,
			Wind = 10,
			Light = 8,
			Dark = 8,
		},
		OwnedHeroes = {
			FireDragonFighter = { Id = "FireDragonFighter", Level = 18, LevelCap = 20, Stars = 1, Copies = 1, TraitId = "precise" },
			GoldenWarrior = { Id = "GoldenWarrior", Level = 16, LevelCap = 20, Stars = 1, Copies = 0, TraitId = "strong" },
			BlackSwordsman = { Id = "BlackSwordsman", Level = 15, LevelCap = 20, Stars = 1, Copies = 1, TraitId = "swift" },
			GreenSparkHero = { Id = "GreenSparkHero", Level = 14, LevelCap = 20, Stars = 1, Copies = 1, TraitId = "tough" },
		},
		GearInventory = starterGear,
		EquippedSquad = {
			"FireDragonFighter",
			"GoldenWarrior",
			"BlackSwordsman",
			"GreenSparkHero",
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
	if n >= 80 then
		return 80
	elseif n >= 60 then
		return 60
	elseif n >= 40 then
		return 40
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
			if HeroConfig.GetHero(heroId) and type(hData) == "table" then
				local cap = normalizeLevelCap(hData.LevelCap)
				local validTrait = (type(hData.TraitId) == "string" and HeroConfig.Traits[hData.TraitId]) and hData.TraitId or "strong"
				validHeroes[heroId] = {
					Id = heroId,
					Level = math.clamp(tonumber(hData.Level) or 1, 1, cap),
					LevelCap = cap,
					Stars = math.clamp(tonumber(hData.Stars) or 1, 1, HeroConfig.MaxStars),
					Copies = math.max(0, tonumber(hData.Copies) or 0),
					TraitId = validTrait,
				}
			end
		end
		if next(validHeroes) ~= nil then
			defaults.OwnedHeroes = validHeroes
		end
	end

	if type(loaded.GearInventory) == "table" then
		local validGear: { GearConfig.GearInstance } = {}
		for _, g in ipairs(loaded.GearInventory) do
			if type(g) == "table" and type(g.TemplateId) == "string" and GearConfig.GetTemplate(g.TemplateId) then
				table.insert(validGear, {
					Uid = type(g.Uid) == "string" and g.Uid or HttpService:GenerateGUID(false),
					TemplateId = g.TemplateId,
					Level = math.clamp(tonumber(g.Level) or 1, 1, GearConfig.MaxGearLevel),
					EquippedHeroId = (type(g.EquippedHeroId) == "string" and defaults.OwnedHeroes[g.EquippedHeroId]) and g.EquippedHeroId or nil,
				})
			end
		end
		defaults.GearInventory = validGear
	end

	if type(loaded.EquippedSquad) == "table" then
		local validSquad: { string } = {}
		for _, heroId in ipairs(loaded.EquippedSquad) do
			if type(heroId) == "string" and defaults.OwnedHeroes[heroId] and #validSquad < 4 then
				table.insert(validSquad, heroId)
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
			-- เคารพเพดานปลดลิมิตเลเวลของฮีโร่แต่ละตัว (20 / 40 / 60 / 80)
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
		Level = 1,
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

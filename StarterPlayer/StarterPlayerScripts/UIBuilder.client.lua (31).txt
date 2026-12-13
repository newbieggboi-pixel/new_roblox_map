--!strict
-- StarterPlayer/StarterPlayerScripts/UIBuilder.client.lua
-- Custom Sprite-Based Tactical Bento-Grid Floating HUD (100% English Localization)

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local SpriteConfig = require(Modules:WaitForChild("SpriteConfig"))
local SpriteAnimator = require(Modules:WaitForChild("SpriteAnimator"))
local HeroConfig = require(Modules:WaitForChild("HeroConfig"))
local BossConfig = require(Modules:WaitForChild("BossConfig"))
local GearConfig = require(Modules:WaitForChild("GearConfig"))
local TeamOptimizer = require(Modules:WaitForChild("TeamOptimizer"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SyncProfileEvent = Remotes:WaitForChild("SyncProfile") :: RemoteEvent
local BattleEvent = Remotes:WaitForChild("BattleEvent") :: RemoteEvent
local BattleCommand = Remotes:WaitForChild("BattleCommand") :: RemoteEvent
local NotifyClient = Remotes:WaitForChild("NotifyClient") :: RemoteEvent
local RequestInitialDataFn = Remotes:WaitForChild("RequestInitialData") :: RemoteFunction
local SummonHeroFn = Remotes:WaitForChild("SummonHero") :: RemoteFunction
local ManageHeroOrGearFn = Remotes:WaitForChild("ManageHeroOrGear") :: RemoteFunction

if UserInputService.TouchEnabled then
	UserInputService.ModalEnabled = true
end
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)

local MainUISheet = "rbxassetid://108310141975809"
local SummonModeSheet = "rbxassetid://114349523766425"
local BattleQuestSheet = "rbxassetid://98528018075623"
local HeroSheet = "rbxassetid://75482847292782"
local GearItemSheet = GearConfig.ItemSheetId or "rbxassetid://124664729841069"
local UIKitAtlas = "rbxassetid://138819673915853"
local VFX_SHEET_ID = "rbxassetid://110112201424295"
local UNIT_BG_ID = (SpriteConfig and SpriteConfig.Background) or "rbxassetid://102474304732796"
local UNIT_UI_KIT_ID = "rbxassetid://71827530076152"
local NEW_HERO_SHEET_ID = "rbxassetid://116947461263300"
local CURRENCY_BARS_SHEET_ID = "rbxassetid://86498633486345" -- Confirmed Image ID: Gem (left) & Gold (right) currency bars
local GEAR_SHEET_2_ID = "rbxassetid://113969692789970" -- Confirmed Image ID: RPG weapons/armor/accessories sheet 2
local GEAR_SHEET_1_ID = "rbxassetid://104726590515612" -- Confirmed Image ID: Fantasy gear sheet 1
local RARITY_FRAMES_SHEET_ID = "rbxassetid://104891787361690" -- Confirmed Image ID: 4-color square rarity frames sheet
local SIDE_BARS_SHEET_ID = "rbxassetid://99904253129859" -- Blue/red side bar asset
local PROFILE_BAR_SHEET_ID = "rbxassetid://113315725750779" -- Profile frame asset
local MAGIC_CIRCLE_SHEET_ID = "rbxassetid://79896817137602" -- 3-layer Arcane Magic Circle sheet
local SUMMON_ASSETS = {
	SUMMON_CARD_FRAMES_ID = "rbxassetid://100404126983887", -- Confirmed Image ID: 4-rarity card frames (Blue R, Purple SR, Gold SSR, Rainbow UR)
	SUMMON_SPRITE_ATLAS_ID = "rbxassetid://88021660492443", -- Confirmed Image ID: 4x5 character/skill fallback atlas
	SQUAD_CARD_FRAME_ID = "rbxassetid://78476699205300", -- Confirmed Image ID: Squad card frame
	HP_BARS_SHEET_ID = "rbxassetid://89726692021090", -- Confirmed Image ID: HP bars sheet
	ATLAS_FALLBACK_ROW_BY_RARITY = { UR = 0, SR = 1, SSR = 2, R = 3 },
}

-- All uploaded Roblox sheets >1024px are auto-downscaled by Roblox so max(W, H) = 1024.
-- Coordinates below are exact 1024px-downscaled pixel rects so no sprite ever clips off-texture:
--   CURRENCY_BARS_SHEET_ID (2172x724 -> 1024x341)
--   SIDE_BARS_SHEET_ID     (2103x748 -> 1024x364)
--   RARITY_FRAMES_SHEET_ID (1536x1024 -> 1024x683)
--   MAGIC_CIRCLE_SHEET_ID  (2496x1664 -> 1024x683)
--   GEAR_SHEET_1_ID        (1536x1024 -> 1024x683, 10x5 grid, cell 102x136)
--   GEAR_SHEET_2_ID        (1536x1024 -> 1024x683, row0 6x170, rows1-3 5x204, h 170)
local ASSET_RECTS = {
	Currency = {
		Gems = { Offset = Vector2.new(9, 99), Size = Vector2.new(486, 141) },
		Gold = { Offset = Vector2.new(528, 99), Size = Vector2.new(486, 141) },
	},
	Side = {
		Blue = { Offset = Vector2.new(19, 19), Size = Vector2.new(984, 151) },
		Red = { Offset = Vector2.new(19, 190), Size = Vector2.new(984, 151) },
	},
	Rarity = {
		UR = { Offset = Vector2.new(120, 7), Size = Vector2.new(380, 333) },
		SSR = { Offset = Vector2.new(520, 7), Size = Vector2.new(380, 333) },
		SR = { Offset = Vector2.new(120, 343), Size = Vector2.new(380, 333) },
		R = { Offset = Vector2.new(520, 343), Size = Vector2.new(380, 333) },
	},
	SummonCardFrames = {
		R = { Offset = Vector2.new(4, 0), Size = Vector2.new(248, 682) },
		SR = { Offset = Vector2.new(260, 0), Size = Vector2.new(248, 682) },
		SSR = { Offset = Vector2.new(516, 0), Size = Vector2.new(248, 682) },
		UR = { Offset = Vector2.new(772, 0), Size = Vector2.new(248, 682) },
	},
	MagicCircle = {
		OuterRunes = { Offset = Vector2.new(0, 0), Size = Vector2.new(500, 500) },
		SacredStar = { Offset = Vector2.new(546, 12), Size = Vector2.new(472, 468) },
		CoreEmblem = { Offset = Vector2.new(439, 412), Size = Vector2.new(263, 267) },
	},
	GearTemplates = {
		wpn_vanguard_iron = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(0, 0), Size = Vector2.new(102, 136) },
		arm_vanguard_iron = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(0, 136), Size = Vector2.new(102, 136) },
		rel_vanguard_iron = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(0, 546), Size = Vector2.new(102, 136) },
		wpn_arcane_mystic = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(410, 273), Size = Vector2.new(102, 136) },
		arm_arcane_mystic = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(307, 409), Size = Vector2.new(102, 136) },
		rel_arcane_mystic = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(410, 546), Size = Vector2.new(102, 136) },
		wpn_sunfire_paladin = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(614, 0), Size = Vector2.new(102, 136) },
		arm_sunfire_paladin = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(614, 136), Size = Vector2.new(102, 136) },
		rel_sunfire_paladin = { Sheet = GEAR_SHEET_1_ID, Offset = Vector2.new(717, 546), Size = Vector2.new(102, 136) },
		wpn_shadow_monarch = { Sheet = GEAR_SHEET_2_ID, Offset = Vector2.new(171, 0), Size = Vector2.new(170, 170) },
		arm_shadow_monarch = { Sheet = GEAR_SHEET_2_ID, Offset = Vector2.new(410, 171), Size = Vector2.new(204, 170) },
		rel_shadow_monarch = { Sheet = GEAR_SHEET_2_ID, Offset = Vector2.new(819, 341), Size = Vector2.new(204, 170) },
		wpn_celestial_archangel = { Sheet = GEAR_SHEET_2_ID, Offset = Vector2.new(683, 0), Size = Vector2.new(170, 170) },
		arm_celestial_archangel = { Sheet = GEAR_SHEET_2_ID, Offset = Vector2.new(0, 171), Size = Vector2.new(204, 170) },
		rel_celestial_archangel = { Sheet = GEAR_SHEET_2_ID, Offset = Vector2.new(205, 512), Size = Vector2.new(204, 170) },
	},
	GearSlotFallbackY = { Weapon = 0, Armor = 136, Relic = 546 },
}

local HERO_PORTRAIT_ROWS: { [string]: number } = {
	Rimuru = 0,
	Gohan = 1,
	Ichigo = 2,
	SungJinWoo = 3,
	Shizue = 0,
	Kenpachi = 1,
}

local function isNumericAssetId(id: string?): boolean
	if type(id) ~= "string" then return false end
	return string.match(id, "^rbxassetid://%d+$") ~= nil
end

local function applyHeroPortrait(img: ImageLabel, heroId: string, col: number?, fallbackRarity: string?)
	img.Visible = true
	img.ImageTransparency = 0
	img.ImageColor3 = Color3.fromRGB(255, 255, 255)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Default

	local rawId = tostring(heroId or "Rimuru")
	local resolvedId = rawId
	if HeroConfig and type(HeroConfig.ResolveHeroId) == "function" then
		local okRes, mapped = pcall(HeroConfig.ResolveHeroId, rawId)
		if okRes and type(mapped) == "string" and mapped ~= "" then
			resolvedId = mapped
		end
	end

	local resolvedDef: any = nil
	if HeroConfig and type(HeroConfig.GetHero) == "function" then
		local okDef, foundDef = pcall(HeroConfig.GetHero, resolvedId)
		if okDef and foundDef then
			resolvedDef = foundDef
		end
	end
	local spriteKey = (resolvedDef and resolvedDef.SpriteKey) or resolvedId

	local frameCol = col or (SpriteConfig and type(SpriteConfig.Columns) == "table" and SpriteConfig.Columns.IDLE) or 0
	local actionByCol = (frameCol == 1 and "Attack")
		or (frameCol == 2 and "Charge")
		or (frameCol == 3 and "Skill")
		or (frameCol == 4 and "Dash")
		or "Idle"

	local ok = false
	if SpriteAnimator
		and type(SpriteAnimator.ApplyAction) == "function"
		and SpriteConfig
		and SpriteConfig.Characters
		and SpriteConfig.Characters[spriteKey]
	then
		ok = pcall(function()
			SpriteAnimator.ApplyAction(img, spriteKey, actionByCol, SpriteConfig.SheetWidth, SpriteConfig.SheetHeight, "right")
		end)
	end
	if not ok and SpriteConfig and type(SpriteConfig.ApplyHeroFrame) == "function" then
		ok = pcall(function()
			SpriteConfig.ApplyHeroFrame(img, spriteKey, frameCol, "right")
		end)
	end

	local rectSize = img.ImageRectSize
	local hasValidRect = (math.abs(rectSize.X) > 0 or math.abs(rectSize.Y) > 0)
	if not ok or img.Image == "" or not isNumericAssetId(img.Image) or not hasValidRect then
		local def: any = nil
		if HeroConfig and type(HeroConfig.GetHero) == "function" then
			local okDef, foundDef = pcall(HeroConfig.GetHero, resolvedId)
			if okDef and foundDef then
				def = foundDef
			else
				local okRaw, rawDef = pcall(HeroConfig.GetHero, rawId)
				if okRaw and rawDef then
					def = rawDef
				end
			end
		end
		if not def and type(HeroConfig) == "table" then
			def = HeroConfig[resolvedId] or HeroConfig[rawId]
		end

		local directIcon = def and (def.Icon or def.Image or def.Portrait or def.SpriteId or def.IconId)
		if isNumericAssetId(directIcon) then
			img.Image = directIcon
			img.ImageRectOffset = Vector2.new(0, 0)
			img.ImageRectSize = Vector2.new(0, 0)
		else
			local rKey = fallbackRarity or (def and def.Rarity) or "R"
			local atlasRow = SUMMON_ASSETS.ATLAS_FALLBACK_ROW_BY_RARITY[rKey]
			if atlasRow ~= nil then
				local cw = math.floor(1024 / 5)
				local ch = math.floor(680 / 4)
				img.Image = SUMMON_ASSETS.SUMMON_SPRITE_ATLAS_ID
				img.ImageRectOffset = Vector2.new(0, atlasRow * ch)
				img.ImageRectSize = Vector2.new(cw, ch)
			else
				local fallbackSheet = (def and isNumericAssetId(def.MasterSheetId) and def.MasterSheetId)
					or (SpriteConfig and isNumericAssetId(SpriteConfig.MasterSheetId) and SpriteConfig.MasterSheetId)
					or NEW_HERO_SHEET_ID
				if not isNumericAssetId(fallbackSheet) then
					fallbackSheet = HeroSheet
				end
				local rawRow = (def and def.SpriteRow) or HERO_PORTRAIT_ROWS[resolvedId] or HERO_PORTRAIT_ROWS[rawId] or 0
				local r = math.floor(math.max(0, rawRow)) % 4
				local cw = math.floor(1024 / 5)
				local ch = math.floor(683 / 4)
				img.Image = fallbackSheet
				img.ImageRectOffset = Vector2.new(0, r * ch)
				img.ImageRectSize = Vector2.new(cw, ch)
			end
		end
	end

	img.Visible = true
	img.ImageTransparency = 0
	img.ImageColor3 = Color3.fromRGB(255, 255, 255)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Default
end

local function applyHeroFacePortrait(img: ImageLabel, heroId: string)
	local multiCfg = SpriteConfig and SpriteConfig.GetMultiSheetConfig and SpriteConfig.GetMultiSheetConfig(heroId) or nil
	if multiCfg and SpriteAnimator and type(SpriteAnimator.ApplyAction) == "function" then
		-- Use dedicated Base Row 2 UI Face Portrait for multi-sheet characters (e.g. Sasuke / Sazuke)
		pcall(function()
			SpriteAnimator.ApplyAction(img, heroId, "Face", nil, nil, "right", 0)
		end)
		img.Visible = true
		img.ImageTransparency = 0
		img.ImageColor3 = Color3.fromRGB(255, 255, 255)
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.ScaleType = Enum.ScaleType.Fit
		img.ResampleMode = Enum.ResamplerMode.Default
		return
	end
	local idleCol = (SpriteConfig and type(SpriteConfig.Columns) == "table" and SpriteConfig.Columns.IDLE) or 0
	applyHeroPortrait(img, heroId, idleCol)
end

local function applySprite(img: ImageLabel | ImageButton, sheet: string, offset: Vector2, size: Vector2)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.Image = sheet
	img.ImageRectOffset = offset
	img.ImageRectSize = size
	img.ScaleType = Enum.ScaleType.Fit
	img.ResampleMode = Enum.ResamplerMode.Default
end

local function applyCurrencyBarSprite(img: ImageLabel, kind: string)
	local rect = ASSET_RECTS.Currency[kind] or ASSET_RECTS.Currency.Gems
	applySprite(img, CURRENCY_BARS_SHEET_ID, rect.Offset, rect.Size)
end

local function applySideBarSprite(img: ImageLabel, variant: string)
	local rect = ASSET_RECTS.Side[variant] or ASSET_RECTS.Side.Blue
	applySprite(img, SIDE_BARS_SHEET_ID, rect.Offset, rect.Size)
end

local function applyRarityFrameSprite(img: ImageLabel | ImageButton, rarity: string?)
	local rect = (rarity and ASSET_RECTS.Rarity[rarity]) or ASSET_RECTS.Rarity.R
	applySprite(img, RARITY_FRAMES_SHEET_ID, rect.Offset, rect.Size)
end

local function applySummonCardFrameSprite(img: ImageLabel | ImageButton, rarity: string?)
	local rect = (rarity and ASSET_RECTS.SummonCardFrames[rarity]) or ASSET_RECTS.SummonCardFrames.R
	applySprite(img, SUMMON_ASSETS.SUMMON_CARD_FRAMES_ID, rect.Offset, rect.Size)
end

local function applyMagicCircleSprite(img: ImageLabel, partKey: string)
	local rect = ASSET_RECTS.MagicCircle[partKey] or ASSET_RECTS.MagicCircle.OuterRunes
	applySprite(img, MAGIC_CIRCLE_SHEET_ID, rect.Offset, rect.Size)
end

local function applyGearItemSprite(img: ImageLabel, tpl: any)
	if not tpl then return end
	img.Visible = true
	img.ImageTransparency = 0
	img.ImageColor3 = Color3.fromRGB(255, 255, 255)
	local tplId = tpl.TemplateId or tpl.Id
	local mapped = tplId and ASSET_RECTS.GearTemplates[tplId]
	if mapped then
		applySprite(img, mapped.Sheet, mapped.Offset, mapped.Size)
		return
	end
	local y = ASSET_RECTS.GearSlotFallbackY[tpl.Slot or "Weapon"] or 0
	applySprite(img, GEAR_SHEET_1_ID, Vector2.new(0, y), Vector2.new(102, 136))
end

local FONTS = {
	Body = Enum.Font.BuilderSansBold,
	Heading = Enum.Font.BuilderSansBold,
	EpicSerif = Enum.Font.Antique,
	Arcade = Enum.Font.FredokaOne,
}

local function applyEpicSerifStyle(lbl: TextLabel, accent: string?)
	lbl.Font = FONTS.EpicSerif
	lbl.TextStrokeColor3 = Color3.fromRGB(8, 10, 20)
	lbl.TextStrokeTransparency = 0.2
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	local oldGrad = lbl:FindFirstChildOfClass("UIGradient")
	if oldGrad then oldGrad:Destroy() end
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	if accent == "Cyan" then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 249, 255)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(103, 232, 249)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(56, 189, 248)),
		})
	else
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 248, 214)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(244, 208, 122)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(204, 150, 62)),
		})
	end
	g.Parent = lbl
end

local HERO_NAME_EN: { [string]: string } = {
	-- 6 Legacy Custom-Sprite Heroes
	Rimuru = "Lord Slime",
	Gohan = "Half-Saiyan Prodigy",
	Ichigo = "Substitute Shinigami",
	SungJinWoo = "Shadow Monarch",
	Shizue = "Conqueror of Flames",
	Kenpachi = "Battle Demon",

	-- 16 New Roster Heroes (4x5 Sheets)
	Sazuke = "Sazuke",
	Tanjiri = "Tanjiri",
	Zenitso = "Zenitso",
	Goju = "Goju",
	Makimi = "Makimi",
	Megumim = "Megumim",
	Ayanokoju = "Ayanokoju",
	Kaneko = "Kaneko",
	Narito = "Narito",
	Goko = "Goko",
	Kenpach = "Kenpach",
	Goni = "Goni",
	Ichigu = "Ichigu",
	Cido = "Cido",
	Frierem = "Frierem",
	Himmek = "Himmek",

	-- Legacy ID Aliases
	FireDragonFighter = "Conqueror of Flames",
	FlameDragonFighter = "Conqueror of Flames",
	GreenSparkHero = "Lord Slime",
	ShadowAvenger = "Half-Saiyan Prodigy",
	ShadowMonarch = "Shadow Monarch",
	ChainsawDevil = "Battle Demon",
	GodspeedAssassin = "Half-Saiyan Prodigy",
	BlackSwordsman = "Substitute Shinigami",
	SlimeMonarch = "Lord Slime",
	AntiMagicKnight = "Battle Demon",
	OneEyedGhoul = "Substitute Shinigami",
	GoldenWarrior = "Half-Saiyan Prodigy",
	BlindfoldedSorcerer = "Battle Demon",
	StrawHatFighter = "Conqueror of Flames",
	ThreeBladeSwordsman = "Battle Demon",
	FlameHashira = "Conqueror of Flames",
}

local HERO_TITLE_EN: { [string]: string } = {
	Rimuru = "Ruler of Tempest",
	Gohan = "Hidden Potential",
	Ichigo = "Soul Reaper of Karakura",
	SungJinWoo = "Sovereign of Endless Shadows",
	Shizue = "Masked Flame Hero",
	Kenpachi = "Berserk Captain",

	-- 16 New Roster Heroes
	Sazuke = "Shadow Uchiha Marksman",
	Tanjiri = "Water Breathing Swordsman",
	Zenitso = "Thunderclap Assassin",
	Goju = "Strongest Limitless Sorcerer",
	Makimi = "Control Fiend Empress",
	Megumim = "Arch Wizard of Explosion",
	Ayanokoju = "White Room Mastermind",
	Kaneko = "One-Eyed Ghoul Vanguard",
	Narito = "Nine-Tails Hokage",
	Goko = "Ultra Instinct Warrior",
	Kenpach = "Unchained Berserk Captain",
	Goni = "Nen Hunter Prodigy",
	Ichigu = "Hollow Soul Guardian",
	Cido = "Shadow Garden Phantom",
	Frierem = "Thousand-Year Elf Mage",
	Himmek = "Hero of the Dawn Party",

	FireDragonFighter = "Masked Flame Hero",
	FlameDragonFighter = "Masked Flame Hero",
	GreenSparkHero = "Ruler of Tempest",
	ShadowAvenger = "Hidden Potential",
	ShadowMonarch = "Sovereign of Endless Shadows",
	ChainsawDevil = "Berserk Captain",
	GodspeedAssassin = "Hidden Potential",
	BlackSwordsman = "Soul Reaper of Karakura",
	SlimeMonarch = "Ruler of Tempest",
	AntiMagicKnight = "Berserk Captain",
	OneEyedGhoul = "Soul Reaper of Karakura",
	GoldenWarrior = "Hidden Potential",
	BlindfoldedSorcerer = "Berserk Captain",
	StrawHatFighter = "Masked Flame Hero",
	ThreeBladeSwordsman = "Berserk Captain",
	FlameHashira = "Masked Flame Hero",
}

local HERO_SKILL_EN: { [string]: { Name: string, Desc: string } } = {
	Rimuru = { Name = "Tempest Water Vortex", Desc = "Dashes into melee range with a swirling water-blade vortex hitting all enemies (550% ATK, 25% DEF Ignore) & heals squad 20% HP." },
	Gohan = { Name = "Beast Golden Kamehameha", Desc = "Fires a long-range piercing energy beam from backline striking front & back targets for 280% ATK." },
	Ichigo = { Name = "Getsuga Tensho", Desc = "Dashes forward with a crimson-black crescent slash striking front & back lines for 280% ATK." },
	SungJinWoo = { Name = "Monarch's Shadow Fang", Desc = "Rapid shadow-dash multi-slash storm hitting all enemies for 550% ATK (ignores 25% DEF)." },
	Shizue = { Name = "Crimson Flame Vortex", Desc = "Channels a ranged crimson fire vortex blast from backline striking front & back lines for 280% ATK + Burn." },
	Kenpachi = { Name = "Nozarashi: Earth Splitter", Desc = "Leaps forward to slam his notched blade down in a golden shockwave hitting all enemies for 550% ATK (25% DEF Ignore)." },

	-- 16 New Roster Heroes
	Sazuke = { Name = "Indra's Arrow", Desc = "Unleashes a piercing dark-lightning arrow from long range striking front & back lines for 285% ATK." },
	Tanjiri = { Name = "Hinokami Water Dragon", Desc = "Dashes into melee with flowing water slashes striking enemies for 240% ATK." },
	Zenitso = { Name = "Thunderclap and Flash: Godspeed", Desc = "Blinks into melee at lightning speed striking a single target for 260% ATK with high CRIT." },
	Goju = { Name = "Hollow Purple: Infinite Void", Desc = "Fires a colossal void annihilation sphere from range hitting all enemies (560% ATK, 25% DEF Ignore)." },
	Makimi = { Name = "Dominion Chains of Control", Desc = "Commands dark chains from range hitting all enemies (550% ATK, 25% DEF Ignore) with Armor Break." },
	Megumim = { Name = "Crimson Explosion!", Desc = "Detonates massive fire magic from range hitting front & back lines for 300% ATK + Burn." },
	Ayanokoju = { Name = "White Room Checkmate", Desc = "Launches a tactical ranged wave (210% ATK) while restoring 15% Max HP to all allies." },
	Kaneko = { Name = "Crimson Centipede Kagune", Desc = "Wreaks melee devastation across front & back lines for 265% ATK while holding enemy aggro." },
	Narito = { Name = "Six Paths Rasenshuriken", Desc = "Hurls a colossal wind-chakra shuriken from range hitting all enemies (555% ATK, 25% DEF Ignore) & healing squad." },
	Goko = { Name = "Ultra Kamehameha", Desc = "Fires a golden-white energy wave from range obliterating all enemies (570% ATK, 25% DEF Ignore)." },
	Kenpach = { Name = "Nozarashi: Demon Cleaver", Desc = "Cleaves through front & back enemy lines in melee for 275% ATK while drawing aggro." },
	Goni = { Name = "Jajanken: Paper & Rock", Desc = "Launches a focused Nen aura wave from range striking enemies for 205% ATK." },
	Ichigu = { Name = "Final Getsuga Tensho", Desc = "Unleashes a dark crescent melee strike across enemy lines for 270% ATK with Bleed & Taunt." },
	Cido = { Name = "I Am Atomic: Violet Shot", Desc = "Fires a focused violet energy shot from long range dealing 210% ATK." },
	Frierem = { Name = "Zoltraak: Starfall Judgment", Desc = "Rains ancient starlight magic from range hitting all enemies (560% ATK, 25% DEF Ignore)." },
	Himmek = { Name = "Hero's Radiant Slash", Desc = "Projects a radiant sword wave from range striking front & back lines for 245% ATK." },

	FireDragonFighter = { Name = "Crimson Flame Vortex", Desc = "Channels a ranged crimson fire vortex blast through enemy lines for 280% ATK + Burn." },
	GreenSparkHero = { Name = "Tempest Water Vortex", Desc = "Dashes into melee range with a swirling water-blade vortex hitting all enemies & heals squad 20% HP." },
	ShadowAvenger = { Name = "Beast Golden Kamehameha", Desc = "Fires a piercing golden energy beam through enemy lines for 280% ATK." },
	ShadowMonarch = { Name = "Monarch's Shadow Fang", Desc = "Rapid shadow-dash multi-slash storm hitting all enemies for 550% ATK (ignores 25% DEF)." },
	ChainsawDevil = { Name = "Nozarashi: Earth Splitter", Desc = "Leaps forward with a massive golden shockwave hitting all enemies for 550% ATK." },
	GodspeedAssassin = { Name = "Beast Golden Kamehameha", Desc = "Fires a piercing golden energy beam through enemy lines for 280% ATK." },
	BlackSwordsman = { Name = "Getsuga Tensho", Desc = "Dashes forward with a crescent slash striking front & back lines for 280% ATK." },
	SlimeMonarch = { Name = "Tempest Water Vortex", Desc = "Dashes into melee range with a swirling water-blade vortex hitting all enemies & heals squad 20% HP." },
	AntiMagicKnight = { Name = "Nozarashi: Earth Splitter", Desc = "Leaps forward with a massive golden shockwave hitting all enemies for 550% ATK." },
	OneEyedGhoul = { Name = "Getsuga Tensho", Desc = "Dashes forward with a crescent slash striking front & back lines for 280% ATK." },
	GoldenWarrior = { Name = "Beast Golden Kamehameha", Desc = "Fires a piercing golden energy beam through enemy lines for 280% ATK." },
	BlindfoldedSorcerer = { Name = "Nozarashi: Earth Splitter", Desc = "Leaps forward with a massive golden shockwave hitting all enemies for 550% ATK." },
	StrawHatFighter = { Name = "Crimson Flame Vortex", Desc = "Channels a ranged crimson fire vortex blast through enemy lines for 280% ATK + Burn." },
	ThreeBladeSwordsman = { Name = "Nozarashi: Earth Splitter", Desc = "Leaps forward with a massive golden shockwave hitting all enemies for 550% ATK." },
	FlameHashira = { Name = "Crimson Flame Vortex", Desc = "Channels a ranged crimson fire vortex blast through enemy lines for 280% ATK + Burn." },
}

local ELEMENT_EN: { [string]: { Name: string, Stone: string } } = {
	Fire = { Name = "Fire", Stone = "Fire Stones" },
	Water = { Name = "Water", Stone = "Water Stones" },
	Wind = { Name = "Wind", Stone = "Wind Stones" },
	Light = { Name = "Light", Stone = "Light Stones" },
	Dark = { Name = "Dark", Stone = "Dark Stones" },
}

local RARITY_READY_EN: { [string]: string } = {
	R = "SKILL READY",
	SR = "SKILL READY",
	SSR = "SKILL READY",
	UR = "ULT READY",
}

local TRAIT_EN: { [string]: { Name: string, Desc: string } } = {
	strong = { Name = "Mighty", Desc = "+8% ATK" },
	tough = { Name = "Sturdy", Desc = "+10% HP" },
	swift = { Name = "Swift", Desc = "+8% SPD" },
	berserk = { Name = "Berserker", Desc = "+15% ATK, -5% DEF" },
	precise = { Name = "Deadeye", Desc = "+12% CRIT Rate" },
	iron_fortress = { Name = "Iron Fortress", Desc = "+18% DEF" },
	destroyer = { Name = "Destroyer", Desc = "+22% ATK, +15% CRIT DMG" },
	arcane_emperor = { Name = "Arcane Emperor", Desc = "+20% Ult DMG & +15% Energy" },
	undefeated_king = { Name = "Undefeated King", Desc = "+30% All Stats" },
	god_of_war = { Name = "God of War", Desc = "+40% ATK & +25% CRIT DMG" },
}

local GEAR_SET_EN: { [string]: { Name: string } } = {
	VanguardIron = { Name = "Vanguard Iron Set" },
	ArcaneMystic = { Name = "Arcane Mystic Set" },
	SunfirePaladin = { Name = "Sunfire Paladin Set" },
	ShadowMonarch = { Name = "Shadow Monarch Set" },
	CelestialArchangel = { Name = "Celestial Archangel Set" },
}

local GEAR_NAME_EN: { [string]: string } = {
	wpn_vanguard_iron = "Vanguard Iron Blade",
	arm_vanguard_iron = "Vanguard Iron Cuirass",
	rel_vanguard_iron = "Vanguard Crest",
	wpn_arcane_mystic = "Arcane Mystic Staff",
	arm_arcane_mystic = "Arcane Mystic Robe",
	rel_arcane_mystic = "Arcane Grimoire",
	wpn_sunfire_paladin = "Sunfire Paladin Greatsword",
	arm_sunfire_paladin = "Sunfire Golden Plate",
	rel_sunfire_paladin = "Sunfire Signet Ring",
	wpn_shadow_monarch = "Shadow Monarch's Fang",
	arm_shadow_monarch = "Abyssal Monarch Armor",
	rel_shadow_monarch = "Monarch's Soul Stone",
	wpn_celestial_archangel = "Archangel Radiant Spear",
	arm_celestial_archangel = "Celestial Winged Plate",
	rel_celestial_archangel = "Archangel Halo Crown",
}

local BOSS_EN: { [string]: { Name: string, Raid: string, S1: string, S2: string, S3: string } } = {
	Fire = { Name = "Inferno Dragon Emperor", Raid = "Dragon's Caldera", S1 = "Molten Twin Slash", S2 = "Meteor Storm", S3 = "Cataclysmic Dragon Roar" },
	Water = { Name = "Abyssal Sovereign Leviathan", Raid = "Sunken Trench", S1 = "Tidal Trident", S2 = "Maelstrom Prison", S3 = "World-Ender Tsunami" },
	Wind = { Name = "Tempest Garuda King", Raid = "Cyclone Spire", S1 = "Emerald Gale Scythe", S2 = "Twin Tornado Claws", S3 = "Garuda Super Hurricane" },
	Light = { Name = "Seraphim of Judgment", Raid = "Sanctum of Light", S1 = "Radiant Judgment Blade", S2 = "Sacred Seal Ring", S3 = "Heaven's Pillar of Light" },
	Dark = { Name = "Eclipse Demon Emperor", Raid = "Eclipse Throne", S1 = "Eclipse Cross Scythe", S2 = "Curse of the Eclipse", S3 = "Dimensional Black Hole" },
}

local THAI_TO_EN_MAP: { [string]: string } = {}
for id, name in pairs(HERO_NAME_EN) do
	local def = HeroConfig.GetHero(id)
	if def and def.NameThai then THAI_TO_EN_MAP[def.NameThai] = name end
end
for id, name in pairs(GEAR_NAME_EN) do
	local tpl = GearConfig.GetTemplate(id)
	if tpl and tpl.NameThai then THAI_TO_EN_MAP[tpl.NameThai] = name end
end
for elem, info in pairs(BOSS_EN) do
	local b = BossConfig.Bosses[elem]
	if b then
		THAI_TO_EN_MAP[b.BossNameThai] = info.Name
		THAI_TO_EN_MAP[b.Skill1.NameThai] = info.S1
		THAI_TO_EN_MAP[b.Skill2.NameThai] = info.S2
		THAI_TO_EN_MAP[b.Skill3.NameThai] = info.S3
	end
end

local function getHeroNameEn(heroId: string?, fallback: string?): string
	if heroId and HERO_NAME_EN[heroId] then return HERO_NAME_EN[heroId] end
	if fallback and THAI_TO_EN_MAP[fallback] then return THAI_TO_EN_MAP[fallback] end
	return heroId or "Hero"
end

local function getGearNameEn(templateId: string?, fallback: string?): string
	if templateId and GEAR_NAME_EN[templateId] then return GEAR_NAME_EN[templateId] end
	if fallback and THAI_TO_EN_MAP[fallback] then return THAI_TO_EN_MAP[fallback] end
	return "Mystic Gear"
end

local function getBossNameEn(element: string?, fallback: string?): string
	if element and BOSS_EN[element] then return BOSS_EN[element].Name end
	if fallback and THAI_TO_EN_MAP[fallback] then return THAI_TO_EN_MAP[fallback] end
	return "Elemental Raid Boss"
end

local function localizeServerMessage(raw: string?): string
	if not raw or raw == "" then return "" end
	if THAI_TO_EN_MAP[raw] then return THAI_TO_EN_MAP[raw] end
	if string.find(raw, "เพชรไม่เพียงพอ", 1, true) then return "Not enough Gems!" end
	if string.find(raw, "ทองไม่เพียงพอ", 1, true) then return "Not enough Coins!" end
	if string.find(raw, "หินสุ่มนิสัย", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Trait Tokens!" end
	if string.find(raw, "เศษดาว", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Star Fragments!" end
	if string.find(raw, "ร่างซ้ำ", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough Hero Copies!" end
	if string.find(raw, "ชิ้นซ้ำ", 1, true) and string.find(raw, "ไม่เพียงพอ", 1, true) then return "Not enough duplicate gear for Limit Break!" end
	if string.find(raw, "จัดทีมที่ดีที่สุด", 1, true) or string.find(raw, "จัดตัวที่ดีที่สุด", 1, true) then return "Auto-equipped strongest squad!" end
	if string.find(raw, "สวมใส่อุปกรณ์ที่ดีที่สุด", 1, true) then return "Auto-equipped best gear!" end
	if string.find(raw, "ปลดลิมิต", 1, true) and string.find(raw, "สำเร็จ", 1, true) then return "Limit Break succeeded!" end
	if string.find(raw, "ตีบวกสำเร็จ", 1, true) then return "Gear enhancement succeeded!" end
	if string.find(raw, "ตีบวกล้มเหลว", 1, true) then return "Enhancement failed — try again!" end
	if string.find(raw, "อัปเลเวล", 1, true) then return "Hero leveled up!" end
	if string.find(raw, "อัปดาว", 1, true) then return "Hero Star Rank upgraded!" end
	if string.find(raw, "สุ่มนิสัย", 1, true) then return "Hero Trait rerolled!" end
	if string.find(raw, "ย่อยตัวซ้ำ", 1, true) then return "Auto-Salvage setting updated!" end
	if string.find(raw, "สวมใส่", 1, true) then return "Gear equipped!" end
	if string.find(raw, "ถอด", 1, true) then return "Gear unequipped!" end
	if string.find(raw, "เข้าทีม", 1, true) or string.find(raw, "ออกจากทีม", 1, true) then return "Squad updated!" end
	if string.find(raw, "สูงสุด", 1, true) then return "Already at maximum level!" end
	if string.find(raw, "ระบบข้อมูลยังไม่พร้อม", 1, true) then return "Profile loading, please try again." end
	if string.find(raw, "ไม่พบข้อมูลผู้เล่น", 1, true) then return "Player profile not ready — please try again." end
	if string.find(raw, "ยินดีด้วย! อัญเชิญ", 1, true) then
		if string.find(raw, "[UR]", 1, true) then return "UR Hero Summoned!" end
		if string.find(raw, "[SSR]", 1, true) then return "SSR Hero Summoned!" end
		return "Rare Hero Summoned!"
	end
	if string.find(raw, "[\224-\239]") then
		return "Action completed!"
	end
	return raw
end

-- Sprite Coordinates
local MAIN_RECTS = {
	PlayerFrame = { Offset = Vector2.new(12, 12), Size = Vector2.new(332, 102) },
	WaveBar = { Offset = Vector2.new(14, 112), Size = Vector2.new(392, 68) },
	BossHpBar = { Offset = Vector2.new(15, 224), Size = Vector2.new(366, 46) },
	UnitCard = { Offset = Vector2.new(20, 403), Size = Vector2.new(135, 98) },
	Speed1x = { Offset = Vector2.new(641, 514), Size = Vector2.new(106, 48) },
	Speed2x = { Offset = Vector2.new(772, 514), Size = Vector2.new(106, 48) },
	Speed3x = { Offset = Vector2.new(901, 514), Size = Vector2.new(106, 48) },
	MenuBtn = { Offset = Vector2.new(608, 406), Size = Vector2.new(252, 85) },
	SettingsBtn = { Offset = Vector2.new(864, 408), Size = Vector2.new(144, 82) },
	TileUnits = { Offset = Vector2.new(362, 281), Size = Vector2.new(178, 108) },
	TileBag = { Offset = Vector2.new(708, 281), Size = Vector2.new(145, 108) },
	TileGear = { Offset = Vector2.new(552, 281), Size = Vector2.new(145, 108) },
}

local BANNER_RECTS = {
	Summon = { Sheet = SummonModeSheet, Offset = Vector2.new(25, 30), Size = Vector2.new(970, 465) },
	Mode = { Sheet = SummonModeSheet, Offset = Vector2.new(40, 530), Size = Vector2.new(935, 390) },
	BattleTeam = { Sheet = BattleQuestSheet, Offset = Vector2.new(35, 65), Size = Vector2.new(940, 435) },
}

local UI_KIT_RECTS: { [string]: { Offset: Vector2, Size: Vector2, SliceCenter: Rect? } } = {
	MainModalFrame = { Offset = Vector2.new(30, 129), Size = Vector2.new(315, 184), SliceCenter = Rect.new(54, 48, 261, 146) },
	VictoryModalFrame = { Offset = Vector2.new(365, 155), Size = Vector2.new(165, 142), SliceCenter = Rect.new(28, 48, 137, 118) },
	CardExpedition = { Offset = Vector2.new(563, 131), Size = Vector2.new(138, 189) },
	CardElementalTrial = { Offset = Vector2.new(700, 118), Size = Vector2.new(156, 207) },
	CardVoidTower = { Offset = Vector2.new(855, 131), Size = Vector2.new(138, 189) },
	RoleStriker = { Offset = Vector2.new(649, 373), Size = Vector2.new(46, 45) },
	RoleVanguard = { Offset = Vector2.new(707, 373), Size = Vector2.new(46, 45) },
	RoleRanger = { Offset = Vector2.new(765, 373), Size = Vector2.new(46, 45) },
	RoleHealer = { Offset = Vector2.new(649, 426), Size = Vector2.new(46, 45) },
	RoleArcane = { Offset = Vector2.new(707, 426), Size = Vector2.new(46, 45) },
	RoleSupport = { Offset = Vector2.new(765, 426), Size = Vector2.new(46, 45) },
	ElemFire = { Offset = Vector2.new(649, 489), Size = Vector2.new(29, 31) },
	ElemWater = { Offset = Vector2.new(684, 489), Size = Vector2.new(29, 31) },
	ElemWind = { Offset = Vector2.new(718, 489), Size = Vector2.new(29, 31) },
	ElemLight = { Offset = Vector2.new(753, 489), Size = Vector2.new(29, 31) },
	ElemDark = { Offset = Vector2.new(787, 489), Size = Vector2.new(29, 31) },
	CurrencyGems = { Offset = Vector2.new(846, 374), Size = Vector2.new(74, 22) },
	CurrencyGold = { Offset = Vector2.new(923, 374), Size = Vector2.new(76, 22) },
	CurrencyTicket = { Offset = Vector2.new(846, 409), Size = Vector2.new(77, 22) },
	ItemSlot1 = { Offset = Vector2.new(845, 443), Size = Vector2.new(44, 43) },
	ItemSlot2 = { Offset = Vector2.new(897, 443), Size = Vector2.new(45, 43) },
	ItemSlot3 = { Offset = Vector2.new(949, 443), Size = Vector2.new(44, 43) },
	ItemSlot4 = { Offset = Vector2.new(845, 490), Size = Vector2.new(44, 43) },
	ItemSlot5 = { Offset = Vector2.new(897, 490), Size = Vector2.new(45, 43) },
	ItemSlot6 = { Offset = Vector2.new(949, 490), Size = Vector2.new(44, 43) },
}

local ITEM_SLOT_KEYS = { "ItemSlot1", "ItemSlot2", "ItemSlot3", "ItemSlot4", "ItemSlot5", "ItemSlot6" }

local HERO_ROLE_META = {
	Fighter = { RectKey = "RoleStriker", NameEN = "FIGHTER" },
	Marksman = { RectKey = "RoleRanger", NameEN = "MARKSMAN" },
	Assassin = { RectKey = "RoleStriker", NameEN = "ASSASSIN" },
	Magic = { RectKey = "RoleArcane", NameEN = "MAGIC" },
	Mage = { RectKey = "RoleArcane", NameEN = "MAGE" },
	Tank = { RectKey = "RoleVanguard", NameEN = "TANK" },
	Support = { RectKey = "RoleSupport", NameEN = "SUPPORT" },
	-- Legacy fallbacks
	Striker = { RectKey = "RoleStriker", NameEN = "FIGHTER" },
	Vanguard = { RectKey = "RoleVanguard", NameEN = "TANK" },
	Ranger = { RectKey = "RoleRanger", NameEN = "MARKSMAN" },
	Healer = { RectKey = "RoleHealer", NameEN = "SUPPORT" },
	Arcane = { RectKey = "RoleArcane", NameEN = "MAGIC" },
}

local function resolveHeroRoleKey(heroDef: any): string
	if not heroDef then return "Fighter" end
	if heroDef.Role and HERO_ROLE_META[heroDef.Role] then
		return heroDef.Role
	end
	if heroDef.AttackType == "Ranged" and heroDef.Element == "Fire" then return "Mage" end
	if heroDef.AttackType == "Ranged" then return "Marksman" end
	if (heroDef.BaseDEF or 0) >= 165 then return "Tank" end
	if heroDef.Element == "Dark" then return "Assassin" end
	return "Fighter"
end

local THEME = {
	Canvas = Color3.fromRGB(11, 14, 23),
	Glass = Color3.fromRGB(14, 18, 30),
	Drawer = Color3.fromRGB(16, 21, 36),
	Surface2 = Color3.fromRGB(24, 31, 54),
	Border = Color3.fromRGB(130, 152, 198),
	Cyan = Color3.fromRGB(56, 189, 248),
	CyanGlow = Color3.fromRGB(103, 232, 249),
	Gold = Color3.fromRGB(232, 196, 118),
	GoldBright = Color3.fromRGB(250, 226, 158),
	HP = Color3.fromRGB(34, 197, 94),
	Energy = Color3.fromRGB(56, 189, 248),
	Danger = Color3.fromRGB(239, 68, 68),
	TextMain = Color3.fromRGB(248, 250, 252),
	TextMuted = Color3.fromRGB(156, 170, 200),
}

local function playUiSfx(name: string)
	local sm = _G.AnimePixelSound
	if sm and sm.PlaySFX then sm:PlaySFX(name) end
end

local function setBgmMode(mode: string)
	local sm = _G.AnimePixelSound
	if sm and sm.SetBGM then sm:SetBGM(mode) end
end

local function applyAtlasRect(img: ImageLabel | ImageButton, rectKey: string, useSlice: boolean?)
	local rect = UI_KIT_RECTS[rectKey]
	if not rect then return end
	img.BackgroundTransparency = 1
	img.Image = UIKitAtlas
	img.ImageRectOffset = rect.Offset
	img.ImageRectSize = rect.Size
	if useSlice and rect.SliceCenter then
		img.ScaleType = Enum.ScaleType.Slice
		img.SliceCenter = rect.SliceCenter
	else
		img.ScaleType = Enum.ScaleType.Fit
	end
end

local function formatNumber(n: number): string
	local formatted = tostring(math.floor(n or 0))
	while true do
		local nextStr, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextStr
		if k == 0 then break end
	end
	return formatted
end

-- Safe UI Helpers (addPixelStroke always returns UIStroke; never used on sprite-backed controls)
local function addCorner(parent: Instance, radius: number): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function addPixelStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or THEME.Border
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0.55
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function createText(parent: Instance, props: {
	Text: string,
	Size: UDim2?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	Color: Color3?,
	Font: Enum.Font?,
	TextSize: number?,
	AlignX: Enum.TextXAlignment?,
	AlignY: Enum.TextYAlignment?,
	ZIndex: number?,
	Scaled: boolean?,
	Wrap: boolean?,
	Name: string?,
}): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Name = props.Name or "Label"
	lbl.BackgroundTransparency = 1
	lbl.Text = props.Text
	lbl.Size = props.Size or UDim2.fromScale(1, 1)
	lbl.Position = props.Position or UDim2.fromScale(0, 0)
	lbl.AnchorPoint = props.AnchorPoint or Vector2.zero
	lbl.TextColor3 = props.Color or THEME.TextMain
	lbl.Font = props.Font or FONTS.Heading
	lbl.TextSize = props.TextSize or 14
	lbl.TextScaled = props.Scaled == true
	lbl.TextWrapped = props.Wrap == true
	lbl.TextXAlignment = props.AlignX or Enum.TextXAlignment.Center
	lbl.TextYAlignment = props.AlignY or Enum.TextYAlignment.Center
	lbl.ZIndex = props.ZIndex or 10
	lbl.Parent = parent
	if props.Scaled then
		local tc = Instance.new("UITextSizeConstraint")
		tc.MinTextSize = 8
		tc.MaxTextSize = props.TextSize or 20
		tc.Parent = lbl
	end
	return lbl
end

local function createGlassButton(parent: Instance, props: {
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	Color: Color3?,
	BorderColor: Color3?,
	TextColor: Color3?,
	ZIndex: number?,
	TextSize: number?,
	OnClick: (() -> ())?,
}): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = props.Size
	btn.Position = props.Position or UDim2.fromScale(0, 0)
	btn.BackgroundColor3 = props.Color or THEME.Surface2
	btn.BackgroundTransparency = 0.2
	btn.BorderSizePixel = 0
	btn.Text = props.Text
	btn.TextColor3 = props.TextColor or THEME.TextMain
	btn.Font = FONTS.Heading
	btn.TextSize = props.TextSize or 12
	btn.TextScaled = true
	btn.AutoButtonColor = true
	btn.ZIndex = props.ZIndex or 45
	btn.Parent = parent
	addCorner(btn, 8)
	if props.BorderColor then
		addPixelStroke(btn, props.BorderColor, 1, 0.45)
	end
	local tc = Instance.new("UITextSizeConstraint")
	tc.MinTextSize = 8
	tc.MaxTextSize = props.TextSize or 14
	tc.Parent = btn
	if props.OnClick then
		btn.MouseButton1Click:Connect(function()
			playUiSfx("ButtonClick")
			props.OnClick()
		end)
	end
	return btn
end

local function playModalPopIn(frame: GuiObject)
	local scale = frame:FindFirstChild("PopScale") :: UIScale?
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PopScale"
		scale.Parent = frame
	end
	scale.Scale = 0.92
	TweenService:Create(scale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- ==================== ROOT FULLSCREEN GUI & LIVE BATTLEFIELD ====================
local oldGui = PlayerGui:FindFirstChild("AnimePixelGameGui")
if oldGui then oldGui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AnimePixelGameGui"
ScreenGui.IgnoreGuiInset = true
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local Root = Instance.new("Frame")
Root.Name = "Root"
Root.Size = UDim2.fromScale(1, 1)
Root.BackgroundColor3 = THEME.Canvas
Root.BorderSizePixel = 0
Root.ClipsDescendants = true
Root.Parent = ScreenGui

local BattleArena = Instance.new("Frame")
BattleArena.Name = "BattleArena"
BattleArena.Size = UDim2.fromScale(1, 1)
BattleArena.BackgroundTransparency = 1
BattleArena.BorderSizePixel = 0
BattleArena.ZIndex = 1
BattleArena.Parent = Root

local ArenaBgImage = Instance.new("ImageLabel")
ArenaBgImage.Name = "ArenaBgImage"
ArenaBgImage.Size = UDim2.fromScale(1, 1)
ArenaBgImage.BackgroundTransparency = 1
ArenaBgImage.BorderSizePixel = 0
ArenaBgImage.Image = UNIT_BG_ID
ArenaBgImage.ScaleType = Enum.ScaleType.Crop
ArenaBgImage.ResampleMode = Enum.ResamplerMode.Default
ArenaBgImage.ZIndex = 1
ArenaBgImage.Parent = BattleArena

local ArenaBgShade = Instance.new("Frame")
ArenaBgShade.Name = "ArenaBgShade"
ArenaBgShade.Size = UDim2.fromScale(1, 1)
ArenaBgShade.BackgroundColor3 = Color3.fromRGB(6, 9, 18)
ArenaBgShade.BackgroundTransparency = 0.65
ArenaBgShade.BorderSizePixel = 0
ArenaBgShade.ZIndex = 2
ArenaBgShade.Parent = BattleArena

local LeftSpawnZone = Instance.new("Frame")
LeftSpawnZone.Name = "LeftSpawnZone"
LeftSpawnZone.Size = UDim2.fromScale(0.28, 0.40)
LeftSpawnZone.Position = UDim2.fromScale(0.20, 0.44)
LeftSpawnZone.BackgroundTransparency = 1
LeftSpawnZone.ZIndex = 6
LeftSpawnZone.Parent = BattleArena

local RightSpawnZone = Instance.new("Frame")
RightSpawnZone.Name = "RightSpawnZone"
RightSpawnZone.Size = UDim2.fromScale(0.42, 0.40)
RightSpawnZone.Position = UDim2.fromScale(0.51, 0.44)
RightSpawnZone.BackgroundTransparency = 1
RightSpawnZone.ZIndex = 6
RightSpawnZone.Parent = BattleArena

local HUD: { [string]: any } = {}
HUD.Root = Root
HUD.BattleArena = BattleArena
local UnitUI: { [string]: any } = {}

-- Left-Side Dramatic Cut-In Frame (for BattleVisualizer.client.lua)
do
	local LeftSkillCutIn = Instance.new("Frame")
	LeftSkillCutIn.Name = "LeftSkillCutIn"
	LeftSkillCutIn.AnchorPoint = Vector2.new(0, 0.5)
	LeftSkillCutIn.Position = UDim2.new(0, -230, 0.5, 0)
	LeftSkillCutIn.Size = UDim2.fromOffset(210, 190)
	LeftSkillCutIn.BackgroundColor3 = Color3.fromRGB(10, 13, 24)
	LeftSkillCutIn.BorderSizePixel = 0
	LeftSkillCutIn.ClipsDescendants = true
	LeftSkillCutIn.Visible = false
	LeftSkillCutIn.ZIndex = 65
	LeftSkillCutIn.Parent = BattleArena
	addCorner(LeftSkillCutIn, 10)
	local CutInStroke = addPixelStroke(LeftSkillCutIn, THEME.Gold, 2.5, 0.05)
	CutInStroke.Name = "CutInStroke"

	local CutInGradient = Instance.new("UIGradient")
	CutInGradient.Name = "CutInGradient"
	CutInGradient.Rotation = 135
	CutInGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 20, 62)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 13, 24)),
	})
	CutInGradient.Parent = LeftSkillCutIn

	local CutInSpeedLayer = Instance.new("Frame")
	CutInSpeedLayer.Name = "SpeedLines"
	CutInSpeedLayer.Size = UDim2.fromScale(1, 1)
	CutInSpeedLayer.BackgroundTransparency = 1
	CutInSpeedLayer.ZIndex = 66
	CutInSpeedLayer.Parent = LeftSkillCutIn
	for i = 1, 5 do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(0.85, 0, 0, 2)
		line.Position = UDim2.fromScale(0.08, 0.14 * i)
		line.BackgroundColor3 = THEME.GoldBright
		line.BackgroundTransparency = 0.65
		line.BorderSizePixel = 0
		line.ZIndex = 66
		line.Parent = CutInSpeedLayer
	end

	local CutInAura = Instance.new("Frame")
	CutInAura.Name = "AuraRing"
	CutInAura.AnchorPoint = Vector2.new(0.5, 0.5)
	CutInAura.Position = UDim2.fromScale(0.5, 0.44)
	CutInAura.Size = UDim2.fromOffset(118, 118)
	CutInAura.BackgroundTransparency = 0.85
	CutInAura.BackgroundColor3 = THEME.Gold
	CutInAura.ZIndex = 67
	CutInAura.Parent = LeftSkillCutIn
	addCorner(CutInAura, 999)
	local CutInAuraStroke = addPixelStroke(CutInAura, THEME.GoldBright, 2.5, 0.15)
	CutInAuraStroke.Name = "AuraStroke"

	local CutInPortrait = Instance.new("ImageLabel")
	CutInPortrait.Name = "CutInPortrait"
	CutInPortrait.AnchorPoint = Vector2.new(0.5, 0.5)
	CutInPortrait.Position = UDim2.fromScale(0.5, 0.44)
	CutInPortrait.Size = UDim2.fromOffset(112, 112)
	CutInPortrait.BackgroundTransparency = 1
	CutInPortrait.ScaleType = Enum.ScaleType.Fit
	CutInPortrait.ResampleMode = Enum.ResamplerMode.Default
	CutInPortrait.ZIndex = 68
	CutInPortrait.Parent = LeftSkillCutIn

	createText(LeftSkillCutIn, {
		Name = "HeroTagLabel",
		Text = "UR HERO",
		Size = UDim2.new(1, -12, 0, 18),
		Position = UDim2.fromOffset(6, 6),
		Color = THEME.GoldBright,
		Font = FONTS.Heading,
		TextSize = 12,
		Scaled = true,
		ZIndex = 70,
	})

	local CutInBottomShade = Instance.new("Frame")
	CutInBottomShade.Size = UDim2.new(1, 0, 0, 48)
	CutInBottomShade.Position = UDim2.new(0, 0, 1, -48)
	CutInBottomShade.BackgroundColor3 = Color3.fromRGB(6, 8, 16)
	CutInBottomShade.BackgroundTransparency = 0.18
	CutInBottomShade.BorderSizePixel = 0
	CutInBottomShade.ZIndex = 69
	CutInBottomShade.Parent = LeftSkillCutIn

	createText(CutInBottomShade, {
		Name = "SkillTagLabel",
		Text = "ULTIMATE",
		Size = UDim2.new(1, -10, 0, 14),
		Position = UDim2.fromOffset(5, 4),
		Color = THEME.CyanGlow,
		Font = FONTS.Heading,
		TextSize = 10,
		Scaled = true,
		ZIndex = 70,
	})

	local CutInSkillName = createText(CutInBottomShade, {
		Name = "SkillNameLabel",
		Text = "TRUE ULTIMATE",
		Size = UDim2.new(1, -10, 0, 24),
		Position = UDim2.fromOffset(5, 19),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 15,
		Scaled = true,
		ZIndex = 70,
	})
	applyEpicSerifStyle(CutInSkillName, "Gold")

end
-- ==================== 1. FRAMELESS FLOATING TOP HUD (ZIndex = 15) ====================
do
	local FloatingTopHUD = Instance.new("Frame")
	FloatingTopHUD.Name = "FloatingTopHUD"
	FloatingTopHUD.Position = UDim2.new(0, 128, 0.015, 0)
	FloatingTopHUD.Size = UDim2.new(1, -144, 0.08, 0)
	FloatingTopHUD.BackgroundTransparency = 1
	FloatingTopHUD.BorderSizePixel = 0
	FloatingTopHUD.ZIndex = 15
	FloatingTopHUD.Parent = Root

	local topLayout = Instance.new("UIListLayout")
	topLayout.FillDirection = Enum.FillDirection.Horizontal
	topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	topLayout.Padding = UDim.new(0.006, 0)
	topLayout.SortOrder = Enum.SortOrder.LayoutOrder
	topLayout.Parent = FloatingTopHUD

	-- Player Hero Profile Frame (PROFILE_BAR_SHEET_ID)
	local PlayerFrameArt = Instance.new("ImageLabel")
	PlayerFrameArt.Name = "PlayerProfileFrame"
	PlayerFrameArt.LayoutOrder = 1
	PlayerFrameArt.Size = UDim2.fromScale(0.245, 1)
	PlayerFrameArt.ZIndex = 16
	applySprite(PlayerFrameArt, PROFILE_BAR_SHEET_ID, Vector2.zero, Vector2.zero)
	PlayerFrameArt.Parent = FloatingTopHUD

	local LevelLabel = createText(PlayerFrameArt, {
		Text = "LV. 1",
		Size = UDim2.fromScale(0.28, 0.44),
		Position = UDim2.fromScale(0.07, 0.14),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 14,
		Scaled = true,
		ZIndex = 18,
	})
	LevelLabel.TextStrokeTransparency = 0.2

	local PlayerNameLabel = createText(PlayerFrameArt, {
		Text = LocalPlayer.DisplayName or LocalPlayer.Name or "Commander",
		Size = UDim2.fromScale(0.56, 0.40),
		Position = UDim2.fromScale(0.37, 0.15),
		Color = THEME.TextMain,
		Font = FONTS.Heading,
		TextSize = 13,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 18,
	})
	PlayerNameLabel.TextStrokeTransparency = 0.35

	local ExpTrack = Instance.new("Frame")
	ExpTrack.Size = UDim2.fromScale(0.58, 0.15)
	ExpTrack.Position = UDim2.fromScale(0.35, 0.67)
	ExpTrack.BackgroundColor3 = Color3.fromRGB(8, 12, 22)
	ExpTrack.BackgroundTransparency = 0.25
	ExpTrack.BorderSizePixel = 0
	ExpTrack.ZIndex = 17
	ExpTrack.Parent = PlayerFrameArt
	addCorner(ExpTrack, 99)

	local ExpFill = Instance.new("Frame")
	ExpFill.Size = UDim2.fromScale(0.08, 1)
	ExpFill.BackgroundColor3 = THEME.CyanGlow
	ExpFill.BorderSizePixel = 0
	ExpFill.ZIndex = 18
	ExpFill.Parent = ExpTrack
	addCorner(ExpFill, 99)

	-- Team CP Pill & Sprite-Backed Gem / Gold Currency Bars
	local PowerPill = Instance.new("Frame")
	PowerPill.Name = "PowerPill"
	PowerPill.LayoutOrder = 2
	PowerPill.Size = UDim2.fromScale(0.132, 0.80)
	PowerPill.BackgroundColor3 = THEME.Glass
	PowerPill.BackgroundTransparency = 0.35
	PowerPill.BorderSizePixel = 0
	PowerPill.ZIndex = 16
	PowerPill.Parent = FloatingTopHUD
	addCorner(PowerPill, 10)

	local TeamCpLabel = createText(PowerPill, {
		Text = "CP 0",
		Size = UDim2.fromScale(0.90, 0.80),
		Position = UDim2.fromScale(0.05, 0.10),
		Color = Color3.fromRGB(255, 255, 255),
		Font = FONTS.Arcade,
		TextSize = 16,
		Scaled = true,
		ZIndex = 17,
	})
	local cpGrad = Instance.new("UIGradient")
	cpGrad.Rotation = 90
	cpGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 245, 200)),
		ColorSequenceKeypoint.new(0.55, Color3.fromRGB(246, 210, 118)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(92, 226, 255)),
	})
	cpGrad.Parent = TeamCpLabel

	local function createCurrencyBar(order: number, kind: string): TextLabel
		local bar = Instance.new("ImageLabel")
		bar.Name = kind .. "CurrencyBar"
		bar.LayoutOrder = order
		bar.Size = UDim2.fromScale(0.130, 0.90)
		bar.ZIndex = 16
		applyCurrencyBarSprite(bar, kind)
		bar.Parent = FloatingTopHUD

		local lbl = createText(bar, {
			Text = "0",
			Size = UDim2.fromScale(0.62, 0.72),
			Position = UDim2.fromScale(0.30, 0.14),
			Color = THEME.TextMain,
			Font = FONTS.Arcade,
			TextSize = 13,
			AlignX = Enum.TextXAlignment.Right,
			Scaled = true,
			ZIndex = 17,
		})
		lbl.TextStrokeTransparency = 0.15
		local tc = Instance.new("UITextSizeConstraint")
		tc.MinTextSize = 8
		tc.MaxTextSize = 14
		tc.Parent = lbl
		return lbl
	end

	local function createCurrencyPill(order: number, rectKey: string): TextLabel
		local pill = Instance.new("Frame")
		pill.LayoutOrder = order
		pill.Size = UDim2.fromScale(0.095, 0.80)
		pill.BackgroundColor3 = THEME.Glass
		pill.BackgroundTransparency = 0.35
		pill.BorderSizePixel = 0
		pill.ZIndex = 16
		pill.Parent = FloatingTopHUD
		addCorner(pill, 10)

		local icon = Instance.new("ImageLabel")
		icon.Size = UDim2.fromScale(0.32, 0.66)
		icon.Position = UDim2.fromScale(0.06, 0.17)
		icon.ZIndex = 17
		applyAtlasRect(icon, rectKey, false)
		icon.Parent = pill

		return createText(pill, {
			Text = "0",
			Size = UDim2.fromScale(0.57, 0.78),
			Position = UDim2.fromScale(0.39, 0.11),
			Color = THEME.TextMain,
			Font = FONTS.Arcade,
			TextSize = 13,
			AlignX = Enum.TextXAlignment.Right,
			Scaled = true,
			ZIndex = 17,
		})
	end

	local GemsLabel = createCurrencyBar(3, "Gems")
	local GoldLabel = createCurrencyBar(4, "Gold")
	local TicketLabel = createCurrencyPill(5, "CurrencyTicket")

	-- Speed Sprite Toggle (MainUISheet 1x / 2x / 3x, frameless)
	local SpeedBtn = Instance.new("ImageButton")
	SpeedBtn.Name = "SpeedBtn"
	SpeedBtn.LayoutOrder = 6
	SpeedBtn.Size = UDim2.fromScale(0.095, 0.84)
	SpeedBtn.AutoButtonColor = false
	SpeedBtn.ZIndex = 17
	applySprite(SpeedBtn, MainUISheet, MAIN_RECTS.Speed1x.Offset, MAIN_RECTS.Speed1x.Size)
	SpeedBtn.Parent = FloatingTopHUD

	-- Compact Borderless Auto Toggle
	local AutoBtn = Instance.new("TextButton")
	AutoBtn.Name = "AutoBtn"
	AutoBtn.LayoutOrder = 7
	AutoBtn.Size = UDim2.fromScale(0.078, 0.76)
	AutoBtn.BackgroundColor3 = THEME.Glass
	AutoBtn.BackgroundTransparency = 0.35
	AutoBtn.BorderSizePixel = 0
	AutoBtn.Text = "AUTO"
	AutoBtn.TextColor3 = THEME.GoldBright
	AutoBtn.Font = FONTS.Arcade
	AutoBtn.TextScaled = true
	AutoBtn.AutoButtonColor = false
	AutoBtn.ZIndex = 17
	AutoBtn.Parent = FloatingTopHUD
	addCorner(AutoBtn, 10)
	local autoTc = Instance.new("UITextSizeConstraint")
	autoTc.MinTextSize = 9
	autoTc.MaxTextSize = 13
	autoTc.Parent = AutoBtn

	-- Compact Frameless Pause Button
	local PauseBtn = Instance.new("TextButton")
	PauseBtn.Name = "PauseBtn"
	PauseBtn.LayoutOrder = 8
	PauseBtn.Size = UDim2.fromScale(0.040, 0.76)
	PauseBtn.BackgroundColor3 = THEME.Glass
	PauseBtn.BackgroundTransparency = 0.35
	PauseBtn.BorderSizePixel = 0
	PauseBtn.Text = "II"
	PauseBtn.TextColor3 = THEME.TextMain
	PauseBtn.Font = FONTS.Arcade
	PauseBtn.TextScaled = true
	PauseBtn.ZIndex = 17
	PauseBtn.Parent = FloatingTopHUD
	addCorner(PauseBtn, 10)

	-- Floating Wave Bar (MainUISheet: 14,112 · 392x68, ZIndex = 12)
	local WaveBarArt = Instance.new("ImageLabel")
	WaveBarArt.Name = "WaveBar"
	WaveBarArt.AnchorPoint = Vector2.new(0.5, 0)
	WaveBarArt.Position = UDim2.fromScale(0.5, 0.10)
	WaveBarArt.Size = UDim2.fromScale(0.28, 0.072)
	WaveBarArt.ZIndex = 12
	applySprite(WaveBarArt, MainUISheet, MAIN_RECTS.WaveBar.Offset, MAIN_RECTS.WaveBar.Size)
	WaveBarArt.Parent = Root

	local WaveLabel = createText(WaveBarArt, {
		Text = "WAVE 1",
		Size = UDim2.fromScale(0.76, 0.56),
		Position = UDim2.fromScale(0.12, 0.10),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 18,
		Scaled = true,
		ZIndex = 13,
	})
	applyEpicSerifStyle(WaveLabel, "Gold")

	local WaveSubLabel = createText(WaveBarArt, {
		Text = "Boss in 4 waves",
		Size = UDim2.fromScale(0.76, 0.28),
		Position = UDim2.fromScale(0.12, 0.64),
		Color = THEME.TextMuted,
		Font = FONTS.Heading,
		TextSize = 10,
		Scaled = true,
		ZIndex = 13,
	})

	-- Floating Boss HP Bar (MainUISheet: 15,224 · 366x46, ZIndex = 12)
	HUD.FloatingTopHUD = FloatingTopHUD
	HUD.LevelLabel = LevelLabel
	HUD.ExpFill = ExpFill
	HUD.TeamCpLabel = TeamCpLabel
	HUD.GemsLabel = GemsLabel
	HUD.GoldLabel = GoldLabel
	HUD.TicketLabel = TicketLabel
	HUD.SpeedBtn = SpeedBtn
	HUD.AutoBtn = AutoBtn
	HUD.PauseBtn = PauseBtn
	HUD.WaveBarArt = WaveBarArt
	HUD.WaveLabel = WaveLabel
	HUD.WaveSubLabel = WaveSubLabel
end

do
	local BossHudFrame = Instance.new("Frame")
	BossHudFrame.Name = "BossHudFrame"
	BossHudFrame.AnchorPoint = Vector2.new(0.5, 0)
	BossHudFrame.Position = UDim2.fromScale(0.5, 0.10)
	BossHudFrame.Size = UDim2.fromScale(0.36, 0.095)
	BossHudFrame.BackgroundTransparency = 1
	BossHudFrame.BorderSizePixel = 0
	BossHudFrame.Visible = false
	BossHudFrame.ZIndex = 12
	BossHudFrame.Parent = Root

	local BossHudTitle = createText(BossHudFrame, {
		Text = "ELEMENTAL RAID BOSS",
		Size = UDim2.fromScale(0.74, 0.34),
		Position = UDim2.fromScale(0.02, 0),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 15,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 14,
	})
	applyEpicSerifStyle(BossHudTitle, "Gold")

	local BossRageText = createText(BossHudFrame, {
		Text = "RAGE 0%",
		Size = UDim2.fromScale(0.24, 0.30),
		Position = UDim2.fromScale(0.75, 0.02),
		Color = Color3.fromRGB(251, 146, 60),
		Font = FONTS.Arcade,
		TextSize = 12,
		AlignX = Enum.TextXAlignment.Right,
		Scaled = true,
		ZIndex = 14,
	})

	local BossBarSprite = Instance.new("ImageLabel")
	BossBarSprite.Size = UDim2.fromScale(1, 0.56)
	BossBarSprite.Position = UDim2.fromScale(0, 0.34)
	BossBarSprite.ZIndex = 13
	applySideBarSprite(BossBarSprite, "Red")
	BossBarSprite.Parent = BossHudFrame

	local BossHpTrack = Instance.new("Frame")
	BossHpTrack.Size = UDim2.fromScale(0.84, 0.44)
	BossHpTrack.Position = UDim2.fromScale(0.08, 0.28)
	BossHpTrack.BackgroundColor3 = Color3.fromRGB(16, 10, 18)
	BossHpTrack.BackgroundTransparency = 0.2
	BossHpTrack.BorderSizePixel = 0
	BossHpTrack.ZIndex = 14
	BossHpTrack.Parent = BossBarSprite
	addCorner(BossHpTrack, 6)

	local BossHpFill = Instance.new("Frame")
	BossHpFill.Size = UDim2.fromScale(1, 1)
	BossHpFill.BackgroundColor3 = THEME.Danger
	BossHpFill.BorderSizePixel = 0
	BossHpFill.ZIndex = 15
	BossHpFill.Parent = BossHpTrack
	addCorner(BossHpFill, 6)

	local BossShieldFill = Instance.new("Frame")
	BossShieldFill.Size = UDim2.fromScale(0, 1)
	BossShieldFill.BackgroundColor3 = THEME.CyanGlow
	BossShieldFill.BackgroundTransparency = 0.25
	BossShieldFill.BorderSizePixel = 0
	BossShieldFill.ZIndex = 16
	BossShieldFill.Parent = BossHpTrack
	addCorner(BossShieldFill, 6)

	local BossHudHpText = createText(BossHpTrack, {
		Text = "0 / 0",
		Color = THEME.TextMain,
		Font = FONTS.Arcade,
		TextSize = 11,
		Scaled = true,
		ZIndex = 17,
	})

	local BossRageTrack = Instance.new("Frame")
	BossRageTrack.Size = UDim2.fromScale(0.60, 0.10)
	BossRageTrack.Position = UDim2.fromScale(0.08, 0.90)
	BossRageTrack.BackgroundColor3 = Color3.fromRGB(12, 14, 24)
	BossRageTrack.BorderSizePixel = 0
	BossRageTrack.ZIndex = 13
	BossRageTrack.Parent = BossHudFrame
	addCorner(BossRageTrack, 99)

	local BossRageFill = Instance.new("Frame")
	BossRageFill.Size = UDim2.fromScale(0, 1)
	BossRageFill.BackgroundColor3 = Color3.fromRGB(249, 115, 22)
	BossRageFill.BorderSizePixel = 0
	BossRageFill.ZIndex = 14
	BossRageFill.Parent = BossRageTrack
	addCorner(BossRageFill, 99)

	local BossDebuffText = createText(BossHudFrame, {
		Text = "",
		Size = UDim2.fromScale(0.30, 0.16),
		Position = UDim2.fromScale(0.70, 0.86),
		Color = Color3.fromRGB(244, 114, 182),
		Font = FONTS.Heading,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Right,
		Scaled = true,
		ZIndex = 14,
	})

	local BossWarningBanner = Instance.new("Frame")
	BossWarningBanner.AnchorPoint = Vector2.new(0.5, 0.5)
	BossWarningBanner.Position = UDim2.fromScale(0.5, 0.28)
	BossWarningBanner.Size = UDim2.fromScale(0.46, 0.11)
	BossWarningBanner.BackgroundColor3 = Color3.fromRGB(48, 10, 18)
	BossWarningBanner.BackgroundTransparency = 0.14
	BossWarningBanner.BorderSizePixel = 0
	BossWarningBanner.Visible = false
	BossWarningBanner.ZIndex = 55
	BossWarningBanner.Parent = Root
	addCorner(BossWarningBanner, 10)
	addPixelStroke(BossWarningBanner, THEME.Danger, 2, 0.15)

	local BossWarnTitle = createText(BossWarningBanner, {
		Text = "WARNING · BOSS CALAMITY",
		Size = UDim2.fromScale(0.94, 0.48),
		Position = UDim2.fromScale(0.03, 0.08),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 20,
		Scaled = true,
		ZIndex = 56,
	})
	applyEpicSerifStyle(BossWarnTitle, "Gold")

	local BossWarningSub = createText(BossWarningBanner, {
		Text = "Incoming Ultimate!",
		Size = UDim2.fromScale(0.94, 0.36),
		Position = UDim2.fromScale(0.03, 0.56),
		Color = THEME.TextMain,
		Font = FONTS.Heading,
		TextSize = 13,
		Scaled = true,
		ZIndex = 56,
	})

	HUD.BossHudFrame = BossHudFrame
	HUD.BossHudTitle = BossHudTitle
	HUD.BossRageText = BossRageText
	HUD.BossHpFill = BossHpFill
	HUD.BossShieldFill = BossShieldFill
	HUD.BossHudHpText = BossHudHpText
	HUD.BossRageFill = BossRageFill
	HUD.BossDebuffText = BossDebuffText
	HUD.BossWarningBanner = BossWarningBanner
	HUD.BossWarningSub = BossWarningSub
end

-- ==================== 2. LEFT-SIDE VERTICAL 4-HERO TEAM STRIP + TOGGLE (ZIndex = 15) ====================
type SquadCardRefs = {
	Button: ImageButton,
	FrameArt: ImageLabel,
	Portrait: ImageLabel,
	LevelChip: TextLabel,
	NameLabel: TextLabel,
	RarityTag: TextLabel,
	ElementBadge: ImageLabel,
	RoleBadge: ImageLabel,
	RoleText: TextLabel,
	HPFill: Frame,
	HPText: TextLabel,
	EnergyFill: Frame,
	ReadyHint: TextLabel,
}

do
	-- Shifted downward so the "SQUAD" header clears the Roblox top-left menu icon and player frame
	local TEAM_STRIP_OPEN_POS = UDim2.fromScale(0.015, 0.200)
	local TEAM_STRIP_CLOSED_POS = UDim2.fromScale(-0.24, 0.200)

	local TeamToggleBtn = Instance.new("TextButton")
	TeamToggleBtn.Name = "TeamStripToggleBtn"
	TeamToggleBtn.Position = UDim2.fromScale(0.015, 0.148)
	TeamToggleBtn.Size = UDim2.fromScale(0.105, 0.044)
	TeamToggleBtn.BackgroundTransparency = 1
	TeamToggleBtn.BorderSizePixel = 0
	TeamToggleBtn.Text = ""
	TeamToggleBtn.AutoButtonColor = false
	TeamToggleBtn.ZIndex = 17
	TeamToggleBtn.Parent = Root

	local TeamToggleBarArt = Instance.new("ImageLabel")
	TeamToggleBarArt.Name = "TeamToggleBarArt"
	TeamToggleBarArt.Size = UDim2.fromScale(1, 1)
	TeamToggleBarArt.ZIndex = 17
	applySideBarSprite(TeamToggleBarArt, "Blue")
	TeamToggleBarArt.Parent = TeamToggleBtn

	local TeamToggleLabel = createText(TeamToggleBtn, {
		Text = "SQUAD ▾",
		Size = UDim2.fromScale(0.86, 0.78),
		Position = UDim2.fromScale(0.07, 0.11),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 12,
		Scaled = true,
		ZIndex = 18,
	})
	TeamToggleLabel.TextStrokeTransparency = 0.15
	local toggleTc = Instance.new("UITextSizeConstraint")
	toggleTc.MinTextSize = 8
	toggleTc.MaxTextSize = 12
	toggleTc.Parent = TeamToggleLabel
	HUD.TeamToggleLabel = TeamToggleLabel

	local TeamStrip = Instance.new("Frame")
	TeamStrip.Name = "TeamStrip"
	TeamStrip.Position = TEAM_STRIP_OPEN_POS
	TeamStrip.Size = UDim2.fromScale(0.195, 0.54)
	TeamStrip.BackgroundTransparency = 1
	TeamStrip.BorderSizePixel = 0
	TeamStrip.ZIndex = 15
	TeamStrip.Parent = Root

	local stripLayout = Instance.new("UIListLayout")
	stripLayout.FillDirection = Enum.FillDirection.Vertical
	stripLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	stripLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	stripLayout.Padding = UDim.new(0.020, 0)
	stripLayout.SortOrder = Enum.SortOrder.LayoutOrder
	stripLayout.Parent = TeamStrip

	local function addTextOutline(lbl: TextLabel, thickness: number?)
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(6, 8, 16)
		st.Thickness = thickness or 1.6
		st.Transparency = 0.12
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.Parent = lbl
	end

	local SquadCards: { [number]: SquadCardRefs } = {}

	for slot = 1, 4 do
		-- Transparent click container; custom metallic frame sits at ZIndex = 5 over background/portrait/bars (ZIndex 2..3)
		local cardBtn = Instance.new("ImageButton")
		cardBtn.Name = "SquadCard_" .. tostring(slot)
		cardBtn.LayoutOrder = slot
		cardBtn.Size = UDim2.fromScale(1, 0.232)
		cardBtn.BackgroundTransparency = 1
		cardBtn.BorderSizePixel = 0
		cardBtn.Image = ""
		cardBtn.AutoButtonColor = false
		cardBtn.ClipsDescendants = false
		cardBtn.ZIndex = 16
		cardBtn.Parent = TeamStrip

		-- Dark inset backing behind metallic frame (ZIndex = 2)
		local cardBacking = Instance.new("Frame")
		cardBacking.Name = "CardBacking"
		cardBacking.Position = UDim2.fromScale(0.04, 0.10)
		cardBacking.Size = UDim2.fromScale(0.92, 0.80)
		cardBacking.BackgroundColor3 = Color3.fromRGB(12, 15, 24)
		cardBacking.BackgroundTransparency = 0.14
		cardBacking.BorderSizePixel = 0
		cardBacking.ZIndex = 2
		cardBacking.Parent = cardBtn
		addCorner(cardBacking, 10)

		-- Left Octagonal Face-Only Portrait Container (strict ClipsDescendants = true, ZIndex = 2)
		local portraitBox = Instance.new("Frame")
		portraitBox.Name = "PortraitClip"
		portraitBox.Position = UDim2.fromScale(0.06, 0.14)
		portraitBox.Size = UDim2.fromScale(0.21, 0.72)
		portraitBox.BackgroundColor3 = Color3.fromRGB(15, 18, 28)
		portraitBox.BackgroundTransparency = 0
		portraitBox.BorderSizePixel = 0
		portraitBox.ClipsDescendants = true
		portraitBox.ZIndex = 2
		portraitBox.Parent = cardBtn
		addCorner(portraitBox, 8)

		-- Zoomed & head-aligned character sprite (2.5x scale focusing strictly on face/head; never bleeds outside border)
		local portraitImg = Instance.new("ImageLabel")
		portraitImg.Name = "FacePortrait"
		portraitImg.AnchorPoint = Vector2.new(0.5, 0.16)
		portraitImg.Position = UDim2.fromScale(0.5, 0.24)
		portraitImg.Size = UDim2.fromScale(2.5, 2.5)
		portraitImg.BackgroundTransparency = 1
		portraitImg.BorderSizePixel = 0
		portraitImg.Visible = false
		portraitImg.ZIndex = 3
		portraitImg.Parent = portraitBox

		-- Top Bar Slot (HP Bar, strictly inset inside upper horizontal slot, ZIndex = 2..3)
		local hpTrack = Instance.new("Frame")
		hpTrack.Name = "HPBarSlot"
		hpTrack.Position = UDim2.fromScale(0.30, 0.27)
		hpTrack.Size = UDim2.fromScale(0.64, 0.18)
		hpTrack.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
		hpTrack.BackgroundTransparency = 0.08
		hpTrack.BorderSizePixel = 0
		hpTrack.ClipsDescendants = true
		hpTrack.ZIndex = 2
		hpTrack.Parent = cardBtn
		addCorner(hpTrack, 4)

		local hpFill = Instance.new("Frame")
		hpFill.Name = "HPFill"
		hpFill.Position = UDim2.fromScale(0, 0)
		hpFill.Size = UDim2.fromScale(1, 1)
		hpFill.BackgroundColor3 = Color3.fromRGB(34, 211, 153)
		hpFill.BorderSizePixel = 0
		hpFill.ZIndex = 3
		hpFill.Parent = hpTrack
		addCorner(hpFill, 4)
		local hpGrad = Instance.new("UIGradient")
		hpGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 197, 94)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 212, 191)),
		})
		hpGrad.Parent = hpFill

		-- Bottom Bar Slot (Energy / Ult Bar, strictly inset inside lower horizontal slot, ZIndex = 2..3)
		local enTrack = Instance.new("Frame")
		enTrack.Name = "EnergyBarSlot"
		enTrack.Position = UDim2.fromScale(0.30, 0.56)
		enTrack.Size = UDim2.fromScale(0.64, 0.18)
		enTrack.BackgroundColor3 = Color3.fromRGB(12, 14, 28)
		enTrack.BackgroundTransparency = 0.08
		enTrack.BorderSizePixel = 0
		enTrack.ClipsDescendants = true
		enTrack.ZIndex = 2
		enTrack.Parent = cardBtn
		addCorner(enTrack, 4)

		local enFill = Instance.new("Frame")
		enFill.Name = "EnergyFill"
		enFill.Position = UDim2.fromScale(0, 0)
		enFill.Size = UDim2.fromScale(0, 1)
		enFill.BackgroundColor3 = Color3.fromRGB(96, 165, 250)
		enFill.BorderSizePixel = 0
		enFill.ZIndex = 3
		enFill.Parent = enTrack
		addCorner(enFill, 4)

		-- Custom Metallic Squad Card Frame Overlay (ZIndex = 5, frames portrait & bars cleanly)
		local frameArt = Instance.new("ImageLabel")
		frameArt.Name = "CardFrameArt"
		frameArt.Size = UDim2.fromScale(1, 1)
		frameArt.Position = UDim2.fromScale(0, 0)
		frameArt.BackgroundTransparency = 1
		frameArt.BorderSizePixel = 0
		frameArt.Image = SUMMON_ASSETS.SQUAD_CARD_FRAME_ID
		frameArt.ScaleType = Enum.ScaleType.Stretch
		frameArt.ResampleMode = Enum.ResamplerMode.Default
		frameArt.ZIndex = 5
		frameArt.Parent = cardBtn

		-- Text Info Layer (ZIndex = 6, crisp over frame border & bars with dark UIStroke)
		local nameLabel = createText(cardBtn, {
			Name = "HeroNameLabel",
			Text = "Empty",
			Position = UDim2.fromScale(0.30, 0.05),
			Size = UDim2.fromScale(0.45, 0.19),
			Color = THEME.TextMuted,
			Font = FONTS.Heading,
			TextSize = 11,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 6,
		})
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
		addTextOutline(nameLabel, 1.8)

		local rarityTag = createText(cardBtn, {
			Name = "RarityTag",
			Text = "",
			Position = UDim2.fromScale(0.76, 0.05),
			Size = UDim2.fromScale(0.18, 0.19),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 10,
			AlignX = Enum.TextXAlignment.Right,
			Scaled = true,
			ZIndex = 6,
		})
		addTextOutline(rarityTag, 1.6)

		local levelChip = createText(cardBtn, {
			Name = "LevelChip",
			Text = "",
			Position = UDim2.fromScale(0.055, 0.68),
			Size = UDim2.fromScale(0.22, 0.20),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 10,
			AlignX = Enum.TextXAlignment.Left,
			AlignY = Enum.TextYAlignment.Bottom,
			Scaled = true,
			ZIndex = 6,
		})
		addTextOutline(levelChip, 1.8)

		local hpText = createText(cardBtn, {
			Name = "HPText",
			Text = "100%",
			Position = UDim2.fromScale(0.30, 0.27),
			Size = UDim2.fromScale(0.64, 0.18),
			Color = Color3.fromRGB(240, 253, 250),
			Font = FONTS.Arcade,
			TextSize = 9,
			Scaled = true,
			ZIndex = 6,
		})
		addTextOutline(hpText, 1.5)

		local readyHint = createText(cardBtn, {
			Name = "EnergyText",
			Text = "0%",
			Position = UDim2.fromScale(0.30, 0.56),
			Size = UDim2.fromScale(0.64, 0.18),
			Color = THEME.TextMain,
			Font = FONTS.Arcade,
			TextSize = 9,
			Scaled = true,
			ZIndex = 6,
		})
		addTextOutline(readyHint, 1.5)

		-- Hidden compatibility stubs (redundant role/element text intentionally hidden to keep battle card uncluttered)
		local elemBadge = Instance.new("ImageLabel")
		elemBadge.Size = UDim2.fromScale(0, 0)
		elemBadge.BackgroundTransparency = 1
		elemBadge.Visible = false
		elemBadge.Parent = cardBtn

		local roleBadge = Instance.new("ImageLabel")
		roleBadge.Size = UDim2.fromScale(0, 0)
		roleBadge.BackgroundTransparency = 1
		roleBadge.Visible = false
		roleBadge.Parent = cardBtn

		local roleText = createText(cardBtn, {
			Text = "",
			Size = UDim2.fromScale(0, 0),
			ZIndex = 6,
		})
		roleText.Visible = false

		cardBtn.MouseButton1Click:Connect(function()
			playUiSfx("ButtonClick")
			BattleCommand:FireServer({ Command = "CastUltimate", SlotIndex = slot })
		end)

		SquadCards[slot] = {
			Button = cardBtn,
			FrameArt = frameArt,
			Portrait = portraitImg,
			LevelChip = levelChip,
			NameLabel = nameLabel,
			RarityTag = rarityTag,
			ElementBadge = elemBadge,
			RoleBadge = roleBadge,
			RoleText = roleText,
			HPFill = hpFill,
			HPText = hpText,
			EnergyFill = enFill,
			ReadyHint = readyHint,
		}
	end

	HUD.TeamStrip = TeamStrip
	HUD.TeamToggleBtn = TeamToggleBtn
	HUD.TEAM_STRIP_OPEN_POS = TEAM_STRIP_OPEN_POS
	HUD.TEAM_STRIP_CLOSED_POS = TEAM_STRIP_CLOSED_POS
	HUD.SquadCards = SquadCards
end

-- ==================== 3. BOTTOM-RIGHT FRAMELESS MENU & SETTINGS (ZIndex = 20) ====================
do
	local CornerActions = Instance.new("Frame")
	CornerActions.Name = "CornerActions"
	CornerActions.Position = UDim2.fromScale(0.75, 0.87)
	CornerActions.Size = UDim2.fromScale(0.235, 0.105)
	CornerActions.BackgroundTransparency = 1
	CornerActions.BorderSizePixel = 0
	CornerActions.ZIndex = 20
	CornerActions.Parent = Root

	local cornerLayout = Instance.new("UIListLayout")
	cornerLayout.FillDirection = Enum.FillDirection.Horizontal
	cornerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	cornerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	cornerLayout.Padding = UDim.new(0.025, 0)
	cornerLayout.Parent = CornerActions

	-- MENU Sprite Button (MainUISheet: 608,406 · 252x85, frameless)
	local MenuBtn = Instance.new("ImageButton")
	MenuBtn.Name = "MenuBtn"
	MenuBtn.LayoutOrder = 1
	MenuBtn.Size = UDim2.fromScale(0.62, 1)
	MenuBtn.AutoButtonColor = false
	MenuBtn.ZIndex = 21
	applySprite(MenuBtn, MainUISheet, MAIN_RECTS.MenuBtn.Offset, MAIN_RECTS.MenuBtn.Size)
	MenuBtn.Parent = CornerActions

	local MenuNotifDot = Instance.new("Frame")
	MenuNotifDot.Size = UDim2.fromOffset(10, 10)
	MenuNotifDot.Position = UDim2.new(1, -14, 0, 6)
	MenuNotifDot.BackgroundColor3 = THEME.Danger
	MenuNotifDot.BorderSizePixel = 0
	MenuNotifDot.Visible = false
	MenuNotifDot.ZIndex = 23
	MenuNotifDot.Parent = MenuBtn
	addCorner(MenuNotifDot, 99)

	-- SETTINGS Sprite Button (MainUISheet: 864,408 · 144x82, frameless)
	local SettingsBtn = Instance.new("ImageButton")
	SettingsBtn.Name = "SettingsBtn"
	SettingsBtn.LayoutOrder = 2
	SettingsBtn.Size = UDim2.fromScale(0.35, 1)
	SettingsBtn.AutoButtonColor = false
	SettingsBtn.ZIndex = 21
	applySprite(SettingsBtn, MainUISheet, MAIN_RECTS.SettingsBtn.Offset, MAIN_RECTS.SettingsBtn.Size)
	SettingsBtn.Parent = CornerActions

	HUD.CornerActions = CornerActions
	HUD.MenuBtn = MenuBtn
	HUD.MenuNotifDot = MenuNotifDot
	HUD.SettingsBtn = SettingsBtn
end

-- ==================== 4. 40% RIGHT-SIDE TACTICAL BENTO DRAWER (ZIndex = 25) ====================
do
	local DRAWER_OPEN_POS = UDim2.fromScale(0.585, 0.11)
	local DRAWER_CLOSED_POS = UDim2.fromScale(1.04, 0.11)

	local BentoDrawer = Instance.new("Frame")
	BentoDrawer.Name = "BentoDrawer"
	BentoDrawer.Position = DRAWER_CLOSED_POS
	BentoDrawer.Size = UDim2.fromScale(0.40, 0.74)
	BentoDrawer.BackgroundColor3 = THEME.Drawer
	BentoDrawer.BackgroundTransparency = 0.22
	BentoDrawer.BorderSizePixel = 0
	BentoDrawer.Visible = false
	BentoDrawer.ZIndex = 25
	BentoDrawer.Parent = Root
	addCorner(BentoDrawer, 14)

	local BentoBody = Instance.new("Frame")
	BentoBody.Size = UDim2.fromScale(0.95, 0.95)
	BentoBody.Position = UDim2.fromScale(0.025, 0.025)
	BentoBody.BackgroundTransparency = 1
	BentoBody.ZIndex = 26
	BentoBody.Parent = BentoDrawer

	-- Tier 1 (Top 38% height, full drawer width): SUMMON Banner (SummonModeSheet: 25,30 · 970x465)
	local TileSummon = Instance.new("ImageButton")
	TileSummon.Name = "TileSummon"
	TileSummon.Position = UDim2.fromScale(0, 0)
	TileSummon.Size = UDim2.fromScale(1, 0.38)
	TileSummon.AutoButtonColor = false
	TileSummon.ZIndex = 27
	applySprite(TileSummon, BANNER_RECTS.Summon.Sheet, BANNER_RECTS.Summon.Offset, BANNER_RECTS.Summon.Size)
	TileSummon.Parent = BentoBody

	local TileSummonBadge = Instance.new("Frame")
	TileSummonBadge.Position = UDim2.fromScale(0.62, 0.74)
	TileSummonBadge.Size = UDim2.fromScale(0.35, 0.20)
	TileSummonBadge.BackgroundColor3 = THEME.Glass
	TileSummonBadge.BackgroundTransparency = 0.22
	TileSummonBadge.BorderSizePixel = 0
	TileSummonBadge.ZIndex = 28
	TileSummonBadge.Parent = TileSummon
	addCorner(TileSummonBadge, 8)

	local TileSummonBadgeText = createText(TileSummonBadge, {
		Text = "TICKETS: 0",
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 11,
		Scaled = true,
		ZIndex = 29,
	})

	-- Tier 2 (Middle 34% height, 2 columns): MODE & BATTLE/TEAM
	local TileModes = Instance.new("ImageButton")
	TileModes.Name = "TileModes"
	TileModes.Position = UDim2.fromScale(0, 0.40)
	TileModes.Size = UDim2.fromScale(0.49, 0.34)
	TileModes.AutoButtonColor = false
	TileModes.ZIndex = 27
	applySprite(TileModes, BANNER_RECTS.Mode.Sheet, BANNER_RECTS.Mode.Offset, BANNER_RECTS.Mode.Size)
	TileModes.Parent = BentoBody

	local TileModesProgress = createText(TileModes, {
		Text = "Wave 1",
		Size = UDim2.fromScale(0.86, 0.20),
		Position = UDim2.fromScale(0.07, 0.76),
		Color = THEME.CyanGlow,
		Font = FONTS.Arcade,
		TextSize = 11,
		Scaled = true,
		ZIndex = 28,
	})
	TileModesProgress.TextStrokeTransparency = 0.15

	local TileTeam = Instance.new("ImageButton")
	TileTeam.Name = "TileTeam"
	TileTeam.Position = UDim2.fromScale(0.51, 0.40)
	TileTeam.Size = UDim2.fromScale(0.49, 0.34)
	TileTeam.AutoButtonColor = false
	TileTeam.ZIndex = 27
	applySprite(TileTeam, BANNER_RECTS.BattleTeam.Sheet, BANNER_RECTS.BattleTeam.Offset, BANNER_RECTS.BattleTeam.Size)
	TileTeam.Parent = BentoBody

	local TileTeamCp = createText(TileTeam, {
		Text = "CP 0",
		Size = UDim2.fromScale(0.86, 0.22),
		Position = UDim2.fromScale(0.07, 0.74),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 12,
		Scaled = true,
		ZIndex = 28,
	})
	TileTeamCp.TextStrokeTransparency = 0.15

	-- Tier 3 (Bottom 24% height, 3 columns): UNITS, BAG, GEAR (MainUISheet sprites)
	local function createCompactSpriteTile(name: string, xScale: number, rect: { Offset: Vector2, Size: Vector2 }): (ImageButton, TextLabel)
		local tile = Instance.new("ImageButton")
		tile.Name = name
		tile.Position = UDim2.fromScale(xScale, 0.76)
		tile.Size = UDim2.fromScale(0.32, 0.24)
		tile.AutoButtonColor = false
		tile.ZIndex = 27
		applySprite(tile, MainUISheet, rect.Offset, rect.Size)
		tile.Parent = BentoBody

		local badge = createText(tile, {
			Text = "",
			Size = UDim2.fromOffset(22, 18),
			Position = UDim2.new(1, -24, 0, 4),
			Color = Color3.fromRGB(255, 255, 255),
			Font = FONTS.Arcade,
			TextSize = 10,
			Scaled = true,
			ZIndex = 29,
		})
		badge.BackgroundColor3 = THEME.Danger
		badge.BackgroundTransparency = 0
		badge.Visible = false
		addCorner(badge, 99)
		return tile, badge
	end

	local TileUnits, UnitsBadge = createCompactSpriteTile("TileUnits", 0, MAIN_RECTS.TileUnits)
	local TileBag, BagBadge = createCompactSpriteTile("TileBag", 0.34, MAIN_RECTS.TileBag)
	local TileGear, GearBadge = createCompactSpriteTile("TileGear", 0.68, MAIN_RECTS.TileGear)
	GearBadge.Visible = false

	HUD.DRAWER_OPEN_POS = DRAWER_OPEN_POS
	HUD.DRAWER_CLOSED_POS = DRAWER_CLOSED_POS
	HUD.BentoDrawer = BentoDrawer
	HUD.TileSummon = TileSummon
	HUD.TileSummonBadgeText = TileSummonBadgeText
	HUD.TileModes = TileModes
	HUD.TileModesProgress = TileModesProgress
	HUD.TileTeam = TileTeam
	HUD.TileTeamCp = TileTeamCp
	HUD.TileUnits = TileUnits
	HUD.UnitsBadge = UnitsBadge
	HUD.TileBag = TileBag
	HUD.BagBadge = BagBadge
	HUD.TileGear = TileGear
	HUD.GearBadge = GearBadge
end

-- ==================== 5. SUB-MODAL OVERLAY SYSTEM (ZIndex = 35) ====================
do
	local OverlayModal = Instance.new("Frame")
	OverlayModal.Name = "OverlayModal"
	OverlayModal.Size = UDim2.fromScale(1, 1)
	OverlayModal.BackgroundColor3 = Color3.fromRGB(5, 7, 14)
	OverlayModal.BackgroundTransparency = 0.42
	OverlayModal.BorderSizePixel = 0
	OverlayModal.Visible = false
	OverlayModal.ZIndex = 35
	OverlayModal.Parent = Root

	local ModalCard = Instance.new("Frame")
	ModalCard.Name = "ModalCard"
	ModalCard.AnchorPoint = Vector2.new(0.5, 0.5)
	ModalCard.Position = UDim2.fromScale(0.5, 0.53)
	ModalCard.Size = UDim2.fromScale(0.86, 0.84)
	ModalCard.BackgroundColor3 = THEME.Drawer
	ModalCard.BackgroundTransparency = 0.06
	ModalCard.BorderSizePixel = 0
	ModalCard.ZIndex = 36
	ModalCard.Parent = OverlayModal
	addCorner(ModalCard, 14)
	addPixelStroke(ModalCard, THEME.Gold, 1.8, 0.3)

	local ModalFrameOrnament = Instance.new("ImageLabel")
	ModalFrameOrnament.Size = UDim2.fromScale(1, 1)
	ModalFrameOrnament.ImageTransparency = 0.75
	ModalFrameOrnament.ZIndex = 36
	applyAtlasRect(ModalFrameOrnament, "MainModalFrame", true)
	ModalFrameOrnament.Parent = ModalCard

	local ModalHeaderBar = Instance.new("Frame")
	ModalHeaderBar.Size = UDim2.fromScale(0.95, 0.105)
	ModalHeaderBar.Position = UDim2.fromScale(0.025, 0.02)
	ModalHeaderBar.BackgroundTransparency = 1
	ModalHeaderBar.ZIndex = 38
	ModalHeaderBar.Parent = ModalCard

	local ModalHeader = createText(ModalHeaderBar, {
		Text = "COMMAND CENTER",
		Size = UDim2.fromScale(0.86, 0.90),
		Position = UDim2.fromScale(0.01, 0.05),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 22,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 39,
	})
	ModalHeader.TextTruncate = Enum.TextTruncate.AtEnd
	applyEpicSerifStyle(ModalHeader, "Gold")

	local ModalCloseBtn = createGlassButton(ModalHeaderBar, {
		Text = "[X]",
		Size = UDim2.fromScale(0.075, 0.82),
		Position = UDim2.fromScale(0.925, 0.09),
		Color = Color3.fromRGB(78, 22, 34),
		BorderColor = THEME.Danger,
		TextColor = THEME.TextMain,
		TextSize = 14,
		ZIndex = 39,
	})

	local ModalBody = Instance.new("Frame")
	ModalBody.Name = "ModalBody"
	ModalBody.Size = UDim2.fromScale(0.95, 0.835)
	ModalBody.Position = UDim2.fromScale(0.025, 0.14)
	ModalBody.BackgroundTransparency = 1
	ModalBody.ClipsDescendants = true
	ModalBody.ZIndex = 38
	ModalBody.Parent = ModalCard

	HUD.OverlayModal = OverlayModal
	HUD.ModalCard = ModalCard
	HUD.ModalHeader = ModalHeader
	HUD.ModalCloseBtn = ModalCloseBtn
	HUD.ModalBody = ModalBody
end

-- ==================== BOSS VICTORY OVERLAY (ZIndex = 60) ====================
do
	local BossVictoryOverlay = Instance.new("Frame")
	BossVictoryOverlay.Name = "BossVictoryOverlay"
	BossVictoryOverlay.Size = UDim2.fromScale(1, 1)
	BossVictoryOverlay.BackgroundColor3 = Color3.fromRGB(4, 6, 12)
	BossVictoryOverlay.BackgroundTransparency = 0.35
	BossVictoryOverlay.BorderSizePixel = 0
	BossVictoryOverlay.Visible = false
	BossVictoryOverlay.ZIndex = 60
	BossVictoryOverlay.Parent = Root

	local BossVictoryCard = Instance.new("Frame")
	BossVictoryCard.AnchorPoint = Vector2.new(0.5, 0.5)
	BossVictoryCard.Position = UDim2.fromScale(0.5, 0.5)
	BossVictoryCard.Size = UDim2.fromScale(0.46, 0.62)
	BossVictoryCard.BackgroundColor3 = THEME.Drawer
	BossVictoryCard.BackgroundTransparency = 0.08
	BossVictoryCard.BorderSizePixel = 0
	BossVictoryCard.ZIndex = 61
	BossVictoryCard.Parent = BossVictoryOverlay
	addCorner(BossVictoryCard, 14)
	addPixelStroke(BossVictoryCard, THEME.Gold, 2, 0.2)

	local VicFrameArt = Instance.new("ImageLabel")
	VicFrameArt.Size = UDim2.fromScale(1, 1)
	VicFrameArt.ImageTransparency = 0.7
	VicFrameArt.ZIndex = 61
	applyAtlasRect(VicFrameArt, "VictoryModalFrame", true)
	VicFrameArt.Parent = BossVictoryCard

	local VicTitle = createText(BossVictoryCard, {
		Text = "VICTORY",
		Size = UDim2.fromScale(0.9, 0.16),
		Position = UDim2.fromScale(0.05, 0.05),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 30,
		Scaled = true,
		ZIndex = 62,
	})
	applyEpicSerifStyle(VicTitle, "Gold")

	local BossVictorySub = createText(BossVictoryCard, {
		Text = "Elemental Raid Cleared",
		Size = UDim2.fromScale(0.9, 0.09),
		Position = UDim2.fromScale(0.05, 0.21),
		Color = THEME.CyanGlow,
		Font = FONTS.Heading,
		TextSize = 14,
		Scaled = true,
		ZIndex = 62,
	})

	local BossVictoryLootText = createText(BossVictoryCard, {
		Text = "",
		Size = UDim2.fromScale(0.88, 0.36),
		Position = UDim2.fromScale(0.06, 0.33),
		Color = THEME.TextMain,
		Font = FONTS.Body,
		TextSize = 14,
		Wrap = true,
		Scaled = true,
		ZIndex = 62,
	})

	local NextWaveBtn = createGlassButton(BossVictoryCard, {
		Text = "Next Wave",
		Size = UDim2.fromScale(0.42, 0.14),
		Position = UDim2.fromScale(0.06, 0.77),
		Color = Color3.fromRGB(26, 66, 52),
		BorderColor = THEME.HP,
		TextSize = 13,
		ZIndex = 63,
	})

	local RepeatWaveBtn = createGlassButton(BossVictoryCard, {
		Text = "Repeat Wave",
		Size = UDim2.fromScale(0.42, 0.14),
		Position = UDim2.fromScale(0.52, 0.77),
		Color = Color3.fromRGB(48, 34, 68),
		BorderColor = THEME.Gold,
		TextSize = 13,
		ZIndex = 63,
	})

	HUD.BossVictoryOverlay = BossVictoryOverlay
	HUD.BossVictoryCard = BossVictoryCard
	HUD.BossVictorySub = BossVictorySub
	HUD.BossVictoryLootText = BossVictoryLootText
	HUD.NextWaveBtn = NextWaveBtn
	HUD.RepeatWaveBtn = RepeatWaveBtn
end

-- ==================== GACHA REVEAL OVERLAY (ZIndex = 120..135) ====================
do
	local GachaCutsceneOverlay = Instance.new("Frame")
	GachaCutsceneOverlay.Name = "GachaCutsceneOverlay"
	GachaCutsceneOverlay.Size = UDim2.fromScale(1, 1)
	GachaCutsceneOverlay.BackgroundColor3 = Color3.fromRGB(4, 6, 14)
	GachaCutsceneOverlay.BackgroundTransparency = 1
	GachaCutsceneOverlay.BorderSizePixel = 0
	GachaCutsceneOverlay.Active = true
	GachaCutsceneOverlay.Visible = false
	GachaCutsceneOverlay.ZIndex = 120
	GachaCutsceneOverlay.Parent = Root

	local CutsceneVfxLayer = Instance.new("Frame")
	CutsceneVfxLayer.Name = "CutsceneVfxLayer"
	CutsceneVfxLayer.Size = UDim2.fromScale(1, 1)
	CutsceneVfxLayer.BackgroundTransparency = 1
	CutsceneVfxLayer.ClipsDescendants = true
	CutsceneVfxLayer.ZIndex = 121
	CutsceneVfxLayer.Parent = GachaCutsceneOverlay

	local GachaSummaryBar = Instance.new("Frame")
	GachaSummaryBar.Name = "GachaSummaryBar"
	GachaSummaryBar.AnchorPoint = Vector2.new(0.5, 0.5)
	GachaSummaryBar.Position = UDim2.fromScale(0.5, 0.085)
	GachaSummaryBar.Size = UDim2.fromScale(0.70, 0.068)
	GachaSummaryBar.BackgroundColor3 = Color3.fromRGB(12, 16, 30)
	GachaSummaryBar.BackgroundTransparency = 0.22
	GachaSummaryBar.BorderSizePixel = 0
	GachaSummaryBar.Visible = false
	GachaSummaryBar.ZIndex = 132
	GachaSummaryBar.Parent = GachaCutsceneOverlay
	addCorner(GachaSummaryBar, 10)
	addPixelStroke(GachaSummaryBar, THEME.Gold, 1.2, 0.35)

	local GachaResultsHolder = Instance.new("Frame")
	GachaResultsHolder.Name = "GachaResultsHolder"
	GachaResultsHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	GachaResultsHolder.Position = UDim2.fromScale(0.5, 0.50)
	GachaResultsHolder.Size = UDim2.fromScale(0.95, 0.70)
	GachaResultsHolder.BackgroundTransparency = 1
	GachaResultsHolder.ZIndex = 130
	GachaResultsHolder.Parent = GachaCutsceneOverlay

	local GachaCloseBtn: TextButton
	local GachaSkipBtn: TextButton

	GachaCloseBtn = createGlassButton(GachaCutsceneOverlay, {
		Text = "CONFIRM",
		Size = UDim2.fromScale(0.22, 0.085),
		Position = UDim2.fromScale(0.39, 0.86),
		Color = Color3.fromRGB(34, 66, 98),
		BorderColor = THEME.GoldBright,
		TextSize = 15,
		ZIndex = 144,
		OnClick = function()
			if HUD.StopGachaRenderLoop then
				HUD.StopGachaRenderLoop(true)
			end
			if HUD.RestoreCutsceneBackdrop then
				HUD.RestoreCutsceneBackdrop()
			end
			if GachaCutsceneOverlay then GachaCutsceneOverlay.Visible = false end
			if GachaSummaryBar then GachaSummaryBar.Visible = false end
			if GachaCloseBtn then GachaCloseBtn.Visible = false end
			if GachaSkipBtn then GachaSkipBtn.Visible = false end
			if GachaCutsceneOverlay then
				local strayCatcher = GachaCutsceneOverlay:FindFirstChild("OneTapRevealCatcher")
				if strayCatcher then strayCatcher:Destroy() end
			end
			if CutsceneVfxLayer then
				for _, c in ipairs(CutsceneVfxLayer:GetChildren()) do c:Destroy() end
			end
			if GachaResultsHolder then
				for _, c in ipairs(GachaResultsHolder:GetChildren()) do c:Destroy() end
			end
		end,
	})
	GachaCloseBtn.Visible = false

	GachaSkipBtn = createGlassButton(GachaCutsceneOverlay, {
		Text = "SKIP >>",
		Size = UDim2.fromScale(0.105, 0.06),
		Position = UDim2.fromScale(0.87, 0.035),
		Color = Color3.fromRGB(22, 28, 48),
		BorderColor = THEME.Gold,
		TextColor = THEME.GoldBright,
		TextSize = 13,
		ZIndex = 145,
	})
	GachaSkipBtn.Visible = false

	HUD.GachaCutsceneOverlay = GachaCutsceneOverlay
	HUD.CutsceneVfxLayer = CutsceneVfxLayer
	HUD.GachaSummaryBar = GachaSummaryBar
	HUD.GachaResultsHolder = GachaResultsHolder
	HUD.GachaCloseBtn = GachaCloseBtn
	HUD.GachaSkipBtn = GachaSkipBtn
end

-- ==================== UNIT DETAILS FULLSCREEN OVERLAY (ZIndex = 40..55) ====================
do
	-- Exact verified coordinates for downscaled 1024x463 UNIT_UI_KIT_ID (rbxassetid://71827530076152)
	local UNIT_UI_KIT_RECTS: { [string]: { Offset: Vector2, Size: Vector2, SliceCenter: Rect? } } = {
		MainPanel = { Offset = Vector2.new(11, 5), Size = Vector2.new(517, 333), SliceCenter = Rect.new(48, 48, 469, 285) },
		BackPill = { Offset = Vector2.new(542, 25), Size = Vector2.new(114, 43), SliceCenter = Rect.new(20, 12, 94, 31) },
		TopRibbon = { Offset = Vector2.new(546, 79), Size = Vector2.new(462, 40), SliceCenter = Rect.new(70, 10, 392, 30) },
		BottomDockFrame = { Offset = Vector2.new(539, 129), Size = Vector2.new(474, 67), SliceCenter = Rect.new(44, 16, 430, 51) },
		SquareSlot = { Offset = Vector2.new(13, 347), Size = Vector2.new(90, 93), SliceCenter = Rect.new(18, 18, 72, 75) },
		DangerBtn = { Offset = Vector2.new(476, 366), Size = Vector2.new(178, 59), SliceCenter = Rect.new(26, 14, 152, 45) },
		PrimaryBtn = { Offset = Vector2.new(674, 366), Size = Vector2.new(166, 59), SliceCenter = Rect.new(26, 14, 140, 45) },
		SecondaryBtn = { Offset = Vector2.new(855, 367), Size = Vector2.new(158, 58), SliceCenter = Rect.new(26, 14, 132, 44) },
	}

	local function applyUnitKitSprite(img: ImageLabel | ImageButton, rectKey: string, useSlice: boolean?)
		local rect = UNIT_UI_KIT_RECTS[rectKey]
		if not rect then return end
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = UNIT_UI_KIT_ID
		img.ImageTransparency = 0
		img.ResampleMode = Enum.ResamplerMode.Default
		img.ImageRectOffset = rect.Offset
		img.ImageRectSize = rect.Size
		if useSlice and rect.SliceCenter then
			img.ScaleType = Enum.ScaleType.Slice
			img.SliceCenter = rect.SliceCenter
		else
			img.ScaleType = Enum.ScaleType.Fit
		end
	end

	local function createUnitKitButton(parent: Instance, props: {
		Text: string,
		RectKey: string,
		Size: UDim2,
		Position: UDim2,
		AnchorPoint: Vector2?,
		TextColor: Color3?,
		TextSize: number?,
		ZIndex: number?,
		OnClick: (() -> ())?,
	}): (ImageButton, TextLabel)
		local btn = Instance.new("ImageButton")
		btn.Size = props.Size
		btn.Position = props.Position
		btn.AnchorPoint = props.AnchorPoint or Vector2.zero
		btn.AutoButtonColor = true
		btn.ZIndex = props.ZIndex or 46
		applyUnitKitSprite(btn, props.RectKey, true)
		btn.Parent = parent

		local lbl = createText(btn, {
			Text = props.Text,
			Size = UDim2.fromScale(0.88, 0.72),
			Position = UDim2.fromScale(0.06, 0.14),
			Color = props.TextColor or THEME.GoldBright,
			Font = FONTS.Heading,
			TextSize = props.TextSize or 13,
			Scaled = true,
			ZIndex = (props.ZIndex or 46) + 1,
		})
		lbl.TextStrokeTransparency = 0.25

		if props.OnClick then
			btn.MouseButton1Click:Connect(function()
				playUiSfx("ButtonClick")
				props.OnClick()
			end)
		end
		return btn, lbl
	end

	local UnitDetailsScreen = Instance.new("Frame")
	UnitDetailsScreen.Name = "UnitDetailsScreen"
	UnitDetailsScreen.Size = UDim2.fromScale(1, 1)
	UnitDetailsScreen.BackgroundColor3 = THEME.Canvas
	UnitDetailsScreen.BorderSizePixel = 0
	UnitDetailsScreen.Visible = false
	UnitDetailsScreen.ZIndex = 40
	UnitDetailsScreen.Parent = Root

	local UnitBgImage = Instance.new("ImageLabel")
	UnitBgImage.Name = "UnitBgImage"
	UnitBgImage.Size = UDim2.fromScale(1, 1)
	UnitBgImage.BackgroundTransparency = 1
	UnitBgImage.Image = UNIT_BG_ID
	UnitBgImage.ScaleType = Enum.ScaleType.Crop
	UnitBgImage.ZIndex = 40
	UnitBgImage.Parent = UnitDetailsScreen

	local UnitBgVignette = Instance.new("Frame")
	UnitBgVignette.Name = "UnitBgVignette"
	UnitBgVignette.Size = UDim2.fromScale(1, 1)
	UnitBgVignette.BackgroundColor3 = Color3.fromRGB(6, 9, 18)
	UnitBgVignette.BackgroundTransparency = 0.35
	UnitBgVignette.BorderSizePixel = 0
	UnitBgVignette.ZIndex = 41
	UnitBgVignette.Parent = UnitDetailsScreen

	-- Zone 1: Top Navigation Bar (Height: 9%)
	local UnitTopNav = Instance.new("Frame")
	UnitTopNav.Name = "UnitTopNav"
	UnitTopNav.Position = UDim2.fromScale(0.015, 0.01)
	UnitTopNav.Size = UDim2.fromScale(0.97, 0.085)
	UnitTopNav.BackgroundTransparency = 1
	UnitTopNav.ZIndex = 44
	UnitTopNav.Parent = UnitDetailsScreen

	local UnitBackBtn = createUnitKitButton(UnitTopNav, {
		Text = "← BACK",
		RectKey = "BackPill",
		Position = UDim2.new(0, 134, 0.08, 0),
		Size = UDim2.fromOffset(118, 38),
		TextColor = THEME.GoldBright,
		TextSize = 13,
		ZIndex = 45,
	})

	local UnitRibbonBanner = Instance.new("ImageLabel")
	UnitRibbonBanner.Name = "UnitRibbonBanner"
	UnitRibbonBanner.AnchorPoint = Vector2.new(0.5, 0.5)
	UnitRibbonBanner.Position = UDim2.fromScale(0.5, 0.5)
	UnitRibbonBanner.Size = UDim2.fromScale(0.32, 0.88)
	UnitRibbonBanner.ZIndex = 45
	applyUnitKitSprite(UnitRibbonBanner, "TopRibbon", true)
	UnitRibbonBanner.Parent = UnitTopNav

	local UnitRibbonTitle = createText(UnitRibbonBanner, {
		Text = "UNIT DETAILS",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.80, 0.68),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 22,
		Scaled = true,
		ZIndex = 46,
	})
	applyEpicSerifStyle(UnitRibbonTitle, "Gold")

	local UnitTopRight = Instance.new("Frame")
	UnitTopRight.Position = UDim2.fromScale(0.67, 0.10)
	UnitTopRight.Size = UDim2.fromScale(0.325, 0.80)
	UnitTopRight.BackgroundTransparency = 1
	UnitTopRight.ZIndex = 45
	UnitTopRight.Parent = UnitTopNav

	local unitTopLayout = Instance.new("UIListLayout")
	unitTopLayout.FillDirection = Enum.FillDirection.Horizontal
	unitTopLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	unitTopLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	unitTopLayout.Padding = UDim.new(0.015, 0)
	unitTopLayout.SortOrder = Enum.SortOrder.LayoutOrder
	unitTopLayout.Parent = UnitTopRight

	local function createUnitCurrencyBar(order: number, kind: string): TextLabel
		local bar = Instance.new("ImageLabel")
		bar.Name = kind .. "UnitCurrencyBar"
		bar.LayoutOrder = order
		bar.Size = UDim2.fromScale(0.30, 0.90)
		bar.ZIndex = 45
		applyCurrencyBarSprite(bar, kind)
		bar.Parent = UnitTopRight

		local lbl = createText(bar, {
			Text = "0",
			Size = UDim2.fromScale(0.62, 0.72),
			Position = UDim2.fromScale(0.30, 0.14),
			Color = THEME.TextMain,
			Font = FONTS.Arcade,
			TextSize = 12,
			AlignX = Enum.TextXAlignment.Right,
			Scaled = true,
			ZIndex = 46,
		})
		lbl.TextStrokeTransparency = 0.15
		local tc = Instance.new("UITextSizeConstraint")
		tc.MinTextSize = 8
		tc.MaxTextSize = 13
		tc.Parent = lbl
		return lbl
	end

	local function createUnitCurrencyPill(order: number, rectKey: string): TextLabel
		local pill = Instance.new("Frame")
		pill.LayoutOrder = order
		pill.Size = UDim2.fromScale(0.23, 0.90)
		pill.BackgroundColor3 = THEME.Glass
		pill.BackgroundTransparency = 0.24
		pill.BorderSizePixel = 0
		pill.ZIndex = 45
		pill.Parent = UnitTopRight
		addCorner(pill, 10)
		addPixelStroke(pill, THEME.Gold, 1, 0.48)

		local icon = Instance.new("ImageLabel")
		icon.Size = UDim2.fromScale(0.30, 0.70)
		icon.Position = UDim2.fromScale(0.06, 0.15)
		icon.ZIndex = 46
		applyAtlasRect(icon, rectKey, false)
		icon.Parent = pill

		return createText(pill, {
			Text = "0",
			Size = UDim2.fromScale(0.58, 0.78),
			Position = UDim2.fromScale(0.38, 0.11),
			Color = THEME.TextMain,
			Font = FONTS.Arcade,
			TextSize = 12,
			AlignX = Enum.TextXAlignment.Right,
			Scaled = true,
			ZIndex = 46,
		})
	end

	local UnitGemsLabel = createUnitCurrencyBar(1, "Gems")
	local UnitGoldLabel = createUnitCurrencyBar(2, "Gold")
	local UnitTicketsLabel = createUnitCurrencyPill(3, "CurrencyTicket")

	local UnitCloseXBtn = createGlassButton(UnitTopRight, {
		Text = "X",
		Size = UDim2.fromScale(0.105, 0.90),
		Color = Color3.fromRGB(92, 22, 34),
		BorderColor = THEME.Danger,
		TextColor = THEME.TextMain,
		TextSize = 14,
		ZIndex = 46,
	})
	UnitCloseXBtn.LayoutOrder = 4

	-- Zone 2A: Left Floating Panel - GEAR (Width: 27%, X: 2%, Y: 10%..72%)
	local UnitGearPanel = Instance.new("ImageLabel")
	UnitGearPanel.Name = "UnitGearPanel"
	UnitGearPanel.Position = UDim2.fromScale(0.02, 0.105)
	UnitGearPanel.Size = UDim2.fromScale(0.27, 0.615)
	UnitGearPanel.ZIndex = 43
	applyUnitKitSprite(UnitGearPanel, "MainPanel", true)
	UnitGearPanel.Parent = UnitDetailsScreen

	local UnitGearBackdrop = Instance.new("Frame")
	UnitGearBackdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	UnitGearBackdrop.Position = UDim2.fromScale(0.5, 0.5)
	UnitGearBackdrop.Size = UDim2.new(1, -24, 1, -28)
	UnitGearBackdrop.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
	UnitGearBackdrop.BackgroundTransparency = 0.28
	UnitGearBackdrop.BorderSizePixel = 0
	UnitGearBackdrop.ZIndex = 43
	UnitGearBackdrop.Parent = UnitGearPanel
	addCorner(UnitGearBackdrop, 10)

	local UnitGearTab = Instance.new("ImageLabel")
	UnitGearTab.AnchorPoint = Vector2.new(0.5, 0.42)
	UnitGearTab.Position = UDim2.fromScale(0.5, 0)
	UnitGearTab.Size = UDim2.fromScale(0.54, 0.095)
	UnitGearTab.ZIndex = 46
	applyUnitKitSprite(UnitGearTab, "TopRibbon", true)
	UnitGearTab.Parent = UnitGearPanel

	local UnitGearTabText = createText(UnitGearTab, {
		Text = "GEAR",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.80, 0.68),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 15,
		Scaled = true,
		ZIndex = 47,
	})
	applyEpicSerifStyle(UnitGearTabText, "Gold")

	local UnitGearSetLabel = createText(UnitGearPanel, {
		Text = "No Active Set",
		Size = UDim2.fromScale(0.88, 0.065),
		Position = UDim2.fromScale(0.06, 0.072),
		Color = THEME.CyanGlow,
		Font = FONTS.Heading,
		TextSize = 11,
		Scaled = true,
		ZIndex = 45,
	})

	local UnitGearSlotsHolder = Instance.new("Frame")
	UnitGearSlotsHolder.Size = UDim2.fromScale(0.90, 0.68)
	UnitGearSlotsHolder.Position = UDim2.fromScale(0.05, 0.145)
	UnitGearSlotsHolder.BackgroundTransparency = 1
	UnitGearSlotsHolder.ZIndex = 44
	UnitGearSlotsHolder.Parent = UnitGearPanel

	local GearSlotCards: { [string]: {
		Button: ImageButton,
		Icon: ImageLabel,
		LevelLabel: TextLabel,
		NameLabel: TextLabel,
		StatLabel: TextLabel,
		EmptyPlus: TextLabel,
	} } = {}

	local GEAR_SLOT_LAYOUT = {
		{ Key = "Weapon", Title = "OFFENSE", Pos = UDim2.fromScale(0.26, 0.01) },
		{ Key = "Relic", Title = "ACCESSORY", Pos = UDim2.fromScale(0.74, 0.01) },
		{ Key = "Armor", Title = "TANK", Pos = UDim2.fromScale(0.50, 0.505) },
	}

	for _, slotMeta in ipairs(GEAR_SLOT_LAYOUT) do
		local wrap = Instance.new("Frame")
		wrap.AnchorPoint = Vector2.new(0.5, 0)
		wrap.Position = slotMeta.Pos
		wrap.Size = UDim2.fromScale(0.45, 0.48)
		wrap.BackgroundTransparency = 1
		wrap.ZIndex = 44
		wrap.Parent = UnitGearSlotsHolder

		createText(wrap, {
			Text = slotMeta.Title,
			Size = UDim2.fromScale(1, 0.14),
			Position = UDim2.fromScale(0, 0),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 11,
			Scaled = true,
			ZIndex = 45,
		})

		-- Dark socket behind the ornate frame as a sibling (Sibling ZIndexBehavior keeps 45 strictly behind 46)
		local slotBack = Instance.new("Frame")
		slotBack.AnchorPoint = Vector2.new(0.5, 0.5)
		slotBack.Position = UDim2.fromScale(0.5, 0.405)
		slotBack.Size = UDim2.fromScale(0.56, 0.42)
		slotBack.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
		slotBack.BackgroundTransparency = 0.22
		slotBack.BorderSizePixel = 0
		slotBack.ZIndex = 45
		slotBack.Parent = wrap
		addCorner(slotBack, 6)
		local backRatio = Instance.new("UIAspectRatioConstraint")
		backRatio.AspectRatio = 1
		backRatio.DominantAxis = Enum.DominantAxis.Height
		backRatio.Parent = slotBack

		local slotBtn = Instance.new("ImageButton")
		slotBtn.AnchorPoint = Vector2.new(0.5, 0.5)
		slotBtn.Position = UDim2.fromScale(0.5, 0.405)
		slotBtn.Size = UDim2.fromScale(0.70, 0.52)
		slotBtn.AutoButtonColor = true
		slotBtn.ZIndex = 46
		applyUnitKitSprite(slotBtn, "SquareSlot", true)
		slotBtn.Parent = wrap
		local slotRatio = Instance.new("UIAspectRatioConstraint")
		slotRatio.AspectRatio = 1
		slotRatio.DominantAxis = Enum.DominantAxis.Height
		slotRatio.Parent = slotBtn

		local icon = Instance.new("ImageLabel")
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, 0.5)
		icon.Size = UDim2.fromScale(0.72, 0.72)
		icon.BackgroundTransparency = 1
		icon.Image = GEAR_SHEET_1_ID
		icon.ImageTransparency = 0
		icon.ScaleType = Enum.ScaleType.Fit
		icon.ResampleMode = Enum.ResamplerMode.Default
		icon.Visible = false
		icon.ZIndex = 47
		icon.Parent = slotBtn

		local emptyPlus = createText(slotBtn, {
			Text = "+",
			Size = UDim2.fromScale(0.72, 0.72),
			Position = UDim2.fromScale(0.14, 0.14),
			Color = THEME.TextMuted,
			Font = FONTS.Arcade,
			TextSize = 22,
			Scaled = true,
			ZIndex = 47,
		})

		local lvChip = createText(slotBtn, {
			Text = "",
			Size = UDim2.fromScale(0.46, 0.25),
			Position = UDim2.fromScale(0.46, 0.69),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 10,
			AlignX = Enum.TextXAlignment.Right,
			Scaled = true,
			ZIndex = 48,
		})
		lvChip.TextStrokeTransparency = 0.08

		local nameLbl = createText(wrap, {
			Text = "Empty",
			Size = UDim2.fromScale(0.96, 0.14),
			Position = UDim2.fromScale(0.02, 0.69),
			Color = THEME.TextMain,
			Font = FONTS.Heading,
			TextSize = 10,
			Scaled = true,
			ZIndex = 45,
		})

		local statLbl = createText(wrap, {
			Text = "Tap to Equip",
			Size = UDim2.fromScale(0.96, 0.15),
			Position = UDim2.fromScale(0.02, 0.835),
			Color = THEME.CyanGlow,
			Font = FONTS.Body,
			TextSize = 9,
			Scaled = true,
			ZIndex = 45,
		})

		GearSlotCards[slotMeta.Key] = {
			Button = slotBtn,
			Icon = icon,
			LevelLabel = lvChip,
			NameLabel = nameLbl,
			StatLabel = statLbl,
			EmptyPlus = emptyPlus,
		}
	end

	local UnitGearBtnRow = Instance.new("Frame")
	UnitGearBtnRow.Size = UDim2.fromScale(0.90, 0.13)
	UnitGearBtnRow.Position = UDim2.fromScale(0.05, 0.84)
	UnitGearBtnRow.BackgroundTransparency = 1
	UnitGearBtnRow.ZIndex = 45
	UnitGearBtnRow.Parent = UnitGearPanel

	local UnitAutoEquipBtn = createUnitKitButton(UnitGearBtnRow, {
		Text = "AUTO EQUIP",
		RectKey = "PrimaryBtn",
		Position = UDim2.fromScale(0, 0.05),
		Size = UDim2.fromScale(0.48, 0.90),
		TextColor = THEME.GoldBright,
		TextSize = 12,
		ZIndex = 46,
	})

	local UnitGearUpgradeBtn = createUnitKitButton(UnitGearBtnRow, {
		Text = "UPGRADE",
		RectKey = "SecondaryBtn",
		Position = UDim2.fromScale(0.52, 0.05),
		Size = UDim2.fromScale(0.48, 0.90),
		TextColor = THEME.CyanGlow,
		TextSize = 12,
		ZIndex = 46,
	})

	-- Zone 2B: Center Hero Showcase Stage (Width: 40%, X: 30%, Y: 10%..72%)
	local UnitShowcaseStage = Instance.new("Frame")
	UnitShowcaseStage.Name = "UnitShowcaseStage"
	UnitShowcaseStage.Position = UDim2.fromScale(0.30, 0.105)
	UnitShowcaseStage.Size = UDim2.fromScale(0.40, 0.615)
	UnitShowcaseStage.BackgroundTransparency = 1
	UnitShowcaseStage.ZIndex = 44
	UnitShowcaseStage.Parent = UnitDetailsScreen

	local ShowcaseRarityTitle = createText(UnitShowcaseStage, {
		Text = "[UR] SOVEREIGN",
		Size = UDim2.fromScale(0.94, 0.065),
		Position = UDim2.fromScale(0.03, 0.01),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 13,
		Scaled = true,
		ZIndex = 46,
	})
	ShowcaseRarityTitle.TextStrokeTransparency = 0.2

	local ShowcaseHeroName = createText(UnitShowcaseStage, {
		Text = "HERO NAME",
		Size = UDim2.fromScale(0.96, 0.115),
		Position = UDim2.fromScale(0.02, 0.072),
		Color = Color3.fromRGB(255, 255, 255),
		Font = FONTS.EpicSerif,
		TextSize = 30,
		Scaled = true,
		ZIndex = 46,
	})
	applyEpicSerifStyle(ShowcaseHeroName, "Gold")

	local ShowcaseMetaRow = Instance.new("Frame")
	ShowcaseMetaRow.Position = UDim2.fromScale(0.14, 0.19)
	ShowcaseMetaRow.Size = UDim2.fromScale(0.72, 0.075)
	ShowcaseMetaRow.BackgroundTransparency = 1
	ShowcaseMetaRow.ZIndex = 45
	ShowcaseMetaRow.Parent = UnitShowcaseStage

	local metaLayout = Instance.new("UIListLayout")
	metaLayout.FillDirection = Enum.FillDirection.Horizontal
	metaLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	metaLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	metaLayout.Padding = UDim.new(0.03, 0)
	metaLayout.Parent = ShowcaseMetaRow

	local ShowcaseElemIcon = Instance.new("ImageLabel")
	ShowcaseElemIcon.Size = UDim2.fromOffset(24, 24)
	ShowcaseElemIcon.ZIndex = 46
	ShowcaseElemIcon.Parent = ShowcaseMetaRow

	local ShowcaseRoleIcon = Instance.new("ImageLabel")
	ShowcaseRoleIcon.Size = UDim2.fromOffset(24, 24)
	ShowcaseRoleIcon.ZIndex = 46
	ShowcaseRoleIcon.Parent = ShowcaseMetaRow

	local ShowcaseLevelText = createText(ShowcaseMetaRow, {
		Text = "LV. 1 / 20",
		Size = UDim2.fromOffset(120, 24),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 14,
		Scaled = true,
		ZIndex = 46,
	})
	ShowcaseLevelText.TextStrokeTransparency = 0.2

	local ShowcaseStarsLabel = createText(UnitShowcaseStage, {
		Text = "★ ☆ ☆ ☆ ☆ ☆",
		Size = UDim2.fromScale(0.84, 0.068),
		Position = UDim2.fromScale(0.08, 0.268),
		Color = Color3.fromRGB(250, 204, 21),
		Font = FONTS.Arcade,
		TextSize = 18,
		Scaled = true,
		ZIndex = 46,
	})
	ShowcaseStarsLabel.TextStrokeTransparency = 0.15

	-- Golden Magic Pedestal
	local PedestalOuter = Instance.new("Frame")
	PedestalOuter.AnchorPoint = Vector2.new(0.5, 0.5)
	PedestalOuter.Position = UDim2.fromScale(0.5, 0.725)
	PedestalOuter.Size = UDim2.fromScale(0.72, 0.18)
	PedestalOuter.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
	PedestalOuter.BackgroundTransparency = 0.80
	PedestalOuter.BorderSizePixel = 0
	PedestalOuter.ZIndex = 44
	PedestalOuter.Parent = UnitShowcaseStage
	addCorner(PedestalOuter, 999)
	addPixelStroke(PedestalOuter, THEME.GoldBright, 2.5, 0.12)

	local PedestalInner = Instance.new("Frame")
	PedestalInner.AnchorPoint = Vector2.new(0.5, 0.5)
	PedestalInner.Position = UDim2.fromScale(0.5, 0.5)
	PedestalInner.Size = UDim2.fromScale(0.74, 0.68)
	PedestalInner.BackgroundColor3 = Color3.fromRGB(254, 240, 138)
	PedestalInner.BackgroundTransparency = 0.72
	PedestalInner.BorderSizePixel = 0
	PedestalInner.ZIndex = 45
	PedestalInner.Parent = PedestalOuter
	addCorner(PedestalInner, 999)
	addPixelStroke(PedestalInner, THEME.CyanGlow, 1.5, 0.35)

	local ShowcaseHeroBasePos = UDim2.fromScale(0.5, 0.74)
	local ShowcaseHeroBaseSize = UDim2.fromScale(0.52, 0.44)

	local ShowcaseHeroSprite = Instance.new("ImageLabel")
	ShowcaseHeroSprite.Name = "ShowcaseHeroSprite"
	ShowcaseHeroSprite.AnchorPoint = Vector2.new(0.5, 1)
	ShowcaseHeroSprite.Position = ShowcaseHeroBasePos
	ShowcaseHeroSprite.Size = ShowcaseHeroBaseSize
	ShowcaseHeroSprite.BackgroundTransparency = 1
	ShowcaseHeroSprite.ScaleType = Enum.ScaleType.Fit
	ShowcaseHeroSprite.ResampleMode = Enum.ResamplerMode.Default
	ShowcaseHeroSprite.ZIndex = 46
	ShowcaseHeroSprite.Parent = UnitShowcaseStage

	local ShowcaseStatusBadge = createText(UnitShowcaseStage, {
		Text = "EQUIPPED · SLOT 1",
		Size = UDim2.fromScale(0.46, 0.06),
		Position = UDim2.fromScale(0.27, 0.785),
		Color = THEME.HP,
		Font = FONTS.Arcade,
		TextSize = 11,
		Scaled = true,
		ZIndex = 46,
	})
	ShowcaseStatusBadge.BackgroundColor3 = Color3.fromRGB(10, 18, 28)
	ShowcaseStatusBadge.BackgroundTransparency = 0.22
	addCorner(ShowcaseStatusBadge, 99)
	local ShowcaseStatusStroke = addPixelStroke(ShowcaseStatusBadge, THEME.HP, 1.2, 0.25)

	local ShowcaseSquadRow = Instance.new("Frame")
	ShowcaseSquadRow.Size = UDim2.fromScale(0.86, 0.13)
	ShowcaseSquadRow.Position = UDim2.fromScale(0.07, 0.855)
	ShowcaseSquadRow.BackgroundTransparency = 1
	ShowcaseSquadRow.ZIndex = 45
	ShowcaseSquadRow.Parent = UnitShowcaseStage

	local UnitDeployToggleBtn, UnitDeployToggleLbl = createUnitKitButton(ShowcaseSquadRow, {
		Text = "DEPLOY",
		RectKey = "PrimaryBtn",
		Position = UDim2.fromScale(0.02, 0.04),
		Size = UDim2.fromScale(0.46, 0.92),
		TextColor = THEME.GoldBright,
		TextSize = 14,
		ZIndex = 46,
	})

	local UnitAutoTeamBtn = createUnitKitButton(ShowcaseSquadRow, {
		Text = "AUTO TEAM",
		RectKey = "SecondaryBtn",
		Position = UDim2.fromScale(0.52, 0.04),
		Size = UDim2.fromScale(0.46, 0.92),
		TextColor = THEME.CyanGlow,
		TextSize = 13,
		ZIndex = 46,
	})

	-- Zone 2C: Right Floating Panel - STATUS (Width: 28%, X: 70%, Y: 10%..72%)
	local UnitStatusPanel = Instance.new("ImageLabel")
	UnitStatusPanel.Name = "UnitStatusPanel"
	UnitStatusPanel.Position = UDim2.fromScale(0.70, 0.105)
	UnitStatusPanel.Size = UDim2.fromScale(0.28, 0.615)
	UnitStatusPanel.ZIndex = 43
	applyUnitKitSprite(UnitStatusPanel, "MainPanel", true)
	UnitStatusPanel.Parent = UnitDetailsScreen

	local UnitStatusBackdrop = Instance.new("Frame")
	UnitStatusBackdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	UnitStatusBackdrop.Position = UDim2.fromScale(0.5, 0.5)
	UnitStatusBackdrop.Size = UDim2.new(1, -24, 1, -28)
	UnitStatusBackdrop.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
	UnitStatusBackdrop.BackgroundTransparency = 0.28
	UnitStatusBackdrop.BorderSizePixel = 0
	UnitStatusBackdrop.ZIndex = 43
	UnitStatusBackdrop.Parent = UnitStatusPanel
	addCorner(UnitStatusBackdrop, 10)

	local UnitStatusTab = Instance.new("ImageLabel")
	UnitStatusTab.AnchorPoint = Vector2.new(0.5, 0.42)
	UnitStatusTab.Position = UDim2.fromScale(0.5, 0)
	UnitStatusTab.Size = UDim2.fromScale(0.54, 0.095)
	UnitStatusTab.ZIndex = 46
	applyUnitKitSprite(UnitStatusTab, "TopRibbon", true)
	UnitStatusTab.Parent = UnitStatusPanel

	local UnitStatusTabText = createText(UnitStatusTab, {
		Text = "STATUS",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.80, 0.68),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 15,
		Scaled = true,
		ZIndex = 47,
	})
	applyEpicSerifStyle(UnitStatusTabText, "Gold")

	local StatusStatsCard = Instance.new("Frame")
	StatusStatsCard.Position = UDim2.fromScale(0.075, 0.075)
	StatusStatsCard.Size = UDim2.fromScale(0.85, 0.255)
	StatusStatsCard.BackgroundColor3 = Color3.fromRGB(14, 20, 38)
	StatusStatsCard.BackgroundTransparency = 0.22
	StatusStatsCard.BorderSizePixel = 0
	StatusStatsCard.ZIndex = 44
	StatusStatsCard.Parent = UnitStatusPanel
	addCorner(StatusStatsCard, 8)
	addPixelStroke(StatusStatsCard, THEME.Border, 1, 0.55)

	createText(StatusStatsCard, {
		Text = "HP",
		Size = UDim2.fromScale(0.32, 0.22),
		Position = UDim2.fromScale(0.05, 0.04),
		Color = THEME.TextMuted,
		Font = FONTS.Heading,
		TextSize = 11,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 45,
	})

	local StatusHpVal = createText(StatusStatsCard, {
		Text = "0",
		Size = UDim2.fromScale(0.58, 0.24),
		Position = UDim2.fromScale(0.37, 0.03),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 13,
		AlignX = Enum.TextXAlignment.Right,
		Scaled = true,
		ZIndex = 45,
	})

	local StatusHpTrack = Instance.new("Frame")
	StatusHpTrack.Size = UDim2.fromScale(0.90, 0.085)
	StatusHpTrack.Position = UDim2.fromScale(0.05, 0.28)
	StatusHpTrack.BackgroundColor3 = Color3.fromRGB(8, 12, 22)
	StatusHpTrack.BorderSizePixel = 0
	StatusHpTrack.ZIndex = 45
	StatusHpTrack.Parent = StatusStatsCard
	addCorner(StatusHpTrack, 99)

	local StatusHpFill = Instance.new("Frame")
	StatusHpFill.Size = UDim2.fromScale(1, 1)
	StatusHpFill.BackgroundColor3 = THEME.Gold
	StatusHpFill.BorderSizePixel = 0
	StatusHpFill.ZIndex = 46
	StatusHpFill.Parent = StatusHpTrack
	addCorner(StatusHpFill, 99)

	local function createStatPairRow(yPos: number, labelStr: string): TextLabel
		createText(StatusStatsCard, {
			Text = labelStr,
			Size = UDim2.fromScale(0.45, 0.17),
			Position = UDim2.fromScale(0.05, yPos),
			Color = THEME.TextMuted,
			Font = FONTS.Heading,
			TextSize = 10,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 45,
		})
		return createText(StatusStatsCard, {
			Text = "0",
			Size = UDim2.fromScale(0.45, 0.18),
			Position = UDim2.fromScale(0.50, yPos),
			Color = THEME.TextMain,
			Font = FONTS.Arcade,
			TextSize = 11,
			AlignX = Enum.TextXAlignment.Right,
			Scaled = true,
			ZIndex = 45,
		})
	end

	local StatusAtkVal = createStatPairRow(0.40, "ATK")
	local StatusCritRateVal = createStatPairRow(0.59, "CRIT RATE")
	local StatusCritDmgVal = createStatPairRow(0.78, "CRIT DMG")
	StatusCritRateVal.TextColor3 = THEME.CyanGlow
	StatusCritDmgVal.TextColor3 = THEME.GoldBright

	-- Card 1: UNIQUE PASSIVE (SSR/UR Innate Passive)
	local StatusUniqueBox = Instance.new("Frame")
	StatusUniqueBox.Position = UDim2.fromScale(0.075, 0.342)
	StatusUniqueBox.Size = UDim2.fromScale(0.85, 0.165)
	StatusUniqueBox.BackgroundColor3 = Color3.fromRGB(16, 22, 42)
	StatusUniqueBox.BackgroundTransparency = 0.20
	StatusUniqueBox.BorderSizePixel = 0
	StatusUniqueBox.ZIndex = 44
	StatusUniqueBox.Parent = UnitStatusPanel
	addCorner(StatusUniqueBox, 8)
	addPixelStroke(StatusUniqueBox, Color3.fromRGB(192, 132, 252), 1, 0.42)

	local StatusUniqueTitle = createText(StatusUniqueBox, {
		Text = "PASSIVE",
		Size = UDim2.fromScale(0.92, 0.30),
		Position = UDim2.fromScale(0.04, 0.05),
		Color = Color3.fromRGB(216, 180, 254),
		Font = FONTS.Arcade,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 45,
	})

	local StatusUniqueDesc = createText(StatusUniqueBox, {
		Text = "-",
		Size = UDim2.fromScale(0.92, 0.58),
		Position = UDim2.fromScale(0.04, 0.37),
		Color = THEME.TextMain,
		Font = FONTS.Body,
		TextSize = 9,
		AlignX = Enum.TextXAlignment.Left,
		AlignY = Enum.TextYAlignment.Top,
		Wrap = true,
		Scaled = true,
		ZIndex = 45,
	})

	-- Card 2: REROLLABLE TRAIT
	local StatusPassiveBox = Instance.new("Frame")
	StatusPassiveBox.Position = UDim2.fromScale(0.075, 0.517)
	StatusPassiveBox.Size = UDim2.fromScale(0.85, 0.140)
	StatusPassiveBox.BackgroundColor3 = Color3.fromRGB(14, 20, 38)
	StatusPassiveBox.BackgroundTransparency = 0.22
	StatusPassiveBox.BorderSizePixel = 0
	StatusPassiveBox.ZIndex = 44
	StatusPassiveBox.Parent = UnitStatusPanel
	addCorner(StatusPassiveBox, 8)
	addPixelStroke(StatusPassiveBox, THEME.Cyan, 1, 0.45)

	createText(StatusPassiveBox, {
		Text = "TRAIT",
		Size = UDim2.fromScale(0.40, 0.34),
		Position = UDim2.fromScale(0.04, 0.06),
		Color = THEME.CyanGlow,
		Font = FONTS.Arcade,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 45,
	})

	local UnitRerollTraitBtn = createGlassButton(StatusPassiveBox, {
		Text = "REROLL (1)",
		Size = UDim2.fromScale(0.36, 0.38),
		Position = UDim2.fromScale(0.60, 0.05),
		Color = Color3.fromRGB(36, 48, 86),
		BorderColor = THEME.Cyan,
		TextSize = 9,
		ZIndex = 46,
	})

	local StatusPassiveText = createText(StatusPassiveBox, {
		Text = "-",
		Size = UDim2.fromScale(0.92, 0.46),
		Position = UDim2.fromScale(0.04, 0.48),
		Color = THEME.TextMain,
		Font = FONTS.Body,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Left,
		AlignY = Enum.TextYAlignment.Top,
		Wrap = true,
		Scaled = true,
		ZIndex = 45,
	})

	-- Card 3: ACTIVE / ULTIMATE SKILL
	local StatusSkillBox = Instance.new("Frame")
	StatusSkillBox.Position = UDim2.fromScale(0.075, 0.667)
	StatusSkillBox.Size = UDim2.fromScale(0.85, 0.160)
	StatusSkillBox.BackgroundColor3 = Color3.fromRGB(14, 20, 38)
	StatusSkillBox.BackgroundTransparency = 0.22
	StatusSkillBox.BorderSizePixel = 0
	StatusSkillBox.ZIndex = 44
	StatusSkillBox.Parent = UnitStatusPanel
	addCorner(StatusSkillBox, 8)
	addPixelStroke(StatusSkillBox, THEME.Gold, 1, 0.45)

	local StatusSkillTitle = createText(StatusSkillBox, {
		Text = "SKILL",
		Size = UDim2.fromScale(0.92, 0.30),
		Position = UDim2.fromScale(0.04, 0.05),
		Color = THEME.GoldBright,
		Font = FONTS.Arcade,
		TextSize = 10,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 45,
	})

	local StatusSkillDesc = createText(StatusSkillBox, {
		Text = "-",
		Size = UDim2.fromScale(0.92, 0.58),
		Position = UDim2.fromScale(0.04, 0.37),
		Color = THEME.TextMain,
		Font = FONTS.Body,
		TextSize = 9,
		AlignX = Enum.TextXAlignment.Left,
		AlignY = Enum.TextYAlignment.Top,
		Wrap = true,
		Scaled = true,
		ZIndex = 45,
	})

	local UnitStatusBtnRow = Instance.new("Frame")
	UnitStatusBtnRow.Size = UDim2.fromScale(0.85, 0.125)
	UnitStatusBtnRow.Position = UDim2.fromScale(0.075, 0.84)
	UnitStatusBtnRow.BackgroundTransparency = 1
	UnitStatusBtnRow.ZIndex = 45
	UnitStatusBtnRow.Parent = UnitStatusPanel

	local UnitLevelUpgradeBtn, UnitLevelUpgradeLbl = createUnitKitButton(UnitStatusBtnRow, {
		Text = "UPGRADE",
		RectKey = "PrimaryBtn",
		Position = UDim2.fromScale(0, 0.05),
		Size = UDim2.fromScale(0.48, 0.90),
		TextColor = THEME.GoldBright,
		TextSize = 11,
		ZIndex = 46,
	})

	local UnitEvolveBtn, UnitEvolveLbl = createUnitKitButton(UnitStatusBtnRow, {
		Text = "EVOLVE ★",
		RectKey = "SecondaryBtn",
		Position = UDim2.fromScale(0.52, 0.05),
		Size = UDim2.fromScale(0.48, 0.90),
		TextColor = THEME.CyanGlow,
		TextSize = 11,
		ZIndex = 46,
	})

	-- Zone 3: Bottom Horizontal Unit Selector Dock (Height: 25%, Y: 74%..99%)
	local UnitSelectorDock = Instance.new("ImageLabel")
	UnitSelectorDock.Name = "UnitSelectorDock"
	UnitSelectorDock.Position = UDim2.fromScale(0.02, 0.74)
	UnitSelectorDock.Size = UDim2.fromScale(0.96, 0.248)
	UnitSelectorDock.ZIndex = 43
	applyUnitKitSprite(UnitSelectorDock, "BottomDockFrame", true)
	UnitSelectorDock.Parent = UnitDetailsScreen

	local UnitDockBackdrop = Instance.new("Frame")
	UnitDockBackdrop.AnchorPoint = Vector2.new(0.5, 0.5)
	UnitDockBackdrop.Position = UDim2.fromScale(0.5, 0.5)
	UnitDockBackdrop.Size = UDim2.new(1, -22, 1, -22)
	UnitDockBackdrop.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
	UnitDockBackdrop.BackgroundTransparency = 0.28
	UnitDockBackdrop.BorderSizePixel = 0
	UnitDockBackdrop.ZIndex = 43
	UnitDockBackdrop.Parent = UnitSelectorDock
	addCorner(UnitDockBackdrop, 10)

	local SelectUnitTab = Instance.new("ImageLabel")
	SelectUnitTab.AnchorPoint = Vector2.new(0.5, 0.48)
	SelectUnitTab.Position = UDim2.fromScale(0.5, 0)
	SelectUnitTab.Size = UDim2.fromScale(0.20, 0.22)
	SelectUnitTab.ZIndex = 46
	applyUnitKitSprite(SelectUnitTab, "TopRibbon", true)
	SelectUnitTab.Parent = UnitSelectorDock

	local SelectUnitTabText = createText(SelectUnitTab, {
		Text = "SELECT UNIT",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.80, 0.68),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 14,
		Scaled = true,
		ZIndex = 47,
	})
	applyEpicSerifStyle(SelectUnitTabText, "Gold")

	local DockArrowLeft = createGlassButton(UnitSelectorDock, {
		Text = "<",
		Size = UDim2.fromScale(0.032, 0.50),
		Position = UDim2.fromScale(0.012, 0.18),
		Color = THEME.Surface2,
		BorderColor = THEME.Gold,
		TextColor = THEME.GoldBright,
		TextSize = 18,
		ZIndex = 46,
	})

	local DockArrowRight = createGlassButton(UnitSelectorDock, {
		Text = ">",
		Size = UDim2.fromScale(0.032, 0.50),
		Position = UDim2.fromScale(0.956, 0.18),
		Color = THEME.Surface2,
		BorderColor = THEME.Gold,
		TextColor = THEME.GoldBright,
		TextSize = 18,
		ZIndex = 46,
	})

	local UnitDockScroll = Instance.new("ScrollingFrame")
	UnitDockScroll.Name = "UnitDockScroll"
	UnitDockScroll.Position = UDim2.fromScale(0.05, 0.14)
	UnitDockScroll.Size = UDim2.fromScale(0.90, 0.62)
	UnitDockScroll.BackgroundTransparency = 1
	UnitDockScroll.BorderSizePixel = 0
	UnitDockScroll.ScrollingDirection = Enum.ScrollingDirection.X
	UnitDockScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	UnitDockScroll.CanvasSize = UDim2.fromOffset(0, 0)
	UnitDockScroll.ScrollBarThickness = 4
	UnitDockScroll.ScrollBarImageColor3 = THEME.Gold
	UnitDockScroll.ZIndex = 45
	UnitDockScroll.Parent = UnitSelectorDock

	local UnitDockLayout = Instance.new("UIListLayout")
	UnitDockLayout.FillDirection = Enum.FillDirection.Horizontal
	UnitDockLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	UnitDockLayout.Padding = UDim.new(0, 10)
	UnitDockLayout.SortOrder = Enum.SortOrder.LayoutOrder
	UnitDockLayout.Parent = UnitDockScroll

	local DockUtilityRow = Instance.new("Frame")
	DockUtilityRow.Position = UDim2.fromScale(0.05, 0.78)
	DockUtilityRow.Size = UDim2.fromScale(0.36, 0.18)
	DockUtilityRow.BackgroundTransparency = 1
	DockUtilityRow.ZIndex = 46
	DockUtilityRow.Parent = UnitSelectorDock

	local UnitSortBtn = createGlassButton(DockUtilityRow, {
		Text = "SORT: RARITY",
		Size = UDim2.fromScale(0.47, 1),
		Position = UDim2.fromScale(0, 0),
		Color = THEME.Surface2,
		BorderColor = THEME.Gold,
		TextColor = THEME.GoldBright,
		TextSize = 11,
		ZIndex = 47,
	})

	local UnitFilterBtn = createGlassButton(DockUtilityRow, {
		Text = "FILTER: ALL",
		Size = UDim2.fromScale(0.47, 1),
		Position = UDim2.fromScale(0.51, 0),
		Color = THEME.Surface2,
		BorderColor = THEME.Cyan,
		TextColor = THEME.CyanGlow,
		TextSize = 11,
		ZIndex = 47,
	})

	local UnitDockCountLabel = createText(UnitSelectorDock, {
		Text = "0 / 0 UNITS",
		Size = UDim2.fromScale(0.24, 0.18),
		Position = UDim2.fromScale(0.71, 0.78),
		Color = THEME.TextMuted,
		Font = FONTS.Arcade,
		TextSize = 11,
		AlignX = Enum.TextXAlignment.Right,
		Scaled = true,
		ZIndex = 46,
	})

	-- Compact Gear Picker / Gear Enhance Sub-Modal inside UnitDetailsScreen (ZIndex = 52..55)
	local UnitSubModalOverlay = Instance.new("Frame")
	UnitSubModalOverlay.Name = "UnitSubModalOverlay"
	UnitSubModalOverlay.Size = UDim2.fromScale(1, 1)
	UnitSubModalOverlay.BackgroundColor3 = Color3.fromRGB(4, 6, 14)
	UnitSubModalOverlay.BackgroundTransparency = 0.42
	UnitSubModalOverlay.BorderSizePixel = 0
	UnitSubModalOverlay.Visible = false
	UnitSubModalOverlay.ZIndex = 52
	UnitSubModalOverlay.Parent = UnitDetailsScreen

	local UnitSubModalCard = Instance.new("ImageLabel")
	UnitSubModalCard.AnchorPoint = Vector2.new(0.5, 0.5)
	UnitSubModalCard.Position = UDim2.fromScale(0.5, 0.48)
	UnitSubModalCard.Size = UDim2.fromScale(0.56, 0.66)
	UnitSubModalCard.ZIndex = 53
	applyUnitKitSprite(UnitSubModalCard, "MainPanel", true)
	UnitSubModalCard.Parent = UnitSubModalOverlay

	local UnitSubModalBack = Instance.new("Frame")
	UnitSubModalBack.AnchorPoint = Vector2.new(0.5, 0.5)
	UnitSubModalBack.Position = UDim2.fromScale(0.5, 0.5)
	UnitSubModalBack.Size = UDim2.new(1, -24, 1, -28)
	UnitSubModalBack.BackgroundColor3 = Color3.fromRGB(12, 16, 30)
	UnitSubModalBack.BackgroundTransparency = 0.10
	UnitSubModalBack.BorderSizePixel = 0
	UnitSubModalBack.ZIndex = 53
	UnitSubModalBack.Parent = UnitSubModalCard
	addCorner(UnitSubModalBack, 12)

	local UnitSubModalTitle = createText(UnitSubModalBack, {
		Text = "SELECT GEAR",
		Size = UDim2.fromScale(0.78, 0.11),
		Position = UDim2.fromScale(0.04, 0.03),
		Color = THEME.GoldBright,
		Font = FONTS.EpicSerif,
		TextSize = 20,
		AlignX = Enum.TextXAlignment.Left,
		Scaled = true,
		ZIndex = 54,
	})
	applyEpicSerifStyle(UnitSubModalTitle, "Gold")

	local UnitSubModalClose = createGlassButton(UnitSubModalBack, {
		Text = "X",
		Size = UDim2.fromScale(0.09, 0.10),
		Position = UDim2.fromScale(0.88, 0.035),
		Color = Color3.fromRGB(92, 22, 34),
		BorderColor = THEME.Danger,
		TextColor = THEME.TextMain,
		TextSize = 14,
		ZIndex = 55,
	})

	local UnitSubModalBody = Instance.new("Frame")
	UnitSubModalBody.Size = UDim2.fromScale(0.92, 0.80)
	UnitSubModalBody.Position = UDim2.fromScale(0.04, 0.16)
	UnitSubModalBody.BackgroundTransparency = 1
	UnitSubModalBody.ClipsDescendants = true
	UnitSubModalBody.ZIndex = 54
	UnitSubModalBody.Parent = UnitSubModalBack

	UnitUI.ApplyKitSprite = applyUnitKitSprite
	UnitUI.CreateKitButton = createUnitKitButton
	UnitUI.Screen = UnitDetailsScreen
	UnitUI.BackBtn = UnitBackBtn
	UnitUI.GemsLabel = UnitGemsLabel
	UnitUI.GoldLabel = UnitGoldLabel
	UnitUI.TicketsLabel = UnitTicketsLabel
	UnitUI.CloseXBtn = UnitCloseXBtn
	UnitUI.GearSetLabel = UnitGearSetLabel
	UnitUI.GearSlotCards = GearSlotCards
	UnitUI.GearSlotLayout = GEAR_SLOT_LAYOUT
	UnitUI.AutoEquipBtn = UnitAutoEquipBtn
	UnitUI.GearUpgradeBtn = UnitGearUpgradeBtn
	UnitUI.RarityTitle = ShowcaseRarityTitle
	UnitUI.HeroName = ShowcaseHeroName
	UnitUI.ElemIcon = ShowcaseElemIcon
	UnitUI.RoleIcon = ShowcaseRoleIcon
	UnitUI.LevelText = ShowcaseLevelText
	UnitUI.StarsLabel = ShowcaseStarsLabel
	UnitUI.HeroBasePos = ShowcaseHeroBasePos
	UnitUI.HeroBaseSize = ShowcaseHeroBaseSize
	UnitUI.HeroSprite = ShowcaseHeroSprite
	UnitUI.StatusBadge = ShowcaseStatusBadge
	UnitUI.StatusStroke = ShowcaseStatusStroke
	UnitUI.DeployToggleBtn = UnitDeployToggleBtn
	UnitUI.DeployToggleLbl = UnitDeployToggleLbl
	UnitUI.AutoTeamBtn = UnitAutoTeamBtn
	UnitUI.HpVal = StatusHpVal
	UnitUI.HpFill = StatusHpFill
	UnitUI.AtkVal = StatusAtkVal
	UnitUI.CritRateVal = StatusCritRateVal
	UnitUI.CritDmgVal = StatusCritDmgVal
	UnitUI.RerollTraitBtn = UnitRerollTraitBtn
	UnitUI.UniqueTitle = StatusUniqueTitle
	UnitUI.UniqueDesc = StatusUniqueDesc
	UnitUI.PassiveText = StatusPassiveText
	UnitUI.SkillTitle = StatusSkillTitle
	UnitUI.SkillDesc = StatusSkillDesc
	UnitUI.LevelUpgradeBtn = UnitLevelUpgradeBtn
	UnitUI.LevelUpgradeLbl = UnitLevelUpgradeLbl
	UnitUI.EvolveBtn = UnitEvolveBtn
	UnitUI.EvolveLbl = UnitEvolveLbl
	UnitUI.DockArrowLeft = DockArrowLeft
	UnitUI.DockArrowRight = DockArrowRight
	UnitUI.DockScroll = UnitDockScroll
	UnitUI.SortBtn = UnitSortBtn
	UnitUI.FilterBtn = UnitFilterBtn
	UnitUI.DockCountLabel = UnitDockCountLabel
	UnitUI.SubModalOverlay = UnitSubModalOverlay
	UnitUI.SubModalCard = UnitSubModalCard
	UnitUI.SubModalTitle = UnitSubModalTitle
	UnitUI.SubModalClose = UnitSubModalClose
	UnitUI.SubModalBody = UnitSubModalBody
end

-- ==================== FLOATING TOAST (ZIndex = 160, above overlays) ====================
do
	local ToastFrame = Instance.new("Frame")
	ToastFrame.AnchorPoint = Vector2.new(0.5, 0)
	ToastFrame.Position = UDim2.fromScale(0.5, 0.18)
	ToastFrame.Size = UDim2.fromScale(0.42, 0.062)
	ToastFrame.BackgroundColor3 = THEME.Drawer
	ToastFrame.BackgroundTransparency = 0.12
	ToastFrame.BorderSizePixel = 0
	ToastFrame.Visible = false
	ToastFrame.ZIndex = 160
	ToastFrame.Parent = Root
	addCorner(ToastFrame, 10)
	addPixelStroke(ToastFrame, THEME.Gold, 1.4, 0.25)

	local ToastLabel = createText(ToastFrame, {
		Text = "",
		Size = UDim2.fromScale(0.94, 0.84),
		Position = UDim2.fromScale(0.03, 0.08),
		Color = THEME.GoldBright,
		Font = FONTS.Heading,
		TextSize = 14,
		Scaled = true,
		ZIndex = 161,
	})

	HUD.ToastFrame = ToastFrame
	HUD.ToastLabel = ToastLabel
end

local toastSerial = 0
local function showToast(msg: string)
	if not HUD.ToastFrame or not HUD.ToastLabel then return end
	-- Never display toasts over the fullscreen Unit Details screen
	if UnitUI.Screen and UnitUI.Screen.Visible then
		HUD.ToastFrame.Visible = false
		return
	end
	local text = localizeServerMessage(msg)
	if text == "" then return end
	toastSerial += 1
	local mySerial = toastSerial
	HUD.ToastFrame.ZIndex = 160
	HUD.ToastLabel.ZIndex = 161
	HUD.ToastLabel.Text = text
	HUD.ToastFrame.Visible = true
	playModalPopIn(HUD.ToastFrame)
	task.delay(2.4, function()
		if toastSerial == mySerial and HUD.ToastFrame then HUD.ToastFrame.Visible = false end
	end)
end

-- ==================== CLIENT STATE ====================
local State: { [string]: any } = {
	CurrentProfile = nil,
	ActiveModal = "None",
	HeroSubTab = "Roster",
	BagSlotFilter = "All",
	BagCategoryFilter = "AllItems",
	SelectedBagGearUid = nil,
	SelectedGearHeroId = nil,
	TeamPickerSlot = nil,
	ArmorySlotFilter = "All",
	ArmoryRarityFilter = "All",
	SelectedArmoryGearUid = nil,
	ArmoryTargetHeroId = nil,
	ModesSubView = "Overview",
	IsUnitDetailsOpen = false,
	SelectedUnitHeroId = nil,
	UnitSortMode = "Rarity",
	UnitFilterRarity = "All",
	UnitGearPickerSlot = nil,
	UnitGearEnhanceOpen = false,
	SelectedBanner = "Limited",
	SelectedRaidWave = 1,
	LastVictoryElement = "Fire",
	LastVictoryWave = 1,
	CurrentWaveNum = 1,
	CurrentModeLabel = "Expedition",
	IsDrawerOpen = false,
	IsTeamStripOpen = true,
	IsPausedState = false,
	CurrentSpeedState = 1,
	IsAutoState = true,
	IsMutedState = false,
	IsSummoning = false,
	DrawerTween = nil,
	TeamStripTween = nil,
}

local function setDrawerOpen(open: boolean)
	if State.IsDrawerOpen == open then return end
	State.IsDrawerOpen = open
	if State.DrawerTween then State.DrawerTween:Cancel() end
	if open then
		HUD.BentoDrawer.Visible = true
		HUD.BentoDrawer.Position = HUD.DRAWER_CLOSED_POS
		State.DrawerTween = TweenService:Create(
			HUD.BentoDrawer,
			TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = HUD.DRAWER_OPEN_POS }
		)
		State.DrawerTween:Play()
	else
		State.DrawerTween = TweenService:Create(
			HUD.BentoDrawer,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = HUD.DRAWER_CLOSED_POS }
		)
		State.DrawerTween:Play()
		local ref = State.DrawerTween
		ref.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not State.IsDrawerOpen then
				HUD.BentoDrawer.Visible = false
			end
		end)
	end
end

local function setTeamStripOpen(open: boolean)
	if State.IsTeamStripOpen == open then return end
	State.IsTeamStripOpen = open
	if HUD.TeamToggleLabel then
		HUD.TeamToggleLabel.Text = open and "SQUAD ▾" or "SQUAD ▸"
	end
	if State.TeamStripTween then State.TeamStripTween:Cancel() end
	if open then
		HUD.TeamStrip.Visible = true
		State.TeamStripTween = TweenService:Create(
			HUD.TeamStrip,
			TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = HUD.TEAM_STRIP_OPEN_POS }
		)
		State.TeamStripTween:Play()
	else
		State.TeamStripTween = TweenService:Create(
			HUD.TeamStrip,
			TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = HUD.TEAM_STRIP_CLOSED_POS }
		)
		State.TeamStripTween:Play()
		local ref = State.TeamStripTween
		ref.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed and not State.IsTeamStripOpen then
				HUD.TeamStrip.Visible = false
			end
		end)
	end
end

local function createGearIconBox(parent: Instance, size: UDim2, pos: UDim2, borderColor: Color3, offset: Vector2?, rectSize: Vector2?, z: number, rarity: string?, tpl: any?): Frame
	local box = Instance.new("Frame")
	box.Size = size
	box.Position = pos
	box.BackgroundColor3 = Color3.fromRGB(10, 14, 24)
	box.BorderSizePixel = 0
	box.ZIndex = z
	box.Parent = parent
	addCorner(box, 8)
	addPixelStroke(box, borderColor, 1.5, 0.2)

	if rarity then
		local frameImg = Instance.new("ImageLabel")
		frameImg.Size = UDim2.fromScale(1, 1)
		frameImg.ZIndex = z + 1
		applyRarityFrameSprite(frameImg, rarity)
		frameImg.Parent = box
	end

	local img = Instance.new("ImageLabel")
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(0.76, 0.76)
	img.Visible = true
	img.ImageTransparency = 0
	img.ZIndex = z + 2
	if tpl then
		applyGearItemSprite(img, tpl)
	else
		img.BackgroundTransparency = 1
		img.Image = GearItemSheet
		img.ImageRectOffset = offset or Vector2.zero
		img.ImageRectSize = rectSize or Vector2.zero
		img.ScaleType = Enum.ScaleType.Fit
		img.ResampleMode = Enum.ResamplerMode.Default
	end
	img.Parent = box
	return box
end

local function formatGearStatsSummary(gear: GearConfig.GearInstance): string
	local s = GearConfig.GetGearStats(gear)
	local parts = {}
	if (s.ATK or 0) > 0 then table.insert(parts, string.format("ATK +%d", s.ATK)) end
	if (s.AtkPct or 0) > 0 then table.insert(parts, string.format("ATK +%.0f%%", s.AtkPct * 100)) end
	if (s.CritRateAdd or 0) > 0 then table.insert(parts, string.format("CRIT +%.1f%%", s.CritRateAdd * 100)) end
	if (s.CritDmgAdd or 0) > 0 then table.insert(parts, string.format("CDMG +%.0f%%", s.CritDmgAdd * 100)) end
	if (s.HP or 0) > 0 then table.insert(parts, string.format("HP +%d", s.HP)) end
	if (s.HpPct or 0) > 0 then table.insert(parts, string.format("HP +%.0f%%", s.HpPct * 100)) end
	if (s.DEF or 0) > 0 then table.insert(parts, string.format("DEF +%d", s.DEF)) end
	if (s.DmgReduction or 0) > 0 then table.insert(parts, string.format("DR +%.0f%%", s.DmgReduction * 100)) end
	if (s.EnergyGainPct or 0) > 0 then table.insert(parts, string.format("EN +%.0f%%", s.EnergyGainPct * 100)) end
	if (s.SpdPct or 0) > 0 then table.insert(parts, string.format("SPD +%.0f%%", s.SpdPct * 100)) end
	if (s.SkillDmgPct or 0) > 0 then table.insert(parts, string.format("SKILL +%.0f%%", s.SkillDmgPct * 100)) end
	if (s.StatusResist or 0) > 0 then table.insert(parts, string.format("RES +%.0f%%", s.StatusResist * 100)) end
	return #parts > 0 and table.concat(parts, " · ") or "-"
end

local GACHA_RARITY_THEME: { [string]: { Primary: Color3, Secondary: Color3, Glow: Color3, Prismatic: boolean } } = {
	R = {
		Primary = Color3.fromRGB(70, 185, 255),
		Secondary = Color3.fromRGB(37, 99, 235),
		Glow = Color3.fromRGB(186, 230, 253),
		Prismatic = false,
	},
	SR = {
		Primary = Color3.fromRGB(185, 95, 255),
		Secondary = Color3.fromRGB(126, 34, 206),
		Glow = Color3.fromRGB(233, 213, 255),
		Prismatic = false,
	},
	SSR = {
		Primary = Color3.fromRGB(255, 205, 65),
		Secondary = Color3.fromRGB(217, 119, 6),
		Glow = Color3.fromRGB(254, 249, 195),
		Prismatic = false,
	},
	UR = {
		Primary = Color3.fromRGB(251, 191, 36),
		Secondary = Color3.fromRGB(192, 132, 252),
		Glow = Color3.fromRGB(254, 240, 255),
		Prismatic = true,
	},
}

local gachaCutsceneToken = 0
local skipGachaCallback: (() -> ())? = nil
local activeGachaConn: RBXScriptConnection? = nil

local function stopGachaRenderLoop(cancelSequence: boolean?)
	if cancelSequence then
		gachaCutsceneToken += 1
		skipGachaCallback = nil
	end
	if activeGachaConn then
		activeGachaConn:Disconnect()
		activeGachaConn = nil
	end
	if HUD.ActiveGateCleanup then
		local cleanupFn = HUD.ActiveGateCleanup
		HUD.ActiveGateCleanup = nil
		pcall(cleanupFn)
	end
	if cancelSequence and HUD.RestoreCutsceneBackdrop then
		local restoreFn = HUD.RestoreCutsceneBackdrop
		HUD.RestoreCutsceneBackdrop = nil
		pcall(restoreFn)
	end
end
HUD.StopGachaRenderLoop = stopGachaRenderLoop

if HUD.GachaSkipBtn then
	HUD.GachaSkipBtn.MouseButton1Click:Connect(function()
		playUiSfx("ButtonClick")
		if skipGachaCallback then
			local cb = skipGachaCallback
			skipGachaCallback = nil
			cb()
		end
	end)
end

local function buildSummonGateModel(peakRarity: string)
	local oldStage = workspace:FindFirstChild("GachaGateStage")
	if oldStage then
		oldStage:Destroy()
	end

	local origin = Vector3.new(0, 850, 0)
	local stage = Instance.new("Folder")
	stage.Name = "GachaGateStage"
	stage.Parent = workspace

	local STONE_DARK = Color3.fromRGB(24, 20, 50)
	local STONE_MAIN = Color3.fromRGB(36, 30, 68)
	local STONE_LIGHT = Color3.fromRGB(52, 44, 92)
	local GOLD_MAIN = Color3.fromRGB(245, 190, 65)
	local GOLD_BRIGHT = Color3.fromRGB(255, 218, 108)
	local DOOR_CRYSTAL_DEEP = Color3.fromRGB(22, 32, 108)
	local DOOR_CRYSTAL_MID = Color3.fromRGB(38, 56, 165)
	local DOOR_CRYSTAL_HIGH = Color3.fromRGB(62, 92, 210)
	local VOID_COLOR = Color3.fromRGB(8, 6, 18)

	local RARITY_GATE_COLORS: { [string]: Color3 } = {
		R = Color3.fromRGB(70, 195, 255),
		SR = Color3.fromRGB(185, 85, 255),
		SSR = Color3.fromRGB(255, 210, 65),
		UR = Color3.fromRGB(255, 195, 95),
	}
	local isUR = (peakRarity == "UR")
	local rarityColor = RARITY_GATE_COLORS[peakRarity] or RARITY_GATE_COLORS.R
	local urColorSeq = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 80, 115)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 65)),
		ColorSequenceKeypoint.new(0.50, Color3.fromRGB(75, 240, 175)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 195, 255)),
		ColorSequenceKeypoint.new(1.00, Color3.fromRGB(185, 85, 255)),
	})

	local dynamicNeonParts: { { Part: BasePart, Phase: number, Role: string } } = {}
	local leftDoorParts: { { Part: BasePart, RelCF: CFrame } } = {}
	local rightDoorParts: { { Part: BasePart, RelCF: CFrame } } = {}
	local volumetricShafts: { { Part: BasePart, BaseCF: CFrame, MaxLen: number, BaseSize: Vector3, Phase: number } } = {}
	local portalBeams: { Beam } = {}

	local function makePart(props: {
		Name: string?,
		ClassName: string?,
		Size: Vector3,
		CF: CFrame,
		Color: Color3,
		Material: Enum.Material?,
		Transparency: number?,
		Reflectance: number?,
		Shape: Enum.PartType?,
		Parent: Instance?,
	}): BasePart
		local p = Instance.new(props.ClassName or "Part") :: BasePart
		p.Name = props.Name or "GatePart"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Size = props.Size
		p.CFrame = props.CF
		p.Color = props.Color
		p.Material = props.Material or Enum.Material.SmoothPlastic
		p.Transparency = props.Transparency or 0
		p.Reflectance = props.Reflectance or 0
		if props.Shape and p:IsA("Part") then
			(p :: Part).Shape = props.Shape
		end
		p.Parent = props.Parent or stage
		return p
	end

	-- 0. Dark Cosmic Void Dome & Heroic Stage Fill Lighting
	local domeCenter = origin + Vector3.new(0, 12, 0)
	local voidSphere = makePart({
		Name = "CosmicVoidDome",
		Size = Vector3.new(1, 1, 1),
		CF = CFrame.new(domeCenter),
		Color = VOID_COLOR,
		Material = Enum.Material.SmoothPlastic,
	})
	local voidMesh = Instance.new("SpecialMesh")
	voidMesh.MeshType = Enum.MeshType.Sphere
	voidMesh.Scale = Vector3.new(-170, 170, 170)
	voidMesh.Parent = voidSphere

	local enclosureWalls = {
		{ Pos = Vector3.new(0, 12, -82), Size = Vector3.new(170, 150, 4) },
		{ Pos = Vector3.new(0, 12, 82), Size = Vector3.new(170, 150, 4) },
		{ Pos = Vector3.new(-82, 12, 0), Size = Vector3.new(4, 150, 170) },
		{ Pos = Vector3.new(82, 12, 0), Size = Vector3.new(4, 150, 170) },
		{ Pos = Vector3.new(0, 82, 0), Size = Vector3.new(170, 4, 170) },
		{ Pos = Vector3.new(0, -14, 0), Size = Vector3.new(170, 4, 170) },
	}
	for idx, w in ipairs(enclosureWalls) do
		makePart({
			Name = "VoidWall_" .. tostring(idx),
			Size = w.Size,
			CF = CFrame.new(origin + w.Pos),
			Color = VOID_COLOR,
			Material = Enum.Material.SmoothPlastic,
		})
	end

	-- Dark cosmic floor disk + subtle rim ring
	makePart({
		Name = "CosmicFloor",
		Size = Vector3.new(0.4, 72, 72),
		CF = CFrame.new(origin + Vector3.new(0, -0.25, 0)) * CFrame.Angles(0, 0, math.pi * 0.5),
		Color = Color3.fromRGB(13, 10, 28),
		Material = Enum.Material.SmoothPlastic,
		Shape = Enum.PartType.Cylinder,
	})

	-- Distant cosmic star specks
	for i = 1, 22 do
		local ang = (i / 22) * math.pi * 2
		local dist = 34 + (i % 3) * 10
		local sy = 4 + (i * 7) % 28
		local starP = makePart({
			Name = "CosmicStar_" .. tostring(i),
			Size = Vector3.new(0.32, 0.32, 0.32),
			CF = CFrame.new(origin + Vector3.new(math.cos(ang) * dist, sy, math.sin(ang) * dist)),
			Color = (i % 2 == 0) and rarityColor or Color3.fromRGB(205, 195, 255),
			Material = Enum.Material.Neon,
			Shape = Enum.PartType.Ball,
		})
		if isUR then
			table.insert(dynamicNeonParts, { Part = starP, Phase = i * 0.08, Role = "Crystal" })
		end
	end

	-- Soft front & top fill lights so gold & indigo stone sculpt reads sharply in 3D
	local fillHost = makePart({
		Name = "StageFillLightHost",
		Size = Vector3.new(1, 1, 1),
		CF = CFrame.new(origin + Vector3.new(0, 11, 20)),
		Color = VOID_COLOR,
		Transparency = 1,
	})
	local frontFill = Instance.new("PointLight")
	frontFill.Color = Color3.fromRGB(215, 210, 255)
	frontFill.Brightness = 1.65
	frontFill.Range = 58
	frontFill.Shadows = false
	frontFill.Parent = fillHost

	local topRimHost = makePart({
		Name = "StageRimLightHost",
		Size = Vector3.new(1, 1, 1),
		CF = CFrame.new(origin + Vector3.new(0, 17, 6)),
		Color = GOLD_BRIGHT,
		Transparency = 1,
	})
	local topRimLight = Instance.new("PointLight")
	topRimLight.Color = Color3.fromRGB(255, 225, 175)
	topRimLight.Brightness = 1.25
	topRimLight.Range = 42
	topRimLight.Shadows = false
	topRimLight.Parent = topRimHost

	local function addDiamondInlay(parent: Instance, centerCF: CFrame, w: number, h: number, depth: number, phase: number)
		-- Gold diamond bezel + Glass facet + Neon core
		makePart({
			Name = "CrystalBezel",
			Size = Vector3.new(w, h, depth),
			CF = centerCF * CFrame.Angles(0, 0, math.pi * 0.25),
			Color = GOLD_MAIN,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
			Parent = parent,
		})
		local glassCore = makePart({
			Name = "CrystalGlass",
			Size = Vector3.new(w * 0.72, h * 0.72, depth + 0.12),
			CF = centerCF * CFrame.Angles(0, 0, math.pi * 0.25),
			Color = DOOR_CRYSTAL_MID,
			Material = Enum.Material.Glass,
			Transparency = 0.16,
			Reflectance = 0.3,
			Parent = parent,
		})
		local neonCore = makePart({
			Name = "CrystalNeon",
			Size = Vector3.new(w * 0.46, h * 0.46, depth + 0.22),
			CF = centerCF * CFrame.Angles(0, 0, math.pi * 0.25),
			Color = Color3.fromRGB(80, 130, 255),
			Material = Enum.Material.Neon,
			Parent = parent,
		})
		table.insert(dynamicNeonParts, { Part = neonCore, Phase = phase, Role = "Crystal" })
		table.insert(dynamicNeonParts, { Part = glassCore, Phase = phase + 0.12, Role = "GlassTint" })
	end

	-- 1. Stepped Stone Base & Threshold
	makePart({
		Name = "BaseStep1",
		Size = Vector3.new(23.0, 0.72, 7.2),
		CF = CFrame.new(origin + Vector3.new(0, 0.36, 0)),
		Color = STONE_MAIN,
	})
	makePart({
		Name = "BaseStep1Gold",
		Size = Vector3.new(23.2, 0.18, 7.4),
		CF = CFrame.new(origin + Vector3.new(0, 0.76, 0)),
		Color = GOLD_MAIN,
		Material = Enum.Material.Metal,
		Reflectance = 0.25,
	})
	makePart({
		Name = "BaseStep2",
		Size = Vector3.new(20.4, 0.62, 5.6),
		CF = CFrame.new(origin + Vector3.new(0, 1.12, 0)),
		Color = STONE_MAIN,
	})
	makePart({
		Name = "BaseStep2Gold",
		Size = Vector3.new(20.6, 0.16, 5.8),
		CF = CFrame.new(origin + Vector3.new(0, 1.48, 0)),
		Color = GOLD_MAIN,
		Material = Enum.Material.Metal,
		Reflectance = 0.25,
	})
	-- Curved threshold apron protruding slightly forward
	makePart({
		Name = "ThresholdApron",
		Size = Vector3.new(0.55, 11.4, 4.6),
		CF = CFrame.new(origin + Vector3.new(0, 1.15, 2.3)) * CFrame.Angles(0, 0, math.pi * 0.5),
		Color = STONE_DARK,
		Shape = Enum.PartType.Cylinder,
	})
	makePart({
		Name = "ThresholdApronGold",
		Size = Vector3.new(0.20, 11.7, 4.9),
		CF = CFrame.new(origin + Vector3.new(0, 1.42, 2.3)) * CFrame.Angles(0, 0, math.pi * 0.5),
		Color = GOLD_MAIN,
		Material = Enum.Material.Metal,
		Shape = Enum.PartType.Cylinder,
	})
	-- Inner door sill
	makePart({
		Name = "DoorSill",
		Size = Vector3.new(10.6, 0.34, 2.4),
		CF = CFrame.new(origin + Vector3.new(0, 1.68, 0.1)),
		Color = STONE_DARK,
	})
	makePart({
		Name = "DoorSillGold",
		Size = Vector3.new(10.6, 0.14, 2.65),
		CF = CFrame.new(origin + Vector3.new(0, 1.82, 0.1)),
		Color = GOLD_MAIN,
		Material = Enum.Material.Metal,
	})

	-- 2. Twin Ornate Pillars (Left & Right) + Faceted Spire Crystals
	for idxSide, side in ipairs({ -1, 1 }) do
		local px = side * 6.85
		local pFolder = Instance.new("Folder")
		pFolder.Name = (side < 0) and "LeftPillar" or "RightPillar"
		pFolder.Parent = stage

		-- Stepped pedestal
		makePart({ Name = "Pedestal1", Size = Vector3.new(4.3, 1.0, 4.2), CF = CFrame.new(origin + Vector3.new(px, 2.05, 0)), Color = STONE_MAIN, Parent = pFolder })
		makePart({ Name = "Pedestal1Gold", Size = Vector3.new(4.5, 0.24, 4.4), CF = CFrame.new(origin + Vector3.new(px, 2.60, 0)), Color = GOLD_MAIN, Material = Enum.Material.Metal, Parent = pFolder })
		makePart({ Name = "Pedestal2", Size = Vector3.new(3.6, 1.1, 3.6), CF = CFrame.new(origin + Vector3.new(px, 3.22, 0)), Color = STONE_DARK, Parent = pFolder })
		makePart({ Name = "Pedestal2Gold", Size = Vector3.new(3.85, 0.26, 3.85), CF = CFrame.new(origin + Vector3.new(px, 3.86, 0)), Color = GOLD_MAIN, Material = Enum.Material.Metal, Parent = pFolder })

		-- Main column shaft
		makePart({ Name = "ShaftCore", Size = Vector3.new(2.9, 7.4, 3.0), CF = CFrame.new(origin + Vector3.new(px, 7.65, 0)), Color = STONE_MAIN, Parent = pFolder })
		makePart({ Name = "ShaftFrontPanel", Size = Vector3.new(1.9, 6.9, 3.18), CF = CFrame.new(origin + Vector3.new(px, 7.65, 0)), Color = STONE_DARK, Parent = pFolder })
		makePart({ Name = "ShaftSidePanel", Size = Vector3.new(3.08, 6.9, 1.85), CF = CFrame.new(origin + Vector3.new(px, 7.65, 0)), Color = STONE_DARK, Parent = pFolder })

		-- Corner gold pilasters & horizontal moldings
		for _, cx in ipairs({ -1.38, 1.38 }) do
			for _, cz in ipairs({ -1.42, 1.42 }) do
				makePart({
					Name = "GoldPilaster",
					Size = Vector3.new(0.28, 7.4, 0.28),
					CF = CFrame.new(origin + Vector3.new(px + cx, 7.65, cz)),
					Color = GOLD_MAIN,
					Material = Enum.Material.Metal,
					Reflectance = 0.22,
					Parent = pFolder,
				})
			end
		end
		for _, bandY in ipairs({ 6.5, 9.2, 11.4 }) do
			local bw = (bandY > 11) and 3.6 or 3.35
			makePart({ Name = "CollarStone", Size = Vector3.new(bw, 0.55, bw), CF = CFrame.new(origin + Vector3.new(px, bandY, 0)), Color = STONE_LIGHT, Parent = pFolder })
			makePart({ Name = "CollarGold", Size = Vector3.new(bw + 0.22, 0.24, bw + 0.22), CF = CFrame.new(origin + Vector3.new(px, bandY + 0.34, 0)), Color = GOLD_MAIN, Material = Enum.Material.Metal, Parent = pFolder })
		end

		-- Inlaid diamond crystals along front & outer side of pillar
		addDiamondInlay(pFolder, CFrame.new(origin + Vector3.new(px, 2.15, 2.08)), 0.95, 1.25, 0.28, idxSide * 0.15)
		addDiamondInlay(pFolder, CFrame.new(origin + Vector3.new(px, 5.15, 1.62)), 0.92, 1.35, 0.28, idxSide * 0.25)
		addDiamondInlay(pFolder, CFrame.new(origin + Vector3.new(px, 8.05, 1.62)), 0.78, 1.15, 0.28, idxSide * 0.35)
		addDiamondInlay(pFolder, CFrame.new(origin + Vector3.new(px, 10.35, 1.62)), 0.72, 0.72, 0.28, idxSide * 0.45)

		local outerFaceX = px + side * 1.60
		addDiamondInlay(pFolder, CFrame.new(origin + Vector3.new(outerFaceX, 5.15, 0)) * CFrame.Angles(0, side * math.pi * 0.5, 0), 0.92, 1.35, 0.28, idxSide * 0.55)
		addDiamondInlay(pFolder, CFrame.new(origin + Vector3.new(outerFaceX, 8.05, 0)) * CFrame.Angles(0, side * math.pi * 0.5, 0), 0.78, 1.15, 0.28, idxSide * 0.65)

		-- Faceted Spire Crystal atop pillar
		makePart({ Name = "SpireCup", Size = Vector3.new(2.2, 0.65, 2.2), CF = CFrame.new(origin + Vector3.new(px, 12.15, 0)), Color = GOLD_MAIN, Material = Enum.Material.Metal, Parent = pFolder })
		local spireBaseY = 12.45
		local spireH = 3.25
		local spireCore = makePart({
			Name = "SpireCrystalCore",
			Size = Vector3.new(1.05, spireH * 0.86, 1.05),
			CF = CFrame.new(origin + Vector3.new(px, spireBaseY + spireH * 0.44, 0)) * CFrame.Angles(0, math.pi * 0.25, 0),
			Color = DOOR_CRYSTAL_HIGH,
			Material = Enum.Material.Neon,
			Parent = pFolder,
		})
		table.insert(dynamicNeonParts, { Part = spireCore, Phase = idxSide * 0.3, Role = "Crystal" })
		for f = 0, 3 do
			local fRot = CFrame.Angles(0, f * math.pi * 0.5, 0)
			local facetCF = CFrame.new(origin + Vector3.new(px, spireBaseY + spireH * 0.5, 0)) * fRot * CFrame.new(0, 0, 0.38)
			local facet = makePart({
				Name = "SpireFacet_" .. tostring(f),
				ClassName = "WedgePart",
				Size = Vector3.new(0.76, spireH, 0.76),
				CF = facetCF,
				Color = DOOR_CRYSTAL_MID,
				Material = Enum.Material.Glass,
				Transparency = 0.14,
				Reflectance = 0.35,
				Parent = pFolder,
			})
			table.insert(dynamicNeonParts, { Part = facet, Phase = idxSide * 0.3 + f * 0.1, Role = "GlassTint" })
			makePart({
				Name = "SpireProng_" .. tostring(f),
				ClassName = "WedgePart",
				Size = Vector3.new(0.45, 1.15, 0.45),
				CF = CFrame.new(origin + Vector3.new(px, spireBaseY + 0.45, 0)) * fRot * CFrame.new(0, 0, 0.85),
				Color = GOLD_MAIN,
				Material = Enum.Material.Metal,
				Parent = pFolder,
			})
		end
	end

	-- 3. Layered Gothic Arch & Central Diamond Crest
	local archFolder = Instance.new("Folder")
	archFolder.Name = "GothicArch"
	archFolder.Parent = stage
	local archSteps = 8
	for _, side in ipairs({ -1, 1 }) do
		for i = 1, archSteps do
			local t0 = (i - 1) / archSteps
			local t1 = i / archSteps
			local p0 = origin + Vector3.new(side * 5.45 * (1 - t0), 11.15 + 4.95 * math.sin(t0 * math.pi * 0.5) + 0.30 * t0, 0)
			local p1 = origin + Vector3.new(side * 5.45 * (1 - t1), 11.15 + 4.95 * math.sin(t1 * math.pi * 0.5) + 0.30 * t1, 0)
			local mid = (p0 + p1) * 0.5
			local dir = (p1 - p0)
			local segLen = dir.Magnitude + 0.28
			local tangent = dir.Unit
			local normalOut = Vector3.new(-tangent.Y * side, tangent.X * side, 0).Unit
			local segCF = CFrame.fromMatrix(mid, tangent, normalOut)

			makePart({ Name = "ArchStone", Size = Vector3.new(segLen, 1.32, 2.0), CF = segCF, Color = STONE_MAIN, Parent = archFolder })
			makePart({ Name = "ArchGoldOuter", Size = Vector3.new(segLen + 0.08, 0.42, 2.28), CF = segCF * CFrame.new(0, 0.72, 0), Color = GOLD_MAIN, Material = Enum.Material.Metal, Reflectance = 0.25, Parent = archFolder })
			makePart({ Name = "ArchGoldInner", Size = Vector3.new(segLen + 0.08, 0.36, 2.26), CF = segCF * CFrame.new(0, -0.68, 0), Color = GOLD_MAIN, Material = Enum.Material.Metal, Reflectance = 0.25, Parent = archFolder })
			local ribGlow = makePart({ Name = "ArchCrystalStrip", Size = Vector3.new(segLen, 0.32, 2.12), CF = segCF * CFrame.new(0, 0.10, 0), Color = DOOR_CRYSTAL_MID, Material = Enum.Material.Neon, Parent = archFolder })
			table.insert(dynamicNeonParts, { Part = ribGlow, Phase = i * 0.06, Role = "ArchTrim" })
		end

		-- Gothic sweeping horn fin flanking upper arch
		makePart({
			Name = "GothicWingFin",
			ClassName = "WedgePart",
			Size = Vector3.new(0.75, 2.35, 1.45),
			CF = CFrame.new(origin + Vector3.new(side * 4.55, 14.35, 0.15)) * CFrame.Angles(0, side * math.pi * 0.5, side * math.rad(-22)),
			Color = GOLD_MAIN,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
			Parent = archFolder,
		})
	end

	-- Top Center Diamond Crest
	local crestPos = origin + Vector3.new(0, 16.55, 0.45)
	makePart({
		Name = "CrestBackBezel",
		Size = Vector3.new(2.85, 2.85, 1.15),
		CF = CFrame.new(crestPos) * CFrame.Angles(0, 0, math.pi * 0.25),
		Color = GOLD_MAIN,
		Material = Enum.Material.Metal,
		Reflectance = 0.3,
		Parent = archFolder,
	})
	makePart({
		Name = "CrestPointCrown",
		ClassName = "WedgePart",
		Size = Vector3.new(0.75, 1.65, 1.35),
		CF = CFrame.new(origin + Vector3.new(0, 18.45, 0.45)),
		Color = GOLD_BRIGHT,
		Material = Enum.Material.Metal,
		Parent = archFolder,
	})
	local crestGlass = makePart({
		Name = "CrestCrystalGlass",
		Size = Vector3.new(2.12, 2.12, 1.38),
		CF = CFrame.new(crestPos) * CFrame.Angles(0, 0, math.pi * 0.25),
		Color = DOOR_CRYSTAL_HIGH,
		Material = Enum.Material.Glass,
		Transparency = 0.14,
		Reflectance = 0.35,
		Parent = archFolder,
	})
	local crestNeon = makePart({
		Name = "CrestCrystalCore",
		Size = Vector3.new(1.48, 1.48, 1.56),
		CF = CFrame.new(crestPos) * CFrame.Angles(0, 0, math.pi * 0.25),
		Color = rarityColor,
		Material = Enum.Material.Neon,
		Parent = archFolder,
	})
	table.insert(dynamicNeonParts, { Part = crestNeon, Phase = 0, Role = "Crystal" })
	table.insert(dynamicNeonParts, { Part = crestGlass, Phase = 0.2, Role = "GlassTint" })

	-- 4. Twin Hinged Doors (LeftDoorPivot & RightDoorPivot)
	local leftHingeCFrame = CFrame.new(origin + Vector3.new(-4.85, 6.4, 0.38))
	local rightHingeCFrame = CFrame.new(origin + Vector3.new(4.85, 6.4, 0.38))

	local leftPivot = makePart({
		Name = "LeftDoorPivot",
		Size = Vector3.new(0.3, 0.3, 0.3),
		CF = leftHingeCFrame,
		Color = GOLD_MAIN,
		Transparency = 1,
	})
	local rightPivot = makePart({
		Name = "RightDoorPivot",
		Size = Vector3.new(0.3, 0.3, 0.3),
		CF = rightHingeCFrame,
		Color = GOLD_MAIN,
		Transparency = 1,
	})

	local function buildDoorLeaf(side: number, hingeCF: CFrame, listOut: { { Part: BasePart, RelCF: CFrame } })
		local doorFolder = Instance.new("Folder")
		doorFolder.Name = (side < 0) and "LeftDoorLeaf" or "RightDoorLeaf"
		doorFolder.Parent = stage

		local function addDoorPart(p: BasePart)
			p.Parent = doorFolder
			table.insert(listOut, { Part = p, RelCF = hingeCF:ToObjectSpace(p.CFrame) })
		end

		local midX = side * 2.42 -- center of each 4.84-wide door leaf (hinge at side*4.85, seam at 0)
		local doorZ = 0.38

		-- Royal-blue faceted crystal panel body
		addDoorPart(makePart({
			Name = "DoorBasePanel",
			Size = Vector3.new(4.78, 9.6, 0.56),
			CF = CFrame.new(origin + Vector3.new(midX, 6.75, doorZ)),
			Color = DOOR_CRYSTAL_DEEP,
			Material = Enum.Material.Glass,
			Reflectance = 0.16,
		}))
		-- Arched upper crystal crown fitting cleanly under Gothic arch
		addDoorPart(makePart({
			Name = "DoorUpperArchCrystal",
			ClassName = "WedgePart",
			Size = Vector3.new(0.56, 2.45, 4.68),
			CF = CFrame.fromMatrix(
				origin + Vector3.new(midX, 12.75, doorZ),
				Vector3.new(0, 0, side),
				Vector3.new(0, 1, 0)
			),
			Color = DOOR_CRYSTAL_MID,
			Material = Enum.Material.Glass,
			Reflectance = 0.22,
		}))
		-- Faceted stained-crystal overlay shards
		addDoorPart(makePart({
			Name = "CrystalFacet1",
			Size = Vector3.new(2.2, 6.2, 0.62),
			CF = CFrame.new(origin + Vector3.new(midX - side * 0.55, 6.8, doorZ)) * CFrame.Angles(0, 0, side * math.rad(14)),
			Color = DOOR_CRYSTAL_MID,
			Material = Enum.Material.Glass,
			Transparency = 0.18,
			Reflectance = 0.28,
		}))
		addDoorPart(makePart({
			Name = "CrystalFacet2",
			Size = Vector3.new(1.85, 5.4, 0.64),
			CF = CFrame.new(origin + Vector3.new(midX + side * 0.72, 6.9, doorZ)) * CFrame.Angles(0, 0, side * math.rad(-16)),
			Color = DOOR_CRYSTAL_HIGH,
			Material = Enum.Material.Glass,
			Transparency = 0.24,
			Reflectance = 0.3,
		}))

		-- Heavy Gold Outer Frame + Diagonal Lattice Ribs
		addDoorPart(makePart({
			Name = "GoldOuterStile",
			Size = Vector3.new(0.46, 9.9, 0.74),
			CF = CFrame.new(origin + Vector3.new(side * 4.62, 6.85, doorZ)),
			Color = GOLD_MAIN,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
		}))
		addDoorPart(makePart({
			Name = "GoldInnerStile",
			Size = Vector3.new(0.38, 12.0, 0.74),
			CF = CFrame.new(origin + Vector3.new(side * 0.21, 7.9, doorZ)),
			Color = GOLD_MAIN,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
		}))
		addDoorPart(makePart({
			Name = "GoldBottomRail",
			Size = Vector3.new(4.82, 0.48, 0.76),
			CF = CFrame.new(origin + Vector3.new(midX, 2.08, doorZ)),
			Color = GOLD_MAIN,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
		}))
		-- Slanted upper gold frame rail along Gothic arch edge
		addDoorPart(makePart({
			Name = "GoldTopArchRail",
			Size = Vector3.new(5.32, 0.48, 0.76),
			CF = CFrame.new(origin + Vector3.new(midX, 12.78, doorZ)) * CFrame.Angles(0, 0, -side * math.rad(27.5)),
			Color = GOLD_MAIN,
			Material = Enum.Material.Metal,
			Reflectance = 0.25,
		}))
		-- Decorative inner gold lattice bars
		addDoorPart(makePart({
			Name = "GoldLatticeUpper",
			Size = Vector3.new(0.18, 4.4, 0.68),
			CF = CFrame.new(origin + Vector3.new(midX, 10.1, doorZ)) * CFrame.Angles(0, 0, side * math.rad(24)),
			Color = GOLD_BRIGHT,
			Material = Enum.Material.Metal,
		}))
		addDoorPart(makePart({
			Name = "GoldLatticeLower",
			Size = Vector3.new(0.18, 4.4, 0.68),
			CF = CFrame.new(origin + Vector3.new(midX, 3.85, doorZ)) * CFrame.Angles(0, 0, -side * math.rad(24)),
			Color = GOLD_BRIGHT,
			Material = Enum.Material.Metal,
		}))

		-- Two Gold Cylindrical Hinges on outer edge
		for _, hy in ipairs({ 3.45, 9.65 }) do
			addDoorPart(makePart({
				Name = "DoorHingeCyl",
				Size = Vector3.new(0.95, 0.44, 0.44),
				CF = CFrame.new(origin + Vector3.new(side * 4.82, hy, doorZ + 0.14)) * CFrame.Angles(0, 0, math.pi * 0.5),
				Color = GOLD_BRIGHT,
				Material = Enum.Material.Metal,
				Reflectance = 0.3,
				Shape = Enum.PartType.Cylinder,
			}))
		end

		-- Half-Diamond Gold & Crystal Emblem on Inner Edge (joins at x = 0 into complete 4-pointed star!)
		local seamCenter = origin + Vector3.new(side * 0.02, 6.65, doorZ + 0.26)
		local function addHalfStarWedge(name: string, w: number, halfH: number, thick: number, color: Color3, mat: Enum.Material, transp: number, role: string?)
			local xUp = (side < 0) and Vector3.new(0, 0, -1) or Vector3.new(0, 0, 1)
			local xDn = (side < 0) and Vector3.new(0, 0, 1) or Vector3.new(0, 0, -1)
			local upW = makePart({
				Name = name .. "_Up",
				ClassName = "WedgePart",
				Size = Vector3.new(thick, halfH, w),
				CF = CFrame.fromMatrix(seamCenter + Vector3.new(side * (w * 0.5), halfH * 0.5, 0), xUp, Vector3.new(0, 1, 0)),
				Color = color,
				Material = mat,
				Transparency = transp,
			})
			local dnW = makePart({
				Name = name .. "_Dn",
				ClassName = "WedgePart",
				Size = Vector3.new(thick, halfH, w),
				CF = CFrame.fromMatrix(seamCenter + Vector3.new(side * (w * 0.5), -halfH * 0.5, 0), xDn, Vector3.new(0, -1, 0)),
				Color = color,
				Material = mat,
				Transparency = transp,
			})
			addDoorPart(upW)
			addDoorPart(dnW)
			if role then
				table.insert(dynamicNeonParts, { Part = upW, Phase = (side < 0) and 0.1 or 0.4, Role = role })
				table.insert(dynamicNeonParts, { Part = dnW, Phase = (side < 0) and 0.2 or 0.5, Role = role })
			end
		end

		addHalfStarWedge("StarBezel", 2.10, 3.05, 0.36, GOLD_MAIN, Enum.Material.Metal, 0, nil)
		addHalfStarWedge("StarGlass", 1.56, 2.38, 0.46, DOOR_CRYSTAL_HIGH, Enum.Material.Glass, 0.12, "GlassTint")
		addHalfStarWedge("StarNeon", 1.05, 1.65, 0.54, rarityColor, Enum.Material.Neon, 0, "Crystal")
	end

	buildDoorLeaf(-1, leftHingeCFrame, leftDoorParts)
	buildDoorLeaf(1, rightHingeCFrame, rightDoorParts)

	-- 5. Interior Light Core, PointLight, 6 Volumetric Beams/Shafts & ParticleEmitter
	local portalCore = makePart({
		Name = "InteriorPortalPlane",
		Size = Vector3.new(9.7, 11.4, 0.32),
		CF = CFrame.new(origin + Vector3.new(0, 7.35, -0.35)),
		Color = rarityColor,
		Material = Enum.Material.Neon,
		Transparency = 0.02,
	})
	table.insert(dynamicNeonParts, { Part = portalCore, Phase = 0, Role = "Portal" })

	local portalCrown = makePart({
		Name = "InteriorPortalCrown",
		Size = Vector3.new(0.32, 9.6, 5.8),
		CF = CFrame.new(origin + Vector3.new(0, 12.6, -0.35)) * CFrame.Angles(0, math.pi * 0.5, 0),
		Color = rarityColor,
		Material = Enum.Material.Neon,
		Transparency = 0.02,
		Shape = Enum.PartType.Cylinder,
	})
	table.insert(dynamicNeonParts, { Part = portalCrown, Phase = 0.15, Role = "Portal" })

	local lightAnchor = makePart({
		Name = "PortalLightAnchor",
		Size = Vector3.new(1, 1, 1),
		CF = CFrame.new(origin + Vector3.new(0, 6, 1.5)),
		Color = rarityColor,
		Transparency = 1,
	})

	local portalPointLight = Instance.new("PointLight")
	portalPointLight.Name = "PortalPointLight"
	portalPointLight.Color = rarityColor
	portalPointLight.Brightness = 0
	portalPointLight.Range = 64
	portalPointLight.Shadows = false
	portalPointLight.Parent = lightAnchor

	local motesEmitter = Instance.new("ParticleEmitter")
	motesEmitter.Name = "RarityStarMotes"
	motesEmitter.Color = isUR and urColorSeq or ColorSequence.new(rarityColor, Color3.fromRGB(255, 255, 255))
	motesEmitter.LightEmission = 1
	motesEmitter.LightInfluence = 0
	motesEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.12),
		NumberSequenceKeypoint.new(0.4, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	motesEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.75, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	motesEmitter.Lifetime = NumberRange.new(0.75, 1.45)
	motesEmitter.Speed = NumberRange.new(10, 22)
	motesEmitter.SpreadAngle = Vector2.new(38, 32)
	motesEmitter.EmissionDirection = Enum.NormalId.Front
	motesEmitter.Rate = 0
	motesEmitter.Parent = lightAnchor

	-- 6 Angled Volumetric Light-Ray Beams + Translucent Neon Shafts pointing forward (+Z)
	local rayDefs = {
		{ Yaw = -16, Pitch = 7, OffX = -2.2, OffY = 2.0 },
		{ Yaw = -7, Pitch = 10, OffX = -0.8, OffY = 3.2 },
		{ Yaw = 0, Pitch = 4, OffX = 0.0, OffY = 0.6 },
		{ Yaw = 7, Pitch = 11, OffX = 0.8, OffY = 3.2 },
		{ Yaw = 16, Pitch = 7, OffX = 2.2, OffY = 2.0 },
		{ Yaw = 0, Pitch = -5, OffX = 0.0, OffY = -1.6 },
	}
	for i, rd in ipairs(rayDefs) do
		local rayOrigin = origin + Vector3.new(rd.OffX, 6.2 + rd.OffY, 1.35)
		local rayRot = CFrame.Angles(math.rad(rd.Pitch), math.rad(rd.Yaw), 0)
		local shaftLen = 30
		local baseSize = Vector3.new(1.55, 1.55, shaftLen)
		local shaft = makePart({
			Name = "VolumetricShaft_" .. tostring(i),
			Size = Vector3.new(1.55, 1.55, 2),
			CF = CFrame.new(rayOrigin) * rayRot * CFrame.new(0, 0, 1),
			Color = rarityColor,
			Material = Enum.Material.Neon,
			Transparency = 1,
		})
		table.insert(volumetricShafts, {
			Part = shaft,
			BaseCF = CFrame.new(rayOrigin) * rayRot,
			MaxLen = shaftLen,
			BaseSize = baseSize,
			Phase = i * 0.14,
		})
		table.insert(dynamicNeonParts, { Part = shaft, Phase = i * 0.14, Role = "Shaft" })

		local att0 = Instance.new("Attachment")
		att0.Position = Vector3.new(rd.OffX, rd.OffY, 0)
		att0.Parent = lightAnchor

		local att1 = Instance.new("Attachment")
		att1.WorldPosition = (CFrame.new(rayOrigin) * rayRot * CFrame.new(0, 0, 32)).Position
		att1.Parent = lightAnchor

		local beam = Instance.new("Beam")
		beam.Name = "PortalLightBeam_" .. tostring(i)
		beam.Attachment0 = att0
		beam.Attachment1 = att1
		beam.Color = isUR and urColorSeq or ColorSequence.new(Color3.fromRGB(255, 255, 255), rarityColor)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Width0 = 2.4
		beam.Width1 = 9.0
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
		beam.Parent = lightAnchor
		table.insert(portalBeams, beam)
	end

	local function setDoorsAngle(leftDeg: number, rightDeg: number)
		local lCF = leftHingeCFrame * CFrame.Angles(0, math.rad(leftDeg), 0)
		local rCF = rightHingeCFrame * CFrame.Angles(0, math.rad(rightDeg), 0)
		leftPivot.CFrame = lCF
		rightPivot.CFrame = rCF
		for _, item in ipairs(leftDoorParts) do
			item.Part.CFrame = lCF * item.RelCF
		end
		for _, item in ipairs(rightDoorParts) do
			item.Part.CFrame = rCF * item.RelCF
		end
	end

	local function updateRarityVisuals(elapsed: number, chargeAlpha: number, beamAlpha: number)
		local baseDormant = Color3.fromRGB(58, 92, 220)
		for _, entry in ipairs(dynamicNeonParts) do
			local targetCol = isUR and Color3.fromHSV((elapsed * 0.85 + entry.Phase) % 1, 0.78, 1) or rarityColor
			if entry.Role == "Crystal" or entry.Role == "ArchTrim" then
				entry.Part.Color = baseDormant:Lerp(targetCol, chargeAlpha)
			elseif entry.Role == "GlassTint" then
				entry.Part.Color = DOOR_CRYSTAL_MID:Lerp(targetCol, chargeAlpha * 0.55)
			else
				entry.Part.Color = targetCol
			end
		end

		if isUR then
			portalPointLight.Color = Color3.fromHSV((elapsed * 0.9) % 1, 0.65, 1)
		else
			portalPointLight.Color = rarityColor
		end

		for _, s in ipairs(volumetricShafts) do
			local curLen = math.max(0.5, s.MaxLen * beamAlpha)
			local expandW = 0.65 + 0.95 * beamAlpha
			s.Part.Size = Vector3.new(s.BaseSize.X * expandW, s.BaseSize.Y * expandW, curLen)
			s.Part.CFrame = s.BaseCF * CFrame.new(0, 0, curLen * 0.5)
			s.Part.Transparency = 1 - (0.42 * beamAlpha)
		end

		for _, b in ipairs(portalBeams) do
			local headAlpha = math.clamp(1 - 0.72 * beamAlpha, 0.28, 1)
			b.Width0 = 1.6 + 2.0 * beamAlpha
			b.Width1 = 4.0 + 7.5 * beamAlpha
			b.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, headAlpha),
				NumberSequenceKeypoint.new(0.45, math.clamp(headAlpha + 0.25, 0, 1)),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end

	setDoorsAngle(0, 0)
	updateRarityVisuals(0, 0, 0)

	return {
		Stage = stage,
		Origin = origin,
		PointLight = portalPointLight,
		MotesEmitter = motesEmitter,
		SetDoorsAngle = setDoorsAngle,
		UpdateRarityVisuals = updateRarityVisuals,
		RarityColor = rarityColor,
	}
end

local function showGachaCutscene(results: { any })
	if not results or #results == 0 then return end
	if not HUD.GachaCutsceneOverlay or not HUD.CutsceneVfxLayer or not HUD.GachaResultsHolder or not HUD.GachaSummaryBar then
		return
	end

	gachaCutsceneToken += 1
	local myToken = gachaCutsceneToken
	stopGachaRenderLoop(false)

	if HUD.RestoreCutsceneBackdrop then
		local prevRestore = HUD.RestoreCutsceneBackdrop
		HUD.RestoreCutsceneBackdrop = nil
		pcall(prevRestore)
	end

	local oldCatcher = HUD.GachaCutsceneOverlay:FindFirstChild("OneTapRevealCatcher")
	if oldCatcher then oldCatcher:Destroy() end
	for _, c in ipairs(HUD.CutsceneVfxLayer:GetChildren()) do c:Destroy() end
	for _, c in ipairs(HUD.GachaResultsHolder:GetChildren()) do c:Destroy() end
	for _, c in ipairs(HUD.GachaSummaryBar:GetChildren()) do c:Destroy() end

	-- Close any open modals/drawers and hide 2D arena/HUD so workspace 3D gate renders clearly on mobile
	State.ActiveModal = "None"
	State.TeamPickerSlot = nil
	State.ModesSubView = "Overview"
	if HUD.OverlayModal then HUD.OverlayModal.Visible = false end
	if HUD.BentoDrawer then HUD.BentoDrawer.Visible = false end
	setDrawerOpen(false)
	if HUD.ToastFrame then HUD.ToastFrame.Visible = false end

	local wasWaveBarVisible = HUD.WaveBarArt and HUD.WaveBarArt.Visible or false
	local wasBossHudVisible = HUD.BossHudFrame and HUD.BossHudFrame.Visible or false
	local backdropRestored = false
	local function restoreCutsceneBackdrop()
		if backdropRestored then return end
		backdropRestored = true
		if HUD.RestoreCutsceneBackdrop == restoreCutsceneBackdrop then
			HUD.RestoreCutsceneBackdrop = nil
		end
		if HUD.Root then HUD.Root.BackgroundTransparency = 0 end
		if HUD.BattleArena then HUD.BattleArena.Visible = true end
		if HUD.FloatingTopHUD then HUD.FloatingTopHUD.Visible = true end
		if HUD.CornerActions then HUD.CornerActions.Visible = true end
		if HUD.TeamToggleBtn then HUD.TeamToggleBtn.Visible = true end
		if HUD.TeamStrip then HUD.TeamStrip.Visible = (State.IsTeamStripOpen == true) end
		if HUD.WaveBarArt then HUD.WaveBarArt.Visible = wasWaveBarVisible end
		if HUD.BossHudFrame then HUD.BossHudFrame.Visible = wasBossHudVisible end
	end
	HUD.RestoreCutsceneBackdrop = restoreCutsceneBackdrop

	if HUD.Root then HUD.Root.BackgroundTransparency = 1 end
	if HUD.BattleArena then HUD.BattleArena.Visible = false end
	if HUD.FloatingTopHUD then HUD.FloatingTopHUD.Visible = false end
	if HUD.WaveBarArt then HUD.WaveBarArt.Visible = false end
	if HUD.BossHudFrame then HUD.BossHudFrame.Visible = false end
	if HUD.TeamToggleBtn then HUD.TeamToggleBtn.Visible = false end
	if HUD.TeamStrip then HUD.TeamStrip.Visible = false end
	if HUD.CornerActions then HUD.CornerActions.Visible = false end

	-- 1. Peak Rarity Detection & Per-Rarity Pull Counts
	local isMultiPull = (#results > 1)
	local rarityCounts: { [string]: number } = { UR = 0, SSR = 0, SR = 0, R = 0 }
	local bestItem = results[1]
	local bestRank = 0
	for _, item in ipairs(results) do
		local rKey = item.Rarity or "R"
		rarityCounts[rKey] = (rarityCounts[rKey] or 0) + 1
		local rank = HeroConfig.RarityOrder[rKey] or 1
		if rank > bestRank then
			bestRank = rank
			bestItem = item
		end
	end

	local peakRarity = (bestItem and bestItem.Rarity) or "R"
	local isURPeak = (peakRarity == "UR")
	local theme = GACHA_RARITY_THEME[peakRarity] or GACHA_RARITY_THEME.R

	local rainbowGradients: { UIGradient } = {}
	local activeThreads: { thread } = {}
	local activeTweens: { Tween } = {}
	local gateConn: RBXScriptConnection? = nil
	local gateModel: any = nil
	local flashOverlayRef: Frame? = nil
	local streakLayerRef: Frame? = nil
	local tapHintRef: TextLabel? = nil
	local allRevealed = false
	local tapCatcher: TextButton? = nil
	local multiCardSlots: { any } = {}
	local multiCardsBuilt = false

	-- Save player camera state cleanly so skipping or finishing always restores it (never stuck in Scriptable)
	local cam = workspace.CurrentCamera
	local savedCameraType = (cam and cam.CameraType ~= Enum.CameraType.Scriptable) and cam.CameraType or Enum.CameraType.Custom
	local savedCameraCFrame = cam and cam.CFrame or CFrame.new()
	local savedCameraFOV = cam and cam.FieldOfView or 70
	local cameraRestored = false

	local function trackTween(tw: Tween): Tween
		table.insert(activeTweens, tw)
		tw:Play()
		return tw
	end

	local function cleanupGateAndCamera()
		if gateConn then
			pcall(function()
				gateConn:Disconnect()
			end)
			gateConn = nil
		end
		if gateModel and gateModel.Stage and gateModel.Stage.Parent then
			pcall(function()
				gateModel.Stage:Destroy()
			end)
		end
		gateModel = nil
		local stale = workspace:FindFirstChild("GachaGateStage")
		if stale then
			pcall(function()
				stale:Destroy()
			end)
		end
		if not cameraRestored then
			cameraRestored = true
			pcall(function()
				local curCam = workspace.CurrentCamera
				if curCam then
					curCam.CameraType = savedCameraType
					curCam.CFrame = savedCameraCFrame
					curCam.FieldOfView = savedCameraFOV
				end
			end)
		end
	end
	HUD.ActiveGateCleanup = cleanupGateAndCamera

	local function cancelActiveCutsceneEffects()
		cleanupGateAndCamera()
		if flashOverlayRef and flashOverlayRef.Parent then
			flashOverlayRef.Visible = false
		end
		if streakLayerRef and streakLayerRef.Parent then
			streakLayerRef:Destroy()
			streakLayerRef = nil
		end
		for _, th in ipairs(activeThreads) do
			pcall(task.cancel, th)
		end
		activeThreads = {}
		for _, tw in ipairs(activeTweens) do
			pcall(function()
				tw:Cancel()
			end)
		end
		activeTweens = {}
	end

	local function ensureRainbowLoop()
		if activeGachaConn or #rainbowGradients == 0 then return end
		activeGachaConn = RunService.RenderStepped:Connect(function(dt: number)
			if gachaCutsceneToken ~= myToken or not HUD.GachaCutsceneOverlay.Visible then
				stopGachaRenderLoop(false)
				return
			end
			for _, g in ipairs(rainbowGradients) do
				if g.Parent then
					g.Rotation = (g.Rotation + 90 * dt) % 360
				end
			end
		end)
	end

	local function attachRainbowGradient(target: Instance, startRot: number?): UIGradient
		local grad = Instance.new("UIGradient")
		grad.Rotation = startRot or 35
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(70, 185, 255)),
			ColorSequenceKeypoint.new(0.28, Color3.fromRGB(185, 95, 255)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(244, 114, 182)),
			ColorSequenceKeypoint.new(0.80, Color3.fromRGB(255, 205, 65)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(70, 185, 255)),
		})
		grad.Parent = target
		table.insert(rainbowGradients, grad)
		return grad
	end

	local function addCardSoftAura(parent: Frame, cardTheme: any, z: number, startHidden: boolean?): Frame
		local softAura = Instance.new("Frame")
		softAura.Name = "PillarBeamAura"
		softAura.AnchorPoint = Vector2.new(0.5, 0.5)
		softAura.Position = UDim2.fromScale(0.5, 0.48)
		softAura.Size = UDim2.fromScale(0.94, 1.04)
		softAura.BackgroundColor3 = cardTheme.Prismatic and Color3.fromRGB(255, 255, 255) or cardTheme.Primary
		softAura.BackgroundTransparency = startHidden and 1 or 0
		softAura.Visible = not startHidden
		softAura.BorderSizePixel = 0
		softAura.ZIndex = z
		softAura.Parent = parent
		addCorner(softAura, 14)

		local auraGrad = Instance.new("UIGradient")
		auraGrad.Rotation = 90
		auraGrad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0.00, 1),
			NumberSequenceKeypoint.new(0.14, 0.46),
			NumberSequenceKeypoint.new(0.50, 0.34),
			NumberSequenceKeypoint.new(0.86, 0.46),
			NumberSequenceKeypoint.new(1.00, 1),
		})
		if cardTheme.Prismatic then
			auraGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(70, 185, 255)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(185, 95, 255)),
				ColorSequenceKeypoint.new(0.67, Color3.fromRGB(244, 114, 182)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 205, 65)),
			})
			table.insert(rainbowGradients, auraGrad)
		end
		auraGrad.Parent = softAura
		return softAura
	end

	local function populateSummaryBar(fadeIn: boolean)
		for _, c in ipairs(HUD.GachaSummaryBar:GetChildren()) do c:Destroy() end
		HUD.GachaSummaryBar.Visible = true
		addCorner(HUD.GachaSummaryBar, 10)
		addPixelStroke(HUD.GachaSummaryBar, THEME.Gold, 1.2, 0.35)

		local sumLayout = Instance.new("UIListLayout")
		sumLayout.FillDirection = Enum.FillDirection.Horizontal
		sumLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		sumLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		sumLayout.Padding = UDim.new(0.022, 0)
		sumLayout.SortOrder = Enum.SortOrder.LayoutOrder
		sumLayout.Parent = HUD.GachaSummaryBar

		createText(HUD.GachaSummaryBar, {
			Text = string.format("%dx SUMMON RESULTS", #results),
			Size = UDim2.fromScale(0.30, 0.80),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 14,
			Scaled = true,
			ZIndex = 133,
		}).LayoutOrder = 1

		for idx, rKey in ipairs({ "UR", "SSR", "SR", "R" }) do
			local rTheme = GACHA_RARITY_THEME[rKey]
			local cnt = rarityCounts[rKey] or 0
			local chip = createText(HUD.GachaSummaryBar, {
				Text = string.format("%s: %d", rKey, cnt),
				Size = UDim2.fromScale(0.14, 0.72),
				Color = cnt > 0 and rTheme.Primary or THEME.TextMuted,
				Font = FONTS.Arcade,
				TextSize = 13,
				Scaled = true,
				ZIndex = 133,
			})
			chip.LayoutOrder = idx + 1
			chip.BackgroundColor3 = Color3.fromRGB(18, 24, 42)
			chip.BackgroundTransparency = cnt > 0 and 0.15 or 0.45
			addCorner(chip, 8)
			addPixelStroke(chip, cnt > 0 and rTheme.Primary or THEME.Border, cnt > 0 and 1.4 or 1, cnt > 0 and 0.25 or 0.65)
		end

		if fadeIn then
			HUD.GachaSummaryBar.BackgroundTransparency = 1
			local barScale = Instance.new("UIScale")
			barScale.Scale = 0.88
			barScale.Parent = HUD.GachaSummaryBar
			trackTween(TweenService:Create(HUD.GachaSummaryBar, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 0.22,
			}))
			trackTween(TweenService:Create(barScale, TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Scale = 1,
			}))
		else
			HUD.GachaSummaryBar.BackgroundTransparency = 0.22
		end
	end

	-- Multi-pull 10-card row builder (starts face-down with cardBackFrame visible, cardFrontFrame hidden)
	local function buildMultiPullCards()
		if multiCardsBuilt then return end
		multiCardsBuilt = true
		multiCardSlots = {}
		for _, c in ipairs(HUD.GachaResultsHolder:GetChildren()) do c:Destroy() end

		local count = #results
		local padScale = count > 5 and 0.008 or 0.018
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rowLayout.Padding = UDim.new(padScale, 0)
		rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rowLayout.Parent = HUD.GachaResultsHolder

		local cardWidth = (count <= 5) and math.min(0.185, 0.88 / count) or math.min(0.092, 0.92 / count)
		local cardHeight = (count > 5) and 0.94 or 0.88
		local idleCol = (SpriteConfig and type(SpriteConfig.Columns) == "table" and SpriteConfig.Columns.IDLE) or 0

		for idx, item in ipairs(results) do
			local heroId = item.HeroId or item.Id or "Rimuru"
			local okDef, def = pcall(HeroConfig.GetHero, heroId)
			if not okDef then def = nil end
			local rarityKey = item.Rarity or "R"
			local isUR = (rarityKey == "UR")
			local itemTheme = GACHA_RARITY_THEME[rarityKey] or GACHA_RARITY_THEME.R
			local rCol = itemTheme.Primary

			local cellWrap = Instance.new("Frame")
			cellWrap.Name = "ResultCard_" .. tostring(idx)
			cellWrap.LayoutOrder = idx
			cellWrap.Size = UDim2.fromScale(cardWidth, cardHeight)
			cellWrap.BackgroundTransparency = 1
			cellWrap.ZIndex = isUR and 132 or 131
			cellWrap.Parent = HUD.GachaResultsHolder

			local pillarBeam = addCardSoftAura(cellWrap, itemTheme, 131, true)

			local flipWrapper = Instance.new("Frame")
			flipWrapper.Name = "FlipWrapper"
			flipWrapper.AnchorPoint = Vector2.new(0.5, 0.5)
			flipWrapper.Position = UDim2.fromScale(0.5, 0.5)
			flipWrapper.Size = UDim2.fromScale(1, 1)
			flipWrapper.BackgroundTransparency = 1
			flipWrapper.BorderSizePixel = 0
			flipWrapper.ZIndex = isUR and 133 or 132
			flipWrapper.Parent = cellWrap

			local popScale = Instance.new("UIScale")
			popScale.Scale = 1
			popScale.Parent = flipWrapper

			local cardBackFrame = Instance.new("Frame")
			cardBackFrame.Name = "CardBackFrame"
			cardBackFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			cardBackFrame.Position = UDim2.fromScale(0.5, 0.44)
			cardBackFrame.Size = UDim2.fromScale(0.84, 0.64)
			cardBackFrame.BackgroundColor3 = Color3.fromRGB(12, 22, 48)
			cardBackFrame.BackgroundTransparency = 0.04
			cardBackFrame.BorderSizePixel = 0
			cardBackFrame.Visible = true
			cardBackFrame.ZIndex = 133
			cardBackFrame.Parent = flipWrapper
			addCorner(cardBackFrame, 12)
			local backStroke = addPixelStroke(cardBackFrame, THEME.GoldBright, 1.8, 0.12)

			local backGrad = Instance.new("UIGradient")
			backGrad.Rotation = 125
			backGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(24, 42, 88)),
				ColorSequenceKeypoint.new(0.50, Color3.fromRGB(11, 18, 40)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(30, 48, 92)),
			})
			backGrad.Parent = cardBackFrame

			local backInner = Instance.new("Frame")
			backInner.AnchorPoint = Vector2.new(0.5, 0.5)
			backInner.Position = UDim2.fromScale(0.5, 0.5)
			backInner.Size = UDim2.fromScale(0.84, 0.88)
			backInner.BackgroundTransparency = 1
			backInner.ZIndex = 134
			backInner.Parent = cardBackFrame
			addCorner(backInner, 8)
			addPixelStroke(backInner, THEME.Gold, 1.1, 0.35)

			local backEmblem = Instance.new("ImageLabel")
			backEmblem.Name = "MysticEmblem"
			backEmblem.AnchorPoint = Vector2.new(0.5, 0.5)
			backEmblem.Position = UDim2.fromScale(0.5, 0.5)
			backEmblem.Size = UDim2.fromScale(0.72, 0.48)
			backEmblem.ImageColor3 = THEME.GoldBright
			backEmblem.ImageTransparency = 0.14
			backEmblem.ZIndex = 135
			pcall(applyMagicCircleSprite, backEmblem, "CoreEmblem")
			backEmblem.Parent = cardBackFrame

			local cardFrontFrame = Instance.new("Frame")
			cardFrontFrame.Name = "CardFrontFrame"
			cardFrontFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			cardFrontFrame.Position = UDim2.fromScale(0.5, 0.5)
			cardFrontFrame.Size = UDim2.fromScale(1, 1)
			cardFrontFrame.BackgroundTransparency = 1
			cardFrontFrame.BorderSizePixel = 0
			cardFrontFrame.Visible = false
			cardFrontFrame.ZIndex = 133
			cardFrontFrame.Parent = flipWrapper

			local urAuraBorder: Frame? = nil
			local urAuraStroke: UIStroke? = nil
			local urImpactFlash: Frame? = nil
			if isUR then
				local auraFrame = Instance.new("Frame")
				auraFrame.Name = "URRainbowAuraBorder"
				auraFrame.AnchorPoint = Vector2.new(0.5, 0.5)
				auraFrame.Position = UDim2.fromScale(0.5, 0.44)
				auraFrame.Size = UDim2.fromScale(0.96, 0.69)
				auraFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				auraFrame.BackgroundTransparency = 0.82
				auraFrame.BorderSizePixel = 0
				auraFrame.Visible = false
				auraFrame.ZIndex = 132
				auraFrame.Parent = cardFrontFrame
				addCorner(auraFrame, 14)
				attachRainbowGradient(auraFrame, 45)

				local st = Instance.new("UIStroke")
				st.Thickness = 2.8
				st.Color = Color3.fromRGB(255, 255, 255)
				st.Transparency = 0.08
				st.Parent = auraFrame
				attachRainbowGradient(st, 120)
				urAuraBorder = auraFrame
				urAuraStroke = st

				local impact = Instance.new("Frame")
				impact.Name = "URImpactBurst"
				impact.AnchorPoint = Vector2.new(0.5, 0.5)
				impact.Position = UDim2.fromScale(0.5, 0.44)
				impact.Size = UDim2.fromScale(1.18, 0.82)
				impact.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				impact.BackgroundTransparency = 1
				impact.BorderSizePixel = 0
				impact.Visible = false
				impact.ZIndex = 138
				impact.Parent = cardFrontFrame
				addCorner(impact, 16)
				attachRainbowGradient(impact, 0)
				urImpactFlash = impact
			end

			local innerWindow = Instance.new("Frame")
			innerWindow.Name = "CardInnerWindow"
			innerWindow.AnchorPoint = Vector2.new(0.5, 0.5)
			innerWindow.Position = UDim2.fromScale(0.5, 0.44)
			innerWindow.Size = UDim2.fromScale(0.76, 0.58)
			innerWindow.BackgroundColor3 = Color3.fromRGB(9, 13, 24)
			innerWindow.BackgroundTransparency = 0.18
			innerWindow.BorderSizePixel = 0
			innerWindow.ZIndex = 133
			innerWindow.Parent = cardFrontFrame
			addCorner(innerWindow, 12)

			local cardFrame = Instance.new("ImageLabel")
			cardFrame.Name = "RarityCardFrame"
			cardFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			cardFrame.Position = UDim2.fromScale(0.5, 0.44)
			cardFrame.Size = UDim2.fromScale(0.98, 0.68)
			cardFrame.Visible = true
			cardFrame.ImageTransparency = 0
			cardFrame.ZIndex = 134
			pcall(applySummonCardFrameSprite, cardFrame, rarityKey)
			cardFrame.Parent = cardFrontFrame

			local port = Instance.new("ImageLabel")
			port.Name = "HeroPortrait"
			port.AnchorPoint = Vector2.new(0.5, 0.5)
			port.Position = UDim2.fromScale(0.5, 0.44)
			port.Size = UDim2.fromScale(0.68, 0.48)
			port.ZIndex = 135
			pcall(applyHeroPortrait, port, heroId, idleCol, rarityKey)
			port.Visible = true
			port.ImageTransparency = 0
			port.ImageColor3 = Color3.fromRGB(255, 255, 255)
			port.BackgroundTransparency = 1
			port.ScaleType = Enum.ScaleType.Fit
			port.ResampleMode = Enum.ResamplerMode.Default
			port.Parent = cardFrontFrame

			local rarityBadge = createText(cardFrontFrame, {
				Text = rarityKey,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.14),
				Size = UDim2.fromScale(0.54, 0.085),
				Color = isUR and Color3.fromRGB(255, 255, 255) or itemTheme.Glow,
				Font = FONTS.Arcade,
				TextSize = count > 5 and 11 or 13,
				Scaled = true,
				ZIndex = 136,
			})
			rarityBadge.BackgroundColor3 = isUR and Color3.fromRGB(48, 22, 82) or Color3.fromRGB(14, 18, 34)
			rarityBadge.BackgroundTransparency = 0.15
			rarityBadge.TextStrokeTransparency = 0.1
			addCorner(rarityBadge, 6)
			addPixelStroke(rarityBadge, rCol, 1.4, 0.12)

			local nameLbl = createText(cardFrontFrame, {
				Text = "[" .. tostring(rarityKey) .. "] " .. getHeroNameEn(heroId, def and def.NameThai),
				Size = UDim2.fromScale(0.96, 0.11),
				Position = UDim2.fromScale(0.02, 0.79),
				Color = itemTheme.Glow,
				Font = FONTS.Heading,
				TextSize = count > 5 and 11 or 13,
				Scaled = true,
				ZIndex = 136,
			})
			nameLbl.TextStrokeTransparency = 0.15
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd

			local statusStr = (item.WasSalvaged or item.AutoSalvaged) and ("Salvaged +" .. tostring(item.StarFragmentsGained or 0) .. " Frags")
				or (item.IsNew and "NEW HERO!" or "Duplicate")
			local statusLbl = createText(cardFrontFrame, {
				Text = statusStr,
				Size = UDim2.fromScale(0.96, 0.08),
				Position = UDim2.fromScale(0.02, 0.90),
				Color = item.IsNew and THEME.GoldBright or rCol,
				Font = FONTS.Body,
				TextSize = count > 5 and 9 or 11,
				Scaled = true,
				ZIndex = 136,
			})
			statusLbl.TextStrokeTransparency = 0.25

			table.insert(multiCardSlots, {
				Index = idx,
				Rarity = rarityKey,
				IsUR = isUR,
				Flipped = false,
				UrPulseStarted = false,
				CellWrap = cellWrap,
				FlipWrap = flipWrapper,
				PopScale = popScale,
				CardBack = cardBackFrame,
				BackStroke = backStroke,
				CardFront = cardFrontFrame,
				PillarBeam = pillarBeam,
				UrAuraBorder = urAuraBorder,
				UrAuraStroke = urAuraStroke,
				UrImpactFlash = urImpactFlash,
			})
		end
	end

	local function activateUrAuraPulse(slot: any)
		if not slot.IsUR or slot.UrPulseStarted then return end
		slot.UrPulseStarted = true
		if slot.UrAuraBorder and slot.UrAuraBorder.Parent then
			slot.UrAuraBorder.Visible = true
			trackTween(TweenService:Create(
				slot.UrAuraBorder,
				TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ BackgroundTransparency = 0.62 }
			))
		end
		if slot.UrAuraStroke and slot.UrAuraStroke.Parent then
			trackTween(TweenService:Create(
				slot.UrAuraStroke,
				TweenInfo.new(0.65, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Thickness = 4.2, Transparency = 0.0 }
			))
		end
		ensureRainbowLoop()
	end

	local function flipCardSlot(slot: any, instant: boolean)
		if not slot.FlipWrap or not slot.FlipWrap.Parent then return end

		if instant then
			slot.Flipped = true
			slot.FlipWrap.Size = UDim2.fromScale(1, 1)
			slot.CardBack.Visible = false
			slot.CardFront.Visible = true
			slot.PillarBeam.Visible = true
			slot.PillarBeam.BackgroundTransparency = 0
			if slot.UrImpactFlash then
				slot.UrImpactFlash.Visible = false
			end
			if slot.IsUR then
				slot.PopScale.Scale = 1.06
				activateUrAuraPulse(slot)
			else
				slot.PopScale.Scale = 1
			end
			return
		end

		if slot.Flipped then return end
		slot.Flipped = true

		local closeTw = trackTween(TweenService:Create(
			slot.FlipWrap,
			TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Size = UDim2.fromScale(0, 1) }
		))
		closeTw.Completed:Wait()
		if allRevealed or gachaCutsceneToken ~= myToken or not slot.FlipWrap.Parent then return end

		slot.CardBack.Visible = false
		slot.CardFront.Visible = true
		slot.PillarBeam.Visible = true
		slot.PillarBeam.BackgroundTransparency = 1
		trackTween(TweenService:Create(
			slot.PillarBeam,
			TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 0 }
		))

		trackTween(TweenService:Create(
			slot.FlipWrap,
			TweenInfo.new(0.11, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(1, 1) }
		))

		if slot.IsUR then
			playUiSfx("SummonChime")
			trackTween(TweenService:Create(
				slot.PopScale,
				TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = 1.06 }
			))
			if slot.UrImpactFlash and slot.UrImpactFlash.Parent then
				local flash = slot.UrImpactFlash
				flash.Visible = true
				flash.BackgroundTransparency = 0.05
				flash.Size = UDim2.fromScale(0.95, 0.68)
				local burstTw = trackTween(TweenService:Create(
					flash,
					TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 1, Size = UDim2.fromScale(1.36, 0.96) }
				))
				burstTw.Completed:Connect(function()
					if flash and flash.Parent then
						flash.Visible = false
					end
				end)
			end
			activateUrAuraPulse(slot)
		else
			playUiSfx("ButtonClick")
		end
	end

	local function finishMultiPull(instant: boolean)
		if allRevealed or gachaCutsceneToken ~= myToken then return end
		allRevealed = true
		skipGachaCallback = nil
		cleanupGateAndCamera()
		if HUD.GachaSkipBtn then HUD.GachaSkipBtn.Visible = false end
		if HUD.GachaCutsceneOverlay then
			HUD.GachaCutsceneOverlay.ZIndex = 120
			HUD.GachaCutsceneOverlay.Visible = true
			HUD.GachaCutsceneOverlay.BackgroundTransparency = 0.06
		end

		if tapCatcher then
			tapCatcher:Destroy()
			tapCatcher = nil
		end
		if tapHintRef and tapHintRef.Parent then
			tapHintRef.Visible = false
		end

		if instant then
			cancelActiveCutsceneEffects()
			for _, c in ipairs(HUD.CutsceneVfxLayer:GetChildren()) do c:Destroy() end
			flashOverlayRef = nil
		end

		if not multiCardsBuilt then
			buildMultiPullCards()
		end
		HUD.GachaResultsHolder.Visible = true
		for _, slot in ipairs(multiCardSlots) do
			if instant or not slot.Flipped or not slot.CardFront.Visible or (slot.FlipWrap and slot.FlipWrap.Size.X.Scale < 0.99) then
				if instant then
					slot.UrPulseStarted = false
				end
				flipCardSlot(slot, true)
			end
		end

		if #rainbowGradients > 0 then
			ensureRainbowLoop()
		end

		populateSummaryBar(not instant)
		if HUD.GachaCloseBtn then
			HUD.GachaCloseBtn.Visible = true
			if not instant then
				playModalPopIn(HUD.GachaCloseBtn)
			end
		end
	end

	local function revealSingleResult(instant: boolean)
		if allRevealed or gachaCutsceneToken ~= myToken then return end
		allRevealed = true
		skipGachaCallback = nil
		if HUD.GachaSkipBtn then HUD.GachaSkipBtn.Visible = false end
		if HUD.GachaCutsceneOverlay then
			HUD.GachaCutsceneOverlay.ZIndex = 120
			HUD.GachaCutsceneOverlay.Visible = true
			HUD.GachaCutsceneOverlay.BackgroundTransparency = 0.06
		end

		cancelActiveCutsceneEffects()
		if tapCatcher then
			tapCatcher:Destroy()
			tapCatcher = nil
		end
		for _, c in ipairs(HUD.CutsceneVfxLayer:GetChildren()) do c:Destroy() end
		for _, c in ipairs(HUD.GachaResultsHolder:GetChildren()) do c:Destroy() end
		flashOverlayRef = nil
		rainbowGradients = {}
		stopGachaRenderLoop(false)

		populateSummaryBar(not instant)

		local item = results[1]
		local heroId = item.HeroId or item.Id or "Rimuru"
		local okDef, def = pcall(HeroConfig.GetHero, heroId)
		if not okDef then def = nil end
		local itemTheme = GACHA_RARITY_THEME[item.Rarity] or GACHA_RARITY_THEME.R
		local rCol = itemTheme.Primary
		local idleCol = (SpriteConfig and type(SpriteConfig.Columns) == "table" and SpriteConfig.Columns.IDLE) or 0

		HUD.GachaResultsHolder.Visible = true
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rowLayout.Parent = HUD.GachaResultsHolder

		local cellWrap = Instance.new("Frame")
		cellWrap.Name = "ResultCard_1"
		cellWrap.LayoutOrder = 1
		cellWrap.Size = UDim2.fromScale(0.24, 0.88)
		cellWrap.BackgroundTransparency = 1
		cellWrap.ZIndex = 131
		cellWrap.Parent = HUD.GachaResultsHolder

		local card = Instance.new("Frame")
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = UDim2.fromScale(0.5, 0.5)
		card.Size = UDim2.fromScale(1, 1)
		card.BackgroundTransparency = 1
		card.BorderSizePixel = 0
		card.ZIndex = 131
		card.Parent = cellWrap

		addCardSoftAura(card, itemTheme, 131, false)

		local innerWindow = Instance.new("Frame")
		innerWindow.Name = "CardInnerWindow"
		innerWindow.AnchorPoint = Vector2.new(0.5, 0.5)
		innerWindow.Position = UDim2.fromScale(0.5, 0.44)
		innerWindow.Size = UDim2.fromScale(0.76, 0.58)
		innerWindow.BackgroundColor3 = Color3.fromRGB(9, 13, 24)
		innerWindow.BackgroundTransparency = 0.20
		innerWindow.BorderSizePixel = 0
		innerWindow.ZIndex = 132
		innerWindow.Parent = card
		addCorner(innerWindow, 12)

		local cardFrame = Instance.new("ImageLabel")
		cardFrame.Name = "RarityCardFrame"
		cardFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		cardFrame.Position = UDim2.fromScale(0.5, 0.44)
		cardFrame.Size = UDim2.fromScale(0.98, 0.68)
		cardFrame.Visible = true
		cardFrame.ImageTransparency = 0
		cardFrame.ZIndex = 133
		pcall(applySummonCardFrameSprite, cardFrame, item.Rarity)
		cardFrame.Parent = card

		local port = Instance.new("ImageLabel")
		port.Name = "HeroPortrait"
		port.AnchorPoint = Vector2.new(0.5, 0.5)
		port.Position = UDim2.fromScale(0.5, 0.44)
		port.Size = UDim2.fromScale(0.68, 0.48)
		port.ZIndex = 134
		pcall(applyHeroPortrait, port, heroId, idleCol, item.Rarity)
		port.Visible = true
		port.ImageTransparency = 0
		port.ImageColor3 = Color3.fromRGB(255, 255, 255)
		port.BackgroundTransparency = 1
		port.ScaleType = Enum.ScaleType.Fit
		port.ResampleMode = Enum.ResamplerMode.Default
		port.Parent = card

		local nameLbl = createText(card, {
			Text = "[" .. tostring(item.Rarity or "R") .. "] " .. getHeroNameEn(heroId, def and def.NameThai),
			Size = UDim2.fromScale(0.96, 0.11),
			Position = UDim2.fromScale(0.02, 0.79),
			Color = itemTheme.Glow,
			Font = FONTS.Heading,
			TextSize = 13,
			Scaled = true,
			ZIndex = 135,
		})
		nameLbl.TextStrokeTransparency = 0.15
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local statusStr = (item.WasSalvaged or item.AutoSalvaged) and ("Salvaged +" .. tostring(item.StarFragmentsGained or 0) .. " Frags")
			or (item.IsNew and "NEW HERO!" or "Duplicate")
		local statusLbl = createText(card, {
			Text = statusStr,
			Size = UDim2.fromScale(0.96, 0.08),
			Position = UDim2.fromScale(0.02, 0.90),
			Color = item.IsNew and THEME.GoldBright or rCol,
			Font = FONTS.Body,
			TextSize = 11,
			Scaled = true,
			ZIndex = 135,
		})
		statusLbl.TextStrokeTransparency = 0.25

		if not instant then
			local cardScale = Instance.new("UIScale")
			cardScale.Scale = 0.86
			cardScale.Parent = card
			trackTween(TweenService:Create(cardScale, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }))
		end

		if #rainbowGradients > 0 then
			ensureRainbowLoop()
		end

		if HUD.GachaCloseBtn then
			HUD.GachaCloseBtn.Visible = true
			if not instant then
				playModalPopIn(HUD.GachaCloseBtn)
			end
		end
	end

	local function triggerInstantSkip()
		if isMultiPull then
			finishMultiPull(true)
		else
			revealSingleResult(true)
		end
	end

	-- Keep overlay above background frames and transparent during the 2.0s 3D Summon Gate scene
	HUD.GachaCutsceneOverlay.ZIndex = 120
	HUD.GachaCutsceneOverlay.Visible = true
	HUD.GachaCutsceneOverlay.BackgroundTransparency = 1
	HUD.GachaResultsHolder.Visible = false
	HUD.GachaSummaryBar.Visible = false
	if HUD.GachaCloseBtn then HUD.GachaCloseBtn.Visible = false end
	if HUD.GachaSkipBtn then HUD.GachaSkipBtn.Visible = true end
	playUiSfx("SummonChime")

	skipGachaCallback = triggerInstantSkip

	local catcher = Instance.new("TextButton")
	catcher.Name = "OneTapRevealCatcher"
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.BackgroundTransparency = 1
	catcher.BorderSizePixel = 0
	catcher.Text = ""
	catcher.AutoButtonColor = false
	catcher.ZIndex = 142
	catcher.Parent = HUD.GachaCutsceneOverlay
	tapCatcher = catcher
	catcher.MouseButton1Click:Connect(function()
		playUiSfx("ButtonClick")
		triggerInstantSkip()
	end)

	local flashOverlay = Instance.new("Frame")
	flashOverlay.Name = "FlashOverlay"
	flashOverlay.Size = UDim2.fromScale(1, 1)
	flashOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255):Lerp(theme.Glow, 0.25)
	flashOverlay.BackgroundTransparency = 1
	flashOverlay.BorderSizePixel = 0
	flashOverlay.Visible = false
	flashOverlay.ZIndex = 140
	flashOverlay.Parent = HUD.CutsceneVfxLayer
	flashOverlayRef = flashOverlay

	local tapHint = createText(HUD.CutsceneVfxLayer, {
		Text = isMultiPull and "Tap anywhere or press SKIP >> to reveal all" or "Tap anywhere to reveal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.92),
		Size = UDim2.fromScale(0.46, 0.045),
		Color = THEME.TextMuted,
		Font = FONTS.Body,
		TextSize = 13,
		Scaled = true,
		ZIndex = 139,
	})
	tapHintRef = tapHint

	-- 10-Card Flip Sequence (triggered cleanly after Peak Rarity Card reveal)
	local function beginMultiCardFlipSequence()
		local seqThread = task.spawn(function()
			local okSeq, seqErr = pcall(function()
				if allRevealed or gachaCutsceneToken ~= myToken then return end

				local count = #results
				local padScale = count > 5 and 0.008 or 0.018
				local cardWidth = (count <= 5) and math.min(0.185, 0.88 / count) or math.min(0.092, 0.92 / count)
				local totalRowW = (count * cardWidth) + ((count - 1) * padScale)
				local holderScaleW = 0.95
				local startX = 0.5 - (totalRowW * holderScaleW) * 0.5

				local streakLayer = Instance.new("Frame")
				streakLayer.Name = "StarStreakLayer"
				streakLayer.Size = UDim2.fromScale(1, 1)
				streakLayer.BackgroundTransparency = 1
				streakLayer.ZIndex = 139
				streakLayer.Parent = HUD.CutsceneVfxLayer
				streakLayerRef = streakLayer

				for i = 1, count do
					local item = results[i]
					local rTheme = GACHA_RARITY_THEME[item and item.Rarity or "R"] or GACHA_RARITY_THEME.R
					local slotCenterX = startX + ((i - 1) * (cardWidth + padScale) + cardWidth * 0.5) * holderScaleW

					local streak = Instance.new("Frame")
					streak.Name = "StarStreak_" .. tostring(i)
					streak.AnchorPoint = Vector2.new(0.5, 0.5)
					streak.Position = UDim2.fromScale(0.5, 0.5)
					streak.Size = UDim2.fromScale(0.022, 0.012)
					streak.BackgroundColor3 = rTheme.Prismatic and Color3.fromRGB(255, 244, 210) or rTheme.Glow
					streak.BackgroundTransparency = 0.05
					streak.BorderSizePixel = 0
					streak.Rotation = (slotCenterX < 0.5) and -12 or 12
					streak.ZIndex = 139
					streak.Parent = streakLayer
					addCorner(streak, 8)
					addPixelStroke(streak, rTheme.Primary, 1.4, 0.15)

					trackTween(TweenService:Create(
						streak,
						TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{
							Position = UDim2.fromScale(slotCenterX, 0.50),
							Size = UDim2.fromScale(0.045, 0.006),
							BackgroundTransparency = 1,
						}
					))
				end

				buildMultiPullCards()
				HUD.GachaResultsHolder.Visible = true
				for _, slot in ipairs(multiCardSlots) do
					slot.PopScale.Scale = 0.84
					trackTween(TweenService:Create(
						slot.PopScale,
						TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ Scale = 1 }
					))
				end

				task.wait(0.26)
				if allRevealed or gachaCutsceneToken ~= myToken then return end
				if streakLayerRef and streakLayerRef.Parent then
					streakLayerRef:Destroy()
					streakLayerRef = nil
				end

				for idx, slot in ipairs(multiCardSlots) do
					if allRevealed or gachaCutsceneToken ~= myToken then return end

					if slot.IsUR then
						if slot.BackStroke and slot.BackStroke.Parent then
							slot.BackStroke.Color = Color3.fromRGB(255, 255, 255)
							slot.BackStroke.Thickness = 3.0
							attachRainbowGradient(slot.BackStroke, 0)
							ensureRainbowLoop()
						end
						trackTween(TweenService:Create(
							slot.PopScale,
							TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
							{ Scale = 1.04 }
						))
						task.wait(0.25)
						if allRevealed or gachaCutsceneToken ~= myToken then return end
					end

					local flipTh = task.spawn(function()
						pcall(flipCardSlot, slot, false)
					end)
					table.insert(activeThreads, flipTh)

					if idx < #multiCardSlots then
						task.wait(0.11)
					end
				end

				task.wait(0.32)
			end)
			if not okSeq then
				warn("[UIBuilder] Multi-card flip sequence fallback:", seqErr)
			end
			if not allRevealed and gachaCutsceneToken == myToken then
				finishMultiPull(false)
			end
		end)
		table.insert(activeThreads, seqThread)
	end

	-- Peak Rarity Card Silhouette & Color Reveal -> Single or 10-Card Flip Sequence
	local function beginPeakCardReveal()
		cleanupGateAndCamera()
		if allRevealed or gachaCutsceneToken ~= myToken then return end
		HUD.GachaCutsceneOverlay.ZIndex = 120
		HUD.GachaCutsceneOverlay.Visible = true
		HUD.GachaCutsceneOverlay.BackgroundTransparency = 0.06

		local okPeak, peakErr = pcall(function()
			if flashOverlayRef and flashOverlayRef.Parent then
				flashOverlayRef.Visible = true
				flashOverlayRef.BackgroundTransparency = 0.02
				local outTw = trackTween(TweenService:Create(
					flashOverlayRef,
					TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ BackgroundTransparency = 1 }
				))
				outTw.Completed:Connect(function()
					if flashOverlayRef and flashOverlayRef.Parent then
						flashOverlayRef.Visible = false
					end
				end)
			end

			local peakCard = Instance.new("Frame")
			peakCard.Name = "PeakRevealCard"
			peakCard.AnchorPoint = Vector2.new(0.5, 0.5)
			peakCard.Position = UDim2.fromScale(0.5, 0.47)
			peakCard.Size = UDim2.fromScale(0.20, 0.68)
			peakCard.BackgroundTransparency = 1
			peakCard.BorderSizePixel = 0
			peakCard.Visible = true
			peakCard.ZIndex = 124
			peakCard.Parent = HUD.CutsceneVfxLayer

			local peakAura = addCardSoftAura(peakCard, theme, 124, false)

			local peakScale = Instance.new("UIScale")
			peakScale.Scale = 0.84
			peakScale.Parent = peakCard

			local peakInner = Instance.new("Frame")
			peakInner.Name = "PeakInnerWindow"
			peakInner.AnchorPoint = Vector2.new(0.5, 0.5)
			peakInner.Position = UDim2.fromScale(0.5, 0.44)
			peakInner.Size = UDim2.fromScale(0.76, 0.58)
			peakInner.BackgroundColor3 = Color3.fromRGB(6, 8, 16)
			peakInner.BackgroundTransparency = 0.12
			peakInner.BorderSizePixel = 0
			peakInner.ZIndex = 125
			peakInner.Parent = peakCard
			addCorner(peakInner, 14)

			local peakFrame = Instance.new("ImageLabel")
			peakFrame.Name = "PeakRarityCardFrame"
			peakFrame.AnchorPoint = Vector2.new(0.5, 0.5)
			peakFrame.Position = UDim2.fromScale(0.5, 0.44)
			peakFrame.Size = UDim2.fromScale(0.98, 0.68)
			peakFrame.ImageColor3 = Color3.fromRGB(90, 96, 120)
			peakFrame.ImageTransparency = 0.08
			peakFrame.ZIndex = 126
			pcall(applySummonCardFrameSprite, peakFrame, peakRarity)
			peakFrame.Parent = peakCard

			local bestHeroId = (bestItem and (bestItem.HeroId or bestItem.Id)) or "Rimuru"
			local idleCol = (SpriteConfig and type(SpriteConfig.Columns) == "table" and SpriteConfig.Columns.IDLE) or 0
			local peakPortrait = Instance.new("ImageLabel")
			peakPortrait.Name = "PeakHeroPortrait"
			peakPortrait.AnchorPoint = Vector2.new(0.5, 0.5)
			peakPortrait.Position = UDim2.fromScale(0.5, 0.44)
			peakPortrait.Size = UDim2.fromScale(0.68, 0.48)
			peakPortrait.ZIndex = 127
			pcall(applyHeroPortrait, peakPortrait, bestHeroId, idleCol, peakRarity)
			peakPortrait.Visible = true
			peakPortrait.ImageColor3 = Color3.fromRGB(0, 0, 0)
			peakPortrait.ImageTransparency = 0
			peakPortrait.Parent = peakCard

			local okPeakDef, peakDef = pcall(HeroConfig.GetHero, bestHeroId)
			if not okPeakDef then peakDef = nil end
			local peakHeroName = getHeroNameEn(bestHeroId, peakDef and peakDef.NameThai)

			local peakNameLbl = createText(peakCard, {
				Text = isURPeak and "FATEFUL UR AWAKENING..." or "SUMMONING...",
				Size = UDim2.fromScale(0.96, 0.11),
				Position = UDim2.fromScale(0.02, 0.79),
				Color = theme.Glow,
				Font = FONTS.Heading,
				TextSize = 15,
				Scaled = true,
				ZIndex = 127,
			})
			peakNameLbl.TextStrokeTransparency = 0.15

			local peakStatusLbl = createText(peakCard, {
				Text = "???",
				Size = UDim2.fromScale(0.96, 0.08),
				Position = UDim2.fromScale(0.02, 0.90),
				Color = THEME.TextMuted,
				Font = FONTS.Body,
				TextSize = 12,
				Scaled = true,
				ZIndex = 127,
			})
			peakStatusLbl.TextStrokeTransparency = 0.25

			if isURPeak then
				attachRainbowGradient(peakFrame)
			end
			if #rainbowGradients > 0 then
				ensureRainbowLoop()
			end

			local seqThread = task.spawn(function()
				local okAnim, animErr = pcall(function()
					if allRevealed or gachaCutsceneToken ~= myToken or not peakCard.Parent then return end

					trackTween(TweenService:Create(peakScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }))

					-- Dark Silhouette Hold: 0.85s for R/SR/SSR, 1.85s (+1.0s longer) for UR with rainbow shimmer
					local darkHoldDuration = isURPeak and 1.85 or 0.85
					if isURPeak then
						trackTween(TweenService:Create(
							peakScale,
							TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 2, true),
							{ Scale = 1.04 }
						))
					end
					task.wait(darkHoldDuration)

					if allRevealed or gachaCutsceneToken ~= myToken or not peakCard.Parent then return end

					local revealTween = TweenInfo.new(0.36, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					trackTween(TweenService:Create(peakInner, revealTween, { BackgroundColor3 = Color3.fromRGB(9, 13, 24), BackgroundTransparency = 0.20 }))
					trackTween(TweenService:Create(peakFrame, revealTween, { ImageColor3 = Color3.fromRGB(255, 255, 255), ImageTransparency = 0 }))
					trackTween(TweenService:Create(peakPortrait, revealTween, { ImageColor3 = Color3.fromRGB(255, 255, 255), ImageTransparency = 0 }))
					trackTween(TweenService:Create(peakAura, revealTween, { BackgroundTransparency = 0 }))

					peakScale.Scale = 1.07
					trackTween(TweenService:Create(peakScale, TweenInfo.new(0.28, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Scale = 1 }))

					peakNameLbl.Text = "[" .. tostring(peakRarity) .. "] " .. peakHeroName
					peakNameLbl.TextColor3 = theme.Glow
					peakStatusLbl.Text = (bestItem.WasSalvaged or bestItem.AutoSalvaged) and ("Salvaged +" .. tostring(bestItem.StarFragmentsGained or 0) .. " Frags")
						or (bestItem.IsNew and "NEW HERO!" or "Duplicate")
					peakStatusLbl.TextColor3 = bestItem.IsNew and THEME.GoldBright or theme.Primary
					if tapHint and tapHint.Parent then
						tapHint.Text = isMultiPull and "Tap anywhere to flip all cards" or "Tap anywhere to continue"
					end

					task.wait(isMultiPull and 0.60 or 0.42)
				end)
				if not okAnim then
					warn("[UIBuilder] Peak reveal animation fallback:", animErr)
				end
				if allRevealed or gachaCutsceneToken ~= myToken then return end

				if isMultiPull then
					if peakCard and peakCard.Parent then
						peakCard:Destroy()
					end
					beginMultiCardFlipSequence()
				else
					revealSingleResult(false)
				end
			end)
			table.insert(activeThreads, seqThread)
		end)

		if not okPeak then
			warn("[UIBuilder] Peak card reveal fallback:", peakErr)
			if not allRevealed and gachaCutsceneToken == myToken then
				if isMultiPull then
					finishMultiPull(false)
				else
					revealSingleResult(false)
				end
			end
		end
	end

	-- 2.0-Second 3D Procedural Summon Gate Choreography (wrapped in pcall fallback protection)
	local okGate, builtGate = pcall(function()
		local m = buildSummonGateModel(peakRarity)
		local curCam = workspace.CurrentCamera
		if curCam and m then
			curCam.CameraType = Enum.CameraType.Scriptable
			curCam.FieldOfView = 60
			curCam.CFrame = CFrame.lookAt(m.Origin + Vector3.new(0, 7, 24), m.Origin + Vector3.new(0, 6.5, 0))
		end
		return m
	end)

	if not okGate or not builtGate then
		cleanupGateAndCamera()
		beginPeakCardReveal()
		return
	end

	gateModel = builtGate
	local gateOrigin = gateModel.Origin
	local shakeBaseAmp = (peakRarity == "UR" and 0.28) or (peakRarity == "SSR" and 0.18) or 0.08
	local burstEmitted = false
	local elapsed = 0
	local gateDone = false

	local function completeGateAndReveal()
		if gateDone then return end
		gateDone = true
		cleanupGateAndCamera()
		if not allRevealed and gachaCutsceneToken == myToken then
			beginPeakCardReveal()
		end
	end

	-- Watchdog guarantees gate phase never stalls indefinitely even under low FPS or interrupted frames
	local watchdogThread = task.delay(3.0, function()
		if not gateDone and not allRevealed and gachaCutsceneToken == myToken then
			completeGateAndReveal()
		end
	end)
	table.insert(activeThreads, watchdogThread)

	gateConn = RunService.RenderStepped:Connect(function(dt: number)
		if allRevealed or gachaCutsceneToken ~= myToken or not HUD.GachaCutsceneOverlay or not HUD.GachaCutsceneOverlay.Visible then
			cleanupGateAndCamera()
			return
		end
		if not gateModel or not gateModel.Stage or not gateModel.Stage.Parent then
			completeGateAndReveal()
			return
		end

		local okStep, stepErr = pcall(function()
			elapsed += dt
			local curCam = workspace.CurrentCamera

			if elapsed < 0.45 then
				-- Phase 1 (0.00s - 0.45s): Seal Charge & Tremor
				local p1 = math.clamp(elapsed / 0.45, 0, 1)
				local tremor = math.sin(elapsed * 58) * 0.4 * p1
				gateModel.SetDoorsAngle(tremor, -tremor)
				gateModel.PointLight.Brightness = 2.4 * p1
				gateModel.UpdateRarityVisuals(elapsed, p1, 0)
				if curCam then
					local camZ = 24.0 - 1.5 * p1
					local camY = 7.0 - 0.2 * p1
					curCam.FieldOfView = 60
					curCam.CFrame = CFrame.lookAt(gateOrigin + Vector3.new(0, camY, camZ), gateOrigin + Vector3.new(0, 6.5, 0))
				end
			elseif elapsed < 1.55 then
				-- Phase 2 (0.45s - 1.55s): Doors Swing Open (0 -> -108 / +108 Cubic.Out) & Rarity Light Pours Out
				local p2 = math.clamp((elapsed - 0.45) / 1.10, 0, 1)
				local eased = TweenService:GetValue(p2, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
				gateModel.SetDoorsAngle(-108 * eased, 108 * eased)
				gateModel.PointLight.Brightness = 2.4 + 11.6 * eased
				gateModel.PointLight.Range = 54 + 22 * eased
				gateModel.MotesEmitter.Rate = 115 * math.clamp(p2 * 1.4, 0, 1)
				if not burstEmitted then
					burstEmitted = true
					gateModel.MotesEmitter:Emit(32)
				end
				gateModel.UpdateRarityVisuals(elapsed, 1, eased)

				if curCam then
					local decay = 1 - p2 * 0.55
					local sx = math.sin(elapsed * 64) * shakeBaseAmp * decay
					local sy = math.cos(elapsed * 52) * shakeBaseAmp * 0.75 * decay
					local camZ = 22.5 - 6.5 * p2
					local camY = 6.8 - 0.3 * p2
					curCam.FieldOfView = 60 + 4 * p2
					curCam.CFrame = CFrame.lookAt(
						gateOrigin + Vector3.new(sx, camY + sy, camZ),
						gateOrigin + Vector3.new(sx * 0.3, 6.5 + sy * 0.3, 0)
					)
				end
			else
				-- Phase 3 (1.55s - 2.00s): Camera Zoom Into Radiant Doorway & FlashOverlay Engulfs Screen
				local p3 = math.clamp((elapsed - 1.55) / 0.45, 0, 1)
				local zoomAlpha = math.clamp((elapsed - 1.55) / 0.40, 0, 1)
				local zoomEased = TweenService:GetValue(zoomAlpha, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				gateModel.SetDoorsAngle(-108, 108)
				gateModel.PointLight.Brightness = 14 + 6 * p3
				gateModel.UpdateRarityVisuals(elapsed, 1, 1)

				if curCam then
					local camZ = 16.0 - 15.2 * zoomEased
					local camY = 6.5
					curCam.FieldOfView = 64 + 18 * zoomEased
					curCam.CFrame = CFrame.lookAt(gateOrigin + Vector3.new(0, camY, camZ), gateOrigin + Vector3.new(0, 6.5, -6))
				end

				if elapsed >= 1.72 and flashOverlayRef and flashOverlayRef.Parent then
					local flashAlpha = math.clamp((elapsed - 1.72) / 0.28, 0, 1)
					flashOverlayRef.Visible = true
					flashOverlayRef.BackgroundTransparency = 1 - (0.98 * flashAlpha)
				end
			end
		end)

		if not okStep then
			warn("[UIBuilder] 3D Gate step fallback:", stepErr)
			completeGateAndReveal()
			return
		end

		if elapsed >= 2.00 and not gateDone then
			completeGateAndReveal()
		end
	end)
end

-- ==================== MODAL RENDERING ====================
local renderModal: () -> ()

local function openModal(tabName: string, subTab: string?)
	if State.IsUnitDetailsOpen then
		State.IsUnitDetailsOpen = false
		State.UnitGearPickerSlot = nil
		State.UnitGearEnhanceOpen = false
		if UnitUI.SubModalOverlay then UnitUI.SubModalOverlay.Visible = false end
		if UnitUI.Screen then UnitUI.Screen.Visible = false end
	end
	State.ActiveModal = tabName
	if subTab then State.HeroSubTab = subTab end
	if tabName == "TeamFormation" then
		State.TeamPickerSlot = nil
	elseif tabName == "Modes" then
		State.ModesSubView = "Overview"
	end
	setDrawerOpen(false)
	renderModal()
end

local function closeModal()
	State.ActiveModal = "None"
	State.TeamPickerSlot = nil
	State.ModesSubView = "Overview"
	if HUD.OverlayModal then
		HUD.OverlayModal.Visible = false
	end
end

local function createModalScroll(parent: Instance, size: UDim2, pos: UDim2): ScrollingFrame
	local sf = Instance.new("ScrollingFrame")
	sf.Size = size
	sf.Position = pos
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ScrollBarThickness = 5
	sf.ScrollBarImageColor3 = THEME.Gold
	sf.CanvasSize = UDim2.fromOffset(0, 0)
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.ZIndex = 39
	sf.Parent = parent
	return sf
end

do
	local function clearModalBody()
		for _, child in ipairs(HUD.ModalBody:GetChildren()) do child:Destroy() end
	end

	-- Draft C: Dedicated 2x2 Team Formation UI (Slot 1..4 Pick / Swap / Remove + Auto Best Squad)
	local function renderTeamFormationModal()
		local profile = State.CurrentProfile
		if not profile then return end

		local squad = profile.EquippedSquad or {}
		local ownedHeroes = profile.OwnedHeroes or {}
		local gearInv = profile.GearInventory or {}

		local totalCP = 0
		local elemCounts: { [string]: number } = {}
		local deployedCount = 0
		for s = 1, 4 do
			local hid = squad[s]
			local owned = hid and ownedHeroes[hid]
			local def = hid and HeroConfig.GetHero(hid)
			if owned and def then
				deployedCount += 1
				local st = TeamOptimizer.CalculateHeroStats(owned, gearInv)
				totalCP += math.floor(st.CombatPower or 0)
				elemCounts[def.Element] = (elemCounts[def.Element] or 0) + 1
			end
		end

		local synParts: { string } = {}
		for _, elem in ipairs({ "Fire", "Water", "Wind", "Light", "Dark" }) do
			if (elemCounts[elem] or 0) > 0 then
				table.insert(synParts, string.format("%d %s", elemCounts[elem], elem))
			end
		end
		local synergySummary = #synParts > 0 and table.concat(synParts, " · ") or "No Heroes Deployed"

		HUD.ModalHeader.Text = State.TeamPickerSlot
			and ("TEAM FORMATION · SELECT HERO FOR SLOT " .. tostring(State.TeamPickerSlot))
			or "TEAM FORMATION"
		applyEpicSerifStyle(HUD.ModalHeader, "Gold")

		-- Top Control & Synergy Bar
		local topBar = Instance.new("Frame")
		topBar.Size = UDim2.fromScale(1, 0.11)
		topBar.Position = UDim2.fromScale(0, 0)
		topBar.BackgroundColor3 = THEME.Glass
		topBar.BackgroundTransparency = 0.18
		topBar.BorderSizePixel = 0
		topBar.ZIndex = 40
		topBar.Parent = HUD.ModalBody
		addCorner(topBar, 10)
		addPixelStroke(topBar, THEME.Gold, 1.2, 0.38)

		local cpBadge = createText(topBar, {
			Text = "SQUAD CP: " .. formatNumber(totalCP),
			Size = UDim2.fromScale(0.28, 0.72),
			Position = UDim2.fromScale(0.02, 0.14),
			Color = THEME.GoldBright,
			Font = FONTS.Arcade,
			TextSize = 15,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 41,
		})
		cpBadge.TextTruncate = Enum.TextTruncate.AtEnd

		local synLabel = createText(topBar, {
			Text = string.format("ACTIVE (%d/4): %s", deployedCount, synergySummary),
			Size = UDim2.fromScale(0.42, 0.72),
			Position = UDim2.fromScale(0.31, 0.14),
			Color = THEME.CyanGlow,
			Font = FONTS.Heading,
			TextSize = 12,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 41,
		})
		synLabel.TextTruncate = Enum.TextTruncate.AtEnd

		if State.TeamPickerSlot then
			createGlassButton(topBar, {
				Text = "← BACK TO SQUAD",
				Size = UDim2.fromScale(0.23, 0.74),
				Position = UDim2.fromScale(0.75, 0.13),
				Color = Color3.fromRGB(36, 44, 72),
				BorderColor = THEME.Cyan,
				TextColor = THEME.CyanGlow,
				TextSize = 12,
				ZIndex = 42,
				OnClick = function()
					State.TeamPickerSlot = nil
					renderModal()
				end,
			})

			local equippedSlotByHero: { [string]: number } = {}
			for idx, hid in ipairs(squad) do
				equippedSlotByHero[hid] = idx
			end

			local heroIds: { string } = {}
			for hid in pairs(ownedHeroes) do
				table.insert(heroIds, hid)
			end
			table.sort(heroIds, function(a, b)
				local da, db = HeroConfig.GetHero(a), HeroConfig.GetHero(b)
				local ra = da and (HeroConfig.RarityOrder[da.Rarity] or 1) or 1
				local rb = db and (HeroConfig.RarityOrder[db.Rarity] or 1) or 1
				if ra ~= rb then return ra > rb end
				local sta = TeamOptimizer.CalculateHeroStats(ownedHeroes[a], gearInv)
				local stb = TeamOptimizer.CalculateHeroStats(ownedHeroes[b], gearInv)
				if (sta.CombatPower or 0) ~= (stb.CombatPower or 0) then
					return (sta.CombatPower or 0) > (stb.CombatPower or 0)
				end
				return a < b
			end)

			local pickerScroll = createModalScroll(HUD.ModalBody, UDim2.fromScale(1, 0.86), UDim2.fromScale(0, 0.135))
			local pickerList = Instance.new("UIListLayout")
			pickerList.Padding = UDim.new(0, 8)
			pickerList.Parent = pickerScroll

			local targetSlot = State.TeamPickerSlot :: number
			for _, hid in ipairs(heroIds) do
				local owned = ownedHeroes[hid]
				local def = HeroConfig.GetHero(hid)
				if owned and def then
					local stats = TeamOptimizer.CalculateHeroStats(owned, gearInv)
					local rCol = HeroConfig.RarityInfo[def.Rarity].Color
					local roleKey = resolveHeroRoleKey(def)
					local roleMeta = HERO_ROLE_META[roleKey] or HERO_ROLE_META.Fighter
					local currentSlot = equippedSlotByHero[hid]
					local isCurrentSlot = (currentSlot == targetSlot)

					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -10, 0, 82)
					row.BackgroundColor3 = isCurrentSlot and Color3.fromRGB(26, 38, 66) or THEME.Glass
					row.BackgroundTransparency = 0.14
					row.BorderSizePixel = 0
					row.ZIndex = 41
					row.Parent = pickerScroll
					addCorner(row, 10)
					addPixelStroke(row, isCurrentSlot and THEME.GoldBright or rCol, isCurrentSlot and 2 or 1.2, 0.28)

					local pBox = Instance.new("Frame")
					pBox.Size = UDim2.fromOffset(64, 64)
					pBox.Position = UDim2.fromOffset(9, 9)
					pBox.BackgroundColor3 = Color3.fromRGB(9, 12, 22)
					pBox.BorderSizePixel = 0
					pBox.ZIndex = 42
					pBox.Parent = row
					addCorner(pBox, 8)
					addPixelStroke(pBox, rCol, 1.5, 0.2)

					local pImg = Instance.new("ImageLabel")
					pImg.Size = UDim2.fromScale(1, 1)
					pImg.ZIndex = 43
					applyHeroFacePortrait(pImg, hid)
					pImg.Parent = pBox

					local titleLbl = createText(row, {
						Text = string.format("[%s] %s · ★%d · Lv.%d", def.Rarity, getHeroNameEn(hid, def.NameThai), owned.Stars or 1, owned.Level or 1),
						Size = UDim2.new(0.68, -86, 0, 26),
						Position = UDim2.fromOffset(84, 8),
						Color = rCol,
						Font = FONTS.Heading,
						TextSize = 14,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})
					titleLbl.TextTruncate = Enum.TextTruncate.AtEnd

					local subLbl = createText(row, {
						Text = string.format("%s · %s (%s) · CP %s", def.Element, roleMeta.NameEN, def.AttackType or "Melee", formatNumber(stats.CombatPower or 0)),
						Size = UDim2.new(0.68, -86, 0, 22),
						Position = UDim2.fromOffset(84, 36),
						Color = THEME.TextMain,
						Font = FONTS.Body,
						TextSize = 12,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})
					subLbl.TextTruncate = Enum.TextTruncate.AtEnd

					local slotNote = currentSlot and ("Currently in Slot " .. tostring(currentSlot)) or "Available (Benched)"
					createText(row, {
						Text = slotNote,
						Size = UDim2.new(0.68, -86, 0, 16),
						Position = UDim2.fromOffset(84, 59),
						Color = currentSlot and THEME.GoldBright or THEME.TextMuted,
						Font = FONTS.Body,
						TextSize = 10,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})

					local btnText = isCurrentSlot and "EQUIPPED" or (currentSlot and "SWAP SLOT" or "DEPLOY")
					createGlassButton(row, {
						Text = btnText,
						Size = UDim2.new(0.22, 0, 0, 40),
						Position = UDim2.new(0.76, 0, 0.5, -20),
						Color = isCurrentSlot and THEME.Glass or (currentSlot and Color3.fromRGB(52, 38, 86) or Color3.fromRGB(24, 62, 50)),
						BorderColor = isCurrentSlot and THEME.Border or (currentSlot and THEME.GoldBright or THEME.HP),
						TextColor = isCurrentSlot and THEME.TextMuted or THEME.GoldBright,
						TextSize = 12,
						ZIndex = 42,
						OnClick = function()
							if isCurrentSlot then
								State.TeamPickerSlot = nil
								renderModal()
								return
							end
							local res = ManageHeroOrGearFn:InvokeServer("SetHeroInSquad", { HeroId = hid, SlotIndex = targetSlot })
							State.TeamPickerSlot = nil
							if res and res.Message then showToast(res.Message) end
							renderModal()
						end,
					})
				end
			end
			return
		end

		-- Header Auto Best Squad Button
		createGlassButton(topBar, {
			Text = "AUTO BEST SQUAD",
			Size = UDim2.fromScale(0.23, 0.74),
			Position = UDim2.fromScale(0.75, 0.13),
			Color = Color3.fromRGB(24, 62, 52),
			BorderColor = THEME.HP,
			TextColor = THEME.GoldBright,
			TextSize = 12,
			ZIndex = 42,
			OnClick = function()
				local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestTeam")
				if res and res.Message then showToast(res.Message) end
			end,
		})

		-- 2x2 Grid of 4 Squad Slot Cards
		local gridFrame = Instance.new("Frame")
		gridFrame.Size = UDim2.fromScale(1, 0.855)
		gridFrame.Position = UDim2.fromScale(0, 0.14)
		gridFrame.BackgroundTransparency = 1
		gridFrame.ZIndex = 40
		gridFrame.Parent = HUD.ModalBody

		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.fromScale(0.49, 0.48)
		grid.CellPadding = UDim2.fromScale(0.02, 0.036)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = gridFrame

		local SLOT_LABELS = {
			"SLOT 1 · FRONTLINE",
			"SLOT 2 · VANGUARD",
			"SLOT 3 · BACKLINE",
			"SLOT 4 · SUPPORT",
		}

		for slot = 1, 4 do
			local heroId = squad[slot]
			local owned = heroId and ownedHeroes[heroId]
			local def = heroId and HeroConfig.GetHero(heroId)

			local card = Instance.new("Frame")
			card.Name = "SquadSlotCard_" .. tostring(slot)
			card.LayoutOrder = slot
			card.BackgroundColor3 = (owned and def) and THEME.Glass or Color3.fromRGB(12, 16, 28)
			card.BackgroundTransparency = (owned and def) and 0.14 or 0.28
			card.BorderSizePixel = 0
			card.ZIndex = 41
			card.Parent = gridFrame
			addCorner(card, 12)

			if owned and def then
				local stats = TeamOptimizer.CalculateHeroStats(owned, gearInv)
				local rCol = HeroConfig.RarityInfo[def.Rarity].Color
				local roleKey = resolveHeroRoleKey(def)
				local roleMeta = HERO_ROLE_META[roleKey] or HERO_ROLE_META.Fighter
				addPixelStroke(card, rCol, 1.6, 0.24)

				-- Top Slot Tag
				createText(card, {
					Text = SLOT_LABELS[slot],
					Size = UDim2.fromScale(0.54, 0.12),
					Position = UDim2.fromScale(0.03, 0.05),
					Color = THEME.GoldBright,
					Font = FONTS.Arcade,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})

				-- Left Portrait Box
				local portBox = Instance.new("Frame")
				portBox.Position = UDim2.fromScale(0.03, 0.19)
				portBox.Size = UDim2.fromScale(0.30, 0.74)
				portBox.BackgroundColor3 = Color3.fromRGB(8, 12, 22)
				portBox.BorderSizePixel = 0
				portBox.ZIndex = 42
				portBox.Parent = card
				addCorner(portBox, 10)
				addPixelStroke(portBox, rCol, 1.5, 0.2)

				local portImg = Instance.new("ImageLabel")
				portImg.AnchorPoint = Vector2.new(0.5, 0.5)
				portImg.Position = UDim2.fromScale(0.5, 0.45)
				portImg.Size = UDim2.fromScale(0.90, 0.78)
				portImg.ZIndex = 43
				applyHeroFacePortrait(portImg, heroId)
				portImg.Parent = portBox

				createText(portBox, {
					Text = string.rep("★", math.clamp(owned.Stars or 1, 1, 6)),
					Size = UDim2.fromScale(0.94, 0.18),
					Position = UDim2.fromScale(0.03, 0.80),
					Color = THEME.GoldBright,
					Font = FONTS.Arcade,
					TextSize = 10,
					Scaled = true,
					ZIndex = 44,
				})

				-- Right Info Area
				local heroNameLbl = createText(card, {
					Text = getHeroNameEn(heroId, def.NameThai),
					Size = UDim2.fromScale(0.45, 0.17),
					Position = UDim2.fromScale(0.36, 0.16),
					Color = THEME.TextMain,
					Font = FONTS.Heading,
					TextSize = 16,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				heroNameLbl.TextTruncate = Enum.TextTruncate.AtEnd

				createText(card, {
					Text = "[" .. tostring(def.Rarity) .. "]",
					Size = UDim2.fromScale(0.15, 0.15),
					Position = UDim2.fromScale(0.82, 0.17),
					Color = rCol,
					Font = FONTS.Arcade,
					TextSize = 13,
					AlignX = Enum.TextXAlignment.Right,
					Scaled = true,
					ZIndex = 42,
				})

				-- Element & Role Row
				local elemIcon = Instance.new("ImageLabel")
				elemIcon.Position = UDim2.fromScale(0.36, 0.36)
				elemIcon.Size = UDim2.fromOffset(20, 20)
				elemIcon.ZIndex = 42
				applyAtlasRect(elemIcon, "Elem" .. def.Element, false)
				elemIcon.Parent = card

				local roleIcon = Instance.new("ImageLabel")
				roleIcon.Position = UDim2.new(0.36, 24, 0.36, 0)
				roleIcon.Size = UDim2.fromOffset(20, 20)
				roleIcon.ZIndex = 42
				applyAtlasRect(roleIcon, roleMeta.RectKey, false)
				roleIcon.Parent = card

				local roleDesc = createText(card, {
					Text = string.format("%s · %s (%s)", def.Element, roleMeta.NameEN, def.AttackType or "Melee"),
					Size = UDim2.new(0.61, -50, 0, 22),
					Position = UDim2.new(0.36, 48, 0.355, 0),
					Color = THEME.TextMuted,
					Font = FONTS.Body,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				roleDesc.TextTruncate = Enum.TextTruncate.AtEnd

				-- Level & CP Row
				createText(card, {
					Text = string.format("LV. %d / %d", owned.Level or 1, owned.LevelCap or 20),
					Size = UDim2.fromScale(0.26, 0.14),
					Position = UDim2.fromScale(0.36, 0.54),
					Color = THEME.CyanGlow,
					Font = FONTS.Arcade,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				createText(card, {
					Text = "CP " .. formatNumber(stats.CombatPower or 0),
					Size = UDim2.fromScale(0.34, 0.14),
					Position = UDim2.fromScale(0.63, 0.54),
					Color = THEME.GoldBright,
					Font = FONTS.Arcade,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Right,
					Scaled = true,
					ZIndex = 42,
				})

				-- Swap & Remove Buttons
				createGlassButton(card, {
					Text = "SWAP HERO",
					Size = UDim2.fromScale(0.32, 0.21),
					Position = UDim2.fromScale(0.36, 0.72),
					Color = Color3.fromRGB(32, 52, 88),
					BorderColor = THEME.CyanGlow,
					TextColor = THEME.TextMain,
					TextSize = 11,
					ZIndex = 43,
					OnClick = function()
						State.TeamPickerSlot = slot
						renderModal()
					end,
				})

				createGlassButton(card, {
					Text = "REMOVE",
					Size = UDim2.fromScale(0.27, 0.21),
					Position = UDim2.fromScale(0.70, 0.72),
					Color = Color3.fromRGB(64, 24, 36),
					BorderColor = THEME.Danger,
					TextColor = THEME.TextMain,
					TextSize = 11,
					ZIndex = 43,
					OnClick = function()
						local res = ManageHeroOrGearFn:InvokeServer("SetHeroInSquad", { HeroId = heroId, SlotIndex = slot, Remove = true })
						if res and res.Message then showToast(res.Message) end
					end,
				})
			else
				addPixelStroke(card, THEME.Border, 1.4, 0.45)
				createText(card, {
					Text = SLOT_LABELS[slot],
					Size = UDim2.fromScale(0.88, 0.14),
					Position = UDim2.fromScale(0.06, 0.08),
					Color = THEME.TextMuted,
					Font = FONTS.Arcade,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				createGlassButton(card, {
					Text = "+ DEPLOY HERO",
					Size = UDim2.fromScale(0.64, 0.34),
					Position = UDim2.fromScale(0.18, 0.38),
					Color = Color3.fromRGB(24, 52, 48),
					BorderColor = THEME.HP,
					TextColor = THEME.GoldBright,
					TextSize = 14,
					ZIndex = 43,
					OnClick = function()
						State.TeamPickerSlot = slot
						renderModal()
					end,
				})
			end
		end
	end

	-- Draft A: Dedicated Gear Armory & Enhancement UI (Left Filterable Grid + Right Square-Slot Inspector)
	local function renderGearArmoryModal()
		local profile = State.CurrentProfile
		if not profile then return end

		local gearInv = profile.GearInventory or {}
		local ownedHeroes = profile.OwnedHeroes or {}
		local heroList: { string } = {}
		for _, hid in ipairs(profile.EquippedSquad or {}) do
			if ownedHeroes[hid] then table.insert(heroList, hid) end
		end
		for hid in pairs(ownedHeroes) do
			if not table.find(heroList, hid) then table.insert(heroList, hid) end
		end
		if not State.ArmoryTargetHeroId or not ownedHeroes[State.ArmoryTargetHeroId] then
			State.ArmoryTargetHeroId = heroList[1]
		end

		local eqCount = 0
		for _, g in ipairs(gearInv) do
			if g.EquippedHeroId then eqCount += 1 end
		end

		HUD.ModalHeader.Text = string.format("GEAR ARMORY & ENHANCEMENT  (%d OWNED · %d EQUIPPED)", #gearInv, eqCount)
		applyEpicSerifStyle(HUD.ModalHeader, "Gold")

		-- Top Compact Bag Resources & Elemental Stones Bar
		local stonesMap = profile.ElementalStones or {}
		local pouchStrip = Instance.new("Frame")
		pouchStrip.Size = UDim2.fromScale(1, 0.09)
		pouchStrip.Position = UDim2.fromScale(0, 0)
		pouchStrip.BackgroundColor3 = THEME.Glass
		pouchStrip.BackgroundTransparency = 0.16
		pouchStrip.BorderSizePixel = 0
		pouchStrip.ZIndex = 40
		pouchStrip.Parent = HUD.ModalBody
		addCorner(pouchStrip, 8)
		addPixelStroke(pouchStrip, THEME.Gold, 1.1, 0.4)

		createText(pouchStrip, {
			Text = string.format(
				"RESOURCES:  Gems %s · Coins %s · Tickets %s · Trait Tokens %s · Star Frags %s   |   STONES:  Fire %d · Water %d · Wind %d · Light %d · Dark %d",
				formatNumber(profile.Gems or 0),
				formatNumber(profile.Gold or 0),
				formatNumber(profile.SummonTickets or 0),
				formatNumber(profile.TraitTokens or 0),
				formatNumber(profile.StarFragments or 0),
				stonesMap.Fire or 0,
				stonesMap.Water or 0,
				stonesMap.Wind or 0,
				stonesMap.Light or 0,
				stonesMap.Dark or 0
			),
			Size = UDim2.fromScale(0.96, 0.84),
			Position = UDim2.fromScale(0.02, 0.08),
			Color = THEME.GoldBright,
			Font = FONTS.Body,
			TextSize = 11,
			AlignX = Enum.TextXAlignment.Left,
			Wrap = true,
			Scaled = true,
			ZIndex = 41,
		})

		-- Left Pane: Filter Tabs + Owned Gear Grid
		local leftPane = Instance.new("Frame")
		leftPane.Size = UDim2.fromScale(0.59, 0.89)
		leftPane.Position = UDim2.fromScale(0, 0.11)
		leftPane.BackgroundColor3 = THEME.Glass
		leftPane.BackgroundTransparency = 0.24
		leftPane.BorderSizePixel = 0
		leftPane.ZIndex = 40
		leftPane.Parent = HUD.ModalBody
		addCorner(leftPane, 12)
		addPixelStroke(leftPane, THEME.Border, 1.2, 0.45)

		-- Filter Row 1: Slot / Category Tabs
		local slotBar = Instance.new("Frame")
		slotBar.Size = UDim2.fromScale(0.96, 0.085)
		slotBar.Position = UDim2.fromScale(0.02, 0.02)
		slotBar.BackgroundTransparency = 1
		slotBar.ZIndex = 41
		slotBar.Parent = leftPane
		local sbl = Instance.new("UIListLayout")
		sbl.FillDirection = Enum.FillDirection.Horizontal
		sbl.Padding = UDim.new(0.015, 0)
		sbl.Parent = slotBar

		for _, sf in ipairs({
			{ Id = "All", Label = "ALL" },
			{ Id = "Weapon", Label = "OFFENSE / WPN" },
			{ Id = "Armor", Label = "TANK / ARMOR" },
			{ Id = "Relic", Label = "ACCESSORY" },
		}) do
			local active = (State.ArmorySlotFilter == sf.Id)
			createGlassButton(slotBar, {
				Text = sf.Label,
				Size = UDim2.fromScale(0.238, 0.92),
				Color = active and Color3.fromRGB(48, 38, 86) or THEME.Surface2,
				BorderColor = active and THEME.GoldBright or THEME.Border,
				TextColor = active and THEME.GoldBright or THEME.TextMuted,
				TextSize = 11,
				ZIndex = 42,
				OnClick = function()
					State.ArmorySlotFilter = sf.Id
					renderModal()
				end,
			})
		end

		-- Filter Row 2: Rarity Filter + Auto Best Gear
		local rarityBar = Instance.new("Frame")
		rarityBar.Size = UDim2.fromScale(0.96, 0.078)
		rarityBar.Position = UDim2.fromScale(0.02, 0.115)
		rarityBar.BackgroundTransparency = 1
		rarityBar.ZIndex = 41
		rarityBar.Parent = leftPane
		local rbl = Instance.new("UIListLayout")
		rbl.FillDirection = Enum.FillDirection.Horizontal
		rbl.Padding = UDim.new(0.012, 0)
		rbl.Parent = rarityBar

		for _, rf in ipairs({ "All", "UR", "SSR", "SR", "R" }) do
			local active = (State.ArmoryRarityFilter == rf)
			createGlassButton(rarityBar, {
				Text = string.upper(rf),
				Size = UDim2.fromScale(0.125, 0.90),
				Color = active and Color3.fromRGB(36, 48, 86) or THEME.Surface2,
				BorderColor = active and THEME.CyanGlow or THEME.Border,
				TextColor = active and THEME.CyanGlow or THEME.TextMuted,
				TextSize = 10,
				ZIndex = 42,
				OnClick = function()
					State.ArmoryRarityFilter = rf
					renderModal()
				end,
			})
		end

		createGlassButton(rarityBar, {
			Text = "AUTO BEST GEAR",
			Size = UDim2.fromScale(0.31, 0.90),
			Color = Color3.fromRGB(24, 62, 50),
			BorderColor = THEME.HP,
			TextColor = THEME.GoldBright,
			TextSize = 10,
			ZIndex = 42,
			OnClick = function()
				local targetHid = State.ArmoryTargetHeroId
				if not targetHid then return end
				local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestGear", { HeroId = targetHid })
				if res and res.Message then showToast(res.Message) end
			end,
		})

		-- Filter and sort gear list
		local filteredGear: { GearConfig.GearInstance } = {}
		local selectedGear: GearConfig.GearInstance? = nil
		for _, gear in ipairs(gearInv) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl then
				local matchSlot = (State.ArmorySlotFilter == "All" or tpl.Slot == State.ArmorySlotFilter)
				local matchRarity = (State.ArmoryRarityFilter == "All" or tpl.Rarity == State.ArmoryRarityFilter)
				if matchSlot and matchRarity then
					table.insert(filteredGear, gear)
					if gear.Uid == State.SelectedArmoryGearUid then
						selectedGear = gear
					end
				end
			end
		end

		table.sort(filteredGear, function(a, b)
			local ta, tb = GearConfig.GetTemplate(a.TemplateId), GearConfig.GetTemplate(b.TemplateId)
			local ra = ta and (HeroConfig.RarityOrder[ta.Rarity] or 1) or 1
			local rb = tb and (HeroConfig.RarityOrder[tb.Rarity] or 1) or 1
			if ra ~= rb then return ra > rb end
			if (a.Level or 0) ~= (b.Level or 0) then return (a.Level or 0) > (b.Level or 0) end
			return a.Uid < b.Uid
		end)

		if not selectedGear and #filteredGear > 0 then
			selectedGear = filteredGear[1]
			State.SelectedArmoryGearUid = selectedGear.Uid
		end

		local gearScroll = createModalScroll(leftPane, UDim2.fromScale(0.96, 0.77), UDim2.fromScale(0.02, 0.21))
		local grid = Instance.new("UIGridLayout")
		grid.CellSize = UDim2.new(0.488, -3, 0, 74)
		grid.CellPadding = UDim2.new(0.02, 0, 0, 8)
		grid.SortOrder = Enum.SortOrder.LayoutOrder
		grid.Parent = gearScroll

		for idx, gear in ipairs(filteredGear) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl then
				local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity]
				local rCol = (rInfo and rInfo.Color) or THEME.Gold
				local isSel = (selectedGear ~= nil and selectedGear.Uid == gear.Uid)
				local eqHero = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)

				local itemBtn = Instance.new("TextButton")
				itemBtn.LayoutOrder = idx
				itemBtn.Text = ""
				itemBtn.AutoButtonColor = true
				itemBtn.BackgroundColor3 = isSel and Color3.fromRGB(32, 38, 74) or Color3.fromRGB(14, 18, 32)
				itemBtn.BackgroundTransparency = isSel and 0.08 or 0.20
				itemBtn.BorderSizePixel = 0
				itemBtn.ZIndex = 41
				itemBtn.Parent = gearScroll
				addCorner(itemBtn, 10)
				addPixelStroke(itemBtn, isSel and THEME.GoldBright or rCol, isSel and 2.2 or 1.1, isSel and 0.08 or 0.4)

				local iconBox = createGearIconBox(itemBtn, UDim2.fromOffset(52, 52), UDim2.fromOffset(9, 11), rCol, tpl.IconOffset, tpl.IconSize, 42, tpl.Rarity, tpl)
				createText(iconBox, {
					Text = "+" .. tostring(gear.Level or 0),
					Size = UDim2.fromScale(0.88, 0.34),
					Position = UDim2.fromScale(0.06, 0.64),
					Color = THEME.GoldBright,
					Font = FONTS.Arcade,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Right,
					Scaled = true,
					ZIndex = 45,
				})

				local gTitle = createText(itemBtn, {
					Text = getGearNameEn(gear.TemplateId, tpl.NameThai),
					Size = UDim2.new(1, -72, 0, 22),
					Position = UDim2.fromOffset(68, 8),
					Color = rCol,
					Font = FONTS.Heading,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				gTitle.TextTruncate = Enum.TextTruncate.AtEnd

				local gSub = createText(itemBtn, {
					Text = string.format("[%s] %s", tpl.Rarity, tpl.Category or tpl.Slot),
					Size = UDim2.new(1, -72, 0, 18),
					Position = UDim2.fromOffset(68, 30),
					Color = THEME.TextMain,
					Font = FONTS.Body,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				gSub.TextTruncate = Enum.TextTruncate.AtEnd

				local gEq = createText(itemBtn, {
					Text = eqHero and ("EQ: " .. getHeroNameEn(eqHero.Id, eqHero.NameThai)) or "In Armory",
					Size = UDim2.new(1, -72, 0, 16),
					Position = UDim2.fromOffset(68, 49),
					Color = eqHero and THEME.HP or THEME.TextMuted,
					Font = FONTS.Body,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				gEq.TextTruncate = Enum.TextTruncate.AtEnd

				itemBtn.MouseButton1Click:Connect(function()
					playUiSfx("ButtonClick")
					State.SelectedArmoryGearUid = gear.Uid
					renderModal()
				end)
			end
		end

		if #filteredGear == 0 then
			createText(leftPane, {
				Text = "No gear matches this filter.\nClear Dungeons, Elemental Trials, or Void Tower to farm gear!",
				Size = UDim2.fromScale(0.86, 0.30),
				Position = UDim2.fromScale(0.07, 0.42),
				Color = THEME.TextMuted,
				Font = FONTS.Heading,
				TextSize = 13,
				Wrap = true,
				Scaled = true,
				ZIndex = 42,
			})
		end

		-- Right Inspector Pane (SquareSlot preview + Stats + Equip/Enhance/LimitBreak action bar)
		local rightPane = Instance.new("Frame")
		rightPane.Size = UDim2.fromScale(0.39, 0.89)
		rightPane.Position = UDim2.fromScale(0.61, 0.11)
		rightPane.BackgroundColor3 = THEME.Glass
		rightPane.BackgroundTransparency = 0.16
		rightPane.BorderSizePixel = 0
		rightPane.ZIndex = 40
		rightPane.Parent = HUD.ModalBody
		addCorner(rightPane, 12)
		addPixelStroke(rightPane, THEME.Gold, 1.4, 0.32)

		if selectedGear then
			local tpl = GearConfig.GetTemplate(selectedGear.TemplateId)
			if tpl then
				local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity]
				local rCol = (rInfo and rInfo.Color) or THEME.Gold
				local lv = selectedGear.Level or 0
				local needsLB = (lv >= GearConfig.LimitBreakLevel and not selectedGear.LimitBroken)

				-- Top Rarity Frame Preview (Dark socket parent -> Rarity frame -> Gear icon -> Level badge)
				local previewBox = Instance.new("Frame")
				previewBox.AnchorPoint = Vector2.new(0.5, 0)
				previewBox.Position = UDim2.fromScale(0.5, 0.03)
				previewBox.Size = UDim2.fromScale(0.32, 0.22)
				previewBox.BackgroundColor3 = Color3.fromRGB(9, 12, 24)
				previewBox.BackgroundTransparency = 0.18
				previewBox.BorderSizePixel = 0
				previewBox.ZIndex = 41
				previewBox.Parent = rightPane
				addCorner(previewBox, 10)
				local pRatio = Instance.new("UIAspectRatioConstraint")
				pRatio.AspectRatio = 1
				pRatio.DominantAxis = Enum.DominantAxis.Height
				pRatio.Parent = previewBox

				local previewFrame = Instance.new("ImageLabel")
				previewFrame.Size = UDim2.fromScale(1, 1)
				previewFrame.ZIndex = 42
				applyRarityFrameSprite(previewFrame, tpl.Rarity)
				previewFrame.Parent = previewBox

				local previewIcon = Instance.new("ImageLabel")
				previewIcon.AnchorPoint = Vector2.new(0.5, 0.5)
				previewIcon.Position = UDim2.fromScale(0.5, 0.5)
				previewIcon.Size = UDim2.fromScale(0.74, 0.74)
				previewIcon.Visible = true
				previewIcon.ZIndex = 43
				applyGearItemSprite(previewIcon, tpl)
				previewIcon.Parent = previewBox

				createText(previewBox, {
					Text = "+" .. tostring(lv),
					Size = UDim2.fromScale(0.46, 0.26),
					Position = UDim2.fromScale(0.48, 0.68),
					Color = THEME.GoldBright,
					Font = FONTS.Arcade,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Right,
					Scaled = true,
					ZIndex = 44,
				})

				local gName = createText(rightPane, {
					Text = string.format("%s +%d", getGearNameEn(selectedGear.TemplateId, tpl.NameThai), lv),
					Size = UDim2.fromScale(0.90, 0.075),
					Position = UDim2.fromScale(0.05, 0.26),
					Color = rCol,
					Font = FONTS.Heading,
					TextSize = 15,
					Scaled = true,
					ZIndex = 42,
				})
				gName.TextTruncate = Enum.TextTruncate.AtEnd

				local setEn = GEAR_SET_EN[tpl.SetId]
				local setNote = setEn and setEn.Name or tpl.SetId
				local metaLbl = createText(rightPane, {
					Text = string.format("[%s] %s (%s) · %s%s", tpl.Rarity, tpl.Category or tpl.Slot, tpl.Slot, setNote, selectedGear.LimitBroken and " · LB ★" or ""),
					Size = UDim2.fromScale(0.90, 0.06),
					Position = UDim2.fromScale(0.05, 0.335),
					Color = THEME.CyanGlow,
					Font = FONTS.Body,
					TextSize = 11,
					Scaled = true,
					ZIndex = 42,
				})
				metaLbl.TextTruncate = Enum.TextTruncate.AtEnd

				-- Target Hero Selector Bar
				local targetBar = Instance.new("Frame")
				targetBar.Size = UDim2.fromScale(0.90, 0.085)
				targetBar.Position = UDim2.fromScale(0.05, 0.405)
				targetBar.BackgroundColor3 = Color3.fromRGB(12, 16, 30)
				targetBar.BackgroundTransparency = 0.2
				targetBar.BorderSizePixel = 0
				targetBar.ZIndex = 41
				targetBar.Parent = rightPane
				addCorner(targetBar, 8)
				addPixelStroke(targetBar, THEME.Border, 1, 0.5)

				local targetHeroId = State.ArmoryTargetHeroId
				local targetHeroDef = targetHeroId and HeroConfig.GetHero(targetHeroId)
				createGlassButton(targetBar, {
					Text = "<",
					Size = UDim2.fromScale(0.14, 0.80),
					Position = UDim2.fromScale(0.02, 0.10),
					Color = THEME.Surface2,
					BorderColor = THEME.Gold,
					TextSize = 12,
					ZIndex = 42,
					OnClick = function()
						if #heroList == 0 then return end
						local curIdx = table.find(heroList, targetHeroId) or 1
						local nextIdx = ((curIdx - 2) % #heroList) + 1
						State.ArmoryTargetHeroId = heroList[nextIdx]
						renderModal()
					end,
				})

				local targetTxt = createText(targetBar, {
					Text = "TARGET: " .. (targetHeroDef and getHeroNameEn(targetHeroDef.Id, targetHeroDef.NameThai) or "None"),
					Size = UDim2.fromScale(0.66, 0.82),
					Position = UDim2.fromScale(0.17, 0.09),
					Color = THEME.GoldBright,
					Font = FONTS.Heading,
					TextSize = 11,
					Scaled = true,
					ZIndex = 42,
				})
				targetTxt.TextTruncate = Enum.TextTruncate.AtEnd

				createGlassButton(targetBar, {
					Text = ">",
					Size = UDim2.fromScale(0.14, 0.80),
					Position = UDim2.fromScale(0.84, 0.10),
					Color = THEME.Surface2,
					BorderColor = THEME.Gold,
					TextSize = 12,
					ZIndex = 42,
					OnClick = function()
						if #heroList == 0 then return end
						local curIdx = table.find(heroList, targetHeroId) or 1
						local nextIdx = (curIdx % #heroList) + 1
						State.ArmoryTargetHeroId = heroList[nextIdx]
						renderModal()
					end,
				})

				-- Stat Breakdown Box
				local statsBox = Instance.new("Frame")
				statsBox.Size = UDim2.fromScale(0.90, 0.25)
				statsBox.Position = UDim2.fromScale(0.05, 0.505)
				statsBox.BackgroundColor3 = Color3.fromRGB(12, 16, 30)
				statsBox.BackgroundTransparency = 0.22
				statsBox.BorderSizePixel = 0
				statsBox.ZIndex = 41
				statsBox.Parent = rightPane
				addCorner(statsBox, 8)
				addPixelStroke(statsBox, rCol, 1, 0.45)

				local eqHero = selectedGear.EquippedHeroId and HeroConfig.GetHero(selectedGear.EquippedHeroId)
				local eqLine = eqHero and ("Equipped On: " .. getHeroNameEn(eqHero.Id, eqHero.NameThai)) or "Status: Unequipped"
				local setInfo = (GearConfig.Sets or {})[tpl.SetId]
				local setBonusLine = setInfo and (setInfo.BonusDescThai or "") or ""

				createText(statsBox, {
					Text = eqLine .. "\n" .. formatGearStatsSummary(selectedGear) .. "\n3-Pc Set: " .. setBonusLine,
					Size = UDim2.fromScale(0.92, 0.88),
					Position = UDim2.fromScale(0.04, 0.06),
					Color = THEME.TextMain,
					Font = FONTS.Body,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Left,
					AlignY = Enum.TextYAlignment.Top,
					Wrap = true,
					Scaled = true,
					ZIndex = 42,
				})

				-- Action Bar (Equip/Swap, Unequip, Enhance, Limit Break)
				local isOnTarget = (selectedGear.EquippedHeroId == targetHeroId)
				local eqBtnW = selectedGear.EquippedHeroId and 0.44 or 0.90
				createGlassButton(rightPane, {
					Text = isOnTarget and "EQUIPPED" or (selectedGear.EquippedHeroId and "SWAP TO TARGET" or "EQUIP TO TARGET"),
					Size = UDim2.fromScale(eqBtnW, 0.095),
					Position = UDim2.fromScale(0.05, 0.775),
					Color = isOnTarget and THEME.Surface2 or Color3.fromRGB(26, 52, 84),
					BorderColor = isOnTarget and THEME.Border or THEME.CyanGlow,
					TextColor = isOnTarget and THEME.TextMuted or THEME.TextMain,
					TextSize = 11,
					ZIndex = 42,
					OnClick = function()
						if not targetHeroId or isOnTarget then return end
						local res = ManageHeroOrGearFn:InvokeServer("EquipGear", { GearUid = selectedGear.Uid, HeroId = targetHeroId })
						if res and res.Message then showToast(res.Message) end
					end,
				})

				if selectedGear.EquippedHeroId then
					createGlassButton(rightPane, {
						Text = "UNEQUIP",
						Size = UDim2.fromScale(0.43, 0.095),
						Position = UDim2.fromScale(0.52, 0.775),
						Color = Color3.fromRGB(64, 24, 34),
						BorderColor = THEME.Danger,
						TextSize = 11,
						ZIndex = 42,
						OnClick = function()
							local res = ManageHeroOrGearFn:InvokeServer("UnequipGear", { GearUid = selectedGear.Uid })
							if res and res.Message then showToast(res.Message) end
						end,
					})
				end

				local costGems = GearConfig.GetEnhanceCostGems(selectedGear)
				local rate = GearConfig.GetEnhanceSuccessRate(selectedGear)
				local enhText = (lv >= GearConfig.MaxGearLevel) and "MAX +15"
					or (needsLB and "LOCKED (+5 LB)" or string.format("ENHANCE (%d Gems · %d%%)", costGems, rate))
				createGlassButton(rightPane, {
					Text = enhText,
					Size = UDim2.fromScale(0.44, 0.095),
					Position = UDim2.fromScale(0.05, 0.885),
					Color = (lv < GearConfig.MaxGearLevel and not needsLB) and Color3.fromRGB(26, 62, 48) or THEME.Surface2,
					BorderColor = (lv < GearConfig.MaxGearLevel and not needsLB) and THEME.HP or THEME.Border,
					TextColor = (lv < GearConfig.MaxGearLevel and not needsLB) and THEME.GoldBright or THEME.TextMuted,
					TextSize = 11,
					ZIndex = 42,
					OnClick = function()
						if lv >= GearConfig.MaxGearLevel or needsLB then
							showToast(needsLB and "Limit Break required at +5 first!" or "Already at MAX +15!")
							return
						end
						local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = selectedGear.Uid })
						if res and res.Message then showToast(res.Message) end
					end,
				})

				local reqDups = GearConfig.GetLimitBreakReq(tpl.Rarity)
				local ownedDups = GearConfig.CountDuplicates(selectedGear, gearInv)
				local lbReady = (needsLB and ownedDups >= reqDups)
				local lbText = selectedGear.LimitBroken and "LB UNLOCKED"
					or string.format("LIMIT BREAK (%d/%d)", ownedDups, reqDups)
				createGlassButton(rightPane, {
					Text = lbText,
					Size = UDim2.fromScale(0.43, 0.095),
					Position = UDim2.fromScale(0.52, 0.885),
					Color = lbReady and Color3.fromRGB(64, 38, 96) or THEME.Surface2,
					BorderColor = lbReady and THEME.GoldBright or THEME.Border,
					TextColor = lbReady and THEME.GoldBright or THEME.TextMuted,
					TextSize = 11,
					ZIndex = 42,
					OnClick = function()
						if selectedGear.LimitBroken then
							showToast("Limit Break already unlocked!")
							return
						end
						local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = selectedGear.Uid })
						if res and res.Message then showToast(res.Message) end
					end,
				})
			end
		else
			createText(rightPane, {
				Text = "GEAR INSPECTOR\n\nSelect a gear piece on the left to inspect stats, equip onto heroes, enhance, or limit break.",
				Size = UDim2.fromScale(0.86, 0.50),
				Position = UDim2.fromScale(0.07, 0.25),
				Color = THEME.TextMuted,
				Font = FONTS.Heading,
				TextSize = 13,
				Wrap = true,
				Scaled = true,
				ZIndex = 42,
			})
		end
	end

	-- Legacy Heroes modal kept intact for quick trait/star management if invoked directly
	local function renderHeroesModal()
		if State.HeroSubTab == "Gear" then
			renderGearArmoryModal()
			return
		end
		renderTeamFormationModal()
	end

	-- Upgraded Full Bag UI: ALL Currencies + Elemental Stones + Filterable Gear + Direct Enhance/Limit Break Panel
	local function renderBagModal()
		local profile = State.CurrentProfile
		if not profile then return end
		local gearInv = profile.GearInventory or {}

		HUD.ModalHeader.Text = "TACTICAL BAG · ITEMS & GEAR"
		applyEpicSerifStyle(HUD.ModalHeader, "Gold")

		-- Top Resources & Items Overview (Row 1: 5 Currencies/Materials, Row 2: 5 Elemental Stones)
		local resGrid = Instance.new("Frame")
		resGrid.Size = UDim2.fromScale(1, 0.265)
		resGrid.Position = UDim2.fromScale(0, 0)
		resGrid.BackgroundTransparency = 1
		resGrid.ZIndex = 40
		resGrid.Parent = HUD.ModalBody

		local stonesMap = profile.ElementalStones or {}
		local row1Items = {
			{ Label = "Gems", Val = formatNumber(profile.Gems or 0), RectKey = "ItemSlot1" },
			{ Label = "Coins", Val = formatNumber(profile.Gold or 0), RectKey = "ItemSlot2" },
			{ Label = "Tickets", Val = formatNumber(profile.SummonTickets or 0), RectKey = "ItemSlot3" },
			{ Label = "Trait Tokens", Val = formatNumber(profile.TraitTokens or 0), RectKey = "ItemSlot4" },
			{ Label = "Star Frags", Val = formatNumber(profile.StarFragments or 0), RectKey = "ItemSlot5" },
		}
		for i, item in ipairs(row1Items) do
			local box = Instance.new("Frame")
			box.Size = UDim2.fromScale(0.19, 0.46)
			box.Position = UDim2.fromScale((i - 1) * 0.202, 0)
			box.BackgroundColor3 = THEME.Glass
			box.BackgroundTransparency = 0.16
			box.BorderSizePixel = 0
			box.ZIndex = 41
			box.Parent = resGrid
			addCorner(box, 8)
			addPixelStroke(box, THEME.Gold, 1.1, 0.42)

			local art = Instance.new("ImageLabel")
			art.Size = UDim2.fromScale(0.28, 0.76)
			art.Position = UDim2.fromScale(0.05, 0.12)
			art.ZIndex = 42
			applyAtlasRect(art, item.RectKey, false)
			art.Parent = box

			local lbl = createText(box, {
				Text = item.Label,
				Size = UDim2.fromScale(0.62, 0.36),
				Position = UDim2.fromScale(0.35, 0.08),
				Color = THEME.TextMuted,
				Font = FONTS.Heading,
				TextSize = 10,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
			lbl.TextTruncate = Enum.TextTruncate.AtEnd

			createText(box, {
				Text = item.Val,
				Size = UDim2.fromScale(0.62, 0.48),
				Position = UDim2.fromScale(0.35, 0.44),
				Color = THEME.GoldBright,
				Font = FONTS.Arcade,
				TextSize = 13,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
		end

		for i, elem in ipairs({ "Fire", "Water", "Wind", "Light", "Dark" }) do
			local eInfo = HeroConfig.ElementInfo[elem] or { Color = THEME.Cyan }
			local box = Instance.new("Frame")
			box.Size = UDim2.fromScale(0.19, 0.46)
			box.Position = UDim2.fromScale((i - 1) * 0.202, 0.52)
			box.BackgroundColor3 = THEME.Glass
			box.BackgroundTransparency = 0.18
			box.BorderSizePixel = 0
			box.ZIndex = 41
			box.Parent = resGrid
			addCorner(box, 8)
			addPixelStroke(box, eInfo.Color, 1.1, 0.42)

			local art = Instance.new("ImageLabel")
			art.Size = UDim2.fromScale(0.26, 0.70)
			art.Position = UDim2.fromScale(0.05, 0.15)
			art.ZIndex = 42
			applyAtlasRect(art, "Elem" .. elem, false)
			art.Parent = box

			local lbl = createText(box, {
				Text = elem .. " Stones",
				Size = UDim2.fromScale(0.64, 0.36),
				Position = UDim2.fromScale(0.34, 0.08),
				Color = eInfo.Color,
				Font = FONTS.Heading,
				TextSize = 10,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
			lbl.TextTruncate = Enum.TextTruncate.AtEnd

			createText(box, {
				Text = formatNumber(stonesMap[elem] or 0),
				Size = UDim2.fromScale(0.64, 0.48),
				Position = UDim2.fromScale(0.34, 0.44),
				Color = THEME.TextMain,
				Font = FONTS.Arcade,
				TextSize = 13,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
		end

		-- Category Filter Tabs
		local fBar = Instance.new("Frame")
		fBar.Size = UDim2.fromScale(1, 0.078)
		fBar.Position = UDim2.fromScale(0, 0.28)
		fBar.BackgroundTransparency = 1
		fBar.ZIndex = 40
		fBar.Parent = HUD.ModalBody
		local fl = Instance.new("UIListLayout")
		fl.FillDirection = Enum.FillDirection.Horizontal
		fl.Padding = UDim.new(0.012, 0)
		fl.Parent = fBar

		for _, tab in ipairs({
			{ Id = "AllItems", Label = "ALL ITEMS" },
			{ Id = "Gear", Label = "GEAR" },
			{ Id = "Weapon", Label = "WEAPON" },
			{ Id = "Armor", Label = "ARMOR" },
			{ Id = "Relic", Label = "RELIC" },
		}) do
			local active = (State.BagCategoryFilter == tab.Id)
			createGlassButton(fBar, {
				Text = tab.Label,
				Size = UDim2.fromScale(0.188, 0.92),
				Color = active and Color3.fromRGB(48, 38, 86) or THEME.Glass,
				BorderColor = active and THEME.GoldBright or THEME.Border,
				TextColor = active and THEME.GoldBright or THEME.TextMuted,
				TextSize = 11,
				ZIndex = 41,
				OnClick = function()
					State.BagCategoryFilter = tab.Id
					renderModal()
				end,
			})
		end

		-- Filter Gear List
		local filteredGear: { GearConfig.GearInstance } = {}
		local selectedGear: GearConfig.GearInstance? = nil
		for _, gear in ipairs(gearInv) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl then
				local match = (State.BagCategoryFilter == "AllItems" or State.BagCategoryFilter == "Gear" or tpl.Slot == State.BagCategoryFilter)
				if match then
					table.insert(filteredGear, gear)
					if gear.Uid == State.SelectedBagGearUid then
						selectedGear = gear
					end
				end
			end
		end
		if not selectedGear and #filteredGear > 0 then
			selectedGear = filteredGear[1]
			State.SelectedBagGearUid = selectedGear.Uid
		end

		-- Left Scrollable Inventory List
		local scroll = createModalScroll(HUD.ModalBody, UDim2.fromScale(0.61, 0.62), UDim2.fromScale(0, 0.375))
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 7)
		list.Parent = scroll

		if State.BagCategoryFilter == "AllItems" then
			local matHeader = createText(scroll, {
				Text = "MATERIALS & CURRENCY POUCH",
				Size = UDim2.new(1, -8, 0, 22),
				Color = THEME.CyanGlow,
				Font = FONTS.Arcade,
				TextSize = 11,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 41,
			})
			matHeader.TextTruncate = Enum.TextTruncate.AtEnd

			local matCard = Instance.new("Frame")
			matCard.Size = UDim2.new(1, -8, 0, 52)
			matCard.BackgroundColor3 = THEME.Glass
			matCard.BackgroundTransparency = 0.2
			matCard.BorderSizePixel = 0
			matCard.ZIndex = 41
			matCard.Parent = scroll
			addCorner(matCard, 8)
			addPixelStroke(matCard, THEME.Cyan, 1, 0.45)

			createText(matCard, {
				Text = string.format(
					"Gems: %s · Coins: %s · Tickets: %s · Trait Tokens: %s · Star Frags: %s\nFire: %d · Water: %d · Wind: %d · Light: %d · Dark: %d",
					formatNumber(profile.Gems or 0),
					formatNumber(profile.Gold or 0),
					formatNumber(profile.SummonTickets or 0),
					formatNumber(profile.TraitTokens or 0),
					formatNumber(profile.StarFragments or 0),
					stonesMap.Fire or 0,
					stonesMap.Water or 0,
					stonesMap.Wind or 0,
					stonesMap.Light or 0,
					stonesMap.Dark or 0
				),
				Size = UDim2.fromScale(0.94, 0.84),
				Position = UDim2.fromScale(0.03, 0.08),
				Color = THEME.TextMain,
				Font = FONTS.Body,
				TextSize = 10,
				AlignX = Enum.TextXAlignment.Left,
				Wrap = true,
				Scaled = true,
				ZIndex = 42,
			})
		end

		for _, gear in ipairs(filteredGear) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl then
				local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity] or { Color = THEME.Gold }
				local rCol = rInfo.Color
				local lv = gear.Level or 0
				local eqHero = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)
				local isSel = (selectedGear ~= nil and selectedGear.Uid == gear.Uid)

				local rowBtn = Instance.new("TextButton")
				rowBtn.Size = UDim2.new(1, -8, 0, 66)
				rowBtn.Text = ""
				rowBtn.AutoButtonColor = true
				rowBtn.BackgroundColor3 = isSel and Color3.fromRGB(30, 38, 72) or THEME.Glass
				rowBtn.BackgroundTransparency = isSel and 0.08 or 0.18
				rowBtn.BorderSizePixel = 0
				rowBtn.ZIndex = 41
				rowBtn.Parent = scroll
				addCorner(rowBtn, 10)
				addPixelStroke(rowBtn, isSel and THEME.GoldBright or rCol, isSel and 2.2 or 1.2, isSel and 0.08 or 0.35)

				createGearIconBox(rowBtn, UDim2.fromOffset(48, 48), UDim2.fromOffset(9, 9), rCol, tpl.IconOffset, tpl.IconSize, 42, tpl.Rarity, tpl)
				local gTitle = createText(rowBtn, {
					Text = string.format("[%s] %s +%d%s", tpl.Slot, getGearNameEn(gear.TemplateId, tpl.NameThai), lv, eqHero and (" · " .. getHeroNameEn(eqHero.Id, eqHero.NameThai)) or ""),
					Size = UDim2.new(0.96, -68, 0, 24),
					Position = UDim2.fromOffset(66, 8),
					Color = rCol,
					Font = FONTS.Heading,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				gTitle.TextTruncate = Enum.TextTruncate.AtEnd

				local gStats = createText(rowBtn, {
					Text = formatGearStatsSummary(gear),
					Size = UDim2.new(0.96, -68, 0, 20),
					Position = UDim2.fromOffset(66, 36),
					Color = THEME.TextMuted,
					Font = FONTS.Body,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				gStats.TextTruncate = Enum.TextTruncate.AtEnd

				rowBtn.MouseButton1Click:Connect(function()
					playUiSfx("ButtonClick")
					State.SelectedBagGearUid = gear.Uid
					renderModal()
				end)
			end
		end

		if #filteredGear == 0 then
			createText(scroll, {
				Text = "No gear in this category yet.",
				Size = UDim2.new(1, -8, 0, 60),
				Color = THEME.TextMuted,
				Font = FONTS.Heading,
				TextSize = 13,
				Scaled = true,
				ZIndex = 42,
			})
		end

		-- Right Selected Gear Upgrade Panel (Live Enhance + Limit Break inside Bag)
		local upgradePanel = Instance.new("Frame")
		upgradePanel.Size = UDim2.fromScale(0.37, 0.62)
		upgradePanel.Position = UDim2.fromScale(0.63, 0.375)
		upgradePanel.BackgroundColor3 = THEME.Glass
		upgradePanel.BackgroundTransparency = 0.14
		upgradePanel.BorderSizePixel = 0
		upgradePanel.ZIndex = 41
		upgradePanel.Parent = HUD.ModalBody
		addCorner(upgradePanel, 12)
		addPixelStroke(upgradePanel, THEME.Gold, 1.5, 0.28)

		if selectedGear then
			local tpl = GearConfig.GetTemplate(selectedGear.TemplateId)
			if tpl then
				local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity] or { Color = THEME.Gold }
				local rCol = rInfo.Color
				local lv = selectedGear.Level or 0
				local needsLB = (lv >= GearConfig.LimitBreakLevel and not selectedGear.LimitBroken)

				createText(upgradePanel, {
					Text = "SELECTED GEAR UPGRADE",
					Size = UDim2.fromScale(0.90, 0.09),
					Position = UDim2.fromScale(0.05, 0.03),
					Color = THEME.CyanGlow,
					Font = FONTS.Arcade,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})

				createGearIconBox(upgradePanel, UDim2.fromOffset(58, 58), UDim2.fromScale(0.05, 0.14), rCol, tpl.IconOffset, tpl.IconSize, 42, tpl.Rarity, tpl)
				local selName = createText(upgradePanel, {
					Text = string.format("%s +%d", getGearNameEn(selectedGear.TemplateId, tpl.NameThai), lv),
					Size = UDim2.new(0.90, -68, 0, 26),
					Position = UDim2.new(0.05, 68, 0.14, 0),
					Color = rCol,
					Font = FONTS.Heading,
					TextSize = 13,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})
				selName.TextTruncate = Enum.TextTruncate.AtEnd

				local eqHero = selectedGear.EquippedHeroId and HeroConfig.GetHero(selectedGear.EquippedHeroId)
				createText(upgradePanel, {
					Text = string.format("[%s] %s · %s", tpl.Rarity, tpl.Category or tpl.Slot, eqHero and ("On " .. getHeroNameEn(eqHero.Id, eqHero.NameThai)) or "In Bag"),
					Size = UDim2.new(0.90, -68, 0, 20),
					Position = UDim2.new(0.05, 68, 0.24, 0),
					Color = THEME.TextMuted,
					Font = FONTS.Body,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 42,
				})

				local statPanel = Instance.new("Frame")
				statPanel.Size = UDim2.fromScale(0.90, 0.27)
				statPanel.Position = UDim2.fromScale(0.05, 0.36)
				statPanel.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
				statPanel.BackgroundTransparency = 0.22
				statPanel.BorderSizePixel = 0
				statPanel.ZIndex = 42
				statPanel.Parent = upgradePanel
				addCorner(statPanel, 8)
				addPixelStroke(statPanel, rCol, 1, 0.45)

				local costGems = GearConfig.GetEnhanceCostGems(selectedGear)
				local rate = GearConfig.GetEnhanceSuccessRate(selectedGear)
				local reqDups = GearConfig.GetLimitBreakReq(tpl.Rarity)
				local ownedDups = GearConfig.CountDuplicates(selectedGear, gearInv)

				local detailStr = formatGearStatsSummary(selectedGear)
					.. "\nEnhance Cost: " .. tostring(costGems) .. " Gems · Rate: " .. tostring(rate) .. "%"
					.. "\nLimit Break Dups: " .. tostring(ownedDups) .. " / " .. tostring(reqDups)
				createText(statPanel, {
					Text = detailStr,
					Size = UDim2.fromScale(0.92, 0.86),
					Position = UDim2.fromScale(0.04, 0.07),
					Color = THEME.TextMain,
					Font = FONTS.Body,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					AlignY = Enum.TextYAlignment.Top,
					Wrap = true,
					Scaled = true,
					ZIndex = 43,
				})

				local canEnhance = (lv < GearConfig.MaxGearLevel and not needsLB)
				createGlassButton(upgradePanel, {
					Text = (lv >= GearConfig.MaxGearLevel) and "MAX +15"
						or (needsLB and "LIMIT BREAK REQ AT +5" or string.format("ENHANCE (%d Gems · %d%%)", costGems, rate)),
					Size = UDim2.fromScale(0.90, 0.145),
					Position = UDim2.fromScale(0.05, 0.66),
					Color = canEnhance and Color3.fromRGB(26, 62, 48) or THEME.Surface2,
					BorderColor = canEnhance and THEME.HP or THEME.Border,
					TextColor = canEnhance and THEME.GoldBright or THEME.TextMuted,
					TextSize = 12,
					ZIndex = 43,
					OnClick = function()
						if not canEnhance then
							showToast(needsLB and "Limit Break required at +5 first!" or "Already at MAX +15!")
							return
						end
						local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = selectedGear.Uid })
						if res and res.Message then showToast(res.Message) end
					end,
				})

				local lbReady = (needsLB and ownedDups >= reqDups)
				createGlassButton(upgradePanel, {
					Text = selectedGear.LimitBroken and "LIMIT BREAK UNLOCKED"
						or string.format("LIMIT BREAK (%d/%d DUP)", ownedDups, reqDups),
					Size = UDim2.fromScale(0.90, 0.145),
					Position = UDim2.fromScale(0.05, 0.825),
					Color = lbReady and Color3.fromRGB(64, 38, 96) or THEME.Surface2,
					BorderColor = lbReady and THEME.GoldBright or THEME.Border,
					TextColor = lbReady and THEME.GoldBright or THEME.TextMuted,
					TextSize = 12,
					ZIndex = 43,
					OnClick = function()
						if selectedGear.LimitBroken then
							showToast("Limit Break already unlocked!")
							return
						end
						local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = selectedGear.Uid })
						if res and res.Message then showToast(res.Message) end
					end,
				})
			end
		else
			createText(upgradePanel, {
				Text = "Select any gear piece on the left to Enhance or Limit Break.",
				Size = UDim2.fromScale(0.86, 0.50),
				Position = UDim2.fromScale(0.07, 0.25),
				Color = THEME.TextMuted,
				Font = FONTS.Heading,
				TextSize = 13,
				Wrap = true,
				Scaled = true,
				ZIndex = 42,
			})
		end
	end

	local function renderSummonModal()
		local urPity = State.CurrentProfile.URPity or State.CurrentProfile.URPityCount or 0
		local ssrPity = State.CurrentProfile.SSRPity or State.CurrentProfile.PityCount or 0
		HUD.ModalHeader.Text = string.format("ECLIPSE SUMMON ALTAR · UR PITY %d / %d", urPity, HeroConfig.URPityThreshold)
		applyEpicSerifStyle(HUD.ModalHeader, "Gold")

		local bRow = Instance.new("Frame")
		bRow.Size = UDim2.fromScale(1, 0.10)
		bRow.BackgroundTransparency = 1
		bRow.ZIndex = 40
		bRow.Parent = HUD.ModalBody
		for i, b in ipairs({ { Id = "Limited", Name = "ECLIPSE LIMITED UR BANNER" }, { Id = "Standard", Name = "STANDARD HERO BANNER" } }) do
			local active = (State.SelectedBanner == b.Id)
			createGlassButton(bRow, {
				Text = b.Name,
				Size = UDim2.fromScale(0.36, 0.90),
				Position = UDim2.fromScale((i - 1) * 0.38, 0),
				Color = active and Color3.fromRGB(54, 34, 96) or THEME.Glass,
				BorderColor = active and THEME.GoldBright or THEME.Border,
				TextColor = active and THEME.GoldBright or THEME.TextMuted,
				TextSize = 12,
				ZIndex = 41,
				OnClick = function()
					State.SelectedBanner = b.Id
					renderModal()
				end,
			})
		end

		local salvageOn = if State.CurrentProfile.AutoSalvageCommonDupes ~= nil then State.CurrentProfile.AutoSalvageCommonDupes else (State.CurrentProfile.Settings and State.CurrentProfile.Settings.AutoSalvageRSR)
		createGlassButton(bRow, {
			Text = salvageOn and "Auto-Salvage R/SR: ON" or "Auto-Salvage R/SR: OFF",
			Size = UDim2.fromScale(0.24, 0.90),
			Position = UDim2.fromScale(0.76, 0),
			Color = salvageOn and Color3.fromRGB(24, 62, 48) or THEME.Glass,
			BorderColor = salvageOn and THEME.HP or THEME.Border,
			TextSize = 11,
			ZIndex = 41,
			OnClick = function()
				local res = ManageHeroOrGearFn:InvokeServer("ToggleAutoSalvage")
				if res and res.Message then showToast(res.Message) end
			end,
		})

		local stage = Instance.new("Frame")
		stage.Size = UDim2.fromScale(1, 0.62)
		stage.Position = UDim2.fromScale(0, 0.13)
		stage.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
		stage.BackgroundTransparency = 0.14
		stage.BorderSizePixel = 0
		stage.ZIndex = 40
		stage.Parent = HUD.ModalBody
		addCorner(stage, 12)
		addPixelStroke(stage, THEME.Gold, 1.5, 0.35)

		local bannerArt = Instance.new("ImageLabel")
		bannerArt.Size = UDim2.fromScale(0.46, 0.88)
		bannerArt.Position = UDim2.fromScale(0.03, 0.06)
		bannerArt.ZIndex = 41
		applySprite(bannerArt, BANNER_RECTS.Summon.Sheet, BANNER_RECTS.Summon.Offset, BANNER_RECTS.Summon.Size)
		bannerArt.Parent = stage

		local bannerTitle = createText(stage, {
			Text = State.SelectedBanner == "Limited" and "LIMITED UR RATE-UP" or "PERMANENT HERO ALTAR",
			Size = UDim2.fromScale(0.46, 0.22),
			Position = UDim2.fromScale(0.51, 0.10),
			Color = THEME.GoldBright,
			Font = FONTS.EpicSerif,
			TextSize = 22,
			AlignX = Enum.TextXAlignment.Left,
			Scaled = true,
			ZIndex = 41,
		})
		applyEpicSerifStyle(bannerTitle, "Gold")

		createText(stage, {
			Text = string.format("UR Pity: %d / %d · SSR Pity: %d / %d\nGems: %s · Summon Tickets: %s", urPity, HeroConfig.URPityThreshold, ssrPity, HeroConfig.SSRPityThreshold, formatNumber(State.CurrentProfile.Gems or 0), formatNumber(State.CurrentProfile.SummonTickets or 0)),
			Size = UDim2.fromScale(0.46, 0.30),
			Position = UDim2.fromScale(0.51, 0.34),
			Color = THEME.TextMain,
			Font = FONTS.Heading,
			TextSize = 13,
			AlignX = Enum.TextXAlignment.Left,
			Wrap = true,
			Scaled = true,
			ZIndex = 41,
		})

		local urTrack = Instance.new("Frame")
		urTrack.Size = UDim2.fromScale(0.46, 0.08)
		urTrack.Position = UDim2.fromScale(0.51, 0.70)
		urTrack.BackgroundColor3 = Color3.fromRGB(10, 12, 22)
		urTrack.BorderSizePixel = 0
		urTrack.ZIndex = 41
		urTrack.Parent = stage
		addCorner(urTrack, 99)

		local urFill = Instance.new("Frame")
		urFill.Size = UDim2.fromScale(math.clamp(urPity / math.max(1, HeroConfig.URPityThreshold), 0, 1), 1)
		urFill.BackgroundColor3 = Color3.fromRGB(232, 121, 249)
		urFill.BorderSizePixel = 0
		urFill.ZIndex = 42
		urFill.Parent = urTrack
		addCorner(urFill, 99)

		local ticketIcon = GearConfig.TicketIcon or { Offset = Vector2.new(1238, 1473), Size = Vector2.new(159, 145) }
		local isSummoning = State.IsSummoning == true
		local function doSummon(count: number)
			if isSummoning or State.IsSummoning then
				return
			end
			isSummoning = true
			State.IsSummoning = true

			local okCall, res = pcall(function()
				return SummonHeroFn:InvokeServer(count, State.SelectedBanner)
			end)

			if not okCall then
				isSummoning = false
				State.IsSummoning = false
				warn("[UIBuilder] SummonHero InvokeServer failed:", res)
				showToast("Summon request failed — please try again.")
				return
			end

			if type(res) == "table" and res.Success and type(res.Results) == "table" and #res.Results > 0 then
				closeModal()
				setDrawerOpen(false)
				isSummoning = false
				State.IsSummoning = false
				local okCutscene, cutsceneErr = pcall(showGachaCutscene, res.Results)
				if not okCutscene then
					warn("[UIBuilder] showGachaCutscene failed:", cutsceneErr)
					showToast("Summon complete! Check your Units roster.")
				end
				return
			end

			isSummoning = false
			State.IsSummoning = false
			local errMsg = (type(res) == "table" and type(res.Message) == "string" and res.Message ~= "")
				and res.Message
				or "Summon failed — please try again."
			showToast(errMsg)
		end

		local pull1 = createGlassButton(HUD.ModalBody, {
			Text = "Summon x1  (100 Gems)",
			Size = UDim2.fromScale(0.38, 0.16),
			Position = UDim2.fromScale(0.08, 0.79),
			Color = Color3.fromRGB(32, 54, 92),
			BorderColor = THEME.CyanGlow,
			TextSize = 14,
			ZIndex = 42,
			OnClick = function() doSummon(1) end,
		})
		local t1 = Instance.new("ImageLabel")
		t1.Size = UDim2.fromOffset(26, 26)
		t1.Position = UDim2.new(0, 12, 0.5, -13)
		t1.BackgroundTransparency = 1
		t1.Image = GearItemSheet
		t1.ImageRectOffset = ticketIcon.Offset
		t1.ImageRectSize = ticketIcon.Size
		t1.ScaleType = Enum.ScaleType.Fit
		t1.ZIndex = 44
		t1.Parent = pull1

		local pull10 = createGlassButton(HUD.ModalBody, {
			Text = "Summon x10  (900 Gems)",
			Size = UDim2.fromScale(0.38, 0.16),
			Position = UDim2.fromScale(0.54, 0.79),
			Color = Color3.fromRGB(64, 34, 98),
			BorderColor = THEME.GoldBright,
			TextSize = 14,
			ZIndex = 42,
			OnClick = function() doSummon(10) end,
		})
		local t10 = Instance.new("ImageLabel")
		t10.Size = UDim2.fromOffset(26, 26)
		t10.Position = UDim2.new(0, 12, 0.5, -13)
		t10.BackgroundTransparency = 1
		t10.Image = GearItemSheet
		t10.ImageRectOffset = ticketIcon.Offset
		t10.ImageRectSize = ticketIcon.Size
		t10.ScaleType = Enum.ScaleType.Fit
		t10.ZIndex = 44
		t10.Parent = pull10
	end

	-- Draft B: Stage & Dungeon Modes UI (3 Tall Arched Cards + Optional Raid Subview)
	local function renderModesModal()
		local profile = State.CurrentProfile
		if not profile then return end

		if State.ModesSubView == "BossRaids" then
			HUD.ModalHeader.Text = "ELEMENTAL BOSS RAIDS"
			applyEpicSerifStyle(HUD.ModalHeader, "Cyan")

			local tierBar = Instance.new("Frame")
			tierBar.Size = UDim2.fromScale(1, 0.10)
			tierBar.Position = UDim2.fromScale(0, 0)
			tierBar.BackgroundTransparency = 1
			tierBar.ZIndex = 40
			tierBar.Parent = HUD.ModalBody
			local tl = Instance.new("UIListLayout")
			tl.FillDirection = Enum.FillDirection.Horizontal
			tl.Padding = UDim.new(0.012, 0)
			tl.Parent = tierBar

			createGlassButton(tierBar, {
				Text = "← MODES",
				Size = UDim2.fromScale(0.14, 0.88),
				Color = Color3.fromRGB(36, 44, 72),
				BorderColor = THEME.Cyan,
				TextColor = THEME.CyanGlow,
				TextSize = 11,
				ZIndex = 41,
				OnClick = function()
					State.ModesSubView = "Overview"
					renderModal()
				end,
			})

			createText(tierBar, {
				Text = "RAID WAVE:",
				Size = UDim2.fromScale(0.14, 1),
				Color = THEME.GoldBright,
				Font = FONTS.Heading,
				TextSize = 12,
				Scaled = true,
				ZIndex = 41,
			})

			for _, tierW in ipairs(BossConfig.WaveTiers or { 1, 5, 10, 15, 20 }) do
				local active = (State.SelectedRaidWave == tierW)
				createGlassButton(tierBar, {
					Text = "W." .. tostring(tierW),
					Size = UDim2.fromScale(0.105, 0.88),
					Color = active and Color3.fromRGB(58, 30, 68) or THEME.Glass,
					BorderColor = active and THEME.GoldBright or THEME.Border,
					TextColor = active and THEME.GoldBright or THEME.TextMuted,
					TextSize = 12,
					ZIndex = 41,
					OnClick = function()
						State.SelectedRaidWave = tierW
						renderModal()
					end,
				})
			end

			local raidScroll = createModalScroll(HUD.ModalBody, UDim2.fromScale(1, 0.86), UDim2.fromScale(0, 0.125))
			local rl = Instance.new("UIListLayout")
			rl.Padding = UDim.new(0, 8)
			rl.Parent = raidScroll

			for _, elem in ipairs(BossConfig.ElementOrder or { "Fire", "Water", "Wind", "Light", "Dark" }) do
				local boss = BossConfig.Bosses[elem]
				local bEn = BOSS_EN[elem]
				if boss and bEn then
					local scaled = BossConfig.GetScaledStats(elem, State.SelectedRaidWave)
					local loot = BossConfig.GetWaveLoot(elem, State.SelectedRaidWave)
					local eInfo = HeroConfig.ElementInfo[elem] or HeroConfig.ElementInfo.Fire

					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -10, 0, 74)
					row.BackgroundColor3 = THEME.Glass
					row.BackgroundTransparency = 0.16
					row.BorderSizePixel = 0
					row.ZIndex = 41
					row.Parent = raidScroll
					addCorner(row, 10)
					addPixelStroke(row, eInfo.Color, 1.3, 0.35)

					local bossThumb = Instance.new("ImageLabel")
					bossThumb.Size = UDim2.fromOffset(56, 56)
					bossThumb.Position = UDim2.fromOffset(9, 9)
					bossThumb.BackgroundTransparency = 1
					bossThumb.ZIndex = 42
					local rawBossSheet = BossConfig.BossSheets and BossConfig.BossSheets[elem]
					if isNumericAssetId(rawBossSheet) and BossConfig.ApplyBossFrame then
						BossConfig.ApplyBossFrame(bossThumb, elem, 0, "left")
					else
						applyAtlasRect(bossThumb, "Elem" .. elem, false)
					end
					bossThumb.Parent = row

					createText(row, {
						Text = string.format("%s · %s (Wave %d)", bEn.Name, bEn.Raid, State.SelectedRaidWave),
						Size = UDim2.new(0.64, -74, 0, 24),
						Position = UDim2.fromOffset(74, 9),
						Color = eInfo.Color,
						Font = FONTS.Heading,
						TextSize = 13,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})
					createText(row, {
						Text = string.format("HP %s · Loot: +%d %s · +%d Gems", formatNumber(scaled.MaxHP or scaled.HP or 0), loot.Stones or 0, (ELEMENT_EN[elem] and ELEMENT_EN[elem].Stone) or "Stones", loot.Gems or 0),
						Size = UDim2.new(0.64, -74, 0, 22),
						Position = UDim2.fromOffset(74, 38),
						Color = THEME.TextMuted,
						Font = FONTS.Body,
						TextSize = 11,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 42,
					})
					createGlassButton(row, {
						Text = "Challenge",
						Size = UDim2.new(0.20, 0, 0, 38),
						Position = UDim2.new(0.78, 0, 0.5, -19),
						Color = Color3.fromRGB(30, 58, 78),
						BorderColor = eInfo.Color,
						TextSize = 12,
						ZIndex = 42,
						OnClick = function()
							State.CurrentModeLabel = bEn.Raid
							BattleCommand:FireServer({ Command = "StartElementalRaid", Element = elem, Wave = State.SelectedRaidWave })
							closeModal()
						end,
					})
				end
			end
			return
		end

		HUD.ModalHeader.Text = "STAGE & DUNGEON MODES"
		applyEpicSerifStyle(HUD.ModalHeader, "Cyan")

		local highestWave = profile.HighestWave or State.CurrentWaveNum or 1
		local archCards = {
			{
				ModeId = "Campaign",
				Title = "EXPEDITION\n& CAMPAIGN",
				RectKey = "CardExpedition",
				Accent = THEME.GoldBright,
				Prog = string.format("Highest Wave: W.%d\nActive: %s (W.%d)", highestWave, State.CurrentModeLabel, State.CurrentWaveNum or 1),
				Rewards = "REWARDS: Coins, Commander EXP, Gems & AFK Scaling",
				PrimaryText = "ENTER EXPEDITION",
				SecondaryText = "ENDLESS WAVE",
				OnPrimary = function()
					State.CurrentModeLabel = "Expedition"
					BattleCommand:FireServer({ Command = "SwitchMode", Mode = "Campaign" })
					closeModal()
					showToast("Entered Expedition Campaign")
				end,
				OnSecondary = function()
					State.CurrentModeLabel = "Endless"
					BattleCommand:FireServer({ Command = "SwitchMode", Mode = "Endless" })
					closeModal()
					showToast("Entered Endless Wave")
				end,
			},
			{
				ModeId = "Dungeon",
				Title = "DUNGEONS &\nELEMENTAL TRIALS",
				RectKey = "CardElementalTrial",
				Accent = THEME.CyanGlow,
				Prog = string.format("Gear Drops: ENABLED\nSelected Raid Wave: W.%d", State.SelectedRaidWave or 1),
				Rewards = "REWARDS: Offense/Tank/Relic Gear, Elemental Stones & Trait Tokens",
				PrimaryText = "GEAR DUNGEON",
				SecondaryText = "ELEMENTAL TRIAL",
				ExtraText = "BOSS RAIDS ▸",
				OnPrimary = function()
					State.CurrentModeLabel = "Gear Dungeon"
					BattleCommand:FireServer({ Command = "SwitchMode", Mode = "Dungeon" })
					closeModal()
					showToast("Entered Gear Dungeon")
				end,
				OnSecondary = function()
					State.CurrentModeLabel = "Elemental Trial"
					BattleCommand:FireServer({ Command = "SwitchMode", Mode = "ElementalTrial" })
					closeModal()
					showToast("Entered Elemental Trial")
				end,
				OnExtra = function()
					State.ModesSubView = "BossRaids"
					renderModal()
				end,
			},
			{
				ModeId = "VoidTower",
				Title = "VOID\nTOWER",
				RectKey = "CardVoidTower",
				Accent = Color3.fromRGB(216, 180, 254),
				Prog = "Difficulty: +38% Scale\nBoss & Relic Ascent",
				Rewards = "REWARDS: High-Rarity SSR/UR Gear Drops · +25 Bonus Gems · +160% Coins",
				PrimaryText = "ENTER VOID TOWER",
				OnPrimary = function()
					State.CurrentModeLabel = "Void Tower"
					BattleCommand:FireServer({ Command = "SwitchMode", Mode = "VoidTower" })
					closeModal()
					showToast("Entered Void Tower")
				end,
			},
		}

		for i, mc in ipairs(archCards) do
			local arch = Instance.new("Frame")
			arch.Size = UDim2.fromScale(0.32, 0.96)
			arch.Position = UDim2.fromScale((i - 1) * 0.34, 0.02)
			arch.BackgroundColor3 = THEME.Glass
			arch.BackgroundTransparency = 0.14
			arch.BorderSizePixel = 0
			arch.ClipsDescendants = true
			arch.ZIndex = 41
			arch.Parent = HUD.ModalBody
			addCorner(arch, 24)
			addPixelStroke(arch, mc.Accent, 1.6, 0.28)

			-- Arched Top Art Crest
			local crestFrame = Instance.new("Frame")
			crestFrame.Size = UDim2.fromScale(0.92, 0.34)
			crestFrame.Position = UDim2.fromScale(0.04, 0.025)
			crestFrame.BackgroundColor3 = Color3.fromRGB(8, 12, 24)
			crestFrame.BackgroundTransparency = 0.25
			crestFrame.BorderSizePixel = 0
			crestFrame.ZIndex = 42
			crestFrame.Parent = arch
			addCorner(crestFrame, 20)

			local art = Instance.new("ImageLabel")
			art.AnchorPoint = Vector2.new(0.5, 0.5)
			art.Position = UDim2.fromScale(0.5, 0.5)
			art.Size = UDim2.fromScale(0.86, 0.88)
			art.ZIndex = 43
			applyAtlasRect(art, mc.RectKey, false)
			art.Parent = crestFrame

			local titleLbl = createText(arch, {
				Text = mc.Title,
				Size = UDim2.fromScale(0.90, 0.13),
				Position = UDim2.fromScale(0.05, 0.375),
				Color = mc.Accent,
				Font = FONTS.EpicSerif,
				TextSize = 18,
				Wrap = true,
				Scaled = true,
				ZIndex = 42,
			})
			applyEpicSerifStyle(titleLbl, i == 2 and "Cyan" or "Gold")

			local progBox = Instance.new("Frame")
			progBox.Size = UDim2.fromScale(0.90, 0.14)
			progBox.Position = UDim2.fromScale(0.05, 0.515)
			progBox.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
			progBox.BackgroundTransparency = 0.22
			progBox.BorderSizePixel = 0
			progBox.ZIndex = 42
			progBox.Parent = arch
			addCorner(progBox, 8)
			addPixelStroke(progBox, mc.Accent, 1, 0.5)

			createText(progBox, {
				Text = mc.Prog,
				Size = UDim2.fromScale(0.92, 0.84),
				Position = UDim2.fromScale(0.04, 0.08),
				Color = THEME.TextMain,
				Font = FONTS.Body,
				TextSize = 11,
				Wrap = true,
				Scaled = true,
				ZIndex = 43,
			})

			createText(arch, {
				Text = mc.Rewards,
				Size = UDim2.fromScale(0.90, 0.125),
				Position = UDim2.fromScale(0.05, 0.665),
				Color = THEME.GoldBright,
				Font = FONTS.Body,
				TextSize = 10,
				Wrap = true,
				Scaled = true,
				ZIndex = 42,
			})

			if mc.ExtraText then
				createGlassButton(arch, {
					Text = mc.PrimaryText,
					Size = UDim2.fromScale(0.44, 0.085),
					Position = UDim2.fromScale(0.05, 0.805),
					Color = Color3.fromRGB(26, 56, 76),
					BorderColor = THEME.CyanGlow,
					TextSize = 10,
					ZIndex = 43,
					OnClick = mc.OnPrimary,
				})
				createGlassButton(arch, {
					Text = mc.SecondaryText :: string,
					Size = UDim2.fromScale(0.44, 0.085),
					Position = UDim2.fromScale(0.51, 0.805),
					Color = Color3.fromRGB(48, 34, 78),
					BorderColor = THEME.GoldBright,
					TextSize = 10,
					ZIndex = 43,
					OnClick = mc.OnSecondary,
				})
				createGlassButton(arch, {
					Text = mc.ExtraText,
					Size = UDim2.fromScale(0.90, 0.075),
					Position = UDim2.fromScale(0.05, 0.905),
					Color = Color3.fromRGB(64, 24, 38),
					BorderColor = THEME.Danger,
					TextColor = THEME.GoldBright,
					TextSize = 11,
					ZIndex = 43,
					OnClick = mc.OnExtra,
				})
			elseif mc.SecondaryText then
				createGlassButton(arch, {
					Text = mc.PrimaryText,
					Size = UDim2.fromScale(0.90, 0.088),
					Position = UDim2.fromScale(0.05, 0.80),
					Color = Color3.fromRGB(28, 60, 48),
					BorderColor = THEME.HP,
					TextColor = THEME.GoldBright,
					TextSize = 12,
					ZIndex = 43,
					OnClick = mc.OnPrimary,
				})
				createGlassButton(arch, {
					Text = mc.SecondaryText,
					Size = UDim2.fromScale(0.90, 0.078),
					Position = UDim2.fromScale(0.05, 0.90),
					Color = THEME.Surface2,
					BorderColor = THEME.Gold,
					TextSize = 11,
					ZIndex = 43,
					OnClick = mc.OnSecondary,
				})
			else
				createGlassButton(arch, {
					Text = mc.PrimaryText,
					Size = UDim2.fromScale(0.90, 0.115),
					Position = UDim2.fromScale(0.05, 0.84),
					Color = Color3.fromRGB(54, 30, 86),
					BorderColor = Color3.fromRGB(216, 180, 254),
					TextColor = THEME.GoldBright,
					TextSize = 13,
					ZIndex = 43,
					OnClick = mc.OnPrimary,
				})
			end
		end
	end

	local function renderSettingsModal()
		HUD.ModalHeader.Text = "SYSTEM SETTINGS"
		applyEpicSerifStyle(HUD.ModalHeader, "Cyan")

		local listHolder = Instance.new("Frame")
		listHolder.Size = UDim2.fromScale(0.86, 0.92)
		listHolder.Position = UDim2.fromScale(0.07, 0.04)
		listHolder.BackgroundTransparency = 1
		listHolder.ZIndex = 40
		listHolder.Parent = HUD.ModalBody
		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0.035, 0)
		l.Parent = listHolder

		local function createSettingRow(title: string, desc: string, stateText: string, active: boolean, onClick: () -> ())
			local row = Instance.new("Frame")
			row.Size = UDim2.fromScale(1, 0.21)
			row.BackgroundColor3 = THEME.Glass
			row.BackgroundTransparency = 0.16
			row.BorderSizePixel = 0
			row.ZIndex = 41
			row.Parent = listHolder
			addCorner(row, 12)
			addPixelStroke(row, active and THEME.Cyan or THEME.Border, 1.3, 0.35)

			createText(row, {
				Text = title,
				Size = UDim2.fromScale(0.64, 0.44),
				Position = UDim2.fromScale(0.035, 0.12),
				Color = THEME.TextMain,
				Font = FONTS.Heading,
				TextSize = 15,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
			createText(row, {
				Text = desc,
				Size = UDim2.fromScale(0.64, 0.34),
				Position = UDim2.fromScale(0.035, 0.54),
				Color = THEME.TextMuted,
				Font = FONTS.Body,
				TextSize = 12,
				AlignX = Enum.TextXAlignment.Left,
				Scaled = true,
				ZIndex = 42,
			})
			createGlassButton(row, {
				Text = stateText,
				Size = UDim2.fromScale(0.24, 0.60),
				Position = UDim2.fromScale(0.73, 0.20),
				Color = active and Color3.fromRGB(24, 62, 54) or Color3.fromRGB(48, 24, 34),
				BorderColor = active and THEME.HP or THEME.Danger,
				TextSize = 13,
				ZIndex = 42,
				OnClick = onClick,
			})
		end

		createSettingRow(
			"Game Audio (BGM & Combat SFX)",
			"Toggle background music and battle sound effects.",
			State.IsMutedState and "MUTED" or "AUDIO: ON",
			not State.IsMutedState,
			function()
				local sm = _G.AnimePixelSound
				if sm and sm.ToggleMute then
					State.IsMutedState = sm:ToggleMute()
				else
					State.IsMutedState = not State.IsMutedState
				end
				renderModal()
			end
		)

		local salvageOn = State.CurrentProfile ~= nil and ((if State.CurrentProfile.AutoSalvageCommonDupes ~= nil then State.CurrentProfile.AutoSalvageCommonDupes else (State.CurrentProfile.Settings and State.CurrentProfile.Settings.AutoSalvageRSR)) == true)
		createSettingRow(
			"Auto-Salvage R / SR Duplicates",
			"Automatically convert duplicate R & SR summons into Star Fragments.",
			salvageOn and "ENABLED" or "DISABLED",
			salvageOn,
			function()
				local res = ManageHeroOrGearFn:InvokeServer("ToggleAutoSalvage")
				if res and res.Message then showToast(res.Message) end
			end
		)

		createSettingRow(
			"Combat Speed Shortcut",
			"Cycle live battlefield simulation speed (1x / 2x / 3x).",
			"SPEED: " .. tostring(State.CurrentSpeedState) .. "x",
			State.CurrentSpeedState >= 2,
			function()
				BattleCommand:FireServer({ Command = "CycleSpeed" })
			end
		)

		createSettingRow(
			"Auto-Battle Ultimate Casting",
			"Automatically trigger hero skills and ultimates at 100% Energy.",
			State.IsAutoState and "AUTO: ON" or "AUTO: OFF",
			State.IsAutoState,
			function()
				BattleCommand:FireServer({ Command = "ToggleAuto" })
			end
		)
	end

	renderModal = function()
		clearModalBody()
		if State.ActiveModal == "None" or not State.CurrentProfile then
			HUD.OverlayModal.Visible = false
			return
		end
		local wasHidden = not HUD.OverlayModal.Visible
		HUD.OverlayModal.Visible = true
		if wasHidden then playModalPopIn(HUD.ModalCard) end

		if State.ActiveModal == "TeamFormation" then
			renderTeamFormationModal()
		elseif State.ActiveModal == "GearArmory" then
			renderGearArmoryModal()
		elseif State.ActiveModal == "Heroes" then
			renderHeroesModal()
		elseif State.ActiveModal == "Bag" then
			renderBagModal()
		elseif State.ActiveModal == "Summon" then
			renderSummonModal()
		elseif State.ActiveModal == "Modes" then
			renderModesModal()
		elseif State.ActiveModal == "Settings" then
			renderSettingsModal()
		end
	end

end

-- ==================== UNIT DETAILS RENDERING & CONTROLS ====================
do
	local renderUnitDetails: () -> ()

	local function openUnitDetails(heroId: string?)
		if not State.CurrentProfile then return end
		if State.ActiveModal ~= "None" then closeModal() end
		setDrawerOpen(false)
		if heroId and State.CurrentProfile.OwnedHeroes and State.CurrentProfile.OwnedHeroes[heroId] then
			State.SelectedUnitHeroId = heroId
		elseif not State.SelectedUnitHeroId or not (State.CurrentProfile.OwnedHeroes and State.CurrentProfile.OwnedHeroes[State.SelectedUnitHeroId]) then
			State.SelectedUnitHeroId = (State.CurrentProfile.EquippedSquad and State.CurrentProfile.EquippedSquad[1])
			if not State.SelectedUnitHeroId and State.CurrentProfile.OwnedHeroes then
				for hid in pairs(State.CurrentProfile.OwnedHeroes) do
					State.SelectedUnitHeroId = hid
					break
				end
			end
		end
		State.UnitGearPickerSlot = nil
		State.UnitGearEnhanceOpen = false
		State.IsUnitDetailsOpen = true
		HUD.ToastFrame.Visible = false
		UnitUI.Screen.Visible = true
		renderUnitDetails()
	end

	local function closeUnitDetails()
		State.IsUnitDetailsOpen = false
		State.UnitGearPickerSlot = nil
		State.UnitGearEnhanceOpen = false
		UnitUI.SubModalOverlay.Visible = false
		UnitUI.Screen.Visible = false
	end

	local function formatStarsDisplay(stars: number): string
		local filled = math.clamp(math.floor(stars or 1), 0, HeroConfig.MaxStars or 6)
		local maxS = HeroConfig.MaxStars or 6
		local out = {}
		for i = 1, maxS do
			table.insert(out, i <= filled and "★" or "☆")
		end
		return table.concat(out, " ")
	end

	local function formatCompactGearMainStat(gear: GearConfig.GearInstance): string
		local s = GearConfig.GetGearStats(gear)
		if (s.AtkPct or 0) > 0 or (s.ATK or 0) > 0 then
			return string.format("ATK +%d · CRIT +%.0f%%", s.ATK or 0, (s.CritRateAdd or 0) * 100)
		elseif (s.HpPct or 0) > 0 or (s.HP or 0) > 0 then
			return string.format("HP +%d · DR +%.0f%%", s.HP or 0, (s.DmgReduction or 0) * 100)
		elseif (s.EnergyGainPct or 0) > 0 or (s.SkillDmgPct or 0) > 0 then
			return string.format("EN +%.0f%% · SKILL +%.0f%%", (s.EnergyGainPct or 0) * 100, (s.SkillDmgPct or 0) * 100)
		end
		return formatGearStatsSummary(gear)
	end

	local function renderUnitSubModal()
		for _, c in ipairs(UnitUI.SubModalBody:GetChildren()) do c:Destroy() end
		local heroId = State.SelectedUnitHeroId
		if not State.CurrentProfile or not heroId or (not State.UnitGearPickerSlot and not State.UnitGearEnhanceOpen) then
			UnitUI.SubModalOverlay.Visible = false
			return
		end

		UnitUI.SubModalOverlay.Visible = true
		playModalPopIn(UnitUI.SubModalCard)

		local setStatus = GearConfig.GetHeroSetStatus(heroId, State.CurrentProfile.GearInventory or {}) or { SlotMap = {} }

		if State.UnitGearEnhanceOpen then
			UnitUI.SubModalTitle.Text = "UPGRADE EQUIPPED GEAR"
			applyEpicSerifStyle(UnitUI.SubModalTitle, "Gold")

			local scroll = createModalScroll(UnitUI.SubModalBody, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
			scroll.ZIndex = 54
			local list = Instance.new("UIListLayout")
			list.Padding = UDim.new(0, 10)
			list.Parent = scroll

			local anyEquipped = false
			for _, slotKey in ipairs(GearConfig.Slots or { "Weapon", "Armor", "Relic" }) do
				local eq = setStatus.SlotMap and setStatus.SlotMap[slotKey]
				local tpl = eq and GearConfig.GetTemplate(eq.TemplateId)
				if eq and tpl then
					anyEquipped = true
					local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity]
					local rCol = (rInfo and rInfo.Color) or THEME.Gold
					local lv = eq.Level or 0
					local needsLB = (lv >= GearConfig.LimitBreakLevel and not eq.LimitBroken)

					local row = Instance.new("Frame")
					row.Size = UDim2.new(1, -8, 0, 86)
					row.BackgroundColor3 = THEME.Glass
					row.BackgroundTransparency = 0.14
					row.BorderSizePixel = 0
					row.ZIndex = 55
					row.Parent = scroll
					addCorner(row, 10)
					addPixelStroke(row, rCol, 1.4, 0.25)

					createGearIconBox(row, UDim2.fromOffset(56, 56), UDim2.fromOffset(10, 15), rCol, tpl.IconOffset, tpl.IconSize, 56, tpl.Rarity, tpl)

					createText(row, {
						Text = string.format("[%s] %s +%d", string.upper(slotKey), getGearNameEn(eq.TemplateId, tpl.NameThai), lv),
						Size = UDim2.new(0.66, -78, 0, 26),
						Position = UDim2.fromOffset(76, 8),
						Color = rCol,
						Font = FONTS.Heading,
						TextSize = 13,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 56,
					})
					createText(row, {
						Text = formatGearStatsSummary(eq),
						Size = UDim2.new(0.66, -78, 0, 22),
						Position = UDim2.fromOffset(76, 35),
						Color = THEME.TextMain,
						Font = FONTS.Body,
						TextSize = 11,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 56,
					})

					local infoText = "MAX LEVEL"
					local btnText = "MAX"
					if lv < GearConfig.MaxGearLevel then
						if needsLB then
							local reqDups = GearConfig.GetLimitBreakReq(tpl.Rarity)
							local ownedDups = GearConfig.CountDuplicates(eq, State.CurrentProfile.GearInventory or {})
							infoText = string.format("Limit Break Req: %d / %d Duplicates", ownedDups, reqDups)
							btnText = "LIMIT BREAK"
						else
							local costGems = GearConfig.GetEnhanceCostGems(eq)
							local rate = GearConfig.GetEnhanceSuccessRate(eq)
							infoText = string.format("Success Rate: %d%% · Cost: %d Gems", rate, costGems)
							btnText = "ENHANCE"
						end
					end

					createText(row, {
						Text = infoText,
						Size = UDim2.new(0.66, -78, 0, 18),
						Position = UDim2.fromOffset(76, 60),
						Color = THEME.CyanGlow,
						Font = FONTS.Body,
						TextSize = 10,
						AlignX = Enum.TextXAlignment.Left,
						Scaled = true,
						ZIndex = 56,
					})

					createGlassButton(row, {
						Text = btnText,
						Size = UDim2.new(0.26, 0, 0, 42),
						Position = UDim2.new(0.71, 0, 0.5, -21),
						Color = (lv < GearConfig.MaxGearLevel) and Color3.fromRGB(28, 62, 48) or THEME.Glass,
						BorderColor = (lv < GearConfig.MaxGearLevel) and THEME.GoldBright or THEME.Border,
						TextColor = THEME.GoldBright,
						TextSize = 12,
						ZIndex = 56,
						OnClick = function()
							if lv < GearConfig.MaxGearLevel and needsLB then
								local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = eq.Uid })
								if res and res.Message then showToast(res.Message) end
							elseif lv < GearConfig.MaxGearLevel then
								local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = eq.Uid })
								if res and res.Message then showToast(res.Message) end
							end
						end,
					})
				end
			end

			if not anyEquipped then
				createText(UnitUI.SubModalBody, {
					Text = "No gear equipped on this hero yet.\nClick any slot or AUTO EQUIP first.",
					Color = THEME.TextMuted,
					Font = FONTS.Heading,
					TextSize = 14,
					Wrap = true,
					Scaled = true,
					ZIndex = 55,
				})
			end
			return
		end

		local slotName = State.UnitGearPickerSlot :: string
		UnitUI.SubModalTitle.Text = "EQUIP " .. string.upper(slotName)
		applyEpicSerifStyle(UnitUI.SubModalTitle, "Gold")

		local scroll = createModalScroll(UnitUI.SubModalBody, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
		scroll.ZIndex = 54
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 8)
		list.Parent = scroll

		local currentEq = setStatus.SlotMap and setStatus.SlotMap[slotName]
		if currentEq then
			local curTpl = GearConfig.GetTemplate(currentEq.TemplateId)
			if curTpl then
				local rInfo = (GearConfig.RarityInfo or {})[curTpl.Rarity]
				local rCol = (rInfo and rInfo.Color) or THEME.Gold
				local lv = currentEq.Level or 0
				local needsLB = (lv >= GearConfig.LimitBreakLevel and not currentEq.LimitBroken)

				local curCard = Instance.new("Frame")
				curCard.Size = UDim2.new(1, -8, 0, 74)
				curCard.BackgroundColor3 = Color3.fromRGB(22, 34, 58)
				curCard.BackgroundTransparency = 0.12
				curCard.BorderSizePixel = 0
				curCard.ZIndex = 55
				curCard.Parent = scroll
				addCorner(curCard, 10)
				addPixelStroke(curCard, THEME.GoldBright, 1.8, 0.15)

				createGearIconBox(curCard, UDim2.fromOffset(52, 52), UDim2.fromOffset(10, 11), rCol, curTpl.IconOffset, curTpl.IconSize, 56, curTpl.Rarity, curTpl)

				createText(curCard, {
					Text = string.format("EQUIPPED: %s +%d", getGearNameEn(currentEq.TemplateId, curTpl.NameThai), lv),
					Size = UDim2.new(0.56, -70, 0, 24),
					Position = UDim2.fromOffset(70, 10),
					Color = THEME.GoldBright,
					Font = FONTS.Heading,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 56,
				})
				createText(curCard, {
					Text = formatGearStatsSummary(currentEq),
					Size = UDim2.new(0.56, -70, 0, 22),
					Position = UDim2.fromOffset(70, 38),
					Color = THEME.TextMain,
					Font = FONTS.Body,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 56,
				})

				createGlassButton(curCard, {
					Text = (lv >= GearConfig.MaxGearLevel) and "MAX" or (needsLB and "LIMIT BREAK" or "ENHANCE"),
					Size = UDim2.new(0.20, 0, 0, 36),
					Position = UDim2.new(0.57, 0, 0.5, -18),
					Color = Color3.fromRGB(28, 60, 48),
					BorderColor = THEME.HP,
					TextSize = 10,
					ZIndex = 56,
					OnClick = function()
						if lv < GearConfig.MaxGearLevel and needsLB then
							local res = ManageHeroOrGearFn:InvokeServer("LimitBreakGear", { GearUid = currentEq.Uid })
							if res and res.Message then showToast(res.Message) end
						elseif lv < GearConfig.MaxGearLevel then
							local res = ManageHeroOrGearFn:InvokeServer("EnhanceGear", { GearUid = currentEq.Uid })
							if res and res.Message then showToast(res.Message) end
						end
					end,
				})

				createGlassButton(curCard, {
					Text = "UNEQUIP",
					Size = UDim2.new(0.18, 0, 0, 36),
					Position = UDim2.new(0.79, 0, 0.5, -18),
					Color = Color3.fromRGB(68, 22, 34),
					BorderColor = THEME.Danger,
					TextSize = 10,
					ZIndex = 56,
					OnClick = function()
						local res = ManageHeroOrGearFn:InvokeServer("UnequipGear", { GearUid = currentEq.Uid })
						if res and res.Message then showToast(res.Message) end
						State.UnitGearPickerSlot = nil
						renderUnitSubModal()
					end,
				})
			end
		end

		local matchCount = 0
		for _, gear in ipairs(State.CurrentProfile.GearInventory or {}) do
			local tpl = GearConfig.GetTemplate(gear.TemplateId)
			if tpl and tpl.Slot == slotName and gear.EquippedHeroId ~= heroId then
				matchCount += 1
				local rInfo = (GearConfig.RarityInfo or {})[tpl.Rarity]
				local rCol = (rInfo and rInfo.Color) or THEME.Gold
				local eqOwner = gear.EquippedHeroId and HeroConfig.GetHero(gear.EquippedHeroId)
				local ownerStr = eqOwner and (" · On " .. getHeroNameEn(eqOwner.Id, eqOwner.NameThai)) or ""

				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, -8, 0, 62)
				row.BackgroundColor3 = THEME.Glass
				row.BackgroundTransparency = 0.16
				row.BorderSizePixel = 0
				row.ZIndex = 55
				row.Parent = scroll
				addCorner(row, 8)
				addPixelStroke(row, rCol, 1.2, 0.35)

				createGearIconBox(row, UDim2.fromOffset(44, 44), UDim2.fromOffset(9, 9), rCol, tpl.IconOffset, tpl.IconSize, 56, tpl.Rarity, tpl)
				createText(row, {
					Text = string.format("[%s] %s +%d%s", tpl.Rarity, getGearNameEn(gear.TemplateId, tpl.NameThai), gear.Level or 0, ownerStr),
					Size = UDim2.new(0.68, -62, 0, 24),
					Position = UDim2.fromOffset(62, 7),
					Color = rCol,
					Font = FONTS.Heading,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 56,
				})
				createText(row, {
					Text = formatGearStatsSummary(gear),
					Size = UDim2.new(0.68, -62, 0, 20),
					Position = UDim2.fromOffset(62, 33),
					Color = THEME.TextMuted,
					Font = FONTS.Body,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 56,
				})
				createGlassButton(row, {
					Text = gear.EquippedHeroId and "SWAP" or "EQUIP",
					Size = UDim2.new(0.22, 0, 0, 36),
					Position = UDim2.new(0.75, 0, 0.5, -18),
					Color = Color3.fromRGB(26, 52, 82),
					BorderColor = THEME.CyanGlow,
					TextSize = 11,
					ZIndex = 56,
					OnClick = function()
						local res = ManageHeroOrGearFn:InvokeServer("EquipGear", { GearUid = gear.Uid, HeroId = heroId })
						if res and res.Message then showToast(res.Message) end
						State.UnitGearPickerSlot = nil
						renderUnitSubModal()
					end,
				})
			end
		end

		if matchCount == 0 and not currentEq then
			createText(UnitUI.SubModalBody, {
				Text = "No " .. slotName .. " gear available in inventory.",
				Color = THEME.TextMuted,
				Font = FONTS.Heading,
				TextSize = 14,
				Scaled = true,
				ZIndex = 55,
			})
		end
	end

	renderUnitDetails = function()
		if not State.CurrentProfile or not UnitUI.Screen.Visible then return end

		UnitUI.GemsLabel.Text = formatNumber(State.CurrentProfile.Gems or 0)
		UnitUI.GoldLabel.Text = formatNumber(State.CurrentProfile.Gold or 0)
		UnitUI.TicketsLabel.Text = formatNumber(State.CurrentProfile.SummonTickets or 0)

		local equippedSlotByHero: { [string]: number } = {}
		for sIdx, hid in ipairs(State.CurrentProfile.EquippedSquad or {}) do
			equippedSlotByHero[hid] = sIdx
		end

		local allHeroIds: { string } = {}
		for hid in pairs(State.CurrentProfile.OwnedHeroes or {}) do
			table.insert(allHeroIds, hid)
		end

		if not State.SelectedUnitHeroId or not (State.CurrentProfile.OwnedHeroes and State.CurrentProfile.OwnedHeroes[State.SelectedUnitHeroId]) then
			State.SelectedUnitHeroId = (State.CurrentProfile.EquippedSquad and State.CurrentProfile.EquippedSquad[1]) or allHeroIds[1]
		end

		local selId = State.SelectedUnitHeroId
		local owned = selId and State.CurrentProfile.OwnedHeroes[selId]
		local def = selId and HeroConfig.GetHero(selId)

		if selId and owned and def then
			local stats = TeamOptimizer.CalculateHeroStats(owned, State.CurrentProfile.GearInventory or {})
			local rInfo = HeroConfig.RarityInfo[def.Rarity]
			local rCol = (rInfo and rInfo.Color) or THEME.Gold
			local roleKey = resolveHeroRoleKey(def)
			local roleMeta = HERO_ROLE_META[roleKey] or HERO_ROLE_META.Striker
			local cap = owned.LevelCap or 20
			local lv = owned.Level or 1
			local stars = owned.Stars or 1
			local isEq = equippedSlotByHero[selId] ~= nil

			-- Zone 2B: Center Hero Showcase
			local titleEn = HERO_TITLE_EN[selId] or def.TitleThai or def.Rarity
			UnitUI.RarityTitle.Text = string.format("[%s] %s", tostring(def.Rarity), string.upper(titleEn))
			UnitUI.RarityTitle.TextColor3 = rCol
			UnitUI.HeroName.Text = string.upper(getHeroNameEn(selId, def.NameThai))
			applyEpicSerifStyle(UnitUI.HeroName, def.Rarity == "UR" and "Gold" or "Cyan")

			applyAtlasRect(UnitUI.ElemIcon, "Elem" .. def.Element, false)
			applyAtlasRect(UnitUI.RoleIcon, roleMeta.RectKey, false)
			UnitUI.LevelText.Text = string.format("LV. %d / %d", lv, cap)
			UnitUI.StarsLabel.Text = formatStarsDisplay(stars)

			applyHeroPortrait(UnitUI.HeroSprite, selId)

			if isEq then
				UnitUI.StatusBadge.Text = "EQUIPPED · SLOT " .. tostring(equippedSlotByHero[selId])
				UnitUI.StatusBadge.TextColor3 = THEME.HP
				UnitUI.StatusStroke.Color = THEME.HP
				UnitUI.ApplyKitSprite(UnitUI.DeployToggleBtn, "DangerBtn", true)
				UnitUI.DeployToggleLbl.Text = "REMOVE"
				UnitUI.DeployToggleLbl.TextColor3 = THEME.TextMain
			else
				UnitUI.StatusBadge.Text = "BENCHED"
				UnitUI.StatusBadge.TextColor3 = THEME.TextMuted
				UnitUI.StatusStroke.Color = THEME.Border
				UnitUI.ApplyKitSprite(UnitUI.DeployToggleBtn, "PrimaryBtn", true)
				UnitUI.DeployToggleLbl.Text = "DEPLOY"
				UnitUI.DeployToggleLbl.TextColor3 = THEME.GoldBright
			end

			-- Zone 2A: Left Gear Panel
			local setStatus = GearConfig.GetHeroSetStatus(selId, State.CurrentProfile.GearInventory or {}) or { SlotMap = {}, ActiveSet = nil, SetCounts = {} }
			local activeSetInfo = setStatus.ActiveSetId and GEAR_SET_EN[setStatus.ActiveSetId]
			if activeSetInfo then
				UnitUI.GearSetLabel.Text = "SET BONUS: " .. activeSetInfo.Name .. " (3/3)"
				UnitUI.GearSetLabel.TextColor3 = THEME.GoldBright
			else
				UnitUI.GearSetLabel.Text = "NO ACTIVE 3-PC SET"
				UnitUI.GearSetLabel.TextColor3 = THEME.TextMuted
			end

			for _, slotMeta in ipairs(UnitUI.GearSlotLayout) do
				local card = UnitUI.GearSlotCards[slotMeta.Key]
				local eq = setStatus.SlotMap and setStatus.SlotMap[slotMeta.Key]
				local tpl = eq and GearConfig.GetTemplate(eq.TemplateId)
				if card and eq and tpl then
					local gInfo = (GearConfig.RarityInfo or {})[tpl.Rarity]
					local gCol = (gInfo and gInfo.Color) or THEME.Gold
					applyRarityFrameSprite(card.Button, tpl.Rarity)
					card.EmptyPlus.Visible = false
					card.Icon.Visible = true
					applyGearItemSprite(card.Icon, tpl)
					card.LevelLabel.Text = "+" .. tostring(eq.Level or 0)
					card.NameLabel.Text = getGearNameEn(eq.TemplateId, tpl.NameThai)
					card.NameLabel.TextColor3 = gCol
					card.StatLabel.Text = formatCompactGearMainStat(eq)
					card.StatLabel.TextColor3 = THEME.CyanGlow
				elseif card then
					UnitUI.ApplyKitSprite(card.Button, "SquareSlot", true)
					card.EmptyPlus.Visible = true
					card.Icon.Visible = false
					card.LevelLabel.Text = ""
					card.NameLabel.Text = "Empty"
					card.NameLabel.TextColor3 = THEME.TextMuted
					card.StatLabel.Text = "Tap to Equip"
					card.StatLabel.TextColor3 = THEME.TextMuted
				end
			end

			-- Zone 2C: Right Status Panel
			local hpVal = stats.HP or 0
			UnitUI.HpVal.Text = formatNumber(hpVal)
			UnitUI.HpFill.Size = UDim2.fromScale(math.clamp(hpVal / 14000, 0.14, 1), 1)
			UnitUI.AtkVal.Text = formatNumber(stats.ATK or 0)
			UnitUI.CritRateVal.Text = string.format("%.1f%%", (stats.CritRate or 0) * 100)
			UnitUI.CritDmgVal.Text = string.format("%.0f%%", (stats.CritDamage or 1.5) * 100)

			local uniqueP = def.UniquePassive
			if uniqueP then
				UnitUI.UniqueTitle.Text = "PASSIVE · " .. string.upper(uniqueP.Name)
				UnitUI.UniqueDesc.Text = uniqueP.Description
			else
				UnitUI.UniqueTitle.Text = "PASSIVE · NONE"
				UnitUI.UniqueDesc.Text = "No unique passive assigned."
			end

			local tEn = owned.TraitId and TRAIT_EN[owned.TraitId]
			UnitUI.PassiveText.Text = tEn and (tEn.Name .. ": " .. tEn.Desc) or "No Trait Assigned"

			local skillEn = HERO_SKILL_EN[selId]
			UnitUI.SkillTitle.Text = "SKILL · " .. (skillEn and skillEn.Name or def.UltimateNameThai or "Ultimate")
			UnitUI.SkillDesc.Text = skillEn and skillEn.Desc or def.UltimateDescThai or "Unleashes signature hero attack."

			local atCap = lv >= cap
			local btReq = HeroConfig.GetBreakthroughRequirement(cap, def.Element)
			local lvCost = HeroConfig.GetHeroLevelUpGoldCost(lv)
			if atCap then
				UnitUI.LevelUpgradeLbl.Text = btReq and "BREAKTHROUGH" or "MAX LEVEL"
			else
				UnitUI.LevelUpgradeLbl.Text = string.format("UPGRADE (%sg)", formatNumber(lvCost))
			end

			local starReq = HeroConfig.GetStarUpgradeRequirement(stars, def.Rarity)
			if starReq then
				local needCopies = starReq.CopiesNeeded or 1
				local needFrags = starReq.StarFragmentsNeeded or 20
				UnitUI.EvolveLbl.Text = string.format("EVOLVE ★ (%d/%d)", owned.Copies or 0, needCopies)
				local canEvolve = (owned.Copies or 0) >= needCopies and (State.CurrentProfile.StarFragments or 0) >= needFrags
				UnitUI.EvolveLbl.TextColor3 = canEvolve and THEME.GoldBright or THEME.CyanGlow
			else
				UnitUI.EvolveLbl.Text = "MAX ★6"
				UnitUI.EvolveLbl.TextColor3 = THEME.TextMuted
			end
		end

		-- Zone 3: Horizontal Unit Selector Dock
		for _, c in ipairs(UnitUI.DockScroll:GetChildren()) do
			if not c:IsA("UIListLayout") then c:Destroy() end
		end

		local filteredIds: { string } = {}
		local statsCache: { [string]: number } = {}
		for _, hid in ipairs(allHeroIds) do
			local d = HeroConfig.GetHero(hid)
			local o = State.CurrentProfile.OwnedHeroes[hid]
			if d and o and (State.UnitFilterRarity == "All" or d.Rarity == State.UnitFilterRarity) then
				table.insert(filteredIds, hid)
				local st = TeamOptimizer.CalculateHeroStats(o, State.CurrentProfile.GearInventory or {})
				statsCache[hid] = math.floor(st.CombatPower or 0)
			end
		end

		table.sort(filteredIds, function(a, b)
			if State.UnitSortMode == "Level" then
				local la = (State.CurrentProfile.OwnedHeroes[a] and State.CurrentProfile.OwnedHeroes[a].Level) or 1
				local lb = (State.CurrentProfile.OwnedHeroes[b] and State.CurrentProfile.OwnedHeroes[b].Level) or 1
				if la ~= lb then return la > lb end
			elseif State.UnitSortMode == "CP" then
				local cpa, cpb = statsCache[a] or 0, statsCache[b] or 0
				if cpa ~= cpb then return cpa > cpb end
			end
			local ea = equippedSlotByHero[a] and 1 or 0
			local eb = equippedSlotByHero[b] and 1 or 0
			if ea ~= eb then return ea > eb end
			local da, db = HeroConfig.GetHero(a), HeroConfig.GetHero(b)
			local ra = da and (HeroConfig.RarityOrder[da.Rarity] or 1) or 1
			local rb = db and (HeroConfig.RarityOrder[db.Rarity] or 1) or 1
			if ra ~= rb then return ra > rb end
			return a < b
		end)

		for idx, hid in ipairs(filteredIds) do
			local o = State.CurrentProfile.OwnedHeroes[hid]
			local d = HeroConfig.GetHero(hid)
			if o and d then
				local rInfo = HeroConfig.RarityInfo[d.Rarity]
				local rCol = (rInfo and rInfo.Color) or THEME.Gold
				local isSelected = (hid == selId)
				local isDeployed = equippedSlotByHero[hid] ~= nil

				local cardBtn = Instance.new("TextButton")
				cardBtn.Name = "UnitCard_" .. hid
				cardBtn.LayoutOrder = idx
				cardBtn.Size = UDim2.fromOffset(195, 82)
				cardBtn.BackgroundColor3 = isSelected and Color3.fromRGB(32, 38, 72) or THEME.Glass
				cardBtn.BackgroundTransparency = isSelected and 0.06 or 0.18
				cardBtn.BorderSizePixel = 0
				cardBtn.Text = ""
				cardBtn.AutoButtonColor = true
				cardBtn.ZIndex = 46
				cardBtn.Parent = UnitUI.DockScroll
				addCorner(cardBtn, 10)
				addPixelStroke(cardBtn, isSelected and THEME.GoldBright or rCol, isSelected and 2.4 or 1.2, isSelected and 0.05 or 0.35)

				local portFrame = Instance.new("ImageLabel")
				portFrame.Position = UDim2.fromOffset(8, 8)
				portFrame.Size = UDim2.fromOffset(66, 66)
				portFrame.ZIndex = 47
				applyRarityFrameSprite(portFrame, d.Rarity)
				portFrame.Parent = cardBtn

				local portImg = Instance.new("ImageLabel")
				portImg.AnchorPoint = Vector2.new(0.5, 0.5)
				portImg.Position = UDim2.fromScale(0.5, 0.5)
				portImg.Size = UDim2.fromScale(0.84, 0.84)
				portImg.ZIndex = 48
				applyHeroFacePortrait(portImg, hid)
				portImg.Parent = portFrame

				createText(cardBtn, {
					Text = "[" .. tostring(d.Rarity) .. "]",
					Size = UDim2.fromOffset(48, 16),
					Position = UDim2.fromOffset(80, 6),
					Color = rCol,
					Font = FONTS.Arcade,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 47,
				})

				if isSelected then
					local selTag = createText(cardBtn, {
						Text = "SELECTED",
						Size = UDim2.fromOffset(60, 14),
						Position = UDim2.fromOffset(129, 7),
						Color = Color3.fromRGB(14, 18, 30),
						Font = FONTS.Arcade,
						TextSize = 8,
						Scaled = true,
						ZIndex = 48,
					})
					selTag.BackgroundColor3 = THEME.GoldBright
					selTag.BackgroundTransparency = 0
					addCorner(selTag, 99)
				elseif isDeployed then
					createText(cardBtn, {
						Text = "SQUAD",
						Size = UDim2.fromOffset(54, 14),
						Position = UDim2.fromOffset(133, 7),
						Color = THEME.HP,
						Font = FONTS.Arcade,
						TextSize = 9,
						AlignX = Enum.TextXAlignment.Right,
						Scaled = true,
						ZIndex = 47,
					})
				end

				local cardNameLbl = createText(cardBtn, {
					Text = getHeroNameEn(hid, d.NameThai),
					Size = UDim2.fromOffset(106, 22),
					Position = UDim2.fromOffset(80, 24),
					Color = THEME.TextMain,
					Font = FONTS.Heading,
					TextSize = 12,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 47,
				})
				cardNameLbl.TextTruncate = Enum.TextTruncate.AtEnd

				createText(cardBtn, {
					Text = string.rep("★", math.clamp(o.Stars or 1, 1, 6)),
					Size = UDim2.fromOffset(66, 18),
					Position = UDim2.fromOffset(80, 52),
					Color = THEME.GoldBright,
					Font = FONTS.Arcade,
					TextSize = 10,
					AlignX = Enum.TextXAlignment.Left,
					Scaled = true,
					ZIndex = 47,
				})

				createText(cardBtn, {
					Text = "Lv." .. tostring(o.Level or 1),
					Size = UDim2.fromOffset(42, 18),
					Position = UDim2.fromOffset(146, 52),
					Color = THEME.CyanGlow,
					Font = FONTS.Arcade,
					TextSize = 11,
					AlignX = Enum.TextXAlignment.Right,
					Scaled = true,
					ZIndex = 47,
				})

				cardBtn.MouseButton1Click:Connect(function()
					playUiSfx("ButtonClick")
					State.SelectedUnitHeroId = hid
					State.UnitGearPickerSlot = nil
					State.UnitGearEnhanceOpen = false
					renderUnitDetails()
				end)
			end
		end

		UnitUI.SortBtn.Text = "SORT: " .. string.upper(State.UnitSortMode)
		UnitUI.FilterBtn.Text = "FILTER: " .. string.upper(State.UnitFilterRarity)
		UnitUI.DockCountLabel.Text = string.format("%d / %d UNITS", #filteredIds, #allHeroIds)
		if State.UnitGearPickerSlot or State.UnitGearEnhanceOpen then
			renderUnitSubModal()
		end
	end

	-- UnitDetailsScreen Button Wiring
	UnitUI.BackBtn.MouseButton1Click:Connect(function()
		playUiSfx("ButtonClick")
		closeUnitDetails()
	end)

	UnitUI.CloseXBtn.MouseButton1Click:Connect(function()
		playUiSfx("ButtonClick")
		closeUnitDetails()
	end)

	UnitUI.SubModalClose.MouseButton1Click:Connect(function()
		State.UnitGearPickerSlot = nil
		State.UnitGearEnhanceOpen = false
		UnitUI.SubModalOverlay.Visible = false
	end)

	for _, slotMeta in ipairs(UnitUI.GearSlotLayout) do
		local card = UnitUI.GearSlotCards[slotMeta.Key]
		if card then
			card.Button.MouseButton1Click:Connect(function()
				playUiSfx("ButtonClick")
				State.UnitGearEnhanceOpen = false
				State.UnitGearPickerSlot = slotMeta.Key
				renderUnitSubModal()
			end)
		end
	end

	UnitUI.AutoEquipBtn.MouseButton1Click:Connect(function()
		if not State.SelectedUnitHeroId then return end
		local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestGear", { HeroId = State.SelectedUnitHeroId })
		if res and res.Message then showToast(res.Message) end
	end)

	UnitUI.GearUpgradeBtn.MouseButton1Click:Connect(function()
		if not State.SelectedUnitHeroId then return end
		State.UnitGearPickerSlot = nil
		State.UnitGearEnhanceOpen = true
		renderUnitSubModal()
	end)

	UnitUI.DeployToggleBtn.MouseButton1Click:Connect(function()
		if not State.SelectedUnitHeroId then return end
		local res = ManageHeroOrGearFn:InvokeServer("SetHeroInSquad", { HeroId = State.SelectedUnitHeroId })
		if res and res.Message then showToast(res.Message) end
	end)

	UnitUI.AutoTeamBtn.MouseButton1Click:Connect(function()
		local res = ManageHeroOrGearFn:InvokeServer("AutoEquipBestTeam")
		if res and res.Message then showToast(res.Message) end
	end)

	UnitUI.RerollTraitBtn.MouseButton1Click:Connect(function()
		if not State.SelectedUnitHeroId then return end
		local res = ManageHeroOrGearFn:InvokeServer("RerollTrait", { HeroId = State.SelectedUnitHeroId })
		if res and res.Message then showToast(res.Message) end
	end)

	UnitUI.LevelUpgradeBtn.MouseButton1Click:Connect(function()
		if not State.SelectedUnitHeroId or not State.CurrentProfile then return end
		local owned = State.CurrentProfile.OwnedHeroes and State.CurrentProfile.OwnedHeroes[State.SelectedUnitHeroId]
		if not owned then return end
		local cap = owned.LevelCap or 20
		if (owned.Level or 1) >= cap then
			local res = ManageHeroOrGearFn:InvokeServer("BreakthroughHero", { HeroId = State.SelectedUnitHeroId })
			if res and res.Message then showToast(res.Message) end
		else
			local res = ManageHeroOrGearFn:InvokeServer("LevelUpHero", { HeroId = State.SelectedUnitHeroId })
			if res and res.Message then showToast(res.Message) end
		end
	end)

	UnitUI.EvolveBtn.MouseButton1Click:Connect(function()
		if not State.SelectedUnitHeroId then return end
		local res = ManageHeroOrGearFn:InvokeServer("UpgradeHeroStar", { HeroId = State.SelectedUnitHeroId })
		if res and res.Message then showToast(res.Message) end
	end)

	UnitUI.DockArrowLeft.MouseButton1Click:Connect(function()
		UnitUI.DockScroll.CanvasPosition = Vector2.new(math.max(0, UnitUI.DockScroll.CanvasPosition.X - 210), 0)
	end)

	UnitUI.DockArrowRight.MouseButton1Click:Connect(function()
		UnitUI.DockScroll.CanvasPosition = Vector2.new(UnitUI.DockScroll.CanvasPosition.X + 210, 0)
	end)

	local SORT_CYCLE = { "Rarity", "Level", "CP" }
	UnitUI.SortBtn.MouseButton1Click:Connect(function()
		local idx = table.find(SORT_CYCLE, State.UnitSortMode) or 1
		State.UnitSortMode = SORT_CYCLE[(idx % #SORT_CYCLE) + 1]
		renderUnitDetails()
	end)

	local FILTER_CYCLE = { "All", "UR", "SSR", "SR", "R" }
	UnitUI.FilterBtn.MouseButton1Click:Connect(function()
		local idx = table.find(FILTER_CYCLE, State.UnitFilterRarity) or 1
		State.UnitFilterRarity = FILTER_CYCLE[(idx % #FILTER_CYCLE) + 1]
		UnitUI.DockScroll.CanvasPosition = Vector2.zero
		renderUnitDetails()
	end)

	local unitBreathElapsed = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if not UnitUI.Screen.Visible then return end
		unitBreathElapsed += dt
		local breath = math.sin(unitBreathElapsed * 3.2)
		UnitUI.HeroSprite.Position = UnitUI.HeroBasePos
		UnitUI.HeroSprite.Size = UDim2.new(
			UnitUI.HeroBaseSize.X.Scale,
			math.round(breath * 2),
			UnitUI.HeroBaseSize.Y.Scale,
			math.round(breath * 5)
		)
	end)

	UnitUI.Open = openUnitDetails
	UnitUI.Close = closeUnitDetails
	UnitUI.Render = renderUnitDetails
end

-- ==================== BUTTON CONNECTIONS ====================
HUD.PauseBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	BattleCommand:FireServer({ Command = "TogglePause" })
end)

HUD.SpeedBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	BattleCommand:FireServer({ Command = "CycleSpeed" })
end)

HUD.AutoBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	BattleCommand:FireServer({ Command = "ToggleAuto" })
end)

HUD.MenuBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	if State.ActiveModal ~= "None" then closeModal() end
	if State.IsUnitDetailsOpen then UnitUI.Close() end
	setDrawerOpen(not State.IsDrawerOpen)
end)

HUD.SettingsBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	if State.IsUnitDetailsOpen then UnitUI.Close() end
	openModal("Settings")
end)

HUD.TeamToggleBtn.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	setTeamStripOpen(not State.IsTeamStripOpen)
end)

HUD.ModalCloseBtn.MouseButton1Click:Connect(function()
	closeModal()
end)

HUD.TileSummon.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Summon")
end)

HUD.TileModes.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("Modes")
end)

HUD.TileTeam.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("TeamFormation")
end)

HUD.TileUnits.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	UnitUI.Open()
end)

HUD.TileBag.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("GearArmory")
end)

HUD.TileGear.MouseButton1Click:Connect(function()
	playUiSfx("ButtonClick")
	openModal("GearArmory")
end)

HUD.NextWaveBtn.MouseButton1Click:Connect(function()
	HUD.BossVictoryOverlay.Visible = false
	State.SelectedRaidWave = State.LastVictoryWave + 1
	BattleCommand:FireServer({ Command = "StartElementalRaid", Element = State.LastVictoryElement, Wave = State.SelectedRaidWave })
end)

HUD.RepeatWaveBtn.MouseButton1Click:Connect(function()
	HUD.BossVictoryOverlay.Visible = false
	BattleCommand:FireServer({ Command = "StartElementalRaid", Element = State.LastVictoryElement, Wave = State.LastVictoryWave })
end)

-- ==================== LIVE HUD HYDRATION & REMOTE EVENTS ====================
local function updateSpeedSprite(speedVal: number)
	local rect = MAIN_RECTS.Speed1x
	if speedVal >= 3 then
		rect = MAIN_RECTS.Speed3x
	elseif speedVal >= 2 then
		rect = MAIN_RECTS.Speed2x
	end
	applySprite(HUD.SpeedBtn, MainUISheet, rect.Offset, rect.Size)
end

local function updateCardEnergyState(card: SquadCardRefs, energy: number, readyText: string?, isUR: boolean?)
	local clamped = math.clamp((energy or 0) / 100, 0, 1)
	card.EnergyFill.Size = UDim2.fromScale(clamped, 1)
	if (energy or 0) >= 100 then
		card.ReadyHint.Text = readyText or "SKILL READY"
		card.ReadyHint.TextColor3 = isUR and Color3.fromRGB(244, 114, 182) or THEME.GoldBright
		card.FrameArt.ImageColor3 = isUR and Color3.fromRGB(255, 225, 255) or Color3.fromRGB(255, 248, 215)
	else
		card.ReadyHint.Text = string.format("%d%%", math.floor(clamped * 100))
		card.ReadyHint.TextColor3 = THEME.TextMain
		card.FrameArt.ImageColor3 = Color3.fromRGB(255, 255, 255)
	end
end

local function updateProfileHUD(profile: any)
	if not profile then return end
	State.CurrentProfile = profile

	local lv = profile.Level or 1
	HUD.LevelLabel.Text = "LV. " .. tostring(lv)
	local need = math.floor(100 * (lv ^ 1.35))
	HUD.ExpFill.Size = UDim2.fromScale(math.clamp((profile.Exp or 0) / math.max(1, need), 0, 1), 1)
	HUD.GemsLabel.Text = formatNumber(profile.Gems or 0)
	HUD.GoldLabel.Text = formatNumber(profile.Gold or 0)
	local ticketCount = profile.SummonTickets or 0
	HUD.TicketLabel.Text = formatNumber(ticketCount)

	local totalCP = 0
	for slot = 1, 4 do
		local refs = HUD.SquadCards[slot]
		local heroId = profile.EquippedSquad and profile.EquippedSquad[slot]
		local owned = heroId and profile.OwnedHeroes and profile.OwnedHeroes[heroId]
		local def = heroId and HeroConfig.GetHero(heroId)
		if refs and owned and def then
			local stats = TeamOptimizer.CalculateHeroStats(owned, profile.GearInventory or {})
			totalCP += math.floor(stats.CombatPower or 0)

			local rInfo = HeroConfig.RarityInfo[def.Rarity]
			local rCol = (rInfo and rInfo.Color) or THEME.Gold

			local hasDedicatedFace = (SpriteConfig and SpriteConfig.GetMultiSheetConfig and SpriteConfig.GetMultiSheetConfig(def.Id) ~= nil)
			if hasDedicatedFace then
				refs.Portrait.AnchorPoint = Vector2.new(0.5, 0.5)
				refs.Portrait.Position = UDim2.fromScale(0.5, 0.5)
				refs.Portrait.Size = UDim2.fromScale(1.08, 1.08)
			else
				refs.Portrait.AnchorPoint = Vector2.new(0.5, 0.16)
				refs.Portrait.Position = UDim2.fromScale(0.5, 0.24)
				refs.Portrait.Size = UDim2.fromScale(2.5, 2.5)
			end
			refs.Portrait.Visible = true
			applyHeroFacePortrait(refs.Portrait, def.Id)
			refs.LevelChip.Text = "Lv." .. tostring(owned.Level or 1)
			refs.NameLabel.Text = getHeroNameEn(def.Id, def.NameThai)
			refs.NameLabel.TextColor3 = THEME.TextMain
			refs.RarityTag.Text = "[" .. tostring(def.Rarity) .. "]"
			refs.RarityTag.TextColor3 = rCol

			refs.ElementBadge.Visible = false
			refs.RoleBadge.Visible = false
			refs.RoleText.Visible = false
			if refs.HPText.Text == "" or refs.HPText.Text == "-" then
				refs.HPText.Text = "100%"
				refs.HPFill.Size = UDim2.fromScale(1, 1)
			end

			refs.EnergyFill.BackgroundColor3 = (def.Rarity == "UR") and Color3.fromRGB(217, 70, 239) or Color3.fromRGB(59, 130, 246)
			refs.Button:SetAttribute("ReadyLabel", RARITY_READY_EN[def.Rarity] or "SKILL READY")
			refs.Button:SetAttribute("IsUR", def.Rarity == "UR")
		elseif refs then
			refs.Portrait.Visible = false
			refs.ElementBadge.Visible = false
			refs.RoleBadge.Visible = false
			refs.RoleText.Visible = false
			refs.LevelChip.Text = ""
			refs.NameLabel.Text = "Empty"
			refs.NameLabel.TextColor3 = THEME.TextMuted
			refs.RarityTag.Text = ""
			refs.HPFill.Size = UDim2.fromScale(0, 1)
			refs.HPText.Text = "-"
			refs.EnergyFill.Size = UDim2.fromScale(0, 1)
			refs.ReadyHint.Text = "-"
			refs.ReadyHint.TextColor3 = THEME.TextMuted
			refs.FrameArt.ImageColor3 = Color3.fromRGB(255, 255, 255)
		end
	end

	local cpFormatted = "CP " .. formatNumber(totalCP)
	HUD.TeamCpLabel.Text = cpFormatted
	HUD.TileTeamCp.Text = cpFormatted
	HUD.TileSummonBadgeText.Text = "TICKETS: " .. formatNumber(ticketCount)

	local unequippedGear = 0
	for _, g in ipairs(profile.GearInventory or {}) do
		if not g.EquippedHeroId then unequippedGear += 1 end
	end
	HUD.BagBadge.Visible = unequippedGear > 0
	HUD.BagBadge.Text = tostring(math.min(99, unequippedGear))

	local upgradeableUnits = 0
	for hid, owned in pairs(profile.OwnedHeroes or {}) do
		local def = HeroConfig.GetHero(hid)
		local req = def and HeroConfig.GetStarUpgradeRequirement(owned.Stars or 1, def.Rarity)
		local needCopies = req and (req.CopiesNeeded or req.Copies or 1) or 1
		local needFrags = req and (req.StarFragmentsNeeded or req.StarFragments or 0) or 0
		if req and (owned.Copies or 0) >= needCopies and (profile.StarFragments or 0) >= needFrags then
			upgradeableUnits += 1
		end
	end
	HUD.UnitsBadge.Visible = upgradeableUnits > 0
	HUD.UnitsBadge.Text = tostring(math.min(99, upgradeableUnits))
	HUD.MenuNotifDot.Visible = (ticketCount > 0 or unequippedGear > 0 or upgradeableUnits > 0)

	if State.ActiveModal ~= "None" then renderModal() end
	if State.IsUnitDetailsOpen then UnitUI.Render() end
end

SyncProfileEvent.OnClientEvent:Connect(updateProfileHUD)
NotifyClient.OnClientEvent:Connect(function(msg: string) showToast(msg) end)

BattleEvent.OnClientEvent:Connect(function(evt: any)
	if not evt then return end
	if evt.Type == "WaveStart" then
		HUD.BossVictoryOverlay.Visible = false
		State.CurrentWaveNum = evt.Wave or 1
		if evt.Mode == "ElementalRaid" and evt.RaidElement then
			State.CurrentModeLabel = "Raid"
			HUD.WaveBarArt.Visible = false
			HUD.BossHudFrame.Visible = true
			setBgmMode("BossRaid")
		else
			HUD.WaveLabel.Text = "WAVE " .. tostring(State.CurrentWaveNum)
			HUD.WaveSubLabel.Text = evt.IsBossWave and "BOSS WAVE INCOMING!" or string.format("Boss in %d waves", evt.BossIn or 1)
			HUD.WaveBarArt.Visible = true
			HUD.BossHudFrame.Visible = false
			setBgmMode("Campaign")
		end
		HUD.TileModesProgress.Text = string.format("W.%d · %s", State.CurrentWaveNum, State.CurrentModeLabel)
		for _, h in ipairs(evt.Heroes or {}) do
			local card = HUD.SquadCards[h.SlotIndex]
			if card then
				local hpRatio = math.clamp((h.HP or 0) / math.max(1, h.MaxHP or 1), 0, 1)
				card.HPFill.Size = UDim2.fromScale(hpRatio, 1)
				card.HPText.Text = string.format("%d%%", math.floor(hpRatio * 100))
				updateCardEnergyState(card, h.Energy or 0, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		end
	elseif evt.Type == "BossHudSync" then
		HUD.BossHudFrame.Visible = true
		local enrageNote = (evt.EnrageTier and evt.EnrageTier > 0) and (" · ENRAGE Lv." .. tostring(evt.EnrageTier)) or ""
		HUD.BossHudTitle.Text = string.format("W.%d · %s%s", evt.Wave or 1, getBossNameEn(evt.RaidElement or evt.Element, evt.BossNameThai), enrageNote)
		local shieldSuffix = (evt.ShieldHP and evt.ShieldHP > 0) and (" [Shield " .. formatNumber(evt.ShieldHP) .. "]") or ""
		HUD.BossHudHpText.Text = string.format("%s / %s%s", formatNumber(evt.HP or 0), formatNumber(evt.MaxHP or 1), shieldSuffix)
		HUD.BossHpFill.Size = UDim2.fromScale(math.clamp((evt.HP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 1)
		HUD.BossShieldFill.Size = UDim2.fromScale(math.clamp((evt.ShieldHP or 0) / math.max(1, evt.MaxHP or 1), 0, 1), 1)
		local g = math.clamp(evt.BossGauge or 0, 0, 100)
		HUD.BossRageText.Text = "RAGE " .. tostring(g) .. "%"
		HUD.BossRageFill.Size = UDim2.fromScale(g / 100, 1)
		HUD.BossDebuffText.Text = (evt.SquadDebuffs and #evt.SquadDebuffs > 0) and table.concat(evt.SquadDebuffs, " ") or ""
	elseif evt.Type == "BossWarning" then
		playUiSfx("BossWarning")
		local bNameEn = getBossNameEn(evt.Element, evt.BossNameThai)
		local sNameEn = (evt.SkillNameThai and THAI_TO_EN_MAP[evt.SkillNameThai]) or "Calamity Ultimate"
		HUD.BossWarningSub.Text = string.format("%s · %s", bNameEn, sNameEn)
		HUD.BossWarningBanner.Visible = true
		playModalPopIn(HUD.BossWarningBanner)
		task.delay(1.5, function() HUD.BossWarningBanner.Visible = false end)
	elseif evt.Type == "BossVictoryLoot" then
		playUiSfx("VictoryFanfare")
		State.LastVictoryElement = evt.Element or "Fire"
		State.LastVictoryWave = evt.Wave or 1
		local eEn = ELEMENT_EN[State.LastVictoryElement] or { Stone = "Elemental Stones" }
		HUD.BossVictorySub.Text = string.format("%s · Wave %d", getBossNameEn(State.LastVictoryElement, evt.BossNameThai), State.LastVictoryWave)
		local relicEn = evt.GearDropThai and (THAI_TO_EN_MAP[evt.GearDropThai] or "Elemental Relic") or nil
		local relicLine = relicEn and string.format("\nBonus Relic: [%s] %s", evt.GearDropRarity or "SSR", relicEn) or ""
		HUD.BossVictoryLootText.Text = string.format(
			"+%d %s\n+%d Gems · +%d Coins\n+%d Trait Tokens · +%d Star Frags%s",
			evt.Stones or 0, eEn.Stone, evt.Gems or 0, evt.Gold or 0, evt.TraitTokens or 0, evt.StarFragments or 0, relicLine
		)
		HUD.NextWaveBtn.Text = "Wave " .. tostring(State.LastVictoryWave + 1)
		HUD.RepeatWaveBtn.Text = "Repeat W." .. tostring(State.LastVictoryWave)
		HUD.BossVictoryOverlay.Visible = true
		playModalPopIn(HUD.BossVictoryCard)
	elseif evt.Type == "Attack" then
		if type(evt.AttackerId) == "string" and string.sub(evt.AttackerId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.AttackerId, 6))
			local card = slot and HUD.SquadCards[slot]
			if card and evt.AttackerEnergy then
				updateCardEnergyState(card, evt.AttackerEnergy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		elseif type(evt.TargetId) == "string" and string.sub(evt.TargetId, 1, 5) == "hero_" then
			local slot = tonumber(string.sub(evt.TargetId, 6))
			local card = slot and HUD.SquadCards[slot]
			if card then
				local hpRatio = math.clamp((evt.RemainingHP or 0) / math.max(1, evt.MaxHP or 1), 0, 1)
				card.HPFill.Size = UDim2.fromScale(hpRatio, 1)
				card.HPText.Text = string.format("%d%%", math.floor(hpRatio * 100))
				if evt.TargetEnergy then
					updateCardEnergyState(card, evt.TargetEnergy, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
				end
			end
		end
	elseif evt.Type == "Ultimate" or evt.Type == "ActiveSkill" or evt.Type == "BossSkill" or evt.Type == "BossUltimate" then
		for _, h in ipairs(evt.Heroes or {}) do
			local card = HUD.SquadCards[h.SlotIndex]
			if card then
				local hpRatio = math.clamp((h.HP or 0) / math.max(1, h.MaxHP or 1), 0, 1)
				card.HPFill.Size = UDim2.fromScale(hpRatio, 1)
				card.HPText.Text = string.format("%d%%", math.floor(hpRatio * 100))
				updateCardEnergyState(card, h.Energy or 0, card.Button:GetAttribute("ReadyLabel"), card.Button:GetAttribute("IsUR") == true)
			end
		end
	elseif evt.Type == "StateSync" then
		State.IsPausedState = evt.IsPaused == true
		State.CurrentSpeedState = evt.Speed or 1
		State.IsAutoState = evt.AutoBattle == true
		HUD.PauseBtn.Text = State.IsPausedState and "▶" or "II"
		updateSpeedSprite(State.CurrentSpeedState)
		HUD.AutoBtn.Text = State.IsAutoState and "AUTO" or "MANUAL"
		HUD.AutoBtn.TextColor3 = State.IsAutoState and THEME.GoldBright or THEME.TextMuted
		if State.ActiveModal == "Settings" then renderModal() end
	elseif evt.Type == "WaveClear" then
		local gearEn = evt.GearDropThai and (THAI_TO_EN_MAP[evt.GearDropThai] or "Mystic Gear") or nil
		local bonus = gearEn and (" · Drop: " .. gearEn) or ""
		showToast(string.format("Wave %d Cleared! +%d Coins%s", evt.Wave or 1, evt.Gold or 0, bonus))
	end
end)

task.spawn(function()
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync({
			MAGIC_CIRCLE_SHEET_ID,
			CURRENCY_BARS_SHEET_ID,
			GEAR_SHEET_1_ID,
			GEAR_SHEET_2_ID,
			RARITY_FRAMES_SHEET_ID,
			SUMMON_ASSETS.SQUAD_CARD_FRAME_ID,
			SUMMON_ASSETS.HP_BARS_SHEET_ID,
			SUMMON_ASSETS.SUMMON_CARD_FRAMES_ID,
			SUMMON_ASSETS.SUMMON_SPRITE_ATLAS_ID,
			"rbxassetid://121451152733839",
			"rbxassetid://132148869649405",
			"rbxassetid://90448315235831",
			"rbxassetid://102616935462542",
			UNIT_BG_ID,
			"rbxassetid://114333827981632",
			"rbxassetid://97273356320442",
			"rbxassetid://88686562884267",
			"rbxassetid://127042815597961",
			"rbxassetid://109990354564327",
		})
	end)
	local initialProfile = RequestInitialDataFn:InvokeServer()
	if initialProfile then updateProfileHUD(initialProfile) end
end)

--!strict
--[[
	StarterPlayer/StarterPlayerScripts/SoundManager.client.lua
	ระบบเสียงกลางผ่าน SoundService สำหรับทั้ง UI SFX และ Dynamic BGM (Campaign / BossRaid)
	- เปลี่ยนรหัส rbxassetid:// ของแต่ละเสียงได้ในตาราง SOUND_IDS ด้านล่าง
	- เชื่อมต่อผ่าน _G.AnimePixelSound เพื่อให้ UIBuilder และ BattleVisualizer เรียกใช้งานได้ทันที
	- รองรับ TweenService Crossfade ระหว่างเพลง Campaign และเพลง BossRaid + ปุ่มปิด/เปิดเสียง (Mute Toggle)
]]

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SOUND_IDS = {
	-- UI & Combat SFX (สามารถเปลี่ยนเป็น Asset ID ของคุณเองได้ทันที)
	UIClick = "rbxassetid://6895079853",
	ButtonBounce = "rbxassetid://6895079853",
	ModalPop = "rbxassetid://9119713951",
	SummonChime = "rbxassetid://9120386436",
	BossWarning = "rbxassetid://9114221580",
	VictoryFanfare = "rbxassetid://9125402735",
	-- Dynamic BGM Loops
	CampaignBGM = "rbxassetid://1848354536",
	BossRaidBGM = "rbxassetid://1843497734",
}

local SOUND_VOLUMES = {
	UIClick = 0.45,
	ButtonBounce = 0.35,
	ModalPop = 0.48,
	SummonChime = 0.62,
	BossWarning = 0.72,
	VictoryFanfare = 0.68,
	CampaignBGM = 0.28,
	BossRaidBGM = 0.34,
}

local existingFolder = SoundService:FindFirstChild("AnimePixelAudio")
if existingFolder then
	existingFolder:Destroy()
end

local AudioFolder = Instance.new("Folder")
AudioFolder.Name = "AnimePixelAudio"
AudioFolder.Parent = SoundService

local MasterGroup = Instance.new("SoundGroup")
MasterGroup.Name = "MasterGroup"
MasterGroup.Volume = 1
MasterGroup.Parent = AudioFolder

local SfxTemplates: { [string]: Sound } = {}
local BgmTracks: { [string]: Sound } = {}

local function createSound(name: string, looped: boolean): Sound
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = SOUND_IDS[name] or ""
	s.Volume = looped and 0 or (SOUND_VOLUMES[name] or 0.5)
	s.Looped = looped
	s.SoundGroup = MasterGroup
	s.Parent = AudioFolder
	return s
end

for _, sfxName in ipairs({ "UIClick", "ButtonBounce", "ModalPop", "SummonChime", "BossWarning", "VictoryFanfare" }) do
	SfxTemplates[sfxName] = createSound(sfxName, false)
end

BgmTracks.Campaign = createSound("CampaignBGM", true)
BgmTracks.BossRaid = createSound("BossRaidBGM", true)

local SoundManager = {}
local isMuted = false
local currentBgmMode = "Off"

function SoundManager:IsMuted(): boolean
	return isMuted
end

function SoundManager:SetMuted(muted: boolean)
	isMuted = muted
	TweenService:Create(MasterGroup, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Volume = muted and 0 or 1,
	}):Play()
end

function SoundManager:ToggleMute(): boolean
	self:SetMuted(not isMuted)
	return isMuted
end

function SoundManager:PlaySFX(name: string, pitchOverride: number?)
	if isMuted then
		return
	end
	local tpl = SfxTemplates[name]
	if not tpl or tpl.SoundId == "" then
		return
	end
	local clone = tpl:Clone()
	clone.PlaybackSpeed = pitchOverride or (name == "ButtonBounce" and 1.15 or 1.0)
	clone.Parent = AudioFolder
	clone:Play()
	clone.Ended:Once(function()
		clone:Destroy()
	end)
	task.delay(4.5, function()
		if clone.Parent then
			clone:Destroy()
		end
	end)
end

function SoundManager:SetBGM(mode: string)
	if currentBgmMode == mode then
		return
	end
	currentBgmMode = mode

	for trackKey, sound in pairs(BgmTracks) do
		local isTarget = (trackKey == mode)
		local targetVol = isTarget and (SOUND_VOLUMES[trackKey .. "BGM"] or 0.3) or 0
		if isTarget and not sound.IsPlaying and sound.SoundId ~= "" then
			sound.Volume = 0
			sound:Play()
		end
		local tw = TweenService:Create(sound, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
			Volume = targetVol,
		})
		tw:Play()
		if not isTarget then
			tw.Completed:Once(function()
				if currentBgmMode ~= trackKey and sound.IsPlaying then
					sound:Stop()
				end
			end)
		end
	end
end

-- เปิดให้ LocalScript อื่นเรียกใช้งานได้ผ่าน _G.AnimePixelSound
_G.AnimePixelSound = SoundManager
SoundManager:SetBGM("Campaign")

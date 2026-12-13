local mod	= DBM:NewMod("Council", "DBM-BlackTemple")
local L		= mod:GetLocalizedStrings()

mod:SetRevision("20220518110528")
mod:SetCreatureID(22949, 22950, 22951, 22952)

mod:SetModelID(21416)
mod:SetUsedIcons(1)

mod:RegisterCombat("combat")

mod:RegisterEventsInCombat(
	"SPELL_CAST_START 41455",
	"SPELL_CAST_SUCCESS 41455",
	"SPELL_AURA_APPLIED 376223",
	"SPELL_AURA_REMOVED 41479 41485 376223",
	"SPELL_HEAL 376235",
	"SPELL_PERIODIC_HEAL 376235"
)

local warnPoison			= mod:NewTargetNoFilterAnnounce(41485, 3, nil, "Healer", 3)
local warnVanish			= mod:NewTargetNoFilterAnnounce(41476, 3)
local warnVanishEnd			= mod:NewEndAnnounce(41476, 3)
local warnDevAura			= mod:NewSpellAnnounce(41452, 3, nil, "Physical", 2)
local warnResAura			= mod:NewSpellAnnounce(41453, 3, nil, "-Physical", 2)

local specWarnShield		= mod:NewSpecialWarningReflect(41475, "Dps", nil, nil, 1, 2)
local specWarnFlame			= mod:NewSpecialWarningMove(376223, nil, nil, nil, 1, 2)
local yellFlame            	= mod:NewYell(376223)
local yellFlameFades		= mod:NewShortFadesYell(376223)
local specWarnBlizzard		= mod:NewSpecialWarningMove(41482, nil, nil, nil, 1, 2)
local specWarnConsecration	= mod:NewSpecialWarningMove(41541, nil, nil, nil, 1, 2)
local specWarnCoH			= mod:NewSpecialWarningInterrupt(41455, "HasInterrupt", nil, 2, 1, 2)
local specWarnImmune		= mod:NewSpecialWarning("Immune", false)

local timerVanish			= mod:NewBuffActiveTimer(31, 41476, nil, nil, nil, 6)
local timerFlame			= mod:NewBuffActiveTimer(14, 376223, nil, nil, nil, 6)
local timerShield			= mod:NewBuffActiveTimer(20, 41475, nil, nil, nil, 5, nil, DBM_COMMON_L.HEALER_ICON..DBM_COMMON_L.DAMAGE_ICON)
local timerMeleeImmune		= mod:NewTargetTimer(15, 41450, nil, "Physical", 2, 5, nil, DBM_COMMON_L.DAMAGE_ICON)
local timerSpellImmune		= mod:NewTargetTimer(15, 41451, nil, "-Physical", 2, 5, nil, DBM_COMMON_L.DAMAGE_ICON)
local timerDevAura			= mod:NewBuffActiveTimer(30, 41452, nil, "Physical", 2, 5, nil, DBM_COMMON_L.DAMAGE_ICON)
local timerResAura			= mod:NewBuffActiveTimer(30, 41453, nil, "-Physical", 2, 5, nil, DBM_COMMON_L.DAMAGE_ICON)
local timerNextCoH			= mod:NewCDTimer(14, 41455, nil, nil, nil, 4, nil, DBM_COMMON_L.INTERRUPT_ICON)

local berserkTimer			= mod:NewBerserkTimer(900)

mod:AddSetIconOption("PoisonIcon", 41485)
mod:AddBoolOption("RaidReportHeal", false)
mod:AddBoolOption("RaidReportHealEnd", false)
mod.vb.bossMaxHealth = 172125000
mod.vb.totalHeal	= 0
mod.vb.totalHealEnd	= 0

function mod:HealReport()
	local pctHeal = 0
    pctHeal = (self.vb.totalHeal / self.vb.bossMaxHealth) * 100
	if self.Options.RaidReportHeal then
		SendChatMessage(string.format("DBM: %s исцелило на %s (%.1ff%% от макс. HP)", self.vb.healSpellName,  self.vb.totalHeal, pctHeal), "RAID")
	self.vb.totalHeal = 0
	end
end

function mod:HealReportEnd()
    local pctHealEnd = 0
    pctHealEnd = (self.vb.totalHealEnd / self.vb.bossMaxHealth) * 100
		SendChatMessage(string.format("DBM: %s исцелило за весь бой на %s (%.1ff%% от макс. HP)", self.vb.healSpellName,  self.vb.totalHealEnd, pctHealEnd), "RAID")
end

function mod:OnCombatStart(delay)
	self.vb.totalHeal = 0
	self.vb.totalHealEnd = 0
	berserkTimer:Start(-delay)
	timerFlame:Start(16-delay)
end

function mod:OnCombatEnd(wipe)
	DBM:FireCustomEvent("DBM_EncounterEnd", 22949 or 22950 or 22951 or 22952, "Council", wipe)
	if self.Options.RaidReportHealEnd then
		self:ScheduleMethod(0.1, "HealReportEnd")
	end
end

function mod:SPELL_AURA_APPLIED(args)
	local spellId = args.spellId
	if spellId == 41485 then
		warnPoison:Show(args.destName)
		if self.Options.PoisonIcon then
			self:SetIcon(args.destName, 1)
		end
	elseif spellId == 376223 then
		timerFlame:Start()
		if args:IsPlayer() and self:AntiSpam(3, 1) then
			yellFlame:Yell()
			yellFlameFades:Countdown(spellId)
			specWarnFlame:Show()
			specWarnFlame:Play("runaway")
		end
	elseif spellId == 41482 and args:IsPlayer() and self:AntiSpam(3, 2) and not self:IsTrivial() then
		 specWarnBlizzard:Show()
		 specWarnBlizzard:Play("runaway")
	elseif spellId == 41541 and args:IsPlayer() and self:AntiSpam(3, 3) and not self:IsTrivial() then
		 specWarnConsecration:Show()
		 specWarnConsecration:Play("runaway")
	elseif spellId == 41476 then
		warnVanish:Show(args.destName)
		timerVanish:Start(args.destName)
	elseif spellId == 41475 and not self:IsTrivial() then
		specWarnShield:Show(args.destName)
		specWarnShield:Play("stopattack")
		timerShield:Start(args.destName)
	elseif spellId == 41452 and self:GetCIDFromGUID(args.destGUID) == 22949 then
		warnDevAura:Show()
		timerDevAura:Start()
	elseif spellId == 41453 and self:GetCIDFromGUID(args.destGUID) == 22949 then
		warnResAura:Show()
		timerResAura:Start()
	elseif spellId == 41450 and self:GetCIDFromGUID(args.destGUID) == 22951 then
		timerMeleeImmune:Start(args.destName)
		specWarnImmune:Show(L.Melee)
	elseif spellId == 41451 and self:GetCIDFromGUID(args.destGUID) == 22951 then
		timerSpellImmune:Start(args.destName)
		specWarnImmune:Show(L.Spell)
	end
end

function mod:SPELL_AURA_REMOVED(args)
	local spellId = args.spellId
	if spellId == 41479 then
		warnVanishEnd:Show()
	elseif spellId == 41485 then
		if self.Options.PoisonIcon then
			self:RemoveIcon(args.destName)
		end
	elseif spellId == 376223 then
		if args:IsPlayer() then
			yellFlameFades:Cancel()
		end
	end
end

function mod:SPELL_CAST_START(args)
	if args.spellId == 41455 then
		if self:CheckInterruptFilter(args.sourceGUID) then
			specWarnCoH:Show(args.sourceName)
			specWarnCoH:Play("kickcast")
		end
	end
end

function mod:SPELL_CAST_SUCCESS(args)
	if args.spellId == 41455 then
		timerNextCoH:Start(13.3)
	end
end

function mod:SPELL_HEAL(_, _, _, _, _, _, spellId, _, _, amount)
	--local spellId = args.spellId
	--local amount = args.amount
	self.vb.healSpellName = GetSpellInfo(spellId)
	if spellId == 376235 then
		self.vb.totalHeal     = self.vb.totalHeal + (amount or 0)
		self.vb.totalHealEnd = self.vb.totalHealEnd + (amount or 0)
		self:UnscheduleMethod("HealReport")
        self:ScheduleMethod(2.0, "HealReport")
	end
end
mod.SPELL_PERIODIC_HEAL = mod.SPELL_HEAL
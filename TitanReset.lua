---@diagnostic disable: duplicate-set-field

local ADDON_NAME, ns = ...
local L = ns.L

local GetAddOnMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
local VERSION = GetAddOnMetadata(ADDON_NAME, "Version") or "1.0.0"

local Elib = LibStub and LibStub("Elib-4.0", true)
if not Elib then
	DEFAULT_CHAT_FRAME:AddMessage("|cffff0000Titan Panel [Reset]:|r Elib-4.0 library not found!")
	return
end

local TITAN_ID = "TITAN_RESET"
local ICON = "Interface\\Icons\\INV_Misc_PocketWatch_01"

-- GetCurrentRegion() IDs
local REGION_US = 1
local REGION_KR = 2
local REGION_EU = 3
local REGION_TW = 4
local REGION_CN = 5

--[[
	Daily and weekly resets share the same UTC clock per region.
	Used only as fallback when C_DateAndTime / GetQuestResetTime are unavailable.

	US / Latin / Oceanic : daily 15:00 UTC, weekly Tuesday 15:00 UTC
	EU                   : daily 04:00 UTC, weekly Wednesday 04:00 UTC
	KR / TW / CN         : daily 23:00 UTC, weekly Wednesday 23:00 UTC
	                       (Thursday morning in Asia)

	Lua date wday: Sunday=1 ... Saturday=7
]]
local REGION_RESET = {
	[REGION_US] = { weekday = 3, hour = 15, minute = 0 }, -- Tuesday
	[REGION_EU] = { weekday = 4, hour = 4, minute = 0 },  -- Wednesday
	[REGION_KR] = { weekday = 4, hour = 23, minute = 0 }, -- Wednesday 23:00 UTC
	[REGION_TW] = { weekday = 4, hour = 23, minute = 0 },
	[REGION_CN] = { weekday = 4, hour = 23, minute = 0 },
}

local Color = {
	WHITE = "|cFFFFFFFF",
	YELLOW = "|cFFFFF244",
	GREEN = "|cFF3DDC53",
	GRAY = "|cFF888888",
	ORANGE = "|cFFFFA500",
	CYAN = "|cFF69CCF0",
}

local menus = {
	{ type = "toggle", text = L["SHOW_DAILY"], var = "ShowDaily", def = true },
	{ type = "toggle", text = L["SHOW_WEEKLY"], var = "ShowWeekly", def = true },
	{ type = "toggle", text = L["SHOW_ABSOLUTE"], var = "ShowAbsolute", def = true },
	{ type = "toggle", text = L["SHOW_REGION"], var = "ShowRegion", def = true },
	{ type = "rightSideToggle" },
}

local function GetOption(var, default)
	if not TitanGetVar then
		return default
	end
	local value = TitanGetVar(TITAN_ID, var)
	if value == nil then
		return default
	end
	return value and true or false
end

local function Pluralize(value, singular, plural)
	if value == 1 then
		return singular
	end
	return plural
end

local function FormatDuration(seconds, longForm)
	seconds = math.max(0, math.floor(seconds or 0))

	local days = math.floor(seconds / 86400)
	local hours = math.floor((seconds % 86400) / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local secs = seconds % 60

	if longForm then
		local parts = {}
		if days > 0 then
			parts[#parts + 1] = string.format("%d %s", days, Pluralize(days, L["DAY"], L["DAYS"]))
		end
		if hours > 0 then
			parts[#parts + 1] = string.format("%d %s", hours, Pluralize(hours, L["HOUR"], L["HOURS"]))
		end
		if days == 0 and minutes > 0 then
			parts[#parts + 1] = string.format("%d %s", minutes, Pluralize(minutes, L["MINUTE"], L["MINUTES"]))
		end
		if #parts == 0 then
			parts[1] = string.format("%d %s", secs, Pluralize(secs, L["SECOND"], L["SECONDS"]))
		end

		if #parts == 1 then
			return parts[1]
		elseif #parts == 2 then
			return parts[1] .. " " .. L["AND"] .. " " .. parts[2]
		end
		return table.concat(parts, ", ", 1, #parts - 1) .. " " .. L["AND"] .. " " .. parts[#parts]
	end

	if days > 0 then
		return string.format("%dd %02dh", days, hours)
	elseif hours > 0 then
		return string.format("%dh %02dm", hours, minutes)
	elseif minutes > 0 then
		return string.format("%dm %02ds", minutes, secs)
	end
	return string.format("%ds", secs)
end

local function GetRegionName()
	local region = GetCurrentRegion and GetCurrentRegion() or REGION_US
	if region == REGION_EU then
		return L["REGION_EU"]
	elseif region == REGION_KR then
		return L["REGION_KR"]
	elseif region == REGION_TW then
		return L["REGION_TW"]
	elseif region == REGION_CN then
		return L["REGION_CN"]
	end
	return L["REGION_US"]
end

local function GetRegionResetInfo()
	local region = GetCurrentRegion and GetCurrentRegion() or REGION_US
	return REGION_RESET[region] or REGION_RESET[REGION_US]
end

local function SecondsUntilUtcWeekday(weekday, hour, minute)
	local utc = date("!*t", time())
	local currentMinuteOfWeek = ((utc.wday - 1) * 1440) + (utc.hour * 60) + utc.min
	local targetMinuteOfWeek = ((weekday - 1) * 1440) + (hour * 60) + (minute or 0)

	local diffMinutes = targetMinuteOfWeek - currentMinuteOfWeek
	if diffMinutes <= 0 then
		diffMinutes = diffMinutes + (7 * 1440)
	end

	local diffSeconds = (diffMinutes * 60) - (utc.sec or 0)
	if diffSeconds <= 0 then
		diffSeconds = diffSeconds + (7 * 86400)
	end
	return diffSeconds
end

local function SecondsUntilUtcDaily(hour, minute)
	local utc = date("!*t", time())
	local nowUtcSec = utc.hour * 3600 + utc.min * 60 + utc.sec
	local targetUtcSec = hour * 3600 + (minute or 0) * 60
	local diff = targetUtcSec - nowUtcSec
	if diff <= 0 then
		diff = diff + 86400
	end
	return diff
end

local function GetDailyResetSeconds()
	if C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset then
		local seconds = C_DateAndTime.GetSecondsUntilDailyReset()
		if seconds and seconds >= 0 and seconds < 90000 then
			return seconds
		end
	end

	if GetQuestResetTime then
		local seconds = GetQuestResetTime()
		-- Briefly after login this can return a unix timestamp; ignore absurd values.
		if seconds and seconds >= 0 and seconds < 90000 then
			return seconds
		end
	end

	local info = GetRegionResetInfo()
	return SecondsUntilUtcDaily(info.hour, info.minute)
end

local function GetWeeklyResetSeconds()
	if C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset then
		local seconds = C_DateAndTime.GetSecondsUntilWeeklyReset()
		if seconds and seconds >= 0 and seconds < (8 * 86400) then
			return seconds
		end
	end

	local info = GetRegionResetInfo()
	return SecondsUntilUtcWeekday(info.weekday, info.hour, info.minute)
end

local function FormatAbsoluteTime(secondsFromNow)
	local stamp = time() + math.max(0, math.floor(secondsFromNow or 0))
	local t = date("*t", stamp)
	local weekdays = L["WEEKDAYS"]
	local weekday = (weekdays and weekdays[t.wday]) or "?"

	if L["DATETIME_USE_MONTH_NUMBER"] then
		-- German style: Di 21.07., 15:00
		return string.format(L["DATETIME_FORMAT"], weekday, t.day, t.month, t.hour, t.min)
	end

	local months = L["MONTHS"]
	local month = (months and months[t.month]) or tostring(t.month)
	return string.format(L["DATETIME_FORMAT"], weekday, t.day, month, t.hour, t.min)
end

local function ReloadPlugin()
	if TitanPanelButton_UpdateButton then
		TitanPanelButton_UpdateButton(TITAN_ID)
	end
end

local function GetButtonText(self, id)
	local parts = {}

	if GetOption("ShowDaily", true) then
		parts[#parts + 1] = Color.CYAN .. L["DAILY"] .. ":|r " .. Color.WHITE .. FormatDuration(GetDailyResetSeconds(), false) .. "|r"
	end

	if GetOption("ShowWeekly", true) then
		parts[#parts + 1] = Color.ORANGE .. L["WEEKLY"] .. ":|r " .. Color.WHITE .. FormatDuration(GetWeeklyResetSeconds(), false) .. "|r"
	end

	if #parts == 0 then
		parts[1] = Color.GRAY .. L["PLUGIN_NAME"] .. "|r"
	end

	local label = ""
	if TitanGetVar and TitanGetVar(TITAN_ID, "ShowLabelText") then
		label = L["PLUGIN_NAME"] .. ": "
	end

	return label, table.concat(parts, "  ")
end

-- Use getTooltipText (not customTooltip) so Titan Panel owns GameTooltip
-- anchoring. customTooltip + GameTooltip:SetText breaks on Retail and parks
-- the tooltip at the default bottom-right screen anchor.
-- Absolute times must stay on the same \t column as the duration; a second
-- "\t..." line overlaps the previous right-hand cell in Titan's layout.
local function GetTooltipText()
	local daily = GetDailyResetSeconds()
	local weekly = GetWeeklyResetSeconds()
	local lines = {}

	local dailyValue = Color.WHITE .. FormatDuration(daily, true) .. "|r"
	if GetOption("ShowAbsolute", true) then
		dailyValue = dailyValue .. Color.GRAY .. " (" .. L["AT"] .. " " .. FormatAbsoluteTime(daily) .. ")|r"
	end
	lines[#lines + 1] = Color.CYAN .. L["DAILY_RESET"] .. "|r\t" .. dailyValue

	lines[#lines + 1] = " "

	local weeklyValue = Color.WHITE .. FormatDuration(weekly, true) .. "|r"
	if GetOption("ShowAbsolute", true) then
		weeklyValue = weeklyValue .. Color.GRAY .. " (" .. L["AT"] .. " " .. FormatAbsoluteTime(weekly) .. ")|r"
	end
	lines[#lines + 1] = Color.ORANGE .. L["WEEKLY_RESET"] .. "|r\t" .. weeklyValue

	if GetOption("ShowRegion", true) then
		lines[#lines + 1] = " "
		lines[#lines + 1] = L["REGION"] .. "\t" .. Color.WHITE .. GetRegionName() .. "|r"
		lines[#lines + 1] = Color.GRAY .. L["HINT_REGION"] .. "|r"
	end

	return table.concat(lines, "\n")
end

Elib.Register({
	id = TITAN_ID,
	name = L["ADDON_TITLE"],
	tooltip = L["ADDON_TITLE"],
	icon = ICON,
	category = "Information",
	version = VERSION,
	frequency = 1,
	getButtonText = GetButtonText,
	getTooltipText = GetTooltipText,
	onUpdate = function()
		ReloadPlugin()
		return true
	end,
	eventsTable = {
		PLAYER_ENTERING_WORLD = function()
			ReloadPlugin()
		end,
		QUEST_LOG_UPDATE = function()
			ReloadPlugin()
		end,
	},
	menus = menus,
	savedVariables = {
		ShowIcon = 1,
		ShowLabelText = false,
		ShowRegularText = 1,
		ShowDaily = 1,
		ShowWeekly = 1,
		ShowAbsolute = 1,
		ShowRegion = 1,
	},
})

local _, ns = ...
ns.L = ns.L or {}
local L = ns.L

L["ADDON_TITLE"] = "Titan Panel [Reset]"
L["PLUGIN_NAME"] = "Reset"
L["DAILY"] = "Daily"
L["WEEKLY"] = "Weekly"
L["DAILY_RESET"] = "Daily Reset"
L["WEEKLY_RESET"] = "Weekly Reset"
L["AT"] = "at"
L["AND"] = "and"
L["DAY"] = "day"
L["DAYS"] = "days"
L["HOUR"] = "hour"
L["HOURS"] = "hours"
L["MINUTE"] = "minute"
L["MINUTES"] = "minutes"
L["SECOND"] = "second"
L["SECONDS"] = "seconds"
L["SHOW_DAILY"] = "Show daily reset on panel"
L["SHOW_WEEKLY"] = "Show weekly reset on panel"
L["SHOW_ABSOLUTE"] = "Show exact reset time in tooltip"
L["SHOW_REGION"] = "Show realm region in tooltip"
L["REGION"] = "Region"
L["REGION_US"] = "Americas / Oceanic"
L["REGION_EU"] = "Europe"
L["REGION_KR"] = "Korea"
L["REGION_TW"] = "Taiwan"
L["REGION_CN"] = "China"
L["HINT_REGION"] = "Reset times are based on your Battle.net region and match Classic, TBC, and Retail."
-- Lua wday: Sunday=1 ... Saturday=7
L["WEEKDAYS"] = { "Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat" }
L["MONTHS"] = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
-- args: weekday, day, monthName, hour, minute
L["DATETIME_FORMAT"] = "%s %d %s, %02d:%02d"

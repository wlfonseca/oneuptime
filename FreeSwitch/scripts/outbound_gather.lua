-- outbound_gather.lua: Play message, gather DTMF, notify app
-- Args via channel variables set in originate vars block

local main_audio   = session:getVariable("og_main_audio")   or ""
local gather_audio = session:getVariable("og_gather_audio")  or ""
local num_digits   = tonumber(session:getVariable("og_num_digits"))  or 1
local timeout_sec  = tonumber(session:getVariable("og_timeout_sec")) or 10
local callback_url = session:getVariable("og_callback_url")  or ""

-- Loop up to 6 times so the mobile hears at least one full playback
-- even if the B2BUA answered before the mobile picked up.
local digits = ""
local max_tries = 6

for i = 1, max_tries do
  if main_audio ~= "" then
    session:streamFile(main_audio)
    session:sleep(300)
  end

  if gather_audio ~= "" then
    session:execute("play_and_get_digits",
      string.format("%d %d 1 %d # %s silence_stream://200 input_digit %d \\d+",
        num_digits, num_digits, timeout_sec * 1000, gather_audio, timeout_sec * 1000))
    digits = session:getVariable("input_digit") or ""
  end

  if digits ~= "" then break end

  session:sleep(300)
end

freeswitch.consoleLog("INFO", "[outbound_gather] Digits: " .. digits .. "\n")

if digits ~= "" and callback_url ~= "" then
  freeswitch.consoleLog("INFO", "[outbound_gather] Callback: " .. callback_url .. "\n")
  local handle = io.popen(string.format(
    'wget -qO- --post-data "Digits=%s" "%s" 2>/dev/null', digits, callback_url))
  if handle then handle:read("*a"); handle:close() end
  session:sleep(1000)
end

session:hangup()

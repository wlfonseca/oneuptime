-- outbound_gather.lua: Play message, gather DTMF, notify app
-- Args via channel variables set in originate vars block

local main_audio   = session:getVariable("og_main_audio")   or ""
local gather_audio = session:getVariable("og_gather_audio")  or ""
local num_digits   = tonumber(session:getVariable("og_num_digits"))  or 1
local timeout_sec  = tonumber(session:getVariable("og_timeout_sec")) or 10
local callback_url = session:getVariable("og_callback_url")  or ""

-- Enable in-band DTMF detection so we catch all DTMF types
-- (RFC 2833, SIP INFO, and in-band)
session:execute("start_dtmf")

local digits = ""
local max_tries = 6

for i = 1, max_tries do
  freeswitch.consoleLog("INFO", string.format("[outbound_gather] try %d/%d\n", i, max_tries))

  -- Stream main message; any DTMF digit interrupts it
  if main_audio ~= "" then
    session:streamFile(main_audio, "0123456789*#")
    digits = session:getVariable("last_dtmf_digit") or ""
    freeswitch.consoleLog("INFO", string.format("[outbound_gather] after main: dtmf='%s'\n", digits))
    if digits ~= "" then break end
    session:sleep(300)
  end

  -- Stream gather prompt; any DTMF digit interrupts it
  if gather_audio ~= "" then
    session:streamFile(gather_audio, "0123456789*#")
    digits = session:getVariable("last_dtmf_digit") or ""
    freeswitch.consoleLog("INFO", string.format("[outbound_gather] after gather: dtmf='%s'\n", digits))
    if digits ~= "" then break end
  end

  -- Wait for digit for up to timeout_sec seconds
  local digit = session:getDigits(num_digits, "#", timeout_sec * 1000)
  freeswitch.consoleLog("INFO", string.format("[outbound_gather] getDigits='%s'\n", digit))
  if digit ~= "" then
    digits = digit
    break
  end

  session:sleep(300)
end

freeswitch.consoleLog("INFO", "[outbound_gather] Final digits: " .. digits .. "\n")

if digits ~= "" and callback_url ~= "" then
  freeswitch.consoleLog("INFO", "[outbound_gather] Callback: " .. callback_url .. "\n")
  local handle = io.popen(string.format(
    'wget -qO- --post-data "Digits=%s" "%s" 2>/dev/null', digits, callback_url))
  if handle then handle:read("*a"); handle:close() end
  session:sleep(1000)
end

session:hangup()

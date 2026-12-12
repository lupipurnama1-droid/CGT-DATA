-- ================================================================
--  UID LOCK (whitelist dari GitHub)
--  Ganti WHITELIST_URL dengan link RAW file whitelist kamu.
--  Format file: 1 UID per baris, baris diawali # = komentar.
-- ================================================================
if pcall == nil then
  pcall = function(f, ...) return true, f(...) end
end

UID_LOCK_URL = "https://raw.githubusercontent.com/lupipurnama1-droid/CGT-DATA/refs/heads/main/whitelist.txt"
UID_LOCK_MSG = "`4UID kamu belum terdaftar. `wHubungi owner untuk beli akses."

function UIDLock_Notify(msg)
  if LogToConsole ~= nil then pcall(LogToConsole, msg) end
  if SendVariant ~= nil then pcall(SendVariant, { v0 = "OnTextOverlay", v1 = msg }) end
end

-- Ambil isi URL. Sesuaikan dengan fungsi HTTP yang ada di executor kamu.
function UIDLock_Fetch(url)
  -- cache-buster supaya tidak dapat versi lama dari cache GitHub
  local u = url .. "?t=" .. tostring(os and os.time and os.time() or 0)
  local res
  if MakeRequest ~= nil then
    local ok, r = pcall(MakeRequest, u, "GET")
    if ok then res = r end
  elseif http ~= nil and http.get ~= nil then
    local ok, r = pcall(http.get, u)
    if ok then res = r end
  elseif HttpGet ~= nil then
    local ok, r = pcall(HttpGet, u)
    if ok then res = r end
  end
  if res == nil then return nil end
  -- (executor ini tidak punya type(), jadi dicek lewat tostring)
  if tostring(res):sub(1, 6) ~= "table:" then return tostring(res) end
  local code = res.status or res.code
  if code and tonumber(code) ~= 200 then return nil end
  return res.content or res.body or res.data
end

function UIDLock_MyUID()
  local me = GetLocal and GetLocal() or nil
  if not me then return nil end
  local id = me.userid or me.userID or me.uid or me.user_id
  if id == nil or tonumber(id) == nil or tonumber(id) <= 0 then return nil end
  return tostring(math.floor(tonumber(id)))
end

function UIDLock_Check()
  local uid = UIDLock_MyUID()
  if not uid then
    UIDLock_Notify("`4UID LOCK: `wUID tidak terbaca. Masuk ke world dulu lalu jalankan ulang.")
    return false
  end
  local body = UIDLock_Fetch(UID_LOCK_URL)
  if not body or body == "" then
    UIDLock_Notify("`4UID LOCK: `wgagal ambil whitelist (cek internet / URL).")
    return false
  end
  for line in body:gmatch("[^\r\n]+") do
    line = line:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and line:sub(1, 1) ~= "#" then
      local id = line:match("^(%d+)")
      if id == uid then
        UIDLock_Notify("`2UID LOCK: `wAkses diterima (UID `9" .. uid .. "`w).")
        return true
      end
    end
  end
  UIDLock_Notify(UID_LOCK_MSG .. " `w(UID: `9" .. uid .. "`w)")
  return false
end

if not UIDLock_Check() then
  error("UID LOCK: akses ditolak", 0)
end
-- ================================================================

-- ================================================================
--   PROXY CGT  |  by " .. CN() .. "
-- ================================================================
--   FITUR
--     * Lock      : withdraw / deposit BGL, convert gem lock, drop lock
--     * Wheel     : Fast Wheel REME / QEME / LEME / LEWA5-7 (spin sendiri)
--     * Wrench    : Pull / Kick / Ban + Pull Message (sesuai izin world)
--     * Auto Take : punch 1 tile -> ambil drop di tile itu saja
--     * Modal     : tracker modal, profit/loss, calculator
--     * Lainnya   : auto collect log, chat log lokal, chat tag, auto spam, menu dialog
--
--   CATATAN
--     * Semua tampilan hanya lokal di client kamu.
--     * Aksi wrench hanya jalan kalau kamu punya izin di world;
--       server tetap yang memutuskan.
-- ================================================================

-- prelude: tambal fungsi standar kalau tidak ada di sandbox executor
if pcall == nil then
  pcall = function(f, ...) return true, f(...) end
end
if ipairs == nil then
  ipairs = function(t)
    local i = 0
    return function()
      i = i + 1
      if t[i] ~= nil then return i, t[i] end
    end
  end
end
if table == nil then table = {} end
if table.insert == nil then
  table.insert = function(t, a, b)
    if b == nil then
      t[#t + 1] = a
    else
      for i = #t, a, -1 do t[i + 1] = t[i] end
      t[a] = b
    end
  end
end
if table.concat == nil then
  table.concat = function(t, sep)
    local s = ""
    for i = 1, #t do
      if i > 1 then s = s .. (sep or "") end
      s = s .. tostring(t[i])
    end
    return s
  end
end
if math == nil then math = {} end
if math.floor == nil then
  math.floor = function(x) return x - (x % 1) end
end

function SafeCall(fn, ...)
  local ok, r = pcall(fn, ...)
  if ok then return r end
  return nil
end

function SafeName()
  local me = SafeCall(GetLocal)
  if me and me.name then return me.name end
  return "?"
end

-- cek fungsi API: TANPA rawget/_G/type/ipairs (tidak tersedia di executor ini)
-- kalau ada yang tidak ada, script TETAP jalan (tidak berhenti)
function Warn(msg)
  if LogToConsole ~= nil then LogToConsole(msg) end
  if SendVariant ~= nil then SendVariant({ v0 = "OnTextOverlay", v1 = msg }) end
end


-- ================================================================
--  DROP TAG LOCK (jangan diubah)
--  Tag khusus untuk pesan Drop dikunci terpisah dari Chat Tag biasa.
--  Chat Tag biasa (ChatTagText) tetap bisa diganti lewat /spam seperti biasa.
--  Tag Drop selalu pakai teks tetap ini, tidak bisa diubah dari menu
--  ataupun lewat variabel global manapun, dan diverifikasi checksum.
-- ================================================================
DropTagTampered = false
do
  local T, TS = "\096\052\091\096\057\080\082\079\088\089\032\096\050\088\080\073\073\096\052\093", 16081
  local N, NS = "\088\112\105\105", 1047
  local function sum(s)
    local r = 0
    for i = 1, #s do r = r + s:byte(i) * i end
    return r
  end
  function GetDropTag()
    if sum(T) ~= TS then DropTagTampered = true end
    return T
  end
  function CN()
    if sum(N) ~= NS then DropTagTampered = true end
    return N
  end
end

HAS_SLEEP = (Sleep ~= nil)

do
  local missing = ""
  if AddHook == nil then missing = missing .. "AddHook "; AddHook = function() end end
  if RemoveHook == nil then missing = missing .. "RemoveHook "; RemoveHook = function() end end
  if SendPacket == nil then missing = missing .. "SendPacket "; SendPacket = function() end end
  if SendVariant == nil then missing = missing .. "SendVariant "; SendVariant = function() end end
  if LogToConsole == nil then missing = missing .. "LogToConsole "; LogToConsole = function() end end
  if Sleep == nil then missing = missing .. "Sleep " end
  if GetLocal == nil then missing = missing .. "GetLocal "; GetLocal = function() return nil end end
  if GetPlayer == nil then missing = missing .. "GetPlayer "; GetPlayer = function() return nil end end
  if GetInventory == nil then missing = missing .. "GetInventory "; GetInventory = function() return nil end end
  if missing ~= "" then
    Warn("`4API tidak ada (di-skip): `w" .. missing)
  end
end

function inv(id)
  local list = SafeCall(GetInventory)
  if not list then return 0 end
  local count = 0
  for _, itm in pairs(list) do
    if itm.id == id then
      count = count + itm.amount
    end
  end
  return count
end

function ProxyLog(str)
  LogToConsole("`w[`bProxy`w] " .. str)
end

function ProxyOverlay(str)
  SendVariant({ v0 = "OnTextOverlay", v1 = str })
end

-- kirim chat dari script. Dicatat sebagai "internal" supaya tidak ikut
-- di-tag oleh fitur Chat Tag (lihat TagChat di bawah).
InternalSent = {}
InternalSend = false

function RawSend(str)
  str = tostring(str)
  if str:sub(1, 1) ~= "/" then InternalSent[str] = AT_Now or 0 end
  InternalSend = true
  pcall(SendPacket, 2, "action|input\ntext|" .. str)
  InternalSend = false
end

function Msg(str)
  RawSend(str)
end

-- ================================================================
--  UI THEME
--  Palet warna dialog:
--    `2 hijau  = judul / command     `9 biru muda = argumen / nilai
--    `w putih  = teks biasa          `7 abu       = keterangan
--    `c cyan   = judul section       `4 merah     = OFF / bahaya
--  Catatan: jangan taruh karakter "|" di dalam teks dialog.
-- ================================================================
function ONOFF(b) return b and "`2ON" or "`4OFF" end

function UI_Title(icon, text)
  return "\nadd_label_with_icon|big|" .. text .. "|left|" .. icon .. "|"
end

function UI_Section(icon, text)
  return "\nadd_label_with_icon|small|`c" .. text .. "|left|" .. icon .. "|"
end

function UI_Text(text) return "\nadd_textbox|" .. text .. "|" end
function UI_Gap() return "\nadd_spacer|small|" end
function UI_Label(text) return "\nadd_label|small|" .. text .. "|left|" end
function UI_Stat(label, value) return UI_Text("`w" .. label .. ": " .. value) end

function UI_Cmd(command, desc)
  return "\nadd_textbox|`2" .. command .. " `7- `w" .. desc .. "|"
end

-- ================================================================
--  DIALOG UTAMA
-- ================================================================
opening =
  UI_Title(11550, "`2PROXY CGT `0by `c" .. CN() .. "") ..
  UI_Text("`wHalo, `2" .. SafeName() .. "`w! Script sudah aktif.") ..
  UI_Gap() ..
  UI_Section(5956, "Info Cepat") ..
  UI_Cmd("/proxy", "daftar semua command") ..
  UI_Cmd("/display", "status & semua fitur") ..
  UI_Gap() ..
  "\nend_dialog|cl|Enjoy|"

cmd =
  UI_Title(758, "`2PROXY CGT `0Command List") ..
  UI_Text("`7Ketik command di chat. Teks `9{...} `7diisi sendiri.") ..
  UI_Gap() ..

  UI_Section(5956, "Menu") ..
  UI_Cmd("/proxy", "daftar command ini") ..
  UI_Cmd("/display", "status semua fitur") ..
  UI_Cmd("/res", "respawn otomatis") ..
  UI_Cmd("/rl", "relog otomatis ke world yang sama") ..
  UI_Cmd("/g", "shortcut /ghost") ..
  UI_Gap() ..

  UI_Section(7188, "Lock dan Bank") ..
  UI_Cmd("/wd `9{jumlah}", "withdraw `eBlue Gem Lock") ..
  UI_Cmd("/dp `9{jumlah} `7atau `2/depo `9{jumlah}", "deposit `eBlue Gem Lock") ..
  UI_Cmd("/blue", "convert Black GL ke Blue GL") ..
  UI_Cmd("/black", "convert Blue GL ke Black GL") ..
  UI_Cmd("/cv", "toggle convert 100 DL ke 1 BGL saat wrench telephone") ..
  UI_Gap() ..

  UI_Section(242, "Drop Lock") ..
  UI_Cmd("/w `9{jumlah}", "drop World Lock") ..
  UI_Cmd("/d `9{jumlah}", "drop DL (BGL dulu, sisa DL maks 200 per drop, auto convert kalau DL kosong)") ..
  UI_Cmd("/bg `9{jumlah}", "drop Blue Gem Lock") ..
  UI_Cmd("/bb `9{jumlah}", "drop Black Gem Lock") ..
  UI_Cmd("/daw", "drop semua WL, DL, BGL, dan Black GL di inventory") ..
  UI_Cmd("/w3 5", "format kali: 3 x 5 = drop 15 WL") ..
  UI_Text("`7Format kali juga berlaku untuk `2/d3 5`7, `2/bg3 5`7, `2/bb3 5") ..
  UI_Gap() ..

  UI_Section(758, "Fast Wheel") ..
  UI_Cmd("/reme", "jumlah digit, 19/28/0 = x3. AUTO: hasil 1") ..
  UI_Cmd("/qeme", "angka belakang, 10/20/30 = x3. AUTO: hasil 1 atau angka 0") ..
  UI_Cmd("/leme", "jumlah digit, x3/x4 sesuai daftar. AUTO: hasil 2 atau 9") ..
  UI_Cmd("/lewa5 /lewa6 /lewa7", "angka belakang, 9/29 = x3, 10/20/30 = x5/x6/x7") ..
  UI_Cmd("/modeoff", "matikan semua wheel mode") ..
  UI_Text("`7Spin asli tampil `2[REAL]`7, spin palsu `4[FAKE]`7. Fast Wheel Auto nyala otomatis saat script jalan.") ..
  UI_Gap() ..

  UI_Section(32, "Wrench Mode") ..
  UI_Cmd("/wrench", "buka menu wrench mode") ..
  UI_Cmd("/wpull", "wrench pemain = Pull") ..
  UI_Cmd("/wkick", "wrench pemain = Kick") ..
  UI_Cmd("/wban", "wrench pemain = World Ban") ..
  UI_Cmd("/woff", "matikan wrench mode") ..
  UI_Text("`7Aksi wrench hanya jalan kalau kamu punya izin di world.") ..
  UI_Gap() ..

  UI_Section(1796, "Modal dan Tools") ..
  UI_Cmd("/modal", "tampilkan modal, saldo, profit/loss") ..
  UI_Cmd("/setmodal", "jadikan saldo sekarang sebagai modal") ..
  UI_Cmd("/setmodal `9{wl}", "set modal manual (dalam WL)") ..
  UI_Cmd("/calcu", "buka dialog calculator (+ - * / dan kurung)") ..
  UI_Cmd("/calcu `9{hitungan}", "hitung & kirim ke chat. Contoh: `2/calcu 3*5") ..
  UI_Cmd("/chatlog", "toggle log chat lokal") ..
  UI_Cmd("/blockspam", "ON/OFF blok chat Spammer Slave") ..
  UI_Cmd("/blockadd `9{kata}", "tambah kata/nama yang diblok") ..
  UI_Cmd("/blockdel `9{kata}", "hapus kata dari daftar blok") ..
  UI_Cmd("/blocklist", "lihat daftar blok + jumlah terblokir") ..
  UI_Cmd("/spam", "menu teks tag chat, Pull Message, Auto Spam") ..
  UI_Gap() ..
  "\nadd_button|lonkback|Back|"

MORE =
  UI_Title(32, "`2PROXY CGT `0Menu") ..
  UI_Text("`wby `c" .. CN() .. " `7- `wpilih fitur lewat tombol di bawah") ..
  UI_Gap() ..
  "\nadd_button_with_icon|cvdlkebgl|`2Auto `0Convert|staticYellowFrame|7188||" ..
  "\nadd_button_with_icon|remeqeme|`2Wheel `0Modes|staticYellowFrame|758||" ..
  "\nadd_button_with_icon|wrenchmenu|`2Wrench `0Mode|staticYellowFrame|32||" ..
  "\nadd_button_with_icon||END_LIST|noflags|0||" ..
  "\nadd_button_with_icon|modalshow|`2Show `0Modal|staticYellowFrame|7188||" ..
  "\nadd_button_with_icon|displaymenu|`2Display `0All|staticYellowFrame|758||" ..
  "\nadd_button_with_icon||END_LIST|noflags|0||" ..
  UI_Gap() ..
  "\nadd_button|linkback|Semua Command|" ..
  "\nend_dialog|proxy|Close|"

-- menu wheel mode: dibuat fungsi supaya mode yang aktif tampil hijau
function ModeMenuDialog()
  local cur = CurrentWheelMode()
  local function btn(id, label, key)
    local c = (cur == key) and "`2" or "`w"
    return "\nadd_button_with_icon|" .. id .. "|" .. c .. label .. "|staticYellowFrame|758||"
  end
  return "\nadd_quick_exit|" ..
    UI_Title(32, "`2Wheel `0Modes") ..
    UI_Stat("Mode aktif", (cur == "OFF") and "`4OFF" or ("`2" .. cur)) ..
    UI_Text("`7Tombol hijau = mode yang sedang aktif.") ..
    UI_Gap() ..
    btn("mreme", "Reme", "REME") ..
    btn("mqeme", "Qeme", "QEME") ..
    btn("mleme", "Leme", "LEME") ..
    btn("mlewa5", "Lewa5", "LEWA5") ..
    btn("mlewa6", "Lewa6", "LEWA6") ..
    btn("mlewa7", "Lewa7", "LEWA7") ..
    "\nadd_button_with_icon|mmodeoff|`4Matikan `0Semua|staticYellowFrame|32||" ..
    "\nadd_button_with_icon||END_LIST|noflags|0||" ..
    UI_Gap() ..
    "\nadd_button|lonkback|Back|"
end

-- ========== STATE ==========
local cbgl = true    -- auto-convert saat telephone dial (default ON saat script jalan)
reme, qeme, leme = false, false, false
lewa5, lewa6, lewa7 = false, false, false
FastWheelAuto = true -- default ON: begitu script jalan, hasil spin langsung ditampilkan
                     -- hanya sebagai angka polos, tanpa mode REME/QEME/LEME/LEWA

-- ========== REME / QEME / LEME (spin milik sendiri) ==========
function remefunc(number)
  local num1 = math.floor(number / 10)
  local num2 = number % 10
  local digit = (num1 + num2) % 10
  local multiplier = (number == 19 or number == 28 or number == 0) and "x3" or ""
  -- Daftar AUTO khusus Reme Mode.
  local auto = (digit == 1)
  return digit, multiplier, auto
end

function qemefunc(number)
  local digit = number % 10
  local multiplier = (number == 10 or number == 20 or number == 30) and "x3" or ""
  -- Daftar AUTO khusus Qeme Mode.
  local auto = (digit == 1 or number == 0)
  return digit, multiplier, auto
end

function lemefunc(number)
  local num1 = math.floor(number / 10)
  local num2 = number % 10
  local digit = (num1 + num2) % 10
  local multiplier = ""

  if number == 1 or number == 10 or number == 29 then
    multiplier = "x3"
  elseif number == 19 or number == 28 or number == 0 then
    multiplier = "x4"
  end

  -- Daftar AUTO khusus Leme Mode.
  local auto = (digit == 2 or digit == 9)

  return digit, multiplier, auto
end

function lewafunc(number, multiplierValue)
  local digit = number % 10
  local multiplier = ""
  local auto = false

  if number == 9 or number == 29 then
    multiplier = "x3"
  elseif number == 10 or number == 20 or number == 30 then
    multiplier = "x" .. tostring(multiplierValue)
  end

  -- Daftar AUTO khusus tiap mode LEWA.
  if multiplierValue == 5 then
    auto = (number == 1 or number == 21 or number == 31 or
            number == 11 or number == 0)
  elseif multiplierValue == 6 then
    auto = (number == 1 or number == 21 or number == 31 or
            number == 11 or number == 22 or number == 12 or
            number == 32 or number == 2 or number == 0)
  elseif multiplierValue == 7 then
    auto = (number == 1 or number == 21 or number == 31 or
            number == 11 or number == 22 or number == 12 or
            number == 32 or number == 2 or number == 0 or
            number == 3 or number == 33 or number == 23 or
            number == 13)
  end

  return digit, multiplier, auto
end

function ModeLabel(num)
  local mode, digit, multiplier, auto, autoColor

  if reme then
    mode = "REME"
    digit, multiplier, auto = remefunc(num)
    autoColor = "`4" -- merah
  elseif qeme then
    mode = "QEME"
    digit, multiplier, auto = qemefunc(num)
    autoColor = "`4" -- merah
  elseif leme then
    mode = "LEME"
    digit, multiplier, auto = lemefunc(num)
    autoColor = "`4" -- merah
  elseif lewa5 then
    mode = "LEWA5"
    digit, multiplier, auto = lewafunc(num, 5)
    autoColor = "`e" -- kuning
  elseif lewa6 then
    mode = "LEWA6"
    digit, multiplier, auto = lewafunc(num, 6)
    autoColor = "`e" -- kuning
  elseif lewa7 then
    mode = "LEWA7"
    digit, multiplier, auto = lewafunc(num, 7)
    autoColor = "`e" -- kuning
  else
    return ""
  end

  -- REAL ditambahkan satu kali oleh HandleOwnSpin; jangan gandakan di sini.
  local result = "`b[`0" .. mode .. ": (" .. tostring(digit) .. ")`b]"
  if multiplier ~= "" then
    result = result .. " `2[" .. multiplier .. "]"
  end
  if auto then
    result = result .. " " .. autoColor .. "[AUTO]"
  end
  return result
end

function HandleRemeQeme(str)
  local modes = {
    { command = "/reme", button = "mreme", name = "REME", key = "reme" },
    { command = "/qeme", button = "mqeme", name = "QEME", key = "qeme" },
    { command = "/leme", button = "mleme", name = "LEME", key = "leme" },
    { command = "/lewa5", button = "mlewa5", name = "LEWA5", key = "lewa5" },
    { command = "/lewa6", button = "mlewa6", name = "LEWA6", key = "lewa6" },
    { command = "/lewa7", button = "mlewa7", name = "LEWA7", key = "lewa7" }
  }

  for _, mode in ipairs(modes) do
    if str:find(mode.command, 1, true) or str:find("buttonClicked|" .. mode.button, 1, true) then
      reme, qeme, leme, lewa5, lewa6, lewa7 = false, false, false, false, false, false
      if mode.key == "reme" then reme = true
      elseif mode.key == "qeme" then qeme = true
      elseif mode.key == "leme" then leme = true
      elseif mode.key == "lewa5" then lewa5 = true
      elseif mode.key == "lewa6" then lewa6 = true
      elseif mode.key == "lewa7" then lewa7 = true end
      ProxyOverlay("`2Enabled `0" .. mode.name .. " Mode")
      Msg("`2Enabled `0" .. mode.name .. " Mode")
      return true
    end
  end

  if str:find("/modeoff", 1, true) or str:find("buttonClicked|mmodeoff", 1, true) then
    reme, qeme, leme, lewa5, lewa6, lewa7 = false, false, false, false, false, false
    ProxyOverlay("`4Semua mode nonaktif")
    Msg("`4Semua mode nonaktif")
    return true
  end
  return false
end

-- ========== WARNA ANGKA ROULETTE (0-36), berlaku di SEMUA mode ==========
local RouletteRed = {
  [1]=true,[3]=true,[5]=true,[7]=true,[9]=true,[12]=true,[14]=true,[16]=true,
  [18]=true,[19]=true,[21]=true,[23]=true,[25]=true,[27]=true,[30]=true,
  [32]=true,[34]=true,[36]=true
}
local RouletteBlack = {
  [2]=true,[4]=true,[6]=true,[8]=true,[10]=true,[11]=true,[13]=true,[15]=true,
  [17]=true,[20]=true,[22]=true,[24]=true,[26]=true,[28]=true,[29]=true,
  [31]=true,[33]=true,[35]=true
}
function RouletteColor(number)
  if number == 0 then return "`2" end          -- hijau
  if RouletteRed[number] then return "`4" end   -- merah
  if RouletteBlack[number] then return "`b" end -- hitam
  return "`w"
end

SpinSeen = {}
SPIN_DEDUPE_MS = 2000 -- jeda anti-duplikat bubble spin (ms)

-- dipanggil dari OnVariant, HANYA memproses talk bubble milik karakter sendiri
function HandleOwnSpin(v1, v2, v3)
  -- Fast Wheel: proses event spin dari SEMUA player yang terlihat oleh client.
  -- Tidak memakai Sleep/timer; hasil diproses langsung saat OnTalkBubble diterima.
  local modeOn = reme or qeme or leme or lewa5 or lewa6 or lewa7
  if not (modeOn or FastWheelAuto) then return false end
  if v1 ~= "OnTalkBubble" then return false end
  if v2 == nil or not v3 then return false end

  local bubble = tostring(v3)
  if not bubble:find("spun the wheel", 1, true) then return false end

  -- Baca angka hasil (kalau ada). Buang kode warna/format dulu; jangan ambil digit
  -- paling belakang karena kode warna seperti !4 bisa terbaca sebagai hasil 4.
  local numPart = nil
  local raw = bubble:match("and got%s+(.+)")
  if raw then
    local cleaned = raw:gsub("`.", ""):gsub("!%d", "")
                     :gsub("!%]", ""):gsub("%]", "")
                     :gsub("^%s+", "")
    -- Hasil roulette adalah angka pertama setelah frasa "and got".
    numPart = tonumber(cleaned:match("^(%d+)"))
  end

  -- ANTI-DOUBLE: server bisa mengirim bubble spin yang sama 2x untuk 1 spin.
  -- Kalau netid + angka yang sama datang lagi dalam SPIN_DEDUPE_MS, tahan duplikatnya.
  do
    local key = tostring(v2) .. "|" .. tostring(numPart or bubble)
    local now = AT_Now or 0
    local last = SpinSeen[key]
    if last ~= nil and (now - last) <= SPIN_DEDUPE_MS then
      return true -- duplikat: tahan, jangan tampilkan lagi
    end
    SpinSeen[key] = now
  end

  -- FAKE SPIN: bubble yang meniru pesan spin tapi bukan hasil asli server -> [FAKE] merah.
  if IsFakeSpin(bubble, numPart) then
    local fakeText = "`4[FAKE]"
    if numPart ~= nil then fakeText = fakeText .. " `4(" .. tostring(numPart) .. ")" end
    SendVariant({ v0 = "OnTalkBubble", v1 = v2, v2 = fakeText })
    return true -- tahan bubble palsu agar tidak terlihat sebagai spin asli
  end

  if numPart == nil then return false end

  -- Warna angka hasil spin: merah/hitam/hijau sesuai nomor roulette, berlaku di semua mode.
  local numColor = RouletteColor(numPart)

  local resultText
  if modeOn then
    -- Salah satu mode REME/QEME/LEME/LEWA aktif -> tampilan lengkap dengan label mode.
    local label = ModeLabel(numPart)
    if label == "" then return false end
    resultText = "`2[REAL] " .. numColor .. "(" .. tostring(numPart) .. ") " .. label
  else
    -- FastWheelAuto (default): spin asli -> [REAL] + angka hasil spin.
    resultText = "`2[REAL] " .. numColor .. "(" .. tostring(numPart) .. ")"
  end

  -- Bubble hasil lokal ditampilkan di atas karakter player yang melakukan spin.
  -- Ini hanya tampilan di client sendiri, bukan mengubah hasil/broadcast server.
  SendVariant({ v0 = "OnTalkBubble", v1 = v2, v2 = resultText })
  return true -- tahan bubble wheel asli agar tidak dobel di client sendiri
end

-- ========== ANTI-FAKE: bedakan spin roulette asli vs bubble palsu ==========
-- Pesan asli dari server tidak mengandung karakter "<" / ">" literal.
function LooksFake(bubbleText)
  local t = tostring(bubbleText)
  return t:find("<") ~= nil and t:find(">") ~= nil
end

-- Spin dianggap FAKE kalau salah satu terpenuhi:
--  1. mengandung karakter "<" dan ">" (sisa injeksi)
--  2. angka hasil di luar jangkauan roulette (0-36)
--  3. frasa "spun the wheel" / "and got" muncul lebih dari sekali (pesan ditempel/ditiru)
function IsFakeSpin(bubbleText, number)
  local t = tostring(bubbleText)
  if LooksFake(t) then return true end
  if number ~= nil and (number < 0 or number > 36) then return true end
  local _, spunCount = t:gsub("spun the wheel", "")
  local _, gotCount = t:gsub("and got", "")
  if spunCount > 1 or gotCount > 1 then return true end
  return false
end

-- ========== CHAT LOG (lokal saja) ==========
ChatLogEnabled = false
SpamEnabled = false
SpamMessage = ""
SpamElapsed = 0
SpamInterval = 10000 -- default 10 detik; minimum 1 detik

-- ========== CHAT TAG ==========
-- Tiap kamu chat biasa (bukan command "/"), otomatis jadi:
--     <tag> `0<pesan>      (pesan berwarna putih)
-- Teks tag diubah lewat /spam.
ChatTagEnabled = true
ChatTagText    = "`4[`9PROXY `2XPII`4]"

-- bersihkan teks untuk dialog / chat (tanpa "|" dan baris baru)
function ChatClean(t)
  t = tostring(t or ""):gsub("|", " "):gsub("\n", " ")
  t = t:gsub("^%s+", ""):gsub("%s+$", "")
  return t
end

-- return true kalau chat asli harus ditahan (sudah dikirim ulang dengan tag)
function TagChat(text)
  if InternalSend then return false end
  local seen = InternalSent[text]
  if seen ~= nil then
    InternalSent[text] = nil
    if ((AT_Now or 0) - seen) <= 3000 then return false end
  end
  if not ChatTagEnabled then return false end

  local tag = ChatClean(ChatTagText)
  if tag == "" then return false end
  if text:sub(1, #tag) == tag then return false end -- sudah ada tag

  -- tag berwarna sesuai teks tag, pesan selalu putih (`0)
  local msg = tag .. " `0" .. text
  RawSend(msg)
  return true
end

function StartSpam(message, intervalSeconds)
  if not message or message == "" then
    ProxyOverlay("`4Pesan spam kosong")
    return
  end
  local seconds = tonumber(intervalSeconds) or 10
  seconds = math.floor(seconds)
  if seconds < 1 then seconds = 1 end
  if seconds > 3600 then seconds = 3600 end
  SpamInterval = seconds * 1000
  SpamMessage = tostring(message)
  SpamEnabled = true
  SpamElapsed = 0
  ProxyOverlay("`2Auto Spam ON `w(jeda " .. tostring(seconds) .. " detik). Gunakan Stop Spam untuk berhenti")
end

function StopSpam()
  SpamEnabled = false
  SpamElapsed = 0
  ProxyOverlay("`4Auto Spam OFF")
end

-- ========== MENU /spam (Chat Tag + Pull Message + Auto Spam) ==========
function SpamDialog()
  local intervalSeconds = math.floor((tonumber(SpamInterval) or 10000) / 1000)
  local tag = ChatClean(ChatTagText)
  local d = UI_Title(758, "`2SPAM MENU `0by `c" .. CN() .. "") ..

    UI_Section(758, "Chat Tag") ..
    UI_Stat("Tag chat", ONOFF(ChatTagEnabled)) ..
    UI_Text("`7Tiap kamu chat, otomatis diberi tag di depan dan pesan berwarna putih.") ..
    UI_Text("`7Contoh: " .. tag .. " `0halo") ..
    "\nadd_text_input|chat_tag|Teks Tag|" .. tag .. "|40|" ..
    "\nadd_button|tag_toggle|`wTag chat: " .. ONOFF(ChatTagEnabled) .. "|" ..
    UI_Gap() ..

    UI_Section(32, "Pull Message") ..
    UI_Stat("Status", ONOFF(PullMsgEnabled)) ..
    UI_Text("`7Pesan otomatis setelah Pull. Pakai `9{name} `7untuk nama pemain.") ..
    "\nadd_text_input|pull_message|Pesan Pull|" .. ChatClean(PullMsgText) .. "|120|" ..
    "\nadd_button|pm_toggle|`wPull Message: " .. ONOFF(PullMsgEnabled) .. "|" ..
    UI_Gap() ..

    UI_Section(758, "Auto Spam") ..
    UI_Stat("Status", ONOFF(SpamEnabled)) ..
    UI_Stat("Jeda", "`9" .. tostring(intervalSeconds) .. " detik") ..
    UI_Text("`7Isi pesan dan jeda (minimal 1 detik), lalu tekan Mulai.") ..
    "\nadd_text_input|spam_message|Pesan Spam|" .. ChatClean(SpamMessage) .. "|120|" ..
    "\nadd_text_input|spam_interval|Jeda (detik)|" .. tostring(intervalSeconds) .. "|5|" ..
    "\nadd_button|spam_start|`2Mulai Spam|" ..
    "\nadd_button|spam_stop|`4Stop Spam|" ..
    UI_Gap() ..

    "\nadd_button|spam_save|`2Simpan|" ..
    "\nadd_button|spam_close|Tutup|" ..
    "\nend_dialog|spamdlg|Close|"
  SendVariant({ v0 = "OnDialogRequest", v1 = d })
end

local function DlgField(str, name)
  local v = str:match(name .. "|([^\n]*)")
  if v then v = v:gsub("|$", "") end
  return v
end

-- baca semua kolom dialog tiap tombol ditekan, jadi apa yang sudah diketik tidak hilang
local function SaveSpamFields(str)
  local tag = DlgField(str, "chat_tag")
  if tag ~= nil then ChatTagText = ChatClean(tag) end

  local pm = DlgField(str, "pull_message")
  if pm ~= nil then
    pm = ChatClean(pm)
    if pm ~= "" then PullMsgText = pm end
  end

  local sm = DlgField(str, "spam_message")
  if sm ~= nil then SpamMessage = ChatClean(sm) end

  local iv = tonumber(DlgField(str, "spam_interval") or "")
  if iv then
    iv = math.floor(iv)
    if iv < 1 then iv = 1 end
    if iv > 3600 then iv = 3600 end
    SpamInterval = iv * 1000
  end
end

-- return true kalau packet harus ditahan
function HandleSpamDialog(str)
  if str:find("buttonClicked|wmpmsg", 1, true) or str:match("text|/spam%s*$") then
    SpamDialog()
    return true
  end
  if not str:find("dialog_name|spamdlg", 1, true) then return false end

  SaveSpamFields(str)

  if str:find("buttonClicked|spam_start", 1, true) then
    StartSpam(SpamMessage, (tonumber(SpamInterval) or 10000) / 1000)
    SpamDialog()
  elseif str:find("buttonClicked|spam_stop", 1, true) then
    StopSpam()
    SpamDialog()
  elseif str:find("buttonClicked|tag_toggle", 1, true) then
    ChatTagEnabled = not ChatTagEnabled
    ProxyOverlay(ChatTagEnabled and "`2Chat Tag ON" or "`4Chat Tag OFF")
    SpamDialog()
  elseif str:find("buttonClicked|pm_toggle", 1, true) then
    PullMsgEnabled = not PullMsgEnabled
    ProxyOverlay(PullMsgEnabled and "`2Pull Message ON" or "`4Pull Message OFF")
    SpamDialog()
  elseif str:find("buttonClicked|spam_save", 1, true) then
    ProxyOverlay("`2Pengaturan tersimpan")
    SpamDialog()
  end
  return true
end

function SpamTick()
  if not SpamEnabled then return end
  SpamElapsed = SpamElapsed + 1000
  if SpamElapsed >= SpamInterval then
    SpamElapsed = 0
    if SpamMessage ~= "" then Msg(SpamMessage) end
  end
end

function GetNameByNetID(netid)
  local me = SafeCall(GetLocal)
  if me and tostring(netid) == tostring(me.netID) then
    return me.name or ("netid " .. tostring(netid))
  end
  local p = SafeCall(GetPlayer, tonumber(netid))
  if p and p.name then return p.name end
  return "netid " .. tostring(netid)
end

-- catat siapa saja yang ngetik apa, HANYA ke console kamu sendiri
function HandleChatLog(v1, v2, v3)
  if not ChatLogEnabled then return end
  if v1 ~= "OnTalkBubble" then return end
  if not v3 or v3 == "" then return end
  local name = GetNameByNetID(v2)
  ProxyLog("`w[`bChat`w] " .. name .. ": " .. tostring(v3))
end

-- ========== PULL MESSAGE ==========
-- Setelah kamu pull pemain (Wrench Mode = Pull), kirim pesan chat otomatis.
-- Placeholder {name} diganti dengan nama pemain yang di-pull.
-- Diatur lewat menu /spam (bagian Pull Message).
PullMsgEnabled = true
PullMsgText = "`2GAS"
PullMsgCooldown = 1500     -- ms, cegah chat beruntun kalau wrench cepat
PullMsgLastSent = -100000

function PullMessageSend(nid)
  if not PullMsgEnabled or PullMsgText == "" then return end
  local now = AT_Now or 0
  if (now - PullMsgLastSent) < PullMsgCooldown then return end
  PullMsgLastSent = now
  local name = GetNameByNetID(nid)
  name = tostring(name):gsub("`.", "")  -- buang kode warna dari nama
  local text = PullMsgText:gsub("{name}", function() return name end)
  Msg(text)
end

-- ========== WRENCH MODE (pull / kick / ban) ==========
-- Wrench pemain lain -> langsung kirim tombol yang sama seperti di popup wrench.
-- Server yang menentukan boleh/tidaknya (harus punya izin di world).
-- Nama tombol memakai standar Growtopia (pull / kick / worldban).
WrenchMode = "pull"       -- nil | "pull" | "kick" | "ban"  (default: Pull ON saat script jalan)
WrenchButton = { pull = "pull", kick = "kick", ban = "worldban" }
WrenchLabel  = { pull = "`2PULL", kick = "`6KICK", ban = "`4WORLD BAN" }

function SetWrenchMode(m)
  WrenchMode = m
  if m then
    ProxyOverlay("`2Wrench Mode: " .. WrenchLabel[m])
    ProxyLog("Wrench Mode: " .. WrenchLabel[m] .. " `w(wrench pemain untuk eksekusi)")
  else
    ProxyOverlay("`4Wrench Mode OFF")
    ProxyLog("`4Wrench Mode OFF")
  end
end

function WrenchMenuDialog()
  local cur = WrenchMode and WrenchLabel[WrenchMode] or "`4OFF"
  -- label dibuat pendek & sama panjang supaya ukuran font semua tombol sama
  local function lbl(mode, text)
    return (WrenchMode == mode and "`2" or "`w") .. text
  end
  return UI_Title(32, "`2Wrench `0Mode") ..
    UI_Stat("Mode sekarang", cur) ..
    UI_Text("`7Pilih mode, lalu wrench pemain di world. Server tetap cek izin kamu.") ..
    UI_Gap() ..
    UI_Text("`2Pull `7- `wtarik pemain ke posisimu") ..
    UI_Text("`6Kick `7- `wkeluarkan pemain dari world") ..
    UI_Text("`4Ban `7- `wworld ban pemain") ..
    UI_Text("`wOff `7- `wwrench normal") ..
    UI_Gap() ..
    "\nadd_button_with_icon|wmpull|" .. lbl("pull", "Pull") .. "|staticYellowFrame|32||" ..
    "\nadd_button_with_icon|wmkick|" .. lbl("kick", "Kick") .. "|staticYellowFrame|32||" ..
    "\nadd_button_with_icon|wmban|" .. lbl("ban", "Ban") .. "|staticYellowFrame|32||" ..
    "\nadd_button_with_icon|wmoff|" .. lbl(nil, "Off") .. "|staticYellowFrame|32||" ..
    "\nadd_button_with_icon|wmpmsg|`2Pull `0Msg|staticYellowFrame|758||" ..
    "\nadd_button_with_icon||END_LIST|noflags|0||" ..
    UI_Gap() ..
    "\nadd_button|lonkback|Back|" ..
    "\nend_dialog|wrenchdlg|Close|"
end

-- ========== AUTO VIEW INVENTORY (setelah Pull) ==========
-- Setelah Pull, otomatis meminta data View Inventory, membaca jumlah lock,
-- lalu menahan dialog inventory agar tidak tampil di layar.
-- Command: /vi (on/off)  /vilist (riwayat)
-- klik View Inventory manual sekali: nama tombolnya akan tercatat di console,
-- lalu ganti ViewInvButton di bawah.
ViewInvEnabled = true
ViewInvQuiet = true        -- true = tidak ada log progres [ViewInv] saat Pull (hanya error & hasil balance)
ViewInvHoldUntil = 0       -- jendela waktu: dialog inventory/popup profil nyasar tetap ditahan
PullHoldUntil = 0          -- tiap Pull: tahan jendela inventory/popup profil (tidak tergantung /vi)
function InvLikeDialog(v2)
  return v2:find("'s Inventory", 1, true) ~= nil
    or v2:find("Rented Clothes", 1, true) ~= nil
    or v2:find("Gem Locks in the Bank", 1, true) ~= nil
    or v2:find("View Inventory", 1, true) ~= nil
    or IsProfilePopup(v2)
end
-- Hasil balance (log + overlay) TIDAK boleh dikirim dari dalam hook OnVariant:
-- SendVariant di dalam hook membuat return true untuk dialog inventory tidak
-- berlaku (jendela tetap tampil). Jadi hasil ditaruh di outbox dan dikirim
-- dari loop utama (ViewInvFlush).
ViewInvOutbox = {}
ViewInvResults = {}
function ViewInvDefer(kind, text)
  ViewInvOutbox[#ViewInvOutbox + 1] = { k = kind, t = text }
end
function ViewInvFlush()
  if #ViewInvResults > 0 then
    local res = ViewInvResults
    ViewInvResults = {}
    for i = 1, #res do
      local ok, err = pcall(ViewInvFinish, res[i].job, res[i].d)
      if not ok then pcall(ProxyLog, "`4ViewInv error: `w" .. tostring(err)) end
    end
  end
  if #ViewInvOutbox == 0 then return end
  local box = ViewInvOutbox
  ViewInvOutbox = {}
  for i = 1, #box do
    if box[i].k == "overlay" then pcall(ProxyOverlay, box[i].t)
    else pcall(ProxyLog, box[i].t) end
  end
end
function ViewInvInfo(msg)
  if not ViewInvQuiet then ProxyLog(msg) end
end
ViewInvButton = "viewinv"
ViewInvTimeout = 6000      -- ms, batas tunggu dialog inventory
ViewInvReopenDelay = 250   -- ms jeda setelah Pull sebelum buka popup profil (dulu 700; naikkan kalau popup sering gagal)
ViewInvQueue = {}
ViewInvLearned = false     -- true kalau nama tombol sudah dipelajari dari popup profil
ViewInvLearn = nil         -- { nid, t } menunggu popup profil untuk dipelajari
ViewInvHistory = {}
ViewInvMax = 15

ViewInvItems = {
  { id = 242,   key = "WL",  name = "World Lock",     v = 1 },
  { id = 1796,  key = "DL",  name = "Diamond Lock",   v = 100 },
  { id = 7188,  key = "BGL", name = "Blue Gem Lock",  v = 10000 },
  { id = 11550, key = "BLK", name = "Black Gem Lock", v = 1000000 },
}

function FmtNum(n)
  local s = tostring(math.floor(n))
  local out = ""
  while #s > 3 do
    out = "," .. s:sub(-3) .. out
    s = s:sub(1, #s - 3)
  end
  return s .. out
end

ViewInvCandidates = { "view_inventory", "viewinventory", "viewinv", "view_inv",
                      "inventory", "inv", "showinventory", "view_inventory_button" }
ViewInvTemplate = nil      -- paket asli dari klik manual View Inventory
ViewInvSending = false
ViewInvLast = nil
-- State machine: wait for the target profile popup, pull, reopen profile,
-- then request View Inventory. This avoids sending viewinv before popup exists.
ViewInvPullPending = nil
ViewInvInternalWrench = false

-- Alur baru (v7):
--   1) wrench pemain -> Pull langsung dikirim (wrench asli diblok, popup tidak muncul)
--   2) tunggu 700 ms, wrench lagi (internal) untuk membuka popup profil
--   3) popup profil ditahan (tidak tampil), klik View Inventory
--   4) dialog inventory dibaca -> tampil "Balance: ... Black, Champ: ..."
-- Catatan: dialog yang DITERIMA client memakai "end_dialog|popup", bukan "dialog_name|popup"
-- (itu hanya format paket yang DIKIRIM). Itu penyebab Pull dulu tidak jalan.
function IsProfilePopup(v2)
  if not v2 then return false end
  if v2:find("end_dialog|popup", 1, true) then return true end
  if v2:find("dialog_name|popup", 1, true) then return true end
  return false
end

-- Antrian job: kalau kamu pull banyak player cepat-cepat, tiap player dicek balance
-- satu per satu (tidak saling menimpa lagi).
ViewInvJobs = {}

function ViewInvBusy()
  return ViewInvPullPending ~= nil or #ViewInvJobs > 0
end

function ViewInvEnqueue(nid, name)
  nid = tonumber(nid)
  if not nid then return end
  local cur = ViewInvPullPending
  if cur and cur.nid == nid and cur.stage ~= "await_inv" then return end
  for _, j in ipairs(ViewInvJobs) do
    if j.nid == nid then return end
  end
  ViewInvHoldUntil = (AT_Now or 0) + 10000
  ViewInvJobs[#ViewInvJobs + 1] = {
    nid = nid, name = name, stage = "wait_reopen", nextAt = (AT_Now or 0) + ViewInvReopenDelay
  }
end

function ViewInvNextJob()
  local n = #ViewInvJobs
  if n == 0 then return nil end
  local first = ViewInvJobs[1]
  for i = 1, n - 1 do ViewInvJobs[i] = ViewInvJobs[i + 1] end
  ViewInvJobs[n] = nil
  return first
end

function ViewInvPullPopup(v1, v2)
  if v1 ~= "OnDialogRequest" or not v2 or not ViewInvPullPending then return false end
  local job = ViewInvPullPending
  if job.stage ~= "inventory_popup" then return false end
  if not IsProfilePopup(v2) then return false end

  -- pastikan popup ini milik pemain yang kita pull
  local pnid = v2:match("embed_data|netID|(%-?%d+)")
  if pnid and tonumber(pnid) ~= job.nid then return true end -- popup job lain: tahan juga

  -- nama tombol View Inventory diambil dari popup kalau ada
  local b = v2:match("add_button|([^|\n]+)|[^|\n]*View Inventory")
  if b then
    ViewInvButton = b
    ViewInvLearned = true
  else
    b = ViewInvButton or "viewinv"
  end

  local pkt = "action|dialog_return\ndialog_name|popup\nnetID|" ..
    tostring(job.nid) .. "|\nbuttonClicked|" .. b
  ViewInvQueue[#ViewInvQueue + 1] = {
    nid = job.nid, t = AT_Now or 0, name = job.name
  }
  job.stage = "await_inv"
  job.nextAt = (AT_Now or 0) + 3000
  ViewInvLast = nil   -- permintaan baru: jangan dianggap duplikat hasil sebelumnya
  ViewInvHoldUntil = (AT_Now or 0) + 6000
  ViewInvSending = true
  pcall(SendPacket, 2, pkt)
  ViewInvSending = false
  ViewInvInfo("`2[ViewInv] Membuka inventory `9" .. tostring(job.name) .. "`2...")
  return true -- tahan popup profil
end

function ViewInvPullStep()
  local now = AT_Now or 0
  local job = ViewInvPullPending
  if not job then
    job = ViewInvNextJob()
    if not job then return end
    ViewInvPullPending = job
  end

  if job.stage == "await_inv" then
    if now > (job.nextAt or 0) then ViewInvPullPending = nil end
    return
  end

  if job.stage == "inventory_popup" then
    if now > (job.nextAt or 0) then
      -- popup tidak datang: langsung minta inventory tanpa popup
      ProxyLog("`4[ViewInv] Popup profil tidak diterima, minta inventory langsung.")
      job.stage = "await_inv"
      job.nextAt = now + 3000
      pcall(ViewInvRequest, job.nid)
    end
    return
  end

  if job.stage ~= "wait_reopen" then ViewInvPullPending = nil return end
  if now < (job.nextAt or 0) then return end

  -- Pull sudah dikirim; buka popup profil untuk membaca inventory.
  job.stage = "inventory_popup"
  job.nextAt = now + 2500
  job.wrenchSeen = false
  ViewInvInternalWrench = true
  local ok = pcall(SendPacket, 2, "action|wrench\nnetid|" .. tostring(job.nid))
  ViewInvInternalWrench = false
  if not ok then
    ViewInvPullPending = nil
    ProxyLog("`4[ViewInv] Tidak bisa membuka popup profil.")
  end
end

function ViewInvRequest(nid)
  if not ViewInvEnabled then return end
  local now = AT_Now or 0
  ViewInvQueue[#ViewInvQueue + 1] = { nid = nid, t = now, name = GetNameByNetID(nid) }
  local pkt
  if ViewInvTemplate then
    -- tiru persis paket klik manual, ganti netID saja
    pkt = ViewInvTemplate:gsub("netID|%-?%d+", function() return "netID|" .. tostring(nid) end)
  else
    pkt = "action|dialog_return\ndialog_name|popup\nnetID|" .. nid ..
      "|\nbuttonClicked|" .. ViewInvButton
  end
  ViewInvLast = nil
  ViewInvInfo("`wViewInv: minta inventory `9" .. tostring(GetNameByNetID(nid)) .. " `w(tombol: `9" .. ViewInvButton .. "`w)")
  ViewInvSending = true
  if ViewInvTemplate or ViewInvLearned then
    pcall(SendPacket, 2, pkt)
  else
    -- nama tombol belum diketahui: coba beberapa kandidat (yang salah diabaikan server)
    for _, b in ipairs(ViewInvCandidates) do
      pcall(SendPacket, 2, "action|dialog_return\ndialog_name|popup\nnetID|" .. nid ..
        "|\nbuttonClicked|" .. b)
    end
  end
  ViewInvSending = false
end

-- belajar dari klik manual "View Inventory" di popup profil
function ViewInvLearnFromClick(str)
  if ViewInvSending then return end
  if not str:find("dialog_name|popup", 1, true) then return end
  local b = str:match("buttonClicked|([^\n|]+)")
  if not b then return end
  if b:lower():find("inv", 1, true) then
    ViewInvButton = b
    ViewInvLearned = true
    ViewInvTemplate = str
    ViewInvInfo("`2Tombol View Inventory dipelajari dari klik manual: `w" .. b)
  end
end

-- parse satu baris item inventory.
-- Toleran: nama frame bebas (staticframe / staticBlueFrame / dst) dan jumlah
-- boleh kosong (item tunggal biasanya tanpa angka) -> dihitung 1.
function ViewInvParseLine(line)
  local nm, itemId, amount = line:match(
    "^%s*add_button_with_icon|[^|]*|([^|]*)|[^|]*[Ff]rame[^|]*|(%d+)|(%d*)|"
  )
  if not itemId then return nil end
  local n = 1
  if amount ~= "" then n = tonumber(amount) or 1 end
  return nm, itemId, n
end

-- ambil jumlah item dari teks dialog inventory
function ViewInvCount(d, it)
  do
    local keep = {}
    for line in tostring(d):gmatch("[^\n]+") do
      if not line:find("in the Bank", 1, true) then keep[#keep + 1] = line end
    end
    d = table.concat(keep, "\n")
  end
  -- Format dialog View Inventory CGT:
  -- add_button_with_icon||Nama Item|staticframe|ITEM_ID|JUMLAH|
  -- Contoh: add_button_with_icon||CreativePS Diamond Lock|staticframe|1796|25|
  -- Teks "Blue Gem Locks in the Bank" tidak dihitung sebagai BGL backpack.
  local id = tostring(it.id)

  for line in tostring(d):gmatch("[^\n]+") do
    local _, itemId, amount = ViewInvParseLine(line)
    if itemId == id and amount then
      return amount
    end
  end

  -- Fallback untuk format dialog versi client lain.
  local patterns = {
    "item|" .. id .. "|(%d+)",
    "item_count|" .. id .. "|(%d+)",
    "inventory|" .. id .. "|(%d+)",
    "add_item|" .. id .. "|(%d+)",
    "rame|" .. id .. "|(%d+)",
    "|" .. id .. "|(%d+)",
  }
  for _, pat in ipairs(patterns) do
    local c = d:match(pat)
    if c then return tonumber(c) or 0 end
  end

  local c = d:match(it.name .. "[^%d\n]-%((%d+)%)")
  if c then return tonumber(c) or 0 end
  return 0
end

-- Item "Champ": dicari lewat ID (kalau diisi) atau lewat nama item di dialog inventory.
-- Kalau ketahuan ID-nya, isi ChampItemId (contoh: ChampItemId = 1234).
ChampItemId = nil
ChampNameKey = "champagne"       -- nama item di inventory (huruf besar/kecil bebas)
ChampExclude = {}                -- nama yang mengandung kata ini TIDAK dihitung (kosong = tidak ada)
ChampValue = 0                   -- nilai 1 Champ dalam WL; isi kalau Champ mau ikut dihitung di Balance

-- cek apakah satu item inventory adalah Champ
function IsChampItem(nm, itemId)
  if itemId and ChampItemId and tonumber(itemId) == ChampItemId then return true end
  local low = tostring(nm or ""):lower()
  if low == "" or not low:find(ChampNameKey, 1, true) then return false end
  for _, ex in ipairs(ChampExclude) do
    if low:find(ex, 1, true) then return false end
  end
  return true
end

-- fallback parser baris-per-baris: jumlahkan SEMUA item Champ (tiap ID dihitung sekali),
-- baris "in the Bank" dilewati supaya saldo bank tidak ikut terhitung.
function ViewInvChamp(d)
  local total, seen = 0, {}
  for line in tostring(d):gmatch("[^\n]+") do
    if not line:find("in the Bank", 1, true) then
      local nm, itemId, amount = ViewInvParseLine(line)
      if nm and amount and IsChampItem(nm, itemId) and not seen[itemId] then
        seen[itemId] = true
        total = total + amount
      end
    end
  end
  return total
end

-- Ambil saldo Blue Gem Lock yang tersimpan di Bank dari dialog View Inventory.
-- Format dialog dapat berbeda antar versi client, jadi cek baris label Bank
-- dan format item button bila tersedia.
function ViewInvBank(d)
  for line in tostring(d):gmatch("[^\n]+") do
    local nm, itemId, amount = ViewInvParseLine(line)
    if nm and amount and nm:lower():find("bank", 1, true) then
      return amount
    end

    local low = line:lower()
    if low:find("blue gem locks in the bank", 1, true)
       or low:find("bgl in the bank", 1, true)
       or low:find("bank balance", 1, true) then
      local n = line:match("[Bb]ank[^%d]*(%d+)")
        or line:match("(%d+)[^%d]*[Bb]ank")
      if n then return tonumber(n) or 0 end
    end
  end
  return 0
end

-- total WL -> "0.07" (satuan Black Gem Lock, 2 desimal)
function FmtBlack(totalWL)
  local h = math.floor(totalWL / 10000 + 0.5)   -- per 0.01 Black
  local w = math.floor(h / 100)
  local f = h % 100
  return FmtNum(w) .. "." .. (f < 10 and "0" or "") .. FmtNum(f)
end

-- satu kali lewat seluruh dialog: id item -> jumlah (first match), plus Champ
function ViewInvScan(d)
  local byId, champ, found = {}, 0, false
  for nm, id, amt in tostring(d):gmatch(
    "add_button_with_icon|[^|\n]*|([^|\n]*)|[^|\n]*[Ff]rame[^|\n]*|(%d+)|(%d*)|"
  ) do
    found = true
    local n = 1
    if amt ~= "" then n = tonumber(amt) or 1 end
    if byId[id] == nil then
      byId[id] = n
      -- Champ: jumlahkan semua item Champ (tiap ID sekali), bukan hanya yang pertama
      if nm ~= "" and IsChampItem(nm, id) then champ = champ + n end
    end
  end
  return byId, champ, found
end

function ViewInvFinish(job, d)
  local counts, total = {}, 0
  local bankBGL = ViewInvBank(d)
  local byId, champ, found = ViewInvScan(d)
  for _, it in ipairs(ViewInvItems) do
    local c
    if found then c = byId[tostring(it.id)] or 0 else c = ViewInvCount(d, it) end
    counts[it.key] = c
    total = total + c * it.v
  end
  if not found then champ = ViewInvChamp(d) end
  -- Champ ikut Balance hanya kalau ChampValue diisi (> 0)
  total = total + champ * (ChampValue or 0)
  if total == 0 and champ == 0 and not found and not tostring(d):find("add_button_with_icon", 1, true) then
    ViewInvDefer("log", "`4[ViewInv] Dialog terbaca tapi tanpa data item (bukan dialog inventory?): `w" ..
      tostring(d):sub(1, 200):gsub("\n", " / "))
  end
  local nm = tostring(job.name):gsub("`.", "")
  local uid = job.uid and (" (#" .. job.uid .. ")") or ""
  local line = "`w[`bInv`w] `9" .. nm .. " `w| `9WL `w" .. FmtNum(counts.WL) ..
    " `w| `1DL `w" .. FmtNum(counts.DL) .. " `w| `eBGL `w" .. FmtNum(counts.BGL) ..
    " `w| `bBlack `w" .. FmtNum(counts.BLK) .. " `w| `2Total `w" .. FmtNum(total) .. " WL"
  ViewInvDefer("log", line)
  -- Tampilan seperti di foto: Nama (#uid)'s Balance: 0.07 Black, Champ: 0
  ViewInvDefer("overlay", "`2" .. nm .. uid .. "`w's Balance: " .. FmtBlack(total) ..
    " Black, Bank: `e" .. FmtNum(bankBGL) .. " BGL`w, Champ: `2" .. FmtNum(champ))
  table.insert(ViewInvHistory, 1, { name = nm, c = counts, total = total, champ = champ })
  while #ViewInvHistory > ViewInvMax do ViewInvHistory[#ViewInvHistory] = nil end
end

-- dipanggil dari VarHook; return true kalau dialog inventory ditahan
function ViewInvShift()
  local first = ViewInvQueue[1]
  local n = #ViewInvQueue
  for i = 1, n - 1 do ViewInvQueue[i] = ViewInvQueue[i + 1] end
  ViewInvQueue[n] = nil
  return first
end

function ViewInvOnDialog(v1, v2)
  if v1 ~= "OnDialogRequest" or not v2 then return false end
  local now = AT_Now or 0
  -- belajar nama tombol View Inventory dari popup profil pemain
  if ViewInvLearn and (now - ViewInvLearn.t) <= ViewInvTimeout and v2:find("View Inventory", 1, true) then
    local job = ViewInvLearn
    ViewInvLearn = nil
    local b = v2:match("add_button|([^|\n]+)|[^|\n]*View Inventory")
    if b then
      local changed = (b ~= ViewInvButton)
      ViewInvButton = b
      ViewInvLearned = true
      ViewInvInfo("`2Tombol View Inventory terdeteksi: `w" .. b)
      if changed then ViewInvRequest(job.nid) end
    else
      ProxyLog("`4Tombol View Inventory tidak ketemu di popup.")
    end
    return true -- tahan popup profil
  end
  -- diagnosa: lagi belajar tapi dialog yang masuk bukan popup profil
  if ViewInvLearn and (now - ViewInvLearn.t) <= ViewInvTimeout and not v2:find("Inventory", 1, true) then
    ViewInvInfo("`9[ViewInv] dialog masuk saat belajar: `w" .. v2:sub(1, 300):gsub("\n", " / "))
  end
  -- dialog inventory pemain lain: judulnya "<nama> (#uid)'s Inventory"
  -- CATATAN: hook OnVariant dibatasi 20 ms. Di sini hanya deteksi murah; parsing berat
  -- dilakukan di loop utama (ViewInvFlush), bukan di hook.
  local head = v2:sub(1, 1500)
  local title = head:match("add_label_with_icon|big|([^|\n]-)'s Inventory")
  local low = v2:sub(1, 4000):lower()
  -- deteksi luas: judul "'s Inventory", atau teks khas dialog inventory pemain
  -- ("Rented Clothes" / "Gem Locks in the Bank"), atau daftar frame + kata inventory.
  -- popup profil (punya tombol "View Inventory") juga berisi END_LIST/frame/inventor,
  -- jangan sampai salah dikira dialog inventory (hasilnya jadi 0 semua).
  local isProfile = IsProfilePopup(v2) or (v2:find("View Inventory", 1, true) ~= nil)
  local isInv = (title ~= nil)
    or (v2:find("'s Inventory", 1, true) ~= nil)
    or (v2:find("Rented Clothes", 1, true) ~= nil)
    or (v2:find("Gem Locks in the Bank", 1, true) ~= nil)
    or (not isProfile and v2:find("END_LIST", 1, true) and low:find("frame|", 1, true) and low:find("inventor", 1, true))
  if not isInv then return false end
  -- /vi OFF dan tidak ada permintaan berjalan: biarkan inventory manual tampil
  if not ViewInvEnabled and #ViewInvQueue == 0 and not ViewInvBusy() and now >= ViewInvHoldUntil then
    return false
  end
  if not title then
    title = head:match("([^|\n]-%(#%d+%)[^|\n]-)'s")
  end

  -- buang job kadaluarsa, ambil job pertama (kalau ada)
  while #ViewInvQueue > 0 and (now - ViewInvQueue[1].t) > ViewInvTimeout do
    ViewInvShift()
  end
  local job = nil
  if #ViewInvQueue > 0 then job = ViewInvShift() end
  ViewInvQueue = {}   -- sisa permintaan kandidat lain tidak dipakai lagi

  local nm = (title and title:gsub("%s*%(#%d+%)", "")) or (job and job.name) or "?"
  local uid = title and title:match("%(#(%d+)%)") or nil
  -- dialog yang datang dobel untuk pemain yang sama tetap ditahan, tapi hasil tidak ditampilkan lagi
  local key = tostring(uid or nm)
  if ViewInvLast and ViewInvLast.key == key and (now - ViewInvLast.t) < 4000 then
    if ViewInvPullPending and ViewInvPullPending.stage == "await_inv" then
      ViewInvPullPending = nil
    end
    return true
  end
  ViewInvLast = { key = key, t = now }
  if ViewInvPullPending and ViewInvPullPending.stage == "await_inv" then
    ViewInvPullPending = nil
  end
  -- parsing inventory (berat) ditunda ke loop utama supaya hook tidak lewat 20 ms
  ViewInvResults[#ViewInvResults + 1] = { job = { name = nm, uid = uid }, d = v2 }
  -- Jangan tampilkan jendela inventory di layar.
  -- Jumlah lock sudah dibaca dan dikirim ke console/overlay oleh ViewInvFinish.
  -- Ini juga menahan dialog inventory manual agar tampilan tetap bersih.
  return true
end

function ViewInvListDialog()
  local d = UI_Title(7188, "`2Inventory `0Check")
  if #ViewInvHistory == 0 then
    d = d .. UI_Text("`7Belum ada data. Pull pemain dulu.")
  end
  for _, r in ipairs(ViewInvHistory) do
    d = d .. UI_Section(242, r.name) ..
      UI_Stat("WL", "`9" .. FmtNum(r.c.WL)) ..
      UI_Stat("DL", "`1" .. FmtNum(r.c.DL)) ..
      UI_Stat("BGL", "`e" .. FmtNum(r.c.BGL)) ..
      UI_Stat("Black GL", "`b" .. FmtNum(r.c.BLK)) ..
      UI_Stat("Champ", "`2" .. FmtNum(r.champ or 0)) ..
      UI_Stat("Total", "`2" .. FmtNum(r.total) .. " WL")
  end
  return d .. "\nend_dialog|viewinvdlg|Close|"
end

-- parser command /vi: hanya "/vi", "/vi on", "/vi off", "/vilist"
-- (tidak lagi menangkap /vip, /video, dst.)
function ViParseCommand(str)
  if not str:find("action|input", 1, true) then return nil end
  local t = str:match("\n|?text|([^\n]*)")
  if not t then return nil end
  t = t:gsub("^%s+", ""):gsub("%s+$", "")
  local low = t:lower()
  if low == "/vilist" then return "list" end
  if low == "/vi" then return "toggle" end
  local arg = low:match("^/vi%s+(%S+)$")
  if arg == "on" or arg == "off" then return arg end
  if arg then return "help" end
  return nil
end

-- return true kalau packet harus ditahan
function HandleWrench(str)
  pcall(ViewInvLearnFromClick, str)
  if str:find("buttonClicked|pull", 1, true) then PullHoldUntil = (AT_Now or 0) + 8000 end
  local vi = ViParseCommand(str)
  if vi == "list" then
    SendVariant({ v0 = "OnDialogRequest", v1 = ViewInvListDialog() })
    return true
  elseif vi then
    if vi == "help" then
      ProxyOverlay("`wPakai: `2/vi `watau `2/vi on `w/ `2/vi off `w/ `2/vilist")
      return true
    end
    if vi == "on" then ViewInvEnabled = true
    elseif vi == "off" then ViewInvEnabled = false
    else ViewInvEnabled = not ViewInvEnabled end
    if not ViewInvEnabled then
      ViewInvPullPending = nil; ViewInvQueue = {}; ViewInvJobs = {}; ViewInvLast = nil; ViewInvHoldUntil = 0
    end
    ProxyOverlay(ViewInvEnabled and "`2Auto Balance ON" or "`4Auto Balance OFF")
    ProxyLog("Auto Balance setelah Pull: " .. ONOFF(ViewInvEnabled))
    return true
  end

  if str:find("/wrench") or str:find("buttonClicked|wrenchmenu") then
    SendVariant({ v0 = "OnDialogRequest", v1 = WrenchMenuDialog() })
    return true
  end
  if str:find("/wpull") or str:find("buttonClicked|wmpull") then SetWrenchMode("pull") return true end
  if str:find("/wkick") or str:find("buttonClicked|wmkick") then SetWrenchMode("kick") return true end
  if str:find("/wban")  or str:find("buttonClicked|wmban")  then SetWrenchMode("ban")  return true end
  if str:find("/woff")  or str:find("buttonClicked|wmoff")  then SetWrenchMode(nil)    return true end

  if str:find("action|wrench") then
    if ViewInvInternalWrench then return false end
    local nid = str:match("netid|(%-?%d+)")
    -- kalau SendPacket diproses async, flag di atas sudah false saat hook jalan:
    -- wrench pertama ke pemain yang sedang dicek = wrench internal kita.
    local cur = ViewInvPullPending
    if cur and nid and cur.stage == "inventory_popup" and not cur.wrenchSeen
       and tostring(cur.nid) == nid then
      cur.wrenchSeen = true
      return false
    end
    local me = SafeCall(GetLocal)
    local myid = me and (me.netID or me.netid)
    if nid and myid ~= nil and tostring(myid) ~= nid then
      WrenchInfo(nid)
      if WrenchMode == "pull" then
        ProxyLog(WrenchLabel.pull .. " `w-> " .. GetNameByNetID(nid))
        pcall(PullMessageSend, nid)
        -- Pull SELALU langsung dikirim (tidak bergantung popup), wrench asli diblok.
        PullHoldUntil = (AT_Now or 0) + 8000
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. nid ..
          "|\nbuttonClicked|pull")
        if ViewInvEnabled then
          -- setelah Pull, otomatis cek balance (lihat ViewInvPullStep)
          ViewInvEnqueue(nid, GetNameByNetID(nid))
        end
        return true
      elseif WrenchMode then
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. nid ..
          "|\nbuttonClicked|" .. WrenchButton[WrenchMode])
        ProxyLog(WrenchLabel[WrenchMode] .. " `w-> " .. GetNameByNetID(nid))
        return true
      end
    end
  end
  return false
end

-- info pemain yang di-wrench (hanya data yang memang dikirim server ke client)
function WrenchInfo(nid)
  local p = SafeCall(GetPlayer, tonumber(nid))
  local name = (p and p.name and p.name ~= "") and p.name or ("netid " .. nid)
  local extra = ""
  if p then
    if p.pos then
      extra = extra .. " `w| tile `9" .. math.floor(p.pos.x / 32) .. "," .. math.floor(p.pos.y / 32)
    end
    if p.userid and p.userid ~= -1 then extra = extra .. " `w| uid `9" .. tostring(p.userid) end
    if p.country and p.country ~= "" then extra = extra .. " `w| `9" .. tostring(p.country) end
    if p.mstate == 1 or p.mstate == true then extra = extra .. " `w| `4SUPER-MOD" end
    if p.smstate == 1 or p.smstate == true then extra = extra .. " `w| `4MOD" end
    if p.invisible == 1 or p.invisible == true then extra = extra .. " `w| `eINVISIBLE" end
  end
  ProxyLog("`wWrench: `9" .. name .. " `w(netid `9" .. nid .. "`w)" .. extra)
end

-- ========== MODAL (modal awal vs saldo sekarang) ==========
-- Nilai dalam WL: 1 DL = 100 WL, 1 BGL = 100 DL, 1 Black = 100 BGL
ModalValue = { { id = 242, v = 1 }, { id = 1796, v = 100 }, { id = 7188, v = 10000 }, { id = 11550, v = 1000000 } }
ModalBase = 0

function TotalWL()
  local t = 0
  for _, m in ipairs(ModalValue) do
    t = t + inv(m.id) * m.v
  end
  return t
end

function FormatWL(n)
  local neg = n < 0
  if neg then n = -n end
  n = math.floor(n)
  local units = { { 1000000, "Black" }, { 10000, "BGL" }, { 100, "DL" }, { 1, "WL" } }
  local parts = {}
  for _, u in ipairs(units) do
    local c = math.floor(n / u[1])
    if c > 0 then
      table.insert(parts, c .. " " .. u[2])
      n = n - c * u[1]
    end
  end
  if #parts == 0 then return "0 WL" end
  return (neg and "-" or "") .. table.concat(parts, " ")
end

function FormatNum(n)
  local str = tostring(math.floor(n))
  local out = str:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

function GetGems()
  local info = SafeCall(GetPlayerInfo)
  if info and info.gems then return info.gems end
  return nil
end

function ShowModal()
  local now = TotalWL()
  local diff = now - ModalBase
  local col = "`w"
  local sign = ""
  if diff > 0 then col = "`2"; sign = "+" elseif diff < 0 then col = "`4" end
  local d = UI_Title(7188, "`2Modal `0Tracker") ..
    UI_Gap() ..
    UI_Stat("Modal awal", "`9" .. FormatWL(ModalBase)) ..
    UI_Stat("Saldo sekarang", "`9" .. FormatWL(now)) ..
    UI_Stat("Profit/Loss", col .. sign .. FormatWL(diff)) ..
    UI_Gap() ..
    UI_Section(242, "Isi Backpack") ..
    UI_Stat("World Lock", "`9" .. inv(242)) ..
    UI_Stat("Diamond Lock", "`9" .. inv(1796)) ..
    UI_Stat("Blue Gem Lock", "`9" .. inv(7188)) ..
    UI_Stat("Black Gem Lock", "`9" .. inv(11550)) ..
    UI_Stat("Gems", "`9" .. (GetGems() and FormatNum(GetGems()) or "-")) ..
    UI_Gap() ..
    "\nadd_button|modalreset|`2Reset modal (pakai saldo sekarang)|" ..
    "\nadd_button|lonkback|Back|" ..
    "\nend_dialog|modaldlg|Close|"
  SendVariant({ v0 = "OnDialogRequest", v1 = d })
end

function HandleModal(str)
  local manual = str:match("/setmodal (%d+)")
  if manual then
    ModalBase = tonumber(manual)
    ProxyOverlay("`2Modal diset: `0" .. FormatWL(ModalBase))
    return true
  end
  if str:find("/setmodal") or str:find("buttonClicked|modalreset") then
    ModalBase = TotalWL()
    ProxyOverlay("`2Modal direset: `0" .. FormatWL(ModalBase))
    ShowModal()
    return true
  end
  if str:find("/showmodal") or str:find("/modal") or str:find("buttonClicked|modalshow") then
    ShowModal()
    return true
  end
  return false
end

-- ========== DISPLAY ALL FEATURES ==========
function CurrentWheelMode()
  if reme then return "REME" end
  if qeme then return "QEME" end
  if leme then return "LEME" end
  if lewa5 then return "LEWA5" end
  if lewa6 then return "LEWA6" end
  if lewa7 then return "LEWA7" end
  return "OFF"
end

function DisplayDialog()
  local wrenchState = WrenchMode and WrenchLabel[WrenchMode] or "`4OFF"
  local wheel = CurrentWheelMode()
  local wheelState = (wheel == "OFF") and "`4OFF" or ("`2" .. wheel)
  local d = UI_Title(11550, "`2PROXY CGT `0by `c" .. CN() .. "") ..
    UI_Text("`wDISPLAY `7- status semua fitur") ..
    UI_Gap() ..

    UI_Section(758, "Wheel") ..
    UI_Stat("Wheel Mode", wheelState) ..
    UI_Stat("Fast Wheel Auto", ONOFF(FastWheelAuto) .. " `7(angka saja)") ..
    UI_Gap() ..

    UI_Section(7188, "Lock dan Inventory") ..
    UI_Stat("Auto Convert", ONOFF(cbgl)) ..
    UI_Stat("Lihat Inventory", ONOFF(ViewInvEnabled)) ..
    UI_Stat("Wrench Mode", wrenchState) ..
    UI_Gap() ..

    UI_Section(32, "Chat") ..
    UI_Stat("Chat Log", ONOFF(ChatLogEnabled)) ..
    UI_Stat("Block Spam", ONOFF(BlockSpamEnabled) .. " `7(" .. BlockSpamCount .. ")") ..
    UI_Stat("Chat Tag", ONOFF(ChatTagEnabled)) ..
    UI_Stat("Pull Message", ONOFF(PullMsgEnabled)) ..
    UI_Stat("Auto Spam", ONOFF(SpamEnabled)) ..
    UI_Gap() ..

    UI_Section(1796, "Quick Actions") ..
    "\nadd_button_with_icon|displaywheel|`2Wheel Modes|staticYellowFrame|758||" ..
    "\nadd_button_with_icon|displaywrench|`2Wrench Menu|staticYellowFrame|32||" ..
    "\nadd_button_with_icon|displaymodal|`2Show Modal|staticYellowFrame|7188||" ..
    "\nadd_button_with_icon|displaycalc|`2Calculator|staticYellowFrame|758||" ..
    "\nadd_button_with_icon|displayautoconvert|`2Auto Convert|staticYellowFrame|7188||" ..
    "\nadd_button_with_icon|displaychatlog|`2Chat Log|staticYellowFrame|758||" ..
    "\nadd_button_with_icon||END_LIST|noflags|0||" ..
    UI_Gap() ..

    UI_Section(5956, "Kontak " .. CN() .. "") ..
    UI_Stat("WhatsApp", "`2+62 895-6224-75371") ..
    UI_Stat("Discord", "`9Horus_gt") ..
    UI_Gap() ..
    UI_Text("`7Ketik `2/proxy `7untuk daftar semua command.") ..
    "\nadd_button|linkback|Semua Command|" ..
    "\nadd_button|lonkback|Back|" ..
    "\nend_dialog|displaydlg|Close|"
  SendVariant({ v0 = "OnDialogRequest", v1 = d })
end

-- ========== BASIC CALCULATOR ==========
-- Parser aritmetika sederhana; tidak memakai load/eval.
function CalcExpression(expr)
  local s = tostring(expr or ""):gsub("%s+", "")
  local pos = 1

  local function peek()
    return s:sub(pos, pos)
  end

  local parseExpr, parseTerm, parseFactor

  parseFactor = function()
    local c = peek()
    if c == "+" then
      pos = pos + 1
      return parseFactor()
    elseif c == "-" then
      pos = pos + 1
      return -parseFactor()
    elseif c == "(" then
      pos = pos + 1
      local value = parseExpr()
      if peek() ~= ")" then error("Kurung tidak lengkap") end
      pos = pos + 1
      return value
    end

    local start = pos
    local dots = 0
    while true do
      c = peek()
      if c == "." then
        dots = dots + 1
        if dots > 1 then break end
        pos = pos + 1
      elseif c:match("%d") then
        pos = pos + 1
      else
        break
      end
    end
    if start == pos then error("Angka tidak valid") end
    local value = tonumber(s:sub(start, pos - 1))
    if value == nil then error("Angka tidak valid") end
    return value
  end

  parseTerm = function()
    local value = parseFactor()
    while true do
      local op = peek()
      if op == "*" or op == "/" then
        pos = pos + 1
        local rhs = parseFactor()
        if op == "*" then
          value = value * rhs
        else
          if rhs == 0 then error("Tidak bisa dibagi nol") end
          value = value / rhs
        end
      else
        break
      end
    end
    return value
  end

  parseExpr = function()
    local value = parseTerm()
    while true do
      local op = peek()
      if op == "+" or op == "-" then
        pos = pos + 1
        local rhs = parseTerm()
        if op == "+" then value = value + rhs else value = value - rhs end
      else
        break
      end
    end
    return value
  end

  if s == "" then error("Masukkan perhitungan dulu") end
  local result = parseExpr()
  if pos <= #s then error("Karakter tidak dikenal: " .. s:sub(pos, pos)) end
  if result ~= result or result == math.huge or result == -math.huge then
    error("Hasil tidak valid")
  end
  return result
end

function BasicCalcDialog(expression, resultText)
  local expr = expression or ""
  local result = resultText and
    ("\nadd_textbox|`2Hasil: `w" .. resultText .. "|") or
    "\nadd_textbox|`7Masukkan operasi matematika di bawah.|"
  return UI_Title(758, "`2Basic `0Calculator") ..
    UI_Gap() ..
    UI_Text("`wContoh: `925+5*2 `watau `9(100-20)/4") ..
    "\nadd_text_input|calc_expr|Perhitungan|" .. expr .. "|64|" ..
    result ..
    UI_Gap() ..
    "\nadd_button|calc_run|`2Hitung|" ..
    "\nadd_button|lonkback|Back|" ..
    "\nend_dialog|basiccalc|Close|"
end

-- ========== /calcu {hitungan} (hitung langsung & kirim ke chat) ==========
--   /calcu          -> buka dialog Basic Calculator (ditangani HandleBasicCalc)
--   /calcu 3*5      -> hasil langsung dikirim ke chat: "3*5 = 15"
local function CalcuFmt(n) return string.format("%.10g", n) end

-- kirim seperti kamu ngetik chat (ikut tag kalau Chat Tag ON)
local function CalcuSend(text)
  if not TagChat(text) then RawSend("`0" .. text) end
end

function HandleCalcu(str)
  local rest = str:match("text|%s*/calcu%f[%A]([^\n]*)")
  if rest == nil then return false end
  local arg = rest:gsub("^%s+", ""):gsub("%s+$", "")
  if arg == "" then return false end   -- /calcu polos = dialog

  -- dua angka dipisah spasi tanpa operator (mis. "3*5 15") ambigu, jangan ditebak
  if arg:match("%d%s+%d") then
    ProxyLog("`4Calcu: `wformat salah. Contoh: `2/calcu 3*5")
    return true
  end

  local clean = arg:gsub("%s+", "")
  local ok, result = pcall(CalcExpression, clean)
  if not ok then
    ProxyLog("`4Calcu: `w" .. tostring(result))
    return true
  end
  CalcuSend(clean .. " = " .. CalcuFmt(result))
  return true
end

function HandleBasicCalc(str)
  if str:match("text|%s*/calcu%s*$") or str:find("buttonClicked|basiccalc") then
    SendVariant({ v0 = "OnDialogRequest", v1 = BasicCalcDialog("", nil) })
    return true
  end

  if str:find("dialog_name|basiccalc") and str:find("buttonClicked|calc_run") then
    local expression = str:match("calc_expr|([^\\n]*)") or ""
    expression = expression:gsub("|$", "")
    local ok, result = pcall(CalcExpression, expression)
    if ok then
      local formatted = string.format("%.10g", result)
      ProxyOverlay("`2Hasil: `w" .. formatted)
      SendVariant({ v0 = "OnDialogRequest", v1 = BasicCalcDialog(expression, formatted) })
    else
      local err = tostring(result)
      ProxyOverlay("`4Calculator: `w" .. err)
      SendVariant({ v0 = "OnDialogRequest", v1 = BasicCalcDialog(expression, "`4" .. err) })
    end
    return true
  end
  return false
end

-- ========== HOOK: OnSendPacket ==========
-- ========== /d: DROP BGL + DL (auto convert BGL -> DL) ==========
DL_ID, BGL_ID = 1796, 7188
DL_DROP_CHUNK = 200                       -- maks DL per sekali drop
BGL_TO_DL_BUTTON = "make_dl"              -- PERLU dicek: nama button convert BGL -> DL di CGT
DROP_CONVERT_RETRY = 3                    -- gagal convert berapa kali sebelum berhenti
DROP_CONVERT_TICKS = 8                    -- tick (x100ms) menunggu DL masuk setelah convert sebelum dianggap gagal
DROP_STEP_WAIT = 1                        -- tick jeda antar drop (dulu 3)
DropJob = nil

function DropItem(id, n)
  SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. id .. "|\nitem_count|" .. n)
end

-- /daw: antrekan drop seluruh lock di inventory, bertahap.
DawJob = nil
DAW_DROP_CHUNK = 200
DAW_LOCKS = {
  { id = 242, unit = "WL" },
  { id = 1796, unit = "DL" },
  { id = 7188, unit = "BGL" },
  { id = 11550, unit = "BlackGL" }
}

function StartDropAllLocks()
  if DawJob then
    return
  end
  local queue, summary = {}, {}
  for _, lock in ipairs(DAW_LOCKS) do
    local amount = inv(lock.id)
    if amount > 0 then
      local left = amount
      while left > 0 do
        local chunk = math.min(left, DAW_DROP_CHUNK)
        table.insert(queue, { id = lock.id, amount = chunk })
        left = left - chunk
      end
      table.insert(summary, amount .. " " .. lock.unit)
    end
  end
  if #queue == 0 then
    ProxyOverlay("`4Tidak ada lock di inventory")
    return
  end
  DawJob = { queue = queue, index = 1, wait = 0 }
  -- Tampilkan jumlah lock, tanpa tulisan command "/daw".
  ProxyOverlay("`2Dimulai: " .. table.concat(summary, ", "))
end

function DawJobStep()
  local job = DawJob
  if not job then return end
  if job.wait > 0 then job.wait = job.wait - 1; return end
  local entry = job.queue[job.index]
  if not entry then
    DawJob = nil
    ProxyOverlay("`2Semua lock selesai di-drop")
    return
  end
  local amount = math.min(entry.amount, inv(entry.id))
  if amount > 0 then DropItem(entry.id, amount) end
  job.index = job.index + 1
  job.wait = DROP_STEP_WAIT
  if job.index > #job.queue then
    -- Selesaikan proses tanpa menampilkan teks "Perintah /daw selesai".
    DawJob = nil
  end
end

-- pesan chat drop (simpel): <tag dari /spam> Drop <total> <satuan>
function DropMsg(total, unit)
  local tag = ChatClean(GetDropTag())
  if tag ~= "" then tag = tag .. " " end
  Msg(tag .. "`wDrop `#" .. total .. " `w" .. unit)
end

-- Drop 1 jenis lock. Kalau lock tidak ada / kurang: tidak ada drop & tidak ada teks chat.
function DropLock(id, total, unit)
  total = tonumber(total) or 0
  if total <= 0 then
    ProxyOverlay("`4Jumlah drop harus lebih dari 0")
    return false
  end
  local have = inv(id)
  if have <= 0 then
    ProxyOverlay("`4Kurang `w" .. total .. " `4" .. unit)
    return false
  end
  if have < total then
    ProxyOverlay("`4Kurang `w" .. (total - have) .. " `4" .. unit)
    return false
  end
  DropItem(id, total)
  DropMsg(total, unit)
  return true
end

-- /d: total DL boleh berasal dari DL + (BGL x 100). Cek dulu sebelum drop/teks.
function StartDropJob(total)
  total = tonumber(total) or 0
  if total <= 0 then
    ProxyOverlay("`4Jumlah drop harus lebih dari 0")
    return false
  end
  local haveDL, haveBGL = inv(DL_ID), inv(BGL_ID)
  if haveDL <= 0 and haveBGL <= 0 then
    ProxyOverlay("`4Kurang `w" .. total .. " `4DL")
    return false
  end
  if haveDL + haveBGL * 100 < total then
    local owned = haveDL + haveBGL * 100
    ProxyOverlay("`4Kurang `w" .. (total - owned) .. " `4DL")
    return false
  end
  local bglCount = math.min(math.floor(total / 100), haveBGL)
  local dlCount = total - bglCount * 100
  if bglCount > 0 then DropItem(BGL_ID, bglCount) end
  DropMsg(total, "DL")
  DropJob = nil
  if dlCount > 0 then
    -- jeda 1 tick saja kalau baru drop BGL; kalau tidak, langsung jalan
    DropJob = { need = dlCount, wait = (bglCount > 0) and 1 or 0, fail = 0, prev = nil, t = 0 }
  end
  return true
end

-- Withdraw: saldo bank tidak bisa dibaca langsung, jadi cek lewat perubahan BGL
-- di inventory. Teks chat hanya dikirim kalau BGL benar-benar bertambah.
WdJob = nil
WD_VERIFY_TICKS = 25   -- x100ms, batas tunggu BGL masuk

function WdJobStep()
  local j = WdJob
  if not j then return end
  local gained = inv(BGL_ID) - j.before
  if gained > 0 then
    WdJob = nil
    Msg("`9Withdraw `0" .. math.min(gained, j.want) .. " `eBGL")
    return
  end
  j.t = j.t + 1
  if j.t >= WD_VERIFY_TICKS then
    WdJob = nil
    ProxyOverlay("`4Withdraw gagal, saldo BGL di bank kosong / kurang")
  end
end

-- dipanggil tiap tick (100ms) dari loop utama
function DropJobStep()
  local j = DropJob
  if not j then return end
  if j.wait > 0 then j.wait = j.wait - 1; return end

  local have = inv(DL_ID)

  -- cek hasil convert sebelumnya: begitu DL bertambah langsung lanjut (tanpa tunggu tetap),
  -- baru dianggap gagal kalau sampai DROP_CONVERT_TICKS tick DL belum bertambah.
  if j.prev ~= nil then
    if have > j.prev then
      j.fail = 0
      j.prev = nil
    else
      j.t = (j.t or 0) + 1
      if j.t < DROP_CONVERT_TICKS then return end
      j.fail = j.fail + 1
      j.prev = nil
      if j.fail >= DROP_CONVERT_RETRY then
        ProxyOverlay("`4Convert BGL ke DL gagal, cek BGL_TO_DL_BUTTON")
        DropJob = nil
        return
      end
    end
  end

  if have > 0 then
    local n = math.min(j.need, DL_DROP_CHUNK, have)
    DropItem(DL_ID, n)
    j.need = j.need - n
    j.wait = DROP_STEP_WAIT
    if j.need <= 0 then DropJob = nil end
  else
    -- tidak ada DL di inventory -> convert 1 BGL ke 100 DL
    if inv(BGL_ID) <= 0 then
      ProxyOverlay("`4DL & BGL di inventory habis")
      DropJob = nil
      return
    end
    SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|" .. BGL_TO_DL_BUTTON)
    ProxyOverlay("`9Auto convert `e1 BGL `9ke `1DL")
    j.prev = have
    j.t = 0
    j.wait = 0   -- langsung polling tiap tick sampai DL masuk
  end
end

-- ========== /res: AUTO RESPAWN ==========
-- Ketik /res di chat -> langsung respawn (kirim action|respawn), tanpa tekan menu.
-- Hanya cocok persis "/res" (tidak bentrok dengan /reme, /respawn, dll).
function HandleRes(str)
  if not str:find("action|input", 1, true) then return false end
  local t = str:match("\n|?text|([^\n]*)")
  if not t then return false end
  t = t:gsub("^%s+", ""):gsub("%s+$", "")
  if t ~= "/res" then return false end
  pcall(SendPacket, 2, "action|respawn")
  ProxyOverlay("`2Respawn!")
  return true
end

-- ========== ALIAS COMMAND: /g ==========
-- /g = /ghost. Cocok persis (tidak bentrok dengan /spam, /setmodal, dll).
-- Ubah tujuan di tabel ini kalau nama command aslinya berbeda.
ALIAS_CMDS = {
  ["/g"] = { target = "/ghost",  label = "Ghost" }
}

function HandleAlias(str)
  if not str:find("action|input", 1, true) then return false end
  local t = str:match("\n|?text|([^\n]*)")
  if not t then return false end
  t = t:gsub("^%s+", ""):gsub("%s+$", "")
  local a = ALIAS_CMDS[t]
  if not a then return false end
  pcall(SendPacket, 2, "action|input\ntext|" .. a.target)
  ProxyOverlay("`2" .. a.label .. " `7(" .. a.target .. ")")
  return true
end

-- ========== /rl: AUTO RELOG ==========
-- Ketik /rl di chat -> keluar dari world, lalu join lagi ke world yang sama.
-- Dijalankan lewat loop utama (RelogStep) dengan verifikasi:
--   1. kirim quit_to_exit, tunggu sampai benar-benar keluar (kirim ulang kalau macet)
--   2. langsung join begitu sudah keluar (tanpa jeda tetap)
--   3. kalau belum masuk, join dikirim ulang sampai berhasil (anti "tidak balik lagi")
RELOG_LEAVE_RETRY = 1000   -- ms: kalau belum keluar, kirim quit lagi
RELOG_JOIN_RETRY  = 1500   -- ms: kalau belum masuk, kirim join lagi
RELOG_MAX_QUIT    = 3
RELOG_MAX_JOIN    = 8

RelogWorld = nil    -- world tujuan; nil = tidak ada relog berjalan
RelogPhase = ""     -- "leaving" / "joining"
RelogStart = 0
RelogNextJoin = 0
RelogQuits = 0
RelogJoins = 0

function RelogView()
  return (Client ~= nil and Client.GetView ~= nil) and SafeCall(Client.GetView) or nil
end

function RelogReset()
  RelogWorld = nil
  RelogPhase = ""
end

function RelogSendQuit()
  RelogQuits = RelogQuits + 1
  RelogStart = AT_Now
  pcall(SendPacket, 3, "action|quit_to_exit")
end

function RelogSendJoin()
  RelogJoins = RelogJoins + 1
  RelogNextJoin = AT_Now + RELOG_JOIN_RETRY
  pcall(SendPacket, 3, "action|join_request\nname|" .. RelogWorld .. "\ninvitedWorld|0")
end

function HandleRl(str)
  if not str:find("action|input", 1, true) then return false end
  local t = str:match("\n|?text|([^\n]*)")
  if not t then return false end
  t = t:gsub("^%s+", ""):gsub("%s+$", "")
  if t ~= "/rl" then return false end

  -- kalau relog sebelumnya masih jalan, jangan numpuk (kecuali sudah macet > 5 detik)
  if RelogWorld and (AT_Now - RelogStart) < 5000 then
    ProxyOverlay("`4Relog sedang berjalan")
    return true
  end
  local world = RelogWorld
  if not world then
    local view = RelogView()
    world = view and view.inWorld and view.world or nil
  end
  if not world or world == "" or world == "EXIT" then
    ProxyOverlay("`4Relog gagal: kamu tidak sedang di dalam world")
    return true
  end

  RelogWorld = world
  RelogPhase = "leaving"
  RelogQuits = 0
  RelogJoins = 0
  RelogSendQuit()
  ProxyOverlay("`9Relog ke `2" .. world .. "`9...")
  return true
end

function RelogStep()
  if not RelogWorld then return end
  local view = RelogView()
  local inWorld = view and view.inWorld
  local cur = view and view.world and tostring(view.world):upper() or ""

  if RelogPhase == "leaving" then
    if not inWorld then
      -- sudah keluar: langsung join tanpa jeda
      RelogPhase = "joining"
      RelogSendJoin()
    elseif (AT_Now - RelogStart) >= RELOG_LEAVE_RETRY then
      if RelogQuits >= RELOG_MAX_QUIT then
        -- quit tidak berhasil keluar: coba join langsung saja
        RelogPhase = "joining"
        RelogSendJoin()
      else
        RelogSendQuit()
      end
    end
    return
  end

  if RelogPhase == "joining" then
    if inWorld and cur == tostring(RelogWorld):upper() then
      RelogReset() -- berhasil masuk lagi
      return
    end
    if AT_Now >= RelogNextJoin then
      if RelogJoins >= RELOG_MAX_JOIN then
        ProxyOverlay("`4Relog gagal masuk lagi ke `2" .. RelogWorld .. "`4, join manual")
        RelogReset()
      else
        RelogSendJoin()
      end
    end
  end
end

function Hook(type, str)
  if HandleRes(str) then return true end
  if HandleRl(str) then return true end
  if HandleAlias(str) then return true end

  -- Chat biasa (bukan command "/"): tambah tag + pesan putih.
  if str:find("action|input", 1, true) then
    local chatText = str:match("\n|?text|([^\n]*)")
    if chatText and chatText ~= "" and chatText:sub(1, 1) ~= "/" then
      if TagChat(chatText) then return true end
    end
  end

  -- /calcu {hitungan} dicek sebelum /calcu polos (dialog)
  if HandleCalcu(str) then return true end

  -- /spam = menu gabungan: Chat Tag, Pull Message, Auto Spam.
  if HandleSpamDialog(str) then return true end

  if HandleBlockSpamCmd(str) then return true end

  if HandleRemeQeme(str) then return true end

  if str:find("/wheelnum", 1, true) then
    FastWheelAuto = not FastWheelAuto
    ProxyOverlay(FastWheelAuto and "`2Fast Wheel Auto ON `7(angka saja)" or "`4Fast Wheel Auto OFF")
    Msg(FastWheelAuto and "`2Fast Wheel Auto ON `7(angka saja)" or "`4Fast Wheel Auto OFF")
    return true
  end

  if HandleWrench(str) then return true end
  if HandleModal(str) then return true end
  if HandleBasicCalc(str) then return true end

  if str:find("/chatlog") then
    ChatLogEnabled = not ChatLogEnabled
    ProxyOverlay(ChatLogEnabled and "`2Chat Log ON" or "`4Chat Log OFF")
    Msg(ChatLogEnabled and "`2Chat Log ON" or "`4Chat Log OFF")
    return true
  end

  if str:find("buttonClicked|cvdlkebgl") or str:find("/cv") then
    cbgl = not cbgl
    ProxyOverlay(cbgl and "`2Enabled `0Auto-Convert" or "`4Disabled `0Auto-Convert")
    Msg(cbgl and "`2Enabled `0Auto-Convert" or "`4Disabled `0Auto-Convert")
    return true
  end

  if str:find("/blue") then
    SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bluegl")
    Msg("`wConverted `bBlack Gem Lock `wto `eBlue Gem Lock")
    return true
  elseif str:find("/black") then
    SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bgl")
    Msg("`wConverted `eBlue Gem Lock `wto `bBlack Gem Lock")
    return true
  end

  -- /daw: drop semua jenis lock yang ada di inventory.
  if str:find("/daw", 1, true) then
    StartDropAllLocks()
    return true
  end

  -- Drop lock dengan format multiplier x jumlah, contoh: /w3 5 = 15 WL.
  -- Format ini juga tersedia untuk /d, /bg, dan /bb.
  local dropSpecs = {
    { prefix = "w",  id = 242,   name = "World Lock",      color = "`9", unit = "WL" },
    { prefix = "d",  id = 1796,  name = "Diamond Lock",    color = "`1", unit = "DL" },
    { prefix = "bg", id = 7188,  name = "Blue Gem Lock",   color = "`e", unit = "BGL" },
    { prefix = "bb", id = 11550, name = "Black Gem Lock",  color = "`b", unit = "BlackGL" }
  }
  for _, spec in ipairs(dropSpecs) do
    local multiplier, amount = str:match("/" .. spec.prefix .. "(%d+)%s+(%d+)")
    if multiplier and amount then
      local total = tonumber(multiplier) * tonumber(amount)
      if total > 0 and spec.prefix == "d" then
        -- /d3 5 = 15 DL -> pakai logika /d (BGL dulu, sisa DL, auto convert)
        StartDropJob(total)
      elseif total > 0 then
        DropLock(spec.id, total, spec.unit)
      else
        ProxyOverlay("`4Jumlah drop harus lebih dari 0")
      end
      return true
    end
  end

  if str:find("/w (%d+)") then
    DropLock(242, str:match("/w (%d+)"), "WL")
    return true
  end
  -- /d <jumlah-DL>: pecah per 100 DL jadi BGL (drop dulu),
  -- sisa DL diambil dari inventory & di-drop per maks 200 DL.
  -- Kalau DL di inventory tidak ada/kurang -> otomatis convert BGL ke DL.
  -- Contoh /d 320 -> drop 3 BGL, lalu 20 DL (convert 1 BGL kalau DL kosong).
  if str:find("/d (%d+)") then
    local count = tonumber(str:match("/d (%d+)"))
    StartDropJob(count)
    return true
  end
  if str:find("/bg (%d+)") then
    DropLock(7188, str:match("/bg (%d+)"), "BGL")
    return true
  end
  if str:find("/bb (%d+)") then
    DropLock(11550, str:match("/bb (%d+)"), "BlackGL")
    return true
  end

  if str:find("/wd (%d+)") then
    local wdBgl = tonumber(str:match("/wd (%d+)")) or 0
    if wdBgl <= 0 then
      ProxyOverlay("`4Jumlah withdraw harus lebih dari 0")
      return true
    end
    if WdJob then
      ProxyOverlay("`4Withdraw sebelumnya masih diproses")
      return true
    end
    WdJob = { before = inv(BGL_ID), want = wdBgl, t = 0 }
    SendPacket(2, "action|dialog_return\ndialog_name|bank_withdraw\nbgl_count|" .. wdBgl)
    return true
  end
  if str:find("/depo (%d+)") or str:find("/dp (%d+)") then
    local dpBgl = tonumber(str:match("/depo (%d+)") or str:match("/dp (%d+)")) or 0
    if dpBgl <= 0 then
      ProxyOverlay("`4Jumlah deposit harus lebih dari 0")
      return true
    end
    local haveBgl = inv(BGL_ID)
    if haveBgl <= 0 then
      ProxyOverlay("`4Kurang `w" .. dpBgl .. " `4BGL")
      return true
    end
    if haveBgl < dpBgl then
      ProxyOverlay("`4Kurang `w" .. (dpBgl - haveBgl) .. " `4BGL")
      return true
    end
    SendPacket(2, "action|dialog_return\ndialog_name|bank_deposit\nbgl_count|" .. dpBgl)
    Msg("`9Deposit `0" .. dpBgl .. " `eBGL")
    return true
  end

  if str:find("/display") or str:find("buttonClicked|displaymenu") then
    DisplayDialog()
    return true
  end
  if str:find("buttonClicked|displaywheel") then
    SendVariant({ v0 = "OnDialogRequest", v1 = ModeMenuDialog() })
    return true
  end
  if str:find("buttonClicked|displaywrench") then
    SendVariant({ v0 = "OnDialogRequest", v1 = WrenchMenuDialog() })
    return true
  end
  if str:find("buttonClicked|displaymodal") then
    ShowModal()
    return true
  end
  if str:find("buttonClicked|displaycalc") then
    SendVariant({ v0 = "OnDialogRequest", v1 = BasicCalcDialog("", nil) })
    return true
  end
  if str:find("buttonClicked|displayautoconvert") then
    cbgl = not cbgl
    ProxyOverlay(cbgl and "`2Enabled `0Auto-Convert" or "`4Disabled `0Auto-Convert")
    DisplayDialog()
    return true
  end
  if str:find("buttonClicked|displaychatlog") then
    ChatLogEnabled = not ChatLogEnabled
    ProxyOverlay(ChatLogEnabled and "`2Chat Log ON" or "`4Chat Log OFF")
    DisplayDialog()
    return true
  end

  if str:find("/proxy") or str:find("buttonClicked|proxycmd") then
    SendVariant({ v0 = "OnDialogRequest", v1 = cmd })
    return true
  end
  if str:find("buttonClicked|linkback") then
    SendVariant({ v0 = "OnDialogRequest", v1 = cmd })
    return true
  end
  if str:find("buttonClicked|lonkback") then
    SendVariant({ v0 = "OnDialogRequest", v1 = MORE })
    return true
  end
  if str:find("buttonClicked|modmenu") then
    SendVariant({ v0 = "OnDialogRequest", v1 = MORE })
    return true
  end
  if str:find("buttonClicked|remeqeme") then
    SendVariant({ v0 = "OnDialogRequest", v1 = ModeMenuDialog() })
    return true
  end

  return false
end

-- baca variant dengan aman, dukung dua format: var.v1/v2/v3 ATAU var[0]/var[1]/var[2]
function VField(v, dotName, idx)
  if v[dotName] ~= nil then return v[dotName] end
  if v[idx] ~= nil then return v[idx] end
  return nil
end

-- ========== DETEKSI COLLECT BERDASARKAN ISI BACKPACK (akurat) ==========
-- Bukan nebak teks dari game, tapi bandingin jumlah inventory tiap cek.
LastInv = {}
TrackedCurrency = {
  { id = 242,   short = "wl" },
  { id = 1796,  short = "dl" },
  { id = 7188,  short = "bgl" },
  { id = 11550, short = "bgl2" },
}

function InitInvTracking()
  for _, c in ipairs(TrackedCurrency) do
    LastInv[c.id] = inv(c.id)
  end
end

function CheckInvCollect()
  local parts = {}
  for _, c in ipairs(TrackedCurrency) do
    local cur = inv(c.id)
    local prev = LastInv[c.id] or 0
    if cur > prev then
      table.insert(parts, (cur - prev) .. c.short)
    end
    LastInv[c.id] = cur
  end
  if #parts > 0 and AT_Now >= CvQuietUntil then
    Msg("`oCollected `w" .. table.concat(parts, " "))
  end
end

-- ========== SPIN DI CHAT CONSOLE: tampilkan angka saja / sesuai mode ==========
-- Pesan asli: "[S] [Xpii] spun the wheel and got 28!]"
--   * tanpa mode (Fast Wheel Auto)  -> hanya angka berwarna roulette, contoh: (28)
--   * mode REME/QEME/LEME/LEWA ON   -> angka + label mode, contoh: (28) [REME: (0)] [x3]
-- Hanya mengubah tampilan di client sendiri, tidak mengubah hasil spin dari server.
function HandleSpinConsole(v1, v2)
  if v1 ~= "OnConsoleMessage" or v2 == nil then return false end
  local modeOn = reme or qeme or leme or lewa5 or lewa6 or lewa7
  if not (modeOn or FastWheelAuto) then return false end

  local text = tostring(v2)
  if not text:find("spun the wheel", 1, true) then return false end

  local raw = text:match("and got%s+(.+)")
  if not raw then return false end
  local cleaned = raw:gsub("`.", ""):gsub("!%d", ""):gsub("!%]", ""):gsub("%]", "")
                     :gsub("^%s+", "")
  local numPart = tonumber(cleaned:match("^(%d+)"))
  if numPart == nil then return false end

  -- anti-duplikat (server kadang kirim pesan yang sama 2x)
  do
    local key = "console|" .. text:gsub("`.", "")
    local now = AT_Now or 0
    local last = SpinSeen[key]
    if last ~= nil and (now - last) <= SPIN_DEDUPE_MS then return true end
    SpinSeen[key] = now
  end

  -- nama pemain yang spin = teks sebelum "spun the wheel"
  local who = text:match("^(.-)%s*spun the wheel") or ""
  who = who:gsub("`.", ""):gsub("^%s*%[S%]%s*", ""):gsub("^%s*%[", ""):gsub("[%s%]]+$", "")
  if who:find("%[") and not who:find("%]") then who = who .. "]" end -- tag seperti [ELITE]
  local prefix = (who ~= "") and ("`w" .. who .. ": ") or ""

  -- REAL = pesan spin asli dari roulette (format server: "[nama spun the wheel and got N!]").
  -- FAKE = ditiru lewat chat pemain: ada <nama>, format tidak cocok, angka di luar 0-36, dsb.
  local plain = text:gsub("`.", ""):gsub("^%s*%[S%]%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
  local formatOk = plain:match("^%[.+ spun the wheel and got %d+!?%]$") ~= nil
  if IsFakeSpin(text, numPart) or not formatOk then
    LogToConsole("`4[FAKE] " .. prefix .. "`4(" .. tostring(numPart) .. ")")
    return true
  end

  local out = "`2[REAL] " .. prefix .. RouletteColor(numPart) .. "(" .. tostring(numPart) .. ")"
  if modeOn then
    local label = ModeLabel(numPart)
    if label ~= "" then out = out .. " " .. label end
  end
  LogToConsole(out)
  return true -- tahan pesan asli "spun the wheel and got ..."
end

-- ========== BLOCK SPAM CHAT ==========
-- Sembunyikan chat spammer (mis. "STAFFxMAFIA's Spammer Slave") dari layar kamu.
-- Hanya lokal di client kamu; pemain lain tetap melihat chat seperti biasa.
--   /blockspam            ON/OFF filter
--   /blockadd <kata>      tambah kata/nama yang diblok (cocok di nama ATAU isi pesan)
--   /blockdel <kata>      hapus kata dari daftar
--   /blocklist            lihat daftar + jumlah pesan yang sudah diblok
BlockSpamEnabled = true
BlockSpamCount   = 0
BlockSpamWords   = { "spammer slave" }

function BlockClean(t)
  t = tostring(t or "")
  t = t:gsub("`.", "")
  return t:lower()
end

function BlockMatch(text)
  local clean = BlockClean(text)
  if clean == "" then return false end
  for i = 1, #BlockSpamWords do
    if clean:find(BlockSpamWords[i], 1, true) then return true end
  end
  return false
end

-- return true = pesan ditahan (tidak tampil)
function HandleBlockSpam(v1, v2, v3)
  if not BlockSpamEnabled then return false end
  if v1 == "OnConsoleMessage" and v2 then
    if BlockMatch(v2) then
      BlockSpamCount = BlockSpamCount + 1
      return true
    end
  elseif v1 == "OnTalkBubble" then
    -- bubble di atas kepala: cek isi pesan dan nama pengirim
    if v3 and BlockMatch(v3) then
      BlockSpamCount = BlockSpamCount + 1
      return true
    end
    if v2 then
      local okN, nm = pcall(GetNameByNetID, v2)
      if okN and nm and BlockMatch(nm) then
        BlockSpamCount = BlockSpamCount + 1
        return true
      end
    end
  end
  return false
end

function HandleBlockSpamCmd(str)
  if str:find("/blockspam", 1, true) then
    BlockSpamEnabled = not BlockSpamEnabled
    local m = BlockSpamEnabled and "`2Block Spam ON" or "`4Block Spam OFF"
    ProxyOverlay(m); Msg(m)
    return true
  end
  if str:find("/blockadd", 1, true) then
    local w = str:match("/blockadd%s+([^\n|]+)")
    if not w or w == "" then
      Msg("`4Pakai: `w/blockadd {kata}")
      return true
    end
    w = BlockClean(w):gsub("%s+$", "")
    for i = 1, #BlockSpamWords do
      if BlockSpamWords[i] == w then Msg("`6Sudah ada: `w" .. w); return true end
    end
    table.insert(BlockSpamWords, w)
    Msg("`2Diblok: `w" .. w)
    return true
  end
  if str:find("/blockdel", 1, true) then
    local w = str:match("/blockdel%s+([^\n|]+)")
    if not w or w == "" then
      Msg("`4Pakai: `w/blockdel {kata}")
      return true
    end
    w = BlockClean(w):gsub("%s+$", "")
    for i = 1, #BlockSpamWords do
      if BlockSpamWords[i] == w then
        for j = i, #BlockSpamWords do BlockSpamWords[j] = BlockSpamWords[j + 1] end
        Msg("`2Dihapus: `w" .. w)
        return true
      end
    end
    Msg("`4Tidak ditemukan: `w" .. w)
    return true
  end
  if str:find("/blocklist", 1, true) then
    Msg("`wBlock Spam: " .. ONOFF(BlockSpamEnabled) .. " `7| diblok `w" .. BlockSpamCount .. " `7pesan")
    for i = 1, #BlockSpamWords do
      Msg("`7" .. i .. ". `w" .. BlockSpamWords[i])
    end
    return true
  end
  return false
end

-- ========== HOOK: OnVariant ==========
-- Wrapper: handler utama (VarHookMain) membaca balance dulu; setelah itu dialog
-- inventory / popup profil milik Pull DITAHAN apa pun hasilnya (bahkan kalau
-- handler utama error), jadi jendelanya tidak pernah tampil.
LastVarErr = nil
function VarHook(v)
  local okF, v1, v2 = pcall(function()
    return VField(v, "v1", 0), VField(v, "v2", 1)
  end)
  local hold = false
  if okF and v1 == "OnDialogRequest" and v2 then
    local now = AT_Now or 0
    if now < PullHoldUntil or now < ViewInvHoldUntil or ViewInvBusy() then
      local okI, isInv = pcall(InvLikeDialog, v2)
      hold = (okI and isInv) and true or false
    end
  end
  local ok, r = pcall(VarHookMain, v)
  if not ok and tostring(r) ~= LastVarErr then
    LastVarErr = tostring(r)
    pcall(LogToConsole, "`4[Proxy] VarHook error: `w" .. LastVarErr)
  end
  if hold then return true end
  if ok then return r end
  return false
end

function VarHookMain(v)
  local v1 = VField(v, "v1", 0)
  local v2 = VField(v, "v2", 1)
  local v3 = VField(v, "v3", 2)

  -- filter chat spammer paling awal, sebelum handler lain
  local okB, rB = pcall(HandleBlockSpam, v1, v2, v3)
  if okB and rB then return true end

  if HandleSpinConsole(v1, v2) then
    return true -- tahan pesan console asli, tampilkan angka saja / sesuai mode
  end
  if HandleOwnSpin(v1, v2, v3) then
    return true -- tahan bubble asli, tampilkan bubble hasil custom saja
  end
  HandleChatLog(v1, v2, v3)
  -- dibungkus pcall: kalau ada error, dialog tidak lolos ke layar
  local okP, rP = pcall(ViewInvPullPopup, v1, v2)
  if okP and rP then return true end
  local okD, rD = pcall(ViewInvOnDialog, v1, v2)
  if okD then
    if rD then return true end
  elseif ViewInvEnabled and v1 == "OnDialogRequest" and v2 and v2:find("Inventory", 1, true) then
    return true
  end
  -- selama cek balance berjalan, popup profil nyasar (hasil wrench internal) ikut ditahan
  if ViewInvEnabled and v1 == "OnDialogRequest" and v2
     and (ViewInvBusy() or (AT_Now or 0) < ViewInvHoldUntil) and IsProfilePopup(v2) then
    return true
  end

  -- setelah Pull: jendela inventory / popup profil TIDAK PERNAH tampil (sisa dialog yang
  -- lolos dari pembacaan balance di atas ikut ditahan)
  if v1 == "OnDialogRequest" and v2 and (AT_Now or 0) < PullHoldUntil and InvLikeDialog(v2) then
    return true
  end

  -- tahan dialog hasil telephone ("fast delivery" / Hang Up) yang muncul tepat setelah convert
  if v1 == "OnDialogRequest" and v2 and cbgl and AT_Now < CvQuietUntil
     and (v2:find("Hang Up", 1, true) or v2:find("fast delivery", 1, true)) then
    return true
  end

  -- auto-convert 100 DL -> 1 BGL lewat telephone, kalau diaktifkan
  if v1 == "OnDialogRequest" and v2 and v2:find("Telephone") and cbgl then
    local x = v2:match("embed_data|x|(%d+)")
    local y = v2:match("embed_data|y|(%d+)")
    if x and y then
      -- ingat tile telephone ini: wrench berikutnya di tile yang sama convert INSTAN (lihat CvWrenchRawHook)
      TelephoneTiles[tostring(tonumber(x)) .. "," .. tostring(tonumber(y))] = { x = tonumber(x), y = tonumber(y) }
      CvQuietUntil = AT_Now + CV_QUIET_MS
      SendPacket(2, "action|dialog_return\ndialog_name|telephone\nnum|53785|\nx|" .. x .. "|\ny|" .. y .. "|\nbuttonClicked|bglconvert")
      return true
    end
  end

  return false
end

-- ========== /cv: INSTAN CONVERT TELEPHONE SAAT WRENCH (tanpa overlay) ==========
-- /cv ON : klik wrench di telephone, ATAU klik wrench di mana saja saat kamu dekat telephone
--          yang sudah dikenal -> langsung kirim convert 100 DL -> 1 BGL, tanpa dialog/overlay.
-- Tile telephone dikenali otomatis dari dialog Telephone pertama (jalur dialog tetap auto-convert).
CV_WRENCH_ID  = 32      -- item id wrench
CV_DIAL_NUM   = 53785   -- nomor dial convert DL -> BGL (sama dengan jalur dialog)
CV_NEAR_TILES = 3       -- jarak (tile) dari telephone yang dihitung "dekat"
TelephoneTiles = {}     -- "tx,ty" -> { x = tx, y = ty }
CvLastWorld = ""
CV_QUIET_MS = 4000   -- ms setelah convert: dialog hasil telephone & pesan "Collected" ditahan
CvQuietUntil = 0

-- cari telephone: tile yang diklik persis, atau telephone terdekat dari posisi player
function CvFindPhone(tx, ty)
  local exact = TelephoneTiles[tostring(tx) .. "," .. tostring(ty)]
  if exact then return exact end
  local me = SafeCall(GetLocal)
  if not (me and me.pos) then return nil end
  local mx, my = me.pos.x / 32, me.pos.y / 32
  local best, bestD = nil, CV_NEAR_TILES * CV_NEAR_TILES
  for _, ph in pairs(TelephoneTiles) do
    local dx, dy = ph.x - mx, ph.y - my
    local d = dx * dx + dy * dy
    if d <= bestD then best, bestD = ph, d end
  end
  return best
end

function CvWrenchRawHook(p)
  if not cbgl then return false end
  if not p or p.type ~= 3 or p.value ~= CV_WRENCH_ID then return false end

  -- pindah world -> lupakan tile telephone world sebelumnya
  local view = (Client ~= nil and Client.GetView ~= nil) and SafeCall(Client.GetView) or nil
  if view and view.world ~= CvLastWorld then
    CvLastWorld = view.world
    TelephoneTiles = {}
  end

  local tx = p.int_x or p.px
  local ty = p.int_y or p.py
  if tx == nil or ty == nil or tx < 0 or ty < 0 then return false end

  local ph = CvFindPhone(tx, ty)
  if not ph then return false end

  SendPacket(2, "action|dialog_return\ndialog_name|telephone\nnum|" .. CV_DIAL_NUM ..
    "|\nx|" .. ph.x .. "|\ny|" .. ph.y .. "|\nbuttonClicked|bglconvert")
  CvQuietUntil = AT_Now + CV_QUIET_MS
  return true -- tahan wrench asli supaya dialog tidak muncul & tidak convert dobel
end

-- ========== AUTO TAKE (punch 1 tile -> ambil drop di tile itu saja) ==========
AT_ENABLED       = true
AT_PUNCH_TYPE    = 3      -- tipe packet tile change (punch/place)
AT_PUNCH_ITEM_ID = 18     -- 18 = fist/punch. Set nil kalau place juga mau dihitung
AT_PICKUP_TYPE   = 11     -- tipe packet "ambil object" (oid di field value)
AT_TILE_SIZE     = 32     -- px per tile
AT_TILE_RADIUS   = 0      -- 0 = tile yang di-punch saja. 1 = ikut 8 tile di sekelilingnya
AT_OBJ_CENTER    = 8      -- offset px ke tengah item (pos item = pojok kiri atas)
AT_PICKUP_RANGE  = 160    -- px, jarak maksimum dari player (server tetap validasi)
AT_ACTIVE_WINDOW = 2500   -- ms setelah punch, tile itu aktif dicek
AT_RETRY_AFTER   = 1500   -- ms sebelum item yang sama diminta ulang
AT_TICK          = 100    -- ms jeda loop utama

AT_Now = 0
AT_Punched = {}           -- "tx,ty" -> waktu punch terakhir di tile itu
AT_Asked = {}             -- oid -> waktu terakhir diminta
AT_LastWorld = ""

function AT_Key(tx, ty) return tx .. "," .. ty end

-- cek apakah ada drop/item persis di tile (tx,ty)
function AT_TileHasObject(tx, ty)
  if Client == nil or Client.GetObjects == nil then return false end
  local ok, objs = pcall(Client.GetObjects)
  if not ok or not objs then return false end
  for _, o in ipairs(objs) do
    if o.pos then
      local otx = math.floor((o.pos.x + AT_OBJ_CENTER) / AT_TILE_SIZE)
      local oty = math.floor((o.pos.y + AT_OBJ_CENTER) / AT_TILE_SIZE)
      if otx == tx and oty == ty then return true end
    end
  end
  return false
end

function AutoTakeRawHook(p)
  if not (AT_ENABLED and p and p.type == AT_PUNCH_TYPE
     and (AT_PUNCH_ITEM_ID == nil or p.value == AT_PUNCH_ITEM_ID)) then
    return false -- bukan punch yang kita urus, biarkan lewat normal
  end

  -- koordinat tile yang di-punch (int_x/int_y; fallback px/py)
  local tx = p.int_x or p.px
  local ty = p.int_y or p.py
  if not (tx and ty and tx >= 0 and ty >= 0) then
    return false
  end

  AT_Punched[AT_Key(tx, ty)] = AT_Now

  -- kalau ada drop di tile ini: block packet punch asli (supaya
  -- background/foreground TIDAK ikut kena pukul), biarkan AutoTakeStep
  -- yang ambil barangnya lewat packet "ambil object" sendiri.
  -- kalau tile kosong (tidak ada drop): biarkan punch jalan normal
  -- seperti biasa (bisa mukul block seperti biasa).
  local ok, hasDrop = pcall(AT_TileHasObject, tx, ty)
  if ok and hasDrop then
    return true -- block punch asli
  end
  return false
end

-- apakah tile (tx,ty) (atau tetangganya sesuai AT_TILE_RADIUS) baru saja di-punch?
function AT_TileActive(tx, ty)
  for dx = -AT_TILE_RADIUS, AT_TILE_RADIUS do
    for dy = -AT_TILE_RADIUS, AT_TILE_RADIUS do
      local t = AT_Punched[AT_Key(tx + dx, ty + dy)]
      if t and (AT_Now - t) <= AT_ACTIVE_WINDOW then return true end
    end
  end
  return false
end

function AutoTakeStep()
  if not AT_ENABLED then return end
  if Client == nil or Client.GetObjects == nil or SendPacketRaw == nil then return end

  local view = Client.GetView and Client.GetView() or nil
  if view then
    if not view.inWorld then return end
    if view.world ~= AT_LastWorld then
      AT_LastWorld = view.world
      AT_Asked = {}
      AT_Punched = {}
    end
  end

  -- buang tile yang sudah kedaluwarsa
  local any = false
  for k, t in pairs(AT_Punched) do
    if (AT_Now - t) > AT_ACTIVE_WINDOW then AT_Punched[k] = nil else any = true end
  end
  if not any then return end

  local me = GetLocal()
  if not me or me.netid == -1 or not me.pos then return end

  for _, o in ipairs(Client.GetObjects()) do
    local t = AT_Asked[o.oid]
    if not t or (AT_Now - t) > AT_RETRY_AFTER then
      local otx = math.floor((o.pos.x + AT_OBJ_CENTER) / AT_TILE_SIZE)
      local oty = math.floor((o.pos.y + AT_OBJ_CENTER) / AT_TILE_SIZE)
      if AT_TileActive(otx, oty) then
        local dx, dy = o.pos.x - me.pos.x, o.pos.y - me.pos.y
        if math.sqrt(dx * dx + dy * dy) <= AT_PICKUP_RANGE then
          AT_Asked[o.oid] = AT_Now
          SendPacketRaw(false, {
            type  = AT_PICKUP_TYPE,
            netid = me.netid,
            value = o.oid,
            x     = o.pos.x,
            y     = o.pos.y,
          })
        end
      end
    end
  end
end

-- ========== START MENU ==========
StartMenu =
  UI_Title(11550, "`2PROXY CGT `0by `c" .. CN() .. "") ..
  UI_Text("`5FAST WHEEL SCRIPT `7- `wproxy serba guna") ..
  UI_Gap() ..
  UI_Section(5956, "Kontak " .. CN() .. "") ..
  UI_Label("`wWhatsApp: `2+62 895-6224-75371") ..
  UI_Label("`wDiscord: `eHorus_gt") ..
  UI_Gap() ..
  UI_Text("`wThis script is personal and for your own use only.") ..
  UI_Text("`eIF YOU RESELL/SHARE THIS SCRIPT") ..
  UI_Text("`4PAY 5X THE AMOUNT/BAN") ..
  UI_Gap() ..
  UI_Text("`wScript ini pribadi dan hanya untuk dipakai sendiri.") ..
  UI_Text("`eJIKA KAMU MENJUAL ULANG/BAGIKAN SCRIPT INI") ..
  UI_Text("`4BAYAR 5X LIPAT/BAN") ..
  UI_Gap() ..
  UI_Section(5956, "Fitur Utama") ..
  UI_Text("`2- `wFast Wheel Reme / Qeme / Leme / Lewa") ..
  UI_Text("`2- `wWithdraw, deposit, convert, dan drop lock") ..
  UI_Text("`2- `wWrench Mode, Pull Message, dan Auto Take") ..
  UI_Text("`2- `wModal tracker, calculator, dan Auto Spam") ..
  UI_Text("`2- `wCollect WL/DL/BGL/Black `2otomatis `wterdeteksi dari backpack") ..
  UI_Gap() ..
  UI_Text("`wKetik `2/proxy `wdi chat untuk melihat semua command.") ..
  UI_Gap() ..
  "\nadd_button|startproxy|`2START `0SCRIPT|" ..
  UI_Gap() ..
  "\nend_dialog|closestartproxy|Close|"

ScriptStarted = false

AddHook("OnSendPacket", "ProxyStartGate", function(t, str)
  if str:find("buttonClicked|startproxy") then
    ScriptStarted = true
    return true
  end
  return false
end)

SendVariant({ v0 = "OnDialogRequest", v1 = StartMenu })
LogToConsole("`2[Proxy] `wTekan `2START SCRIPT `wdi dialog yang muncul.")

if HAS_SLEEP then
  while not ScriptStarted do
    Sleep(300)
  end
end
pcall(function() RemoveHook("ProxyStartGate") end)

-- ========== START ==========
GetDropTag(); CN()
if DropTagTampered then
  LogToConsole("`4Script dimodifikasi (tag drop diubah). Dihentikan.")
  return
end

local okStart, errStart = pcall(function()
  LogToConsole("`2=====================================")
  LogToConsole("`0       PROXY CGT `2by `c" .. CN() .. "")
  LogToConsole("`7  /proxy `2= command   `7/display `2= status")
  LogToConsole("`2=====================================")
  LogToConsole("`7  build: viewinv-defer-2")
  Sleep(500)

  -- lepas hook lama dulu supaya kalau script di-run ulang tidak terpasang dobel
  pcall(RemoveHook, "ProxyHook")
  pcall(RemoveHook, "ProxyVar")
  pcall(RemoveHook, "ProxyAutoTake")
  pcall(RemoveHook, "ProxyCvWrench")

  AddHook("OnSendPacket", "ProxyHook", Hook)
  AddHook("OnVariant", "ProxyVar", VarHook)
  AddHook("OnSendPacketRaw", "ProxyAutoTake", AutoTakeRawHook)
  AddHook("OnSendPacketRaw", "ProxyCvWrench", CvWrenchRawHook)

  InitInvTracking()
  ViewInvEnabled = true   -- Auto Balance langsung aktif saat script jalan
  ModalBase = TotalWL()

  Sleep(1000)
  Msg("`4[`9PROXY CGT BY `2" .. CN() .. "`4]")
  SendVariant({ v0 = "OnDialogRequest", v1 = opening })

  ProxyLog("Script berjalan. Ketik /proxy untuk daftar command.")
  ProxyLog("`2Auto Take (1 tile) aktif: punch tile berisi drop -> cuma drop yang keambil, block tidak ikut kepukul.")
  ProxyLog("`2Auto Convert ON `w| `2Wrench Mode: Pull ON `w(otomatis saat script jalan)")
  ProxyLog("`2Auto Balance setelah Pull: ON `w(ketik /vi untuk on/off)")
end)

if not okStart then
  LogToConsole("`4ERROR: " .. tostring(errStart))
end

-- ========== KEEP ALIVE + POLLING INVENTORY ==========
-- Jangan biarkan script "selesai", supaya hook tetap aktif terus.
-- Sekalian cek tiap 1 detik kalau ada WL/DL/BGL/Black yang baru masuk,
if HAS_SLEEP then
  local acc = 0
  while true do
    if DropTagTampered then
      pcall(RemoveHook, "ProxyHook"); pcall(RemoveHook, "ProxyVar")
      pcall(RemoveHook, "ProxyAutoTake"); pcall(RemoveHook, "ProxyCvWrench")
      break
    end
    local okLoop = pcall(function()
      Sleep(AT_TICK)
      AT_Now = AT_Now + AT_TICK
      pcall(AutoTakeStep)
      pcall(ViewInvPullStep)
      pcall(ViewInvFlush)
      pcall(DropJobStep)
      pcall(DawJobStep)
      pcall(WdJobStep)
      pcall(RelogStep)
      acc = acc + AT_TICK
      if acc >= 1000 then
        acc = acc - 1000
        pcall(CheckInvCollect)
        pcall(SpamTick)
      end
    end)
    if not okLoop then
      -- Sleep sendiri error: jangan busy-loop, coba lagi pelan-pelan
      pcall(Sleep, 1000)
    end
  end
end

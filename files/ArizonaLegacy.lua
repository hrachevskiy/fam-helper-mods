script_name('Arizona Legacy')
require 'lib.moonloader'
local imgui = require 'mimgui'
local ffi = require 'ffi'
local memory = require 'memory'
local encoding = require 'encoding'
-- Правка для Fam Helper: без cjson.dll (она есть не у всех) работает на dkjson
local okJson, cjson = pcall(require, 'cjson')
if not okJson then cjson = require 'dkjson' end
local sampev = require 'samp.events'
local new = imgui.new
local u8 = encoding.UTF8
encoding.default = 'CP1251'
ffi.cdef[[
void* __stdcall VirtualAlloc(void*, size_t, unsigned long, unsigned long);
void* __stdcall GetModuleHandleA(const char*);
void* __stdcall GetProcAddress(void*, const char*);
]]
local function cp(s)
 local ok,v=pcall(function() return u8:decode(tostring(s)) end)
 return ok and v or tostring(s)
end
local function utf(s)

 if not s:find('[\128-\255]') then return s end
 local i=1
 while i<=#s do
  local b=s:byte(i);local n=b<128 and 1 or (b>=194 and b<=223 and 2 or (b>=224 and b<=239 and 3 or (b>=240 and b<=244 and 4 or 0)))
  if n==0 or i+n-1>#s then return u8(s) end
  for j=1,n-1 do local c=s:byte(i+j);if c<128 or c>191 then return u8(s) end end
  i=i+n
 end
 return s
end
local function legacyText(s) return cp(s) end
local ready=false
local status=''
local function notice(s)
 status=s
 print('[Arizona Legacy] '..s)
end
local defaults={
 ui={animations=true},
 features={billboards=false,hide_mic=false,nametags=false,oldesc=false,pause=false,house=false,time=false,dialogs=false,tab=false,graphics=false,graphics_skybox=false,graphics_water=false,graphics_shadows=false},
 war={current_style=1,posX=21,posY=230,active_table=false,active_bop_table=false,active_boxes=true}
}
local cfg=defaults
local configPath=getWorkingDirectory()..'\\config\\ArizonaLegacy.json'
local function loadConfig()
 local f=io.open(configPath,'rb');if not f then return end
 local raw=f:read('*a');f:close()
 local ok,data=pcall(cjson.decode,raw)
 if not ok or type(data)~='table' then notice('Настройки повреждены: использованы значения по умолчанию.');return end
 for group,values in pairs(defaults) do
  if type(data[group])=='table' then
   for k,v in pairs(values) do
    local value=data[group][k]
    if type(value)==type(v) then cfg[group][k]=value end
   end
  end
 end
 cfg.war.current_style=math.max(1,math.min(5,math.floor(cfg.war.current_style)))
 cfg.war.posX=math.max(0,math.min(640,cfg.war.posX))
 cfg.war.posY=math.max(0,math.min(448,cfg.war.posY))
end
local function saveConfig()
 local dir=getWorkingDirectory()..'\\config'
 if not doesDirectoryExist(dir) then createDirectory(dir) end
 local f,err=io.open(configPath,'wb')
 if not f then notice('Не удалось сохранить настройки: '..tostring(err));return end
 local ok,why=f:write(cjson.encode(cfg));f:close()
 if not ok then notice('Ошибка записи настроек: '..tostring(why)) end
end
loadConfig()

cfg.ui.animations=true

local owned,hidden={},{}
local setWarCefVisibility=function() end
local function restoreWarServerDraws()
 for id,data in pairs(hidden) do
  if sampTextdrawIsExists(id) then
   local x,y=sampTextdrawGetPos(id)
   if x==-1000 and y==-1000 and sampTextdrawGetString(id)==data.text then sampTextdrawSetPos(id,data.x,data.y) end
  end
 end
 hidden={}
end
local function hideWarServerDraws()
 for id=0,2303 do
  if not owned[id] and not hidden[id] and sampTextdrawIsExists(id) then
   local text=sampTextdrawGetString(id) or ''

   if text:find('Gang Wars',1,true) or text:find('Mafia Wars',1,true) or text:find('Time: %d+:%d+') then
    local x,y=sampTextdrawGetPos(id)
    hidden[id]={x=x,y=y,text=text};sampTextdrawSetPos(id,-1000,-1000)
   end
  end
 end
end
local function makeEnv(name)
 local mapping={}
 local env=setmetatable({hostConfig=cfg,saveHostConfig=saveConfig,legacyText=legacyText,
  cjson=cjson,setWarCefVisibility=function(v) return setWarCefVisibility(v) end,
  imgui=imgui,new=new,u8=function(s)return s end,wm={WM_LBUTTONDOWN=0x201,WM_KEYUP=0x101},vkeys={VK_LBUTTON=1,VK_ESCAPE=27},
  hideWarServerDraws=hideWarServerDraws,restoreWarServerDraws=restoreWarServerDraws}, {__index=_G})
 local function allocate(old)
  if mapping[old] then return mapping[old] end

  for id=2048,2303 do
   if not owned[id] and not sampTextdrawIsExists(id) then mapping[old]=id;owned[id]=name;return id end
  end
  error('Arizona Legacy: свободные ID textdraw закончились')
 end
 env.sampTextdrawCreate=function(old,text,x,y)
  local id=allocate(old);sampTextdrawCreate(id,text,x,y)
 end
 env.sampTextdrawIsExists=function(old) local id=mapping[old];return id~=nil and sampTextdrawIsExists(id) end
 env.sampTextdrawDelete=function(old)
  local id=mapping[old]
  if id then if sampTextdrawIsExists(id) then sampTextdrawDelete(id) end;owned[id]=nil;mapping[old]=nil end
 end
 for _,fn in ipairs({'sampTextdrawSetStyle','sampTextdrawSetAlign','sampTextdrawSetLetterSizeAndColor',
  'sampTextdrawSetOutlineColor','sampTextdrawSetProportional','sampTextdrawSetBoxColorAndSize',
  'sampTextdrawSetString','sampTextdrawSetPos','sampTextdrawSetShadow','sampTextdrawSetSelectable',
  'sampTextdrawSetModelRotationZoomVehColor','sampTextdrawSetModel'}) do
  local native=_G[fn]
  env[fn]=function(old,...) local id=mapping[old];if id and native then return native(id,...) end end
 end
 for _,fn in ipairs({'sampTextdrawGetBoxEnabledColorAndSize','sampTextdrawGetString','sampTextdrawGetPos'}) do
  local native=_G[fn]
  env[fn]=function(old,...) local id=mapping[old];if id then return native(id,...) end end
 end
 return env
end
local function createHouse(env)
 setfenv(1,env)
local cjson = nil
local IsExists, Create, Delete = sampTextdrawIsExists, sampTextdrawCreate, sampTextdrawDelete
local SetStyle, SetAlign = sampTextdrawSetStyle, sampTextdrawSetAlign
local SetColor = sampTextdrawSetLetterSizeAndColor
local SetOutline = sampTextdrawSetOutlineColor
local SetProp = sampTextdrawSetProportional

local HOUSE_TD_BASE = 2200
local HOUSE_TD_BG   = 2199
local BIZ_TD_BASE   = 1000
local BIZ_TD_BG     = 999

local active = true

local labelX = 415.0
local valueX = 495.0
local centerX = 530.0

local topY = 140.0

local LINE_H_TOP = 30.0
local LINE_H = 22.0

local houseLabelX = 570.0
local houseNumX   = 625.0

local HIDE_DISTANCE = 2.0

local COL_WHITE = 0xFFFFFFFF

local HOUSE_SIZE_X = 0.5
local HOUSE_SIZE_Y = 1.4
local LINE_SIZE_X = 0.58
local LINE_SIZE_Y = 1.25

local BG_X = 625.0
local BG_Y = 140.0
local BG_WIDTH = 405.0
local BG_HEIGHT = 17.0
local BG_COLOR = 0x80000000

local ROOF_MAP = {
    { pattern = "Байкеры",         replacement = "TRB Bikers" },
    { pattern = "Tierra",          replacement = "TRB Bikers" },
    { pattern = "TRB",             replacement = "TRB Bikers" },
    { pattern = "Якудза",          replacement = "Yakuza" },
    { pattern = "Yakuza",          replacement = "Yakuza" },
    { pattern = "Варлок",          replacement = "Warlock" },
    { pattern = "Warlock",         replacement = "Warlock" },
    { pattern = "ЛКН",             replacement = "LCN" },
    { pattern = "LCN",             replacement = "LCN" },
    { pattern = "Русская мафия",   replacement = "Russian Mafia" },
    { pattern = "Russian Mafia",   replacement = "Russian Mafia" },
}

local entPos = nil
local lastInfo = nil
local lastIsBiz = false
local tdShown = false

function init() cjson = require('cjson') end
function setEnabled(value)
 active = value
 if not active then clearAll(); tdShown=false; entPos=nil; lastInfo=nil end
end
function tick()
 if not active or not entPos or not lastInfo then return end
 local x,y,z = getCharCoordinates(PLAYER_PED)
 local d=(x-entPos.x)^2+(y-entPos.y)^2+(z-entPos.z)^2
 if d > HIDE_DISTANCE^2 then
  if tdShown then clearAll(); tdShown=false end
 elseif not tdShown then
  if lastIsBiz then showBizInfo(lastInfo) else showHouseInfo(lastInfo) end
  tdShown=true
 end
end
function handleCef(str)
 if not active or not cjson or not str:find('businessInfo',1,true) then return end
 local isHouse=str:find('Частный дом',1,true) or str:find('Квартира',1,true)
 local isBiz=str:find('Номер бизнеса',1,true)
 if not isHouse and not isBiz then return end
 local raw=str:match('(%[.*%])')
 if not raw then return end
 local ok,data=pcall(cjson.decode,raw)
 if not ok or type(data)~='table' or type(data[2])~='table' or type(data[2].businessInfo)~='table' then return end
 lastInfo=data[2].businessInfo; lastIsBiz=not not isBiz
 local x,y,z=getCharCoordinates(PLAYER_PED); entPos={x=x,y=y,z=z}
 if lastIsBiz then showBizInfo(lastInfo) else showHouseInfo(lastInfo) end
 tdShown=true
 return false
end
function showHouseInfo(info)
    clearAll()

    local fields = {}
    if info.info then
        for _, item in ipairs(info.info) do
            if item.title and item.value ~= nil then
                fields[item.title] = tostring(item.value)
            end
        end
    end

    local houseNum = fields["Номер дома"] or "0"
    local owner    = fields["Владелец"] or "None"
    local priceRaw = fields["Стоимость"] or "0"
    local status   = fields["Статус дверей"] or "Закрыто"
    local rooms    = fields["Комнат"] or "0"

    local priceClean = priceRaw:gsub("[^%d]", "")
    local priceNum = tonumber(priceClean) or 0

    local klass = "NONE"
    local priceFormatted = "$" .. tostring(math.floor(priceNum))
    local isOpen = status:find("Открыт", 1, true) or status:find("открыт", 1, true)
    local statusCode = isOpen and "~g~" or "~r~"
    local statusText = isOpen and "OPEN" or "CLOSE"

    createBackground(HOUSE_TD_BG)

    createTD(HOUSE_TD_BASE + 1, "HOUSE", houseLabelX, topY, 2, 3, HOUSE_SIZE_X, HOUSE_SIZE_Y, COL_WHITE)
    createTD(HOUSE_TD_BASE + 2, "~g~" .. houseNum, houseNumX, topY, 2, 3, HOUSE_SIZE_X, HOUSE_SIZE_Y, COL_WHITE)

    local yOwner = topY + LINE_H_TOP
    local yKlass = yOwner + LINE_H_TOP

    createTD(HOUSE_TD_BASE + 3, "OWNER: ~g~" .. owner, centerX, yOwner, 3, 2, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(HOUSE_TD_BASE + 4, "KLASS:", labelX, yKlass, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(HOUSE_TD_BASE + 5, "~g~" .. klass, valueX, yKlass, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)

    local yPrice = yKlass + LINE_H
    createTD(HOUSE_TD_BASE + 6, "PRICE:", labelX, yPrice, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(HOUSE_TD_BASE + 7, "~g~" .. priceFormatted, valueX, yPrice, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)

    local yRooms = yPrice + LINE_H
    createTD(HOUSE_TD_BASE + 8, "ROOMS:", labelX, yRooms, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(HOUSE_TD_BASE + 9, "~g~" .. rooms, valueX, yRooms, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)

    local yStatus = yRooms + LINE_H
    createTD(HOUSE_TD_BASE + 10, "STATUS:", labelX, yStatus, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(HOUSE_TD_BASE + 11, statusCode .. statusText, valueX, yStatus, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
end

function translateRoof(roof)
    if not roof or roof == "" then return "NONE" end
    for _, entry in ipairs(ROOF_MAP) do
        if roof:find(entry.pattern, 1, true) then
            return (entry.replacement:gsub("%s", "_"))
        end
    end
    return legacyText(roof):gsub("%s", "_")
end

function showBizInfo(info)
    clearAll()

    local fields = {}
    if info.info then
        for _, item in ipairs(info.info) do
            if item.title and item.value ~= nil then
                fields[item.title] = tostring(item.value)
            end
        end
    end

    local houseNum = fields["Номер бизнеса"] or "0"
    local owner    = fields["Владелец"] or "None"
    local priceRaw = fields["Стоимость"] or "0"
    local status   = fields["Статус дверей"] or "Закрыто"
    local roofRaw  = fields["Крыша"] or "NONE"
    local roof     = translateRoof(roofRaw)

    local priceClean = priceRaw:gsub("[^%d]", "")
    local priceNum = tonumber(priceClean) or 0

    local klass = "NONE"
    local priceFormatted = "$" .. tostring(math.floor(priceNum))
    local isOpen = status:find("Открыт", 1, true) or status:find("открыт", 1, true)
    local statusCode = isOpen and "~g~" or "~r~"
    local statusText = isOpen and "OPEN" or "CLOSE"

    createBackground(BIZ_TD_BG)

    createTD(BIZ_TD_BASE + 1, "BUSINESS", houseLabelX, topY, 2, 3, HOUSE_SIZE_X, HOUSE_SIZE_Y, COL_WHITE)
    createTD(BIZ_TD_BASE + 2, "~g~" .. houseNum, houseNumX, topY, 2, 3, HOUSE_SIZE_X, HOUSE_SIZE_Y, COL_WHITE)

    local yOwner = topY + LINE_H_TOP
    local yKlass = yOwner + LINE_H_TOP

    createTD(BIZ_TD_BASE + 3, "OWNER: ~g~" .. owner, centerX, yOwner, 3, 2, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(BIZ_TD_BASE + 4, "KLASS:", labelX, yKlass, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(BIZ_TD_BASE + 5, "~g~" .. klass, valueX, yKlass, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)

    local yPrice = yKlass + LINE_H
    createTD(BIZ_TD_BASE + 6, "PRICE:", labelX, yPrice, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(BIZ_TD_BASE + 7, "~g~" .. priceFormatted, valueX, yPrice, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)

    local yRooms = yPrice + LINE_H
    createTD(BIZ_TD_BASE + 8, "ROOF:", labelX, yRooms, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(BIZ_TD_BASE + 9, "~g~" .. roof, valueX, yRooms, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)

    local yStatus = yRooms + LINE_H
    createTD(BIZ_TD_BASE + 10, "STATUS:", labelX, yStatus, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
    createTD(BIZ_TD_BASE + 11, statusCode .. statusText, valueX, yStatus, 3, 1, LINE_SIZE_X, LINE_SIZE_Y, COL_WHITE)
end

function createBackground(bgId)
    Delete(bgId)
    Create(bgId, "Box", BG_X, BG_Y)
    SetStyle(bgId, 0)
    SetAlign(bgId, 1)
    SetColor(bgId, 0.0, BG_HEIGHT, 0x00000000)
    SetOutline(bgId, 0, 0x00000000)
    SetProp(bgId, 1)
    sampTextdrawSetBoxColorAndSize(bgId, 1, BG_COLOR, BG_WIDTH, 0.0)
end

function createTD(id, text, x, y, style, align, sizeX, sizeY, color)
    Delete(id)
    Create(id, text, x, y)
    SetStyle(id, style)
    SetAlign(id, align)
    SetOutline(id, 1, 0x80000000)
    SetColor(id, sizeX, sizeY, color)
    SetProp(id, 1)
end

function clearAll()
    Delete(HOUSE_TD_BG)
    Delete(BIZ_TD_BG)
    for i = 1, 11 do
        Delete(HOUSE_TD_BASE + i)
        Delete(BIZ_TD_BASE + i)
    end
end
return {init=init,setEnabled=setEnabled,tick=tick,handleCef=handleCef,shutdown=clearAll}

end

local function createWar(env)
 setfenv(1,env)
local player_nickname = ""

local ccolors = {
['GROVE'] = 0xFF50EE50,
['BALLAS'] = 0xFFFF75FF,
['LCN'] = 0xFFF46AA2,
['RM'] = 0xFF0088C2,
['YAKUZA'] = 0xFFFE5353,
['WARLOCK'] = 0xFF808080,
['TR_BIKERS'] = 0xFFFFC928,
['RIFA'] = 0xFF0080FF,
['VAGOS'] = 0xFFFFFF65,
['WOLVES'] = 0xFF898989,
['AZTECAS'] = 0xFF89EAFF,
['CRIME'] = 0xFFFFFFFF,
['GOVERNMENT'] = 0xFFFFFFFF
}

local styles = {
{
    name = "Old Getto War",
    config_path = "BackOldTable.json",
    names = {
        ['GROVE'] = 'GROVE',
        ['BALLAS'] = 'BALLAS',
        ['LCN'] = 'LCN',
        ['RM'] = 'RM',
        ['YAKUZA'] = 'YAKUZA',
        ['WARLOCK'] = 'WARLOCK',
        ['TIERRA ROBADA'] = 'TRB',
        ['RIFA'] = 'Rifa',
        ['VAGOS'] = 'Vagos',
        ['WOLVES'] = 'Wolves',
        ['AZTECAS'] = 'Aztecas',
        ['CRIME'] = 'Criminal',
        ['GOVERNMENT'] = 'Gov'
    },
    default_pos = {141.0, 384.548},
    td_id = {
        BACKGROUND = 1, GANG_1 = 2, GANG_2 = 3, TIME = 4, TITLE = 5,
        BOX_IN = 6, SCORE_1 = 7, SCORE_2 = 8, TEXT = 9
    },
    tdd = {
        {id = 1, text = "Box", x = 0, y = 0, letter_width = 0.0, letter_height = 6.4664, line_width = 249.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xA2000000, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 2, text = "WOLVES:_5", x = 1.3332, y = 28.7045, letter_width = 0.3355, letter_height = 1.5750, line_width = -21.0, line_height = 0.0, align = 1, letter_color = 0xCFD0D07F, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 1},
        {id = 3, text = "VAGOS:_52", x = 1.3332, y = 43.2056, letter_width = 0.3355, letter_height = 1.5750, line_width = -21.0, line_height = 0.0, align = 1, letter_color = 0xCFD0D07F, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 1},
        {id = 4, text = "TIME:_00:00", x = 1.3332, y = 14.9038, letter_width = 0.3355, letter_height = 1.5750, line_width = -21.0, line_height = 0.0, align = 1, letter_color = 0xCFD0D07F, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 1},
        {id = 5, text = "GANG_WARS", x = 54.6363, y = -0.9974, letter_width = 0.3355, letter_height = 1.7348, line_width = 0.0, line_height = -21.0, align = 2, letter_color = 0xFFC83232, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 1},
        {id = 6, text = "Box", x = 112.5068, y = 0, letter_width = 0.0, letter_height = 6.4664, line_width = 310.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xA2000000, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 7, text = "5", x = 141.7417, y = 28.7045, letter_width = 0.3355, letter_height = 1.5750, line_width = 0.5899, line_height = 31.0, align = 2, letter_color = 0xCFD0D07F, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 1},
        {id = 8, text = "12", x = 141.7417, y = 43.2056, letter_width = 0.3355, letter_height = 1.5750, line_width = 0.5899, line_height = 31.0, align = 2, letter_color = 0xCFD0D07F, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 1},
        {id = 9, text = "IN_ZONE", x = 140.5416, y = -0.9974, letter_width = 0.3355, letter_height = 1.7348, line_width = 0.0, line_height = -21.0, align = 2, letter_color = 0xFFC83232, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 1}
    },
    getBoxWidth = function(x)
        local x1, w1 = 141, 249
        local x2, w2 = 8, 116
        local a = (w2 - w1) / (x2 - x1)
        local b = w1 - a * x1
        return a * x + b
    end
},
{
    name = "DiamondVisual",
    config_path = "DiamondVisual.json",
    names = {
        ['GROVE'] = 'Grove_Street',
        ['BALLAS'] = 'Ballas_Gang',
        ['LCN'] = 'La_Cosa_Nostra',
        ['RM'] = 'Russian_Mafia',
        ['YAKUZA'] = 'Yakuza_Mafia',
        ['WARLOCK'] = 'Warlock_MC',
        ['TR_BIKERS'] = 'TRB',
        ['RIFA'] = 'Rifa_Gang',
        ['VAGOS'] = 'Los-Santos_Vagos',
        ['WOLVES'] = 'Night_Wolves',
        ['AZTECAS'] = 'Varios_Los_Aztecas',
        ['CRIME'] = 'Criminal',
        ['GOVERNMENT'] = 'Government'
    },
    default_pos = {10.0000, 250.0000},
    td_id = {
        BACKGROUND = 1, GANG_1 = 2, GANG_2 = 3, TIME = 4, KILLS_1 = 10, KILLS_2 = 11
    },
    tdd = {
        {id = 1, text = "Box", x = 0, y = 0, letter_width = 0.0, letter_height = 6.2333, line_width = 217.4597, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0x42000000, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 2, text = "Night_Wolves", x = 5, y = 25, letter_width = 0.45, letter_height = 0.95, line_width = 180.0, line_height = 0.0, align = 1, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 3, text = "Varios_Los_Aztecas", x = 5, y = 40, letter_width = 0.45, letter_height = 0.95, line_width = 180.0, line_height = 0.0, align = 1, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 4, text = "Time:_00:00", x = 5, y = 10, letter_width = 0.45, letter_height = 0.95, line_width = -21.0, line_height = 0.0, align = 1, letter_color = 0xFF1E9C1F, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 10, text = "5", x = 195, y = 25, letter_width = 0.45, letter_height = 0.95, line_width = 30.0, line_height = 0.0, align = 2, letter_color = 0xFFFF0000, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 11, text = "12", x = 195, y = 40, letter_width = 0.45, letter_height = 0.95, line_width = 30.0, line_height = 0.0, align = 2, letter_color = 0xFFFF0000, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1}
    },
    getBoxWidth = function(x)
        local x1, w1 = 10.0000, 217.4597
        local x2, w2 = 220.0000, 427.0000
        local a = (w2 - w1) / (x2 - x1)
        local b = w1 - a * x1
        return a * x + b
    end
},
{
    name = "AdvanceVisual",
    config_path = "AdvanceVisual.json",
    names = {
        ['GROVE'] = 'Grove_Street',
        ['BALLAS'] = 'East_Side_Ballas',
        ['LCN'] = 'La_Cosa_Nostra',
        ['RM'] = 'Russian_Mafia',
        ['YAKUZA'] = 'Yakuza_Mafia',
        ['WARLOCK'] = 'Warlock_MC',
        ['TR_BIKERS'] = 'TRB',
        ['RIFA'] = 'San_Fierro_Rifa',
        ['VAGOS'] = 'Los_Santos_Vagos',
        ['WOLVES'] = 'Night_Wolves',
        ['AZTECAS'] = 'Los_Varios_Aztecas',
        ['CRIME'] = 'Criminal',
        ['GOVERNMENT'] = 'Government'
    },
    default_pos = {5.6666, 270.4739},
    td_id = {
        BACKGROUND = 1, GANG_1 = 10, GANG_2 = 11, TIME = 4, KILLS_1 = 2, KILLS_2 = 3
    },
    tdd = {
        {id = 1, text = "Box", x = 0, y = 0, letter_width = 0.0, letter_height = 4.2333, line_width = 155.0000, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xB2000000, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 10, text = "Varios_Los_Aztecas", x = 0.6334, y = 11.49942763672, letter_width = 0.33639898896217, letter_height = 1.5776000022888, line_width = 180.0, line_height = 0.0, align = 1, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 11, text = "The_Ballas", x = 0.6334, y = 24.19272597656, letter_width = 0.33639898896217, letter_height = 1.5776000022888, line_width = 180.0, line_height = 0.0, align = 1, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 4, text = "Time:_06:25", x = 0.6334, y = -1, letter_width = 0.33639898896217, letter_height = 1.5576000022888, line_width = -21.0, line_height = 0.0, align = 1, letter_color = 0xFF1E9C1F, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 2, text = "~r~Varios_Los_Aztecas___32", x = 0.6334, y = 11.49942763672, letter_width = 0.33639898896217, letter_height = 1.5776000022888, line_width = 30.0, line_height = 0.0, align = 1, letter_color = 0xFFFF0000, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1},
        {id = 3, text = "~r~The_Ballas___29", x = 0.6334, y = 24.19272597656, letter_width = 0.33639898896217, letter_height = 1.5776000022888, line_width = 30.0, line_height = 0.0, align = 1, letter_color = 0xFFFF0000, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 1}
    },
    getBoxWidth = function(x)
        local x1, w1 = 5.6666, 155.0000
        local x2, w2 = 180.0000, 330.0000
        local a = (w2 - w1) / (x2 - x1)
        local b = w1 - a * x1
        return a * x + b
    end
},
{
    name = "EvolveVisual",
    config_path = "EvolveVisual.json",
    names = {
        ['GROVE'] = 'Grove_Street',
        ['BALLAS'] = 'East_Side_Ballas',
        ['LCN'] = 'La_Cosa_Nostra',
        ['RM'] = 'Russian_Mafia',
        ['YAKUZA'] = 'Yakuza_Mafia',
        ['WARLOCK'] = 'Warlock_MC',
        ['TR_BIKERS'] = 'TRB',
        ['RIFA'] = 'San_Fierro_Rifa',
        ['VAGOS'] = 'Los_Santos_Vagos',
        ['WOLVES'] = 'Night_Wolves',
        ['AZTECAS'] = 'Los_Varios_Aztecas',
        ['CRIME'] = 'Criminal',
        ['GOVERNMENT'] = 'Government'
    },
    default_pos = {0, 0},
    td_id = {
        BG2 = 2, BG3 = 3, BG4 = 4, BG5 = 5, BG6 = 6, BG7 = 7, BG8 = 8, GANG_1 = 27, GANG_2 = 28, TIME = 29, KILLS_1 = 25, KILLS_2 = 26, MYSCORE = 9, DAMAGE = 10, MYKILLS = 11, TOP = 12, NICK1 = 13, NICK2 = 14, DAMAGESROCE = 16, KILLSSCORE = 15, KILL1NIZ = 17, KILL2NIZ = 18
    },
    tdd = {
        {id = 2, text = "FixChit", x = 42.366600, y = 218.022202, letter_width = 0, letter_height = 0, line_width = 16, line_height = 18, align = 1, letter_color = 0xFFFA3553, use_box = false, box_color = 0xFF384FFF, bg_color = 255, style = 4, proportional = true, shadow = 0, outline = 0},
        {id = 3, text = "FixWhite", x = 50.366600, y = 220.896301, letter_width = 0, letter_height = 0, line_width = 83.859901, line_height = 19, align = 1, letter_color = 0xFFFA3553, use_box = false, box_color = 0xFF384FFF, bg_color = 255, style = 4, proportional = true, shadow = 0, outline = 0},
        {id = 4, text = "FixChit", x = 120.732903, y = 281.648102, letter_width = 0, letter_height = 0, line_width = 16, line_height = 18, align = 1, letter_color = 0xFFFA3553, use_box = false, box_color = 0xFF384FFF, bg_color = 255, style = 4, proportional = true, shadow = 0, outline = 0},
        {id = 5, text = "FixWhite", x = 44.833099, y = 277.726013, letter_width = 0, letter_height = 0, line_width = 83.859901, line_height = 19, align = 1, letter_color = 0xFFFA3553, use_box = false, box_color = 0xFF384FFF, bg_color = 255, style = 4, proportional = true, shadow = 0, outline = 0},
        {id = 6, text = "FixWhite", x = 44.700001, y = 227.148102, letter_width = 0, letter_height = 0, line_width = 89.569901, line_height = 20, align = 1, letter_color = 0xFF191919, use_box = false, box_color = 0xFF384FFF, bg_color = 255, style = 4, proportional = true, shadow = 0, outline = 0},
        {id = 7, text = "FixWhite", x = 44.666500, y = 247.533203, letter_width = 0, letter_height = 0, line_width = 89.569903, line_height = 21.1, align = 1, letter_color = 0xFF191919, use_box = false, box_color = 0xFF384FFF, bg_color = 255, style = 4, proportional = true, shadow = 0, outline = 0},
        {id = 8, text = "FixWhite", x = 44.766602, y = 269.133209, letter_width = 0, letter_height = 0, line_width = 89.569504, line_height = 21.1, align = 1, letter_color = 0xFF191919, use_box = false, box_color = 0xFF384FFF, bg_color = 255, style = 4, proportional = true, shadow = 0, outline = 0},
        {id = 27, text = "GANG1", x = 61.500401, y = 230.525803, letter_width = 0, letter_height = 0, line_width = 12, line_height = 14, align = 1, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0x00000000, bg_color = 0x00000000, style = 5, proportional = false, shadow = 0, outline = 0},
        {id = 28, text = "GANG2", x = 105.499802, y = 230.525803, letter_width = 0, letter_height = 0, line_width = 12, line_height = 14, align = 1, letter_color = 0xFFFFEEAA, use_box = false, box_color = 0x00000000, bg_color = 0x00000000, style = 5, proportional = false, shadow = 0, outline = 0},
        {id = 17, text = "KILLS1NIZ", x = 42.799900, y = 224.562805, letter_width = 0, letter_height = 0, line_width = 22, line_height = 25, align = 1, letter_color = 0x5E000000, use_box = false, box_color = 0x00000000, bg_color = 0x00000000, style = 5, proportional = false, shadow = 0, outline = 0},
        {id = 18, text = "KILLS2NIZ", x = 113.833000, y = 224.562805, letter_width = 0, letter_height = 0, line_width = 22, line_height = 25, align = 1, letter_color = 0x5E000000, use_box = false, box_color = 0x00000000, bg_color = 0x00000000, style = 5, proportional = false, shadow = 0, outline = 0},
        {id = 9, text = "MY_PERSONAL_SCORE", x = 89.733200, y = 248.588806, letter_width = 0.141399, letter_height = 0.641700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 10, text = "DAMAGE", x = 96.699600, y = 257.299805, letter_width = 0.141200, letter_height = 0.641700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0x3CFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 11, text = "KILLS", x = 57.900200, y = 257.299805, letter_width = 0.141200, letter_height = 0.641700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0x3CFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 12, text = "TOP", x = 89.166603, y = 270.288605, letter_width = 0.141200, letter_height = 0.641700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 13, text = "Player_Name", x = 66.166603, y = 278.585114, letter_width = 0.141200, letter_height = 0.641700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0x3CFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 14, text = "Player_Name", x = 111.333099, y = 278.585114, letter_width = 0.141200, letter_height = 0.641700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0x3CFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 15, text = "0", x = 68.066200, y = 256.514709, letter_width = 0.138600, letter_height = 0.782800, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 16, text = "1", x = 112.500000, y = 256.514709, letter_width = 0.138600, letter_height = 0.782800, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 29, text = "Time:_06:25", x = 89.400002, y = 232.610901, letter_width = 0.214399, letter_height = 1.081400, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 25, text = "40", x = 54.400101, y = 231.651901, letter_width = 0.158600, letter_height = 1.093700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 0},
        {id = 26, text = "32", x = 125.166603, y = 231.651901, letter_width = 0.158600, letter_height = 1.093700, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = true, shadow = 0, outline = 0},
    },
    getBoxWidth = function(x)
        return 0
    end,
    isInitialized = false
},
{
    name = "Old Fam War",
    config_path = "CustomCenterTable.json",
    names = {
        ['GROVE'] = 'Grove',
        ['BALLAS'] = 'Ballas',
        ['LCN'] = 'LCN',
        ['RM'] = 'Mafia',
        ['YAKUZA'] = 'Yakuza',
        ['WARLOCK'] = 'Warlock',
        ['TR_BIKERS'] = 'TRB',
        ['RIFA'] = 'Rifa',
        ['VAGOS'] = 'Vagos',
        ['WOLVES'] = 'Wolves',
        ['AZTECAS'] = 'Aztecas',
        ['CRIME'] = 'Crime',
        ['GOVERNMENT'] = 'Gov'
    },
    default_pos = {149.97, 348.93},
    td_id = {
        BACKGROUND = 1, RED_STRIPE = 7, GRAY_GAP = 8, RED_STRIPE2 = 9, GANG1_BG = 0, GANG2_BG = 50, GANG_1 = 2, GANG_2 = 200, KILLS_1 = 201, KILLS_2 = 202, KILLS1_TEN = 241, KILLS2_TEN = 242, KILLS1_HUNDRED = 291, KILLS2_HUNDRED = 292, KILLS1_DIGIT1 = 216, KILLS1_DIGIT2 = 217, KILLS1_DIGIT3 = 220, KILLS2_DIGIT1 = 218, KILLS2_DIGIT2 = 219, KILLS2_DIGIT3 = 221, TITLE = 203, TERRITORY_NUM = 300, TIME_MIN1 = 211, TIME_MIN2 = 212, TIME_COLON = 213, TIME_SEC1 = 214, TIME_SEC2 = 215, X1 = 206, X2 = 210, BRACKET_LEFT = 208, BRACKET_RIGHT = 209
    },
    tdd = {
        {id = 1, text = "Box", x = 0, y = 0, letter_width = 0.0, letter_height = 5.8, line_width = 265.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xFF1E1E22, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 7, text = "Box", x = 0, y = 0, letter_width = 0.0, letter_height = 1.1, line_width = 265.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xFF7A1D1E, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 8, text = "Box", x = 0, y = 21, letter_width = 0.0, letter_height = 0.01, line_width = 265.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xFF1E1E22, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 9, text = "Box", x = 0, y = 17, letter_width = 0.0, letter_height = 0.01, line_width = 265.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xFF7A1D1E, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 25, text = "Box", x = 88, y = 23.8, letter_width = 0.0, letter_height = 1.05, line_width = 149.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xFF141414, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 50, text = "Box", x = 88, y = 39.5, letter_width = 0.0, letter_height = 1.05, line_width = 149.0, line_height = 0.0, align = 1, letter_color = -1, use_box = true, box_color = 0xFF141414, bg_color = 255, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 2, text = "Pointless", x = 4, y = 25, letter_width = 0.22, letter_height = 0.75, line_width = 150.0, line_height = 0.0, align = 1, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 200, text = "pointless", x = 4, y = 41, letter_width = 0.22, letter_height = 0.75, line_width = 150.0, line_height = 0.0, align = 1, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 201, text = "0", x = 77.4, y = 19.3, letter_width = 0.3, letter_height = 1.8, line_width = 18.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 202, text = "0", x = 77.4, y = 35, letter_width = 0.3, letter_height = 1.8, line_width = 18.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 241, text = "1", x = 75.4, y = 19.3, letter_width = 0.3, letter_height = 1.8, line_width = 18.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 242, text = "1", x = 75.4, y = 35, letter_width = 0.3, letter_height = 1.8, line_width = 18.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 291, text = "0", x = 82.5, y = 19.3, letter_width = 0.3, letter_height = 1.8, line_width = 18.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 292, text = "0", x = 82.5, y = 35, letter_width = 0.3, letter_height = 1.8, line_width = 18.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 216, text = "1", x = 73, y = 19.3, letter_width = 0.3, letter_height = 1.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 217, text = "2", x = 81, y = 19.3, letter_width = 0.3, letter_height = 1.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 220, text = "3", x = 89, y = 19.3, letter_width = 0.3, letter_height = 1.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 218, text = "0", x = 73.4, y = 35, letter_width = 0.3, letter_height = 1.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 219, text = "2", x = 81.4, y = 35, letter_width = 0.3, letter_height = 1.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 221, text = "5", x = 89.4, y = 35, letter_width = 0.3, letter_height = 1.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFF7A1D1E, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 203, text = "WAR", x = 35, y = 2, letter_width = 0.15, letter_height = 0.6, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 204, text = "FOR", x = 47, y = 2, letter_width = 0.15, letter_height = 0.6, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 205, text = "TERRITORY", x = 66, y = 2, letter_width = 0.15, letter_height = 0.6, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 300, text = "46", x = 85, y = 2, letter_width = 0.15, letter_height = 0.6, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 211, text = "1", x = 95.8, y = 41.5, letter_width = 0.15, letter_height = 0.9, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 212, text = "0", x = 99.3, y = 41.5, letter_width = 0.15, letter_height = 0.9, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 213, text = ":", x = 103, y = 41.5, letter_width = 0.15, letter_height = 0.9, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 214, text = "0", x = 104.5, y = 41.5, letter_width = 0.15, letter_height = 0.9, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 215, text = "0", x = 108, y = 41.5, letter_width = 0.15, letter_height = 0.9, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 206, text = "X", x = 93.5, y = 35, letter_width = 0.20	, letter_height = 0.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 210, text = "X", x = 107.5, y = 35, letter_width = 0.20, letter_height = 0.8, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 2, proportional = false, shadow = 0, outline = 0},
        {id = 223, text = "(", x = 104.8, y = 20.7, letter_width = 0.7, letter_height = 2, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0},
        {id = 222, text = ")", x = 96.4, y = 20.7, letter_width = 0.7, letter_height = 2, line_width = 0.0, line_height = 0.0, align = 2, letter_color = 0xFFFFFFFF, use_box = false, box_color = 0, bg_color = 150, style = 1, proportional = true, shadow = 0, outline = 0}
    },
    getBoxWidth = function(x)
        return 265.0
    end
}
}

for _,style in ipairs(styles) do
 table.sort(style.tdd,function(a,b) return a.id<b.id end)
end

local getGameDirectory = getGameDirectory
local sampTextdrawCreate = sampTextdrawCreate

local config = hostConfig.war
local currentStyleIndex = math.max(1, math.min(5, tonumber(config.current_style) or 1))
local currentStyle = styles[currentStyleIndex]
local function saveConfig() saveHostConfig() end
local function loadConfig() end

local style_active = {
    [1] = new.bool(false),
    [2] = new.bool(false),
    [3] = new.bool(false),
    [4] = new.bool(false),
    [5] = new.bool(false)
}

loadConfig()

if config.active_table then

    if currentStyleIndex >= 1 and currentStyleIndex <= #style_active and style_active[currentStyleIndex] then
        style_active[currentStyleIndex][0] = true
    end
end

local warData = {}
local war_active = false
local total_war_damage = 0
local current_kills = 0

local WinState = new.bool()
local active_bop_table = new.bool(config.active_bop_table)
local active_boxes = new.bool(config.active_boxes)
local isPositioningMode = false

local posX = new.float(config.posX)
local posY = new.float(config.posY)
local vis_test_act = false

local test_kills1 = new.float(55)
local test_kills2 = new.float(111)
local test_time_min = new.float(10)
local test_time_sec = new.float(0)

local function getGangColor(gangName)
    return ccolors[string.upper(gangName)] or 0xFFFFFFFF
end

local function hideServerTextdraws()
 if not war_active and not vis_test_act then return end
 hideWarServerDraws()
end

function destroyWarTextdraws()
    for _, data in ipairs(currentStyle.tdd) do
        if sampTextdrawIsExists(data.id) then
            sampTextdrawDelete(data.id)
        end
    end

    if currentStyleIndex == 4 then
        currentStyle.isInitialized = false
    end
end

function createWarTextdraws(baseX, baseY)
    baseX = baseX or posX[0]
    baseY = baseY or posY[0]
    local boxWidth = currentStyle.getBoxWidth(baseX)

    hideServerTextdraws()

    for _, data in ipairs(currentStyle.tdd) do
        local isBopElement = false
        if currentStyle.td_id.BOX_IN and currentStyle.td_id.TEXT then
            isBopElement = data.id >= currentStyle.td_id.BOX_IN and data.id <= currentStyle.td_id.TEXT
        elseif currentStyle.td_id.BOX_IN then
            isBopElement = data.id >= currentStyle.td_id.BOX_IN
        end

        if currentStyleIndex == 1 and isBopElement and not active_bop_table[0] then
            goto continue
        end

        local isBoxElement = (data.id == 1 or data.id == 6)

        if isBoxElement and not active_boxes[0] then
            goto continue
        end

        local currentX = baseX + data.x
        local currentY = baseY + data.y
        sampTextdrawCreate(data.id, data.text, currentX, currentY)
        sampTextdrawSetLetterSizeAndColor(data.id, data.letter_width, data.letter_height, data.letter_color)
        sampTextdrawSetAlign(data.id, data.align)

        if data.id == currentStyle.td_id.BACKGROUND then
            sampTextdrawSetBoxColorAndSize(data.id, 1, data.box_color, boxWidth, data.line_height)
        elseif data.id == currentStyle.td_id.BOX_IN then
            local _, _, x, y = sampTextdrawGetBoxEnabledColorAndSize(currentStyle.td_id.BACKGROUND)
            sampTextdrawSetBoxColorAndSize(data.id, 1, data.box_color, x + 60.0, data.line_height)
        else
            sampTextdrawSetBoxColorAndSize(data.id, data.use_box and 1 or 0, data.box_color, data.line_width, data.line_height)
        end

        sampTextdrawSetProportional(data.id, data.proportional and 1 or 0)
        sampTextdrawSetStyle(data.id, data.style)

        if data.id == 201 or data.id == 202 or data.id == 206 or data.id == 210 or
           data.id == 211 or data.id == 212 or data.id == 213 or data.id == 214 or data.id == 215 or
           data.id == 216 or data.id == 217 or data.id == 218 or data.id == 219 or data.id == 220 or data.id == 221 or
           data.id == 241 or data.id == 242 or data.id == 291 or data.id == 292 then

            sampTextdrawSetStyle(data.id, 2)
        end

        sampTextdrawSetShadow(data.id, data.shadow, 0xFF000000)
        sampTextdrawSetOutlineColor(data.id, data.outline, 0xFF000000)

        ::continue::
    end

    if currentStyleIndex == 4 and not currentStyle.isInitialized then
        setupEvolveVisualTextdraws()
        currentStyle.isInitialized = true
    end

    if currentStyleIndex == 5 then

        local hideIds = {241, 242, 291, 292, 216, 217, 218, 219, 220, 221}
        for _, id in ipairs(hideIds) do
            if sampTextdrawIsExists(id) then
                sampTextdrawSetString(id, "")
            end
        end

        if sampTextdrawIsExists(211) then
            sampTextdrawSetString(211, "0")
        end
        if sampTextdrawIsExists(212) then
            sampTextdrawSetString(212, "5")
        end
        if sampTextdrawIsExists(213) then
            sampTextdrawSetString(213, ":")
        end
        if sampTextdrawIsExists(214) then
            sampTextdrawSetString(214, "5")
        end
        if sampTextdrawIsExists(215) then
            sampTextdrawSetString(215, "0")
        end

        if sampTextdrawIsExists(201) then
            sampTextdrawSetString(201, "0")
        end
        if sampTextdrawIsExists(202) then
            sampTextdrawSetString(202, "0")
        end
        if sampTextdrawIsExists(300) then
            sampTextdrawSetString(300, "46")
        end
    end
end

function setupEvolveVisualTextdraws()
    if currentStyleIndex ~= 4 then return end

    for id = 2, 8 do
        if sampTextdrawIsExists(id) then
            local currentText = sampTextdrawGetString(id)
            if currentText == "FixWhite" then
                sampTextdrawSetString(id, "LD_SPAC:white")
            elseif currentText == "FixChit" then
                sampTextdrawSetString(id, "LD_BEAT:chit")
            end
        end
    end

    local nick = player_nickname
    if #nick > 18 then
        nick = nick:gsub("_", "~n~")
    end
    sampTextdrawSetString(currentStyle.td_id.NICK1, nick)
    sampTextdrawSetString(currentStyle.td_id.NICK2, nick)

    if sampTextdrawIsExists(currentStyle.td_id.GANG_1) then
        sampTextdrawSetModelRotationZoomVehColor(currentStyle.td_id.GANG_1, 1254, 0, 0, 0, 0.828800, 0x00000000, 0x00000000)
    end
    if sampTextdrawIsExists(currentStyle.td_id.GANG_2) then
        sampTextdrawSetModelRotationZoomVehColor(currentStyle.td_id.GANG_2, 1254, 0, 0, 0, 0.828800, 0x00000000, 0x00000000)
    end

    if sampTextdrawIsExists(currentStyle.td_id.KILL1NIZ) then
        sampTextdrawSetModelRotationZoomVehColor(currentStyle.td_id.KILL1NIZ, 2730, 0, 0, 0, 1.001000, 0x00000000, 0x00000000)
    end
    if sampTextdrawIsExists(currentStyle.td_id.KILL2NIZ) then
        sampTextdrawSetModelRotationZoomVehColor(currentStyle.td_id.KILL2NIZ, 2730, 0, 0, 0, 1.001000, 0x00000000, 0x00000000)
    end

    local modelTextdraws = {
        currentStyle.td_id.GANG_1, currentStyle.td_id.GANG_2,
        currentStyle.td_id.KILL1NIZ, currentStyle.td_id.KILL2NIZ
    }

    for _, id in ipairs(modelTextdraws) do
        if sampTextdrawIsExists(id) then
            sampTextdrawSetShadow(id, 0, 0x00000000)
        end
    end
end

function updatePos()
    destroyWarTextdraws()
    createWarTextdraws(posX[0], posY[0])
end

function formatTime(seconds)
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    return string.format("%02d:%02d", m, s)
end

function updateWarTextdraws()
    if not warData.time then return end

    if currentStyleIndex == 1 then

        if not sampTextdrawIsExists(currentStyle.td_id.TIME) then return end

        local name_mp = "GANG_WARS"
        local title_color = 0xFFC83232
        local letter_width = 0.3355

        if warData.eventName == "????? ?? ?????" then
            name_mp = "WAR_FOR_FACTORY"
            letter_width = 0.27
        end

        if warData.eventName == "MAFIA WAR" then
            name_mp = "MAFIA_WARS"
        end

        sampTextdrawSetLetterSizeAndColor(currentStyle.td_id.TITLE, letter_width, 1.7349, title_color)
        sampTextdrawSetString(currentStyle.td_id.TITLE, name_mp)

        local gang1Name = warData.gang1 and (warData.gang1.fullName or warData.gang1.name) or "UNKNOWN"
        local gang2Name = warData.gang2 and (warData.gang2.fullName or warData.gang2.name) or "UNKNOWN"

        sampTextdrawSetString(currentStyle.td_id.GANG_1, string.format("%s:_%d", gang1Name:upper(), warData.gang1 and warData.gang1.kills or 0))
        sampTextdrawSetString(currentStyle.td_id.GANG_2, string.format("%s:_%d", gang2Name:upper(), warData.gang2 and warData.gang2.kills or 0))
        sampTextdrawSetString(currentStyle.td_id.TIME, string.format("TIME:_%s", formatTime(warData.time or 0)))

        if active_bop_table[0] then
            sampTextdrawSetString(currentStyle.td_id.SCORE_1, tostring(warData.gang1 and warData.gang1.people or 0))
            sampTextdrawSetString(currentStyle.td_id.SCORE_2, tostring(warData.gang2 and warData.gang2.people or 0))
        end
    else

        if not warData.gang1 or not warData.gang1.fullName then
            warData.gang1 = warData.gang1 or { fullName = "Unknown", kills = 0 }
            warData.gang1.fullName = warData.gang1.fullName or "Unknown"
            warData.gang1.kills = warData.gang1.kills or 0
        end
        if not warData.gang2 or not warData.gang2.fullName then
            warData.gang2 = warData.gang2 or { fullName = "Unknown", kills = 0 }
            warData.gang2.fullName = warData.gang2.fullName or "Unknown"
            warData.gang2.kills = warData.gang2.kills or 0
        end

        if currentStyleIndex == 2 then

            if sampTextdrawIsExists(currentStyle.td_id.GANG_1) then
                sampTextdrawSetString(currentStyle.td_id.GANG_1, string.format("~w~%s", warData.gang1.fullName))
            end
            if sampTextdrawIsExists(currentStyle.td_id.GANG_2) then
                sampTextdrawSetString(currentStyle.td_id.GANG_2, string.format("~w~%s", warData.gang2.fullName))
            end
            if sampTextdrawIsExists(currentStyle.td_id.KILLS_1) then
                sampTextdrawSetString(currentStyle.td_id.KILLS_1, string.format("~r~%d", warData.gang1.kills))
            end
            if sampTextdrawIsExists(currentStyle.td_id.KILLS_2) then
                sampTextdrawSetString(currentStyle.td_id.KILLS_2, string.format("~r~%d", warData.gang2.kills))
            end
        elseif currentStyleIndex == 3 then

            if sampTextdrawIsExists(currentStyle.td_id.GANG_1) then
                sampTextdrawSetString(currentStyle.td_id.GANG_1, string.format("~w~%s", warData.gang1.fullName))
            end
            if sampTextdrawIsExists(currentStyle.td_id.GANG_2) then
                sampTextdrawSetString(currentStyle.td_id.GANG_2, string.format("~w~%s", warData.gang2.fullName))
            end
            if sampTextdrawIsExists(currentStyle.td_id.KILLS_1) then
                sampTextdrawSetString(currentStyle.td_id.KILLS_1, string.format("~r~%s___%d", warData.gang1.fullName, warData.gang1.kills))
            end
            if sampTextdrawIsExists(currentStyle.td_id.KILLS_2) then
                sampTextdrawSetString(currentStyle.td_id.KILLS_2, string.format("~r~%s___%d", warData.gang2.fullName, warData.gang2.kills))
            end
        elseif currentStyleIndex == 4 then

            local gang1Color = getGangColor(warData.gang1 and warData.gang1.name or "UNKNOWN")
            local gang2Color = getGangColor(warData.gang2 and warData.gang2.name or "UNKNOWN")

            sampTextdrawSetString(currentStyle.td_id.KILLSSCORE, tostring(current_kills))
            sampTextdrawSetString(currentStyle.td_id.DAMAGESROCE, string.format("%.0f", total_war_damage))

            if sampTextdrawIsExists(currentStyle.td_id.GANG_1) then
                sampTextdrawSetLetterSizeAndColor(currentStyle.td_id.GANG_1, 0, 0, gang1Color)
            end
            if sampTextdrawIsExists(currentStyle.td_id.GANG_2) then
                sampTextdrawSetLetterSizeAndColor(currentStyle.td_id.GANG_2, 0, 0, gang2Color)
            end

            if sampTextdrawIsExists(currentStyle.td_id.KILLS_1) then
                sampTextdrawSetString(currentStyle.td_id.KILLS_1, string.format("%d", warData.gang1.kills))
            end
            if sampTextdrawIsExists(currentStyle.td_id.KILLS_2) then
                sampTextdrawSetString(currentStyle.td_id.KILLS_2, string.format("%d", warData.gang2.kills))
            end
            if sampTextdrawIsExists(currentStyle.td_id.TIME) then
                sampTextdrawSetString(currentStyle.td_id.TIME, string.format("%s", formatTime(warData.time)))
            end
        elseif currentStyleIndex == 5 then

            if sampTextdrawIsExists(currentStyle.td_id.TERRITORY_NUM) then
                local territory_num = warData.territory_id or "?"
                sampTextdrawSetString(currentStyle.td_id.TERRITORY_NUM, tostring(territory_num))
            end

            if sampTextdrawIsExists(currentStyle.td_id.GANG_1) then
                sampTextdrawSetString(currentStyle.td_id.GANG_1, string.format("%s", warData.gang1.fullName))
            end
            if sampTextdrawIsExists(currentStyle.td_id.GANG_2) then
                sampTextdrawSetString(currentStyle.td_id.GANG_2, string.format("%s", warData.gang2.fullName))
            end

            local kills1 = warData.gang1.kills or 0
            local kills2 = warData.gang2.kills or 0

            if kills1 >= 100 then

                local digit1 = math.floor(kills1 / 100)
                local digit2 = math.floor((kills1 % 100) / 10)
                local digit3 = kills1 % 10
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_TEN) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS1_TEN, posX[0] + 70.4, posY[0] + 19.3)
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_TEN, tostring(digit1))
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS_1) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS_1, posX[0] + 74.8, posY[0] + 19.3)
                    sampTextdrawSetString(currentStyle.td_id.KILLS_1, tostring(digit2))
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_HUNDRED) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS1_HUNDRED, posX[0] + 82.5, posY[0] + 19.3)
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_HUNDRED, tostring(digit3))
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT3, "")
                end

            elseif kills1 >= 20 then

                if sampTextdrawIsExists(currentStyle.td_id.KILLS_1) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS_1, posX[0] + 77.4, posY[0] + 19.3)
                    sampTextdrawSetString(currentStyle.td_id.KILLS_1, tostring(kills1))
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_TEN) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_TEN, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_HUNDRED) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_HUNDRED, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT3, "")
                end
            elseif kills1 >= 10 then

                local digit2 = kills1 % 10
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_TEN) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS1_TEN, posX[0] + 75.4, posY[0] + 19.3)
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_TEN, "1")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS_1) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS_1, posX[0] + 79.5, posY[0] + 19.3)
                    sampTextdrawSetString(currentStyle.td_id.KILLS_1, tostring(digit2))
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_HUNDRED) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_HUNDRED, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT3, "")
                end
            else

                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_TEN) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_TEN, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_HUNDRED) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_HUNDRED, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS1_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS1_DIGIT3, "")
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS_1) then
                    if kills1 == 1 then

                        sampTextdrawSetPos(currentStyle.td_id.KILLS_1, posX[0] + 78.8, posY[0] + 19.3)
                    else

                        sampTextdrawSetPos(currentStyle.td_id.KILLS_1, posX[0] + 77.4, posY[0] + 19.3)
                    end
                    sampTextdrawSetString(currentStyle.td_id.KILLS_1, tostring(kills1))
                end
            end

            if kills2 >= 100 then

                local digit1 = math.floor(kills2 / 100)
                local digit2 = math.floor((kills2 % 100) / 10)
                local digit3 = kills2 % 10

                local offset_x = 0
                local offset_x_last = 0
                if kills2 == 101 then
                    offset_x = 2
                elseif kills2 == 111 then
                    offset_x = 4.4
                    offset_x_last = -3.3
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_TEN) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS2_TEN, posX[0] + 70.4 + offset_x, posY[0] + 35)
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_TEN, tostring(digit1))
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS_2) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS_2, posX[0] + 74.8 + offset_x, posY[0] + 35)
                    sampTextdrawSetString(currentStyle.td_id.KILLS_2, tostring(digit2))
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_HUNDRED) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS2_HUNDRED, posX[0] + 82.5 + offset_x + offset_x_last, posY[0] + 35)
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_HUNDRED, tostring(digit3))
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT3, "")
                end

            elseif kills2 >= 20 then

                if sampTextdrawIsExists(currentStyle.td_id.KILLS_2) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS_2, posX[0] + 77.4, posY[0] + 35)
                    sampTextdrawSetString(currentStyle.td_id.KILLS_2, tostring(kills2))
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_TEN) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_TEN, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_HUNDRED) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_HUNDRED, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT3, "")
                end
            elseif kills2 >= 10 then

                local digit2 = kills2 % 10
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_TEN) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS2_TEN, posX[0] + 75.4, posY[0] + 35)
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_TEN, "1")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS_2) then
                    sampTextdrawSetPos(currentStyle.td_id.KILLS_2, posX[0] + 79.5, posY[0] + 35)
                    sampTextdrawSetString(currentStyle.td_id.KILLS_2, tostring(digit2))
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_HUNDRED) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_HUNDRED, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT3, "")
                end
            else

                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_TEN) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_TEN, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_HUNDRED) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_HUNDRED, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT1) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT1, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT2) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT2, "")
                end
                if sampTextdrawIsExists(currentStyle.td_id.KILLS2_DIGIT3) then
                    sampTextdrawSetString(currentStyle.td_id.KILLS2_DIGIT3, "")
                end

                if sampTextdrawIsExists(currentStyle.td_id.KILLS_2) then
                    if kills2 == 1 then

                        sampTextdrawSetPos(currentStyle.td_id.KILLS_2, posX[0] + 78.8, posY[0] + 35)
                    else

                        sampTextdrawSetPos(currentStyle.td_id.KILLS_2, posX[0] + 77.4, posY[0] + 35)
                    end
                    sampTextdrawSetString(currentStyle.td_id.KILLS_2, tostring(kills2))
                end
            end

            local timeStr = formatTime(warData.time)
            local min1, min2, sec1, sec2 = timeStr:match("(%d)(%d):(%d)(%d)")
            if min1 and min2 and sec1 and sec2 then

                local min1_x, min2_x
                if min1 == "1" then

                    min1_x = 96.1
                    min2_x = 98.3
                else

                    min1_x = 94.8
                    min2_x = 98.3
                end

                local sec1_x, sec2_x
                if sec1 == "1" then

                    sec1_x = 104.8
                    sec2_x = 107
                else

                    sec1_x = 103.5
                    sec2_x = 107
                end

                local colon_x = 102

                if sampTextdrawIsExists(currentStyle.td_id.TIME_MIN1) then
                    sampTextdrawSetPos(currentStyle.td_id.TIME_MIN1, posX[0] + min1_x, posY[0] + 41.5)
                    sampTextdrawSetString(currentStyle.td_id.TIME_MIN1, min1)
                end
                if sampTextdrawIsExists(currentStyle.td_id.TIME_MIN2) then
                    sampTextdrawSetPos(currentStyle.td_id.TIME_MIN2, posX[0] + min2_x, posY[0] + 41.5)
                    sampTextdrawSetString(currentStyle.td_id.TIME_MIN2, min2)
                end
                if sampTextdrawIsExists(currentStyle.td_id.TIME_COLON) then
                    sampTextdrawSetPos(currentStyle.td_id.TIME_COLON, posX[0] + colon_x, posY[0] + 41.5)
                end
                if sampTextdrawIsExists(currentStyle.td_id.TIME_SEC1) then
                    sampTextdrawSetPos(currentStyle.td_id.TIME_SEC1, posX[0] + sec1_x, posY[0] + 41.5)
                    sampTextdrawSetString(currentStyle.td_id.TIME_SEC1, sec1)
                end
                if sampTextdrawIsExists(currentStyle.td_id.TIME_SEC2) then
                    sampTextdrawSetPos(currentStyle.td_id.TIME_SEC2, posX[0] + sec2_x, posY[0] + 41.5)
                    sampTextdrawSetString(currentStyle.td_id.TIME_SEC2, sec2)
                end
            end
        end

        if currentStyleIndex ~= 4 and currentStyleIndex ~= 5 and sampTextdrawIsExists(currentStyle.td_id.TIME) then
            sampTextdrawSetString(currentStyle.td_id.TIME, string.format("Time:_%s", formatTime(warData.time)))
        end
    end
end

function changeStyle(index)
    if index < 1 or index > #styles then return end

    destroyWarTextdraws()
    currentStyleIndex = index
    currentStyle = styles[currentStyleIndex]

    posX[0] = currentStyle.default_pos[1]
    posY[0] = currentStyle.default_pos[2]

    config.current_style = currentStyleIndex
    config.posX = posX[0]
    config.posY = posY[0]
    config.active_table = style_active[currentStyleIndex][0]
    saveConfig()

    if style_active[currentStyleIndex][0] and vis_test_act then
        createWarTextdraws(posX[0], posY[0])
        updateWarTextdraws()
    end

    total_war_damage = 0
    current_kills = 0
end

local function transliterate(text)
    local rus = {
        ['А'] = 'A', ['Б'] = 'B', ['В'] = 'V', ['Г'] = 'G', ['Д'] = 'D',
        ['Е'] = 'E', ['Ё'] = 'Yo', ['Ж'] = 'Zh', ['З'] = 'Z', ['И'] = 'I',
        ['Й'] = 'Y', ['К'] = 'K', ['Л'] = 'L', ['М'] = 'M', ['Н'] = 'N',
        ['О'] = 'O', ['П'] = 'P', ['Р'] = 'R', ['С'] = 'S', ['Т'] = 'T',
        ['У'] = 'U', ['Ф'] = 'F', ['Х'] = 'Kh', ['Ц'] = 'Ts', ['Ч'] = 'Ch',
        ['Ш'] = 'Sh', ['Щ'] = 'Sch', ['Ъ'] = '', ['Ы'] = 'Y', ['Ь'] = '',
        ['Э'] = 'E', ['Ю'] = 'Yu', ['Я'] = 'Ya',
        ['а'] = 'a', ['б'] = 'b', ['в'] = 'v', ['г'] = 'g', ['д'] = 'd',
        ['е'] = 'e', ['ё'] = 'yo', ['ж'] = 'zh', ['з'] = 'z', ['и'] = 'i',
        ['й'] = 'y', ['к'] = 'k', ['л'] = 'l', ['м'] = 'm', ['н'] = 'n',
        ['о'] = 'o', ['п'] = 'p', ['р'] = 'r', ['с'] = 's', ['т'] = 't',
        ['у'] = 'u', ['ф'] = 'f', ['х'] = 'kh', ['ц'] = 'ts', ['ч'] = 'ch',
        ['ш'] = 'sh', ['щ'] = 'sch', ['ъ'] = '', ['ы'] = 'y', ['ь'] = '',
        ['э'] = 'e', ['ю'] = 'yu', ['я'] = 'ya'
    }

    local result = text:gsub('[%z\1-\127\194-\244][\128-\191]*', function(char)
        return rus[char] or char
    end)

    return result
end

function handleCef(str)
            if str:find("event.hud.setWarStatsVisibility") and str:find("true") then
                war_active = true
                total_war_damage = 0
                current_kills = 0
                if style_active[currentStyleIndex][0] then return false end
            end
            if str:find("event.warStats.setStats") then
                local json_string = str:match("setStats', %`(.+)%`%)%;")
                if not json_string then return end

                local success, data_table = pcall(cjson.decode, json_string)
                if not success or not data_table or not data_table[1] then return end

                if not sampTextdrawIsExists(currentStyle.td_id.GANG_1) and style_active[currentStyleIndex][0] then
                    createWarTextdraws(posX[0], posY[0])
                end

                local war_info = data_table[1]
                warData = {
                    time = (tonumber(war_info.time) or 0),
                    territory_id = war_info.territory_id,
                    eventName = war_info.name
                }

                if war_info.groups and #war_info.groups >= 2 then
                    for i = 1, 2 do
                        local group = war_info.groups[i]
                        if group and group.name and group.name ~= "" then
                            local shortName = string.upper(group.name)
                            local fullName = currentStyle.names[shortName]

                            if not fullName then
                                fullName = transliterate(group.name)
                            end

                            if i == 1 then
                                warData.gang1 = {
                                    name = group.name,
                                    fullName = fullName,
                                    people = group.peopleCount or 0,
                                    kills = group.kills or 0
                                }
                            elseif i == 2 then
                                warData.gang2 = {
                                    name = group.name,
                                    fullName = fullName,
                                    people = group.peopleCount or 0,
                                    kills = group.kills or 0
                                }
                            end
                        else
                            if i == 1 then
                                warData.gang1 = { name = "Unknown", fullName = "Unknown", people = 0, kills = 0 }
                            elseif i == 2 then
                                warData.gang2 = { name = "Unknown", fullName = "Unknown", people = 0, kills = 0 }
                            end
                        end
                    end
                    if style_active[currentStyleIndex][0] then
                        updateWarTextdraws()
                    end
                else
                    warData.gang1 = { name = "Unknown", fullName = "Unknown", people = 0, kills = 0 }
                    warData.gang2 = { name = "Unknown", fullName = "Unknown", people = 0, kills = 0 }
                end

            elseif str:find("event.hud.setWarStatsVisibility") and str:find("false") then
                if style_active[currentStyleIndex][0] then destroyWarTextdraws() end
                restoreWarServerDraws()
                warData = {}
                war_active = false
                total_war_damage = 0
                current_kills = 0
            end
end
local events = {}
function events.onSendGiveDamage(playerID, damage, weaponID, bodypart)
    if not sampIsPlayerConnected(playerID) then return end
    local result, handle = sampGetCharHandleBySampPlayerId(playerID)
    if not result then return end

    local health = sampGetPlayerHealth(playerID)

    if style_active[currentStyleIndex][0] and currentStyleIndex == 4 and war_active and sampTextdrawIsExists(currentStyle.td_id.DAMAGESROCE) then
        total_war_damage = total_war_damage + damage
        sampTextdrawSetString(currentStyle.td_id.DAMAGESROCE, string.format("%.0f", total_war_damage))
    end
end

function events.onPlayerDeathNotification(killerId, killedId, reason)
    if style_active[currentStyleIndex][0] and currentStyleIndex == 4 and war_active and sampTextdrawIsExists(currentStyle.td_id.KILLSSCORE) and killerId == select(2, sampGetPlayerIdByCharHandle(PLAYER_PED)) then
        current_kills = current_kills + 1
        sampTextdrawSetString(currentStyle.td_id.KILLSSCORE, tostring(current_kills))
    end
end

local previewBackup
local function renderCurrent()
 destroyWarTextdraws()
 if style_active[currentStyleIndex][0] and (war_active or vis_test_act) then
  createWarTextdraws(posX[0],posY[0]); updateWarTextdraws()
 end
end
local function stopPreview()
 if not vis_test_act then return end
 vis_test_act=false
 warData=previewBackup or {}; previewBackup=nil
 renderCurrent(); if not war_active then restoreWarServerDraws() end
end
local function setEnabled(v)
 if not v then stopPreview() end
 for i=1,5 do style_active[i][0]=v and i==currentStyleIndex end
 config.active_table=v; saveConfig(); renderCurrent()
 if war_active then setWarCefVisibility(not v) end
 if not v then restoreWarServerDraws() end
end
local function choose(index)
 local enabled=config.active_table
 stopPreview(); changeStyle(index)
 for i=1,5 do style_active[i][0]=enabled and i==index end
 config.active_table=enabled; saveConfig(); renderCurrent()
end
local function preview()
 if vis_test_act then stopPreview(); return end
 if not config.active_table then return end
 previewBackup=warData; vis_test_act=true
 warData={eventName='GHETTO',time=600,
  gang1={name='GROVE',fullName=currentStyle.names.GROVE or 'GROVE',kills=55,people=5},
  gang2={name='BALLAS',fullName=currentStyle.names.BALLAS or 'BALLAS',kills=111,people=3}}
 renderCurrent()
end
local lastHide=0
local function tick()
 if config.active_table and (war_active or vis_test_act) and os.clock()-lastHide>0.5 then
  lastHide=os.clock(); hideServerTextdraws()
 end
end
return {
 init=function()
  local ok,id=sampGetPlayerIdByCharHandle(PLAYER_PED)
  if ok then player_nickname=sampGetPlayerNickname(id) end
 end,
 tick=tick,handleCef=function(str)

  if vis_test_act and (str:find('event.warStats.',1,true) or str:find('event.hud.setWarStatsVisibility',1,true)) then stopPreview() end
  return handleCef(str)
 end,
 damage=events.onSendGiveDamage,death=events.onPlayerDeathNotification,
 enabled=function() return config.active_table end,setEnabled=setEnabled,
 index=function() return currentStyleIndex end,choose=choose,
 extra=active_bop_table,boxes=active_boxes,
 saveExtra=function() config.active_bop_table=active_bop_table[0];config.active_boxes=active_boxes[0];saveConfig();renderCurrent() end,
 posX=posX,posY=posY,move=function(x,y) posX[0]=x;posY[0]=y;updatePos();updateWarTextdraws() end,
 savePosition=function() config.posX=posX[0];config.posY=posY[0];saveConfig() end,
 reset=function() posX[0]=currentStyle.default_pos[1];posY[0]=currentStyle.default_pos[2];config.posX=posX[0];config.posY=posY[0];saveConfig();renderCurrent() end,
 preview=preview,isPreview=function() return vis_test_act end,
 shutdown=function() destroyWarTextdraws();restoreWarServerDraws() end
}

end
local function createPause(env)
 setfenv(1,env)
local memory = require 'memory'
local ffi = require 'ffi'

local SHOW_BACKGROUNDS = true

local MENU_ACTIVE = 0xBA67A4
local DRAW_RECT   = 0x727B60

local function writeBytes(addr, bytes)
  for i, v in ipairs(bytes) do
    if memory.getuint8(addr + i - 1, true) ~= v then memory.setuint8(addr + i - 1, v, true) end
  end
end

local function matches(addr, bytes)
  for i, v in ipairs(bytes) do
    if memory.getuint8(addr + i - 1, true) ~= v then return false end
  end
  return true
end

local function le32(n)
  n = n % 4294967296
  return n % 256, math.floor(n / 256) % 256, math.floor(n / 65536) % 256, math.floor(n / 16777216) % 256
end

local unpackFn = table.unpack or unpack

local caveMem
local function caveBase()
  if not caveMem then
    local mem = ffi.C.VirtualAlloc(nil, 512, 0x3000, 0x40)
    if mem == nil then return nil end
    caveMem = tonumber(ffi.cast('uint32_t', mem))
  end
  return caveMem
end

local function writeCode(addr, b)
  local p = ffi.cast('uint8_t*', addr)
  for i, v in ipairs(b) do p[i - 1] = v end
end

local function hookJump(at, target, orig)
  local j = { 0xE9, le32(target - (at + 5)) }
  for i = 6, #orig do j[i] = 0x90 end
  writeBytes(at, j)
end

local BG_HOOK = 0x57BA42
local BG_BACK = 0x57BA48
local BG_ORIG = { 0x8A, 0x86, 0x5D, 0x01, 0x00, 0x00 }

local function buildBlackCave(base)
  local rect = ffi.cast('float*', base)
  rect[0], rect[1], rect[2], rect[3] = -10, 10000, 10000, -10
  local color = ffi.cast('uint8_t*', base + 16)
  color[0], color[1], color[2], color[3] = 0, 0, 0, 255

  local code, b = base + 32, {}
  local function emit(...) for _, v in ipairs({...}) do b[#b + 1] = v end end
  emit(0x9C, 0x60)
  emit(0x80, 0xBE, 0x5D, 0x01, 0x00, 0x00, 0x05)
  emit(0x74, 0x14)
  emit(0x68, le32(base + 16))
  emit(0x68, le32(base))
  emit(0xB8, le32(DRAW_RECT))
  emit(0xFF, 0xD0)
  emit(0x83, 0xC4, 0x08)
  emit(0x61, 0x9D)
  emit(unpackFn(BG_ORIG))
  emit(0xE9, le32(BG_BACK - (code + #b + 5)))
  writeCode(code, b)
  return code
end

local VB_HOOK = 0x57B750
local VB_BACK = 0x57B756
local VB_ORIG = { 0x83, 0xEC, 0x30, 0x56, 0x8B, 0xF1 }

local function buildVanillaCave(base)
  local vp = ffi.C.GetProcAddress(ffi.C.GetModuleHandleA('kernel32.dll'), 'VirtualProtect')
  if vp == nil then return nil end
  vp = tonumber(ffi.cast('uint32_t', vp))

  local code, b = base + 128, {}
  local function emit(...) for _, v in ipairs({...}) do b[#b + 1] = v end end
  emit(0x9C, 0x60)
  emit(0x68, le32(base + 20))
  emit(0x6A, 0x40)
  emit(0x68, le32(0x1000))
  emit(0x68, le32(0x57B000))
  emit(0xB8, le32(vp))
  emit(0xFF, 0xD0)
  emit(0x66, 0xC7, 0x05, le32(0x57B7CC)); emit(0x0F, 0x84)
  emit(0xC7, 0x05, le32(0x57B9BB));       emit(0xE8, 0xA0, 0xC1, 0x1A)
  emit(0xC6, 0x05, le32(0x57B9BF));       emit(0x00)
  emit(0xC6, 0x05, le32(0x57B9CA));       emit(0x74)
  emit(0x66, 0xC7, 0x05, le32(0x57BA0F)); emit(0x75, 0x31)
  emit(0x61, 0x9D)
  emit(unpackFn(VB_ORIG))
  emit(0xE9, le32(VB_BACK - (code + #b + 5)))
  writeCode(code, b)
  return code
end

local installedHook, installedOrig, installedBytes

local function installBackground()
  local base = caveBase()
  if not base then print('PauseMenuFix: VirtualAlloc failed'); return end
  local at, orig, cave
  if SHOW_BACKGROUNDS then
    at, orig, cave = VB_HOOK, VB_ORIG, buildVanillaCave(base)
  else
    at, orig, cave = BG_HOOK, BG_ORIG, buildBlackCave(base)
  end
  if not cave then print('PauseMenuFix: cannot build background hook'); return end
  if not matches(at, orig) then
    print(string.format('PauseMenuFix: unexpected code at 0x%X, background not installed', at))
    return
  end
  hookJump(at, cave, orig)
  installedHook, installedOrig = at, orig
  installedBytes = {}
  for i=1,#orig do installedBytes[i]=memory.getuint8(at+i-1,true) end
  return true
end

local SND_HOOK = 0x4DD59D
local SND_ORIG = { 0x8B, 0x0D, 0xF8, 0x00, 0xBD, 0x00 }
local arizonaSnd

local function updateSounds(menuOpen)
  if not matches(SND_HOOK, SND_ORIG) then
    arizonaSnd = {}
    for i = 1, #SND_ORIG do arizonaSnd[i] = memory.getuint8(SND_HOOK + i - 1, true) end
    if menuOpen then writeBytes(SND_HOOK, SND_ORIG) end
  elseif not menuOpen and arizonaSnd then
    writeBytes(SND_HOOK, arizonaSnd)
  end
end

local snapshots={}
local patchSites={
 {0x57B7CC,{0x0F,0x84}},
 {0x57B9BB,{0xE8,0xA0,0xC1,0x1A,0x00}},
 {0x57B9CA,{0x74}},
 {0x57BA0F,{0x75,0x31}}
}
local enabled=false
local function disable()
 if installedHook and matches(installedHook,installedBytes) then writeBytes(installedHook,installedOrig) end
 installedHook=nil
 for i,site in ipairs(patchSites) do
  if snapshots[i] and matches(site[1],site[2]) then writeBytes(site[1],snapshots[i]) end
 end
 snapshots={}
 if arizonaSnd and matches(SND_HOOK,SND_ORIG) then writeBytes(SND_HOOK,arizonaSnd) end
 arizonaSnd=nil;enabled=false
end
local function enable()
 if enabled then return true end
 if not matches(VB_HOOK,VB_ORIG) or not matches(BG_HOOK,BG_ORIG) then
  return false,'Несовместимый код GTA или уже установлен другой pause-fix.'
 end
 for i,site in ipairs(patchSites) do
  snapshots[i]={}
  for j=1,#site[2] do snapshots[i][j]=memory.getuint8(site[1]+j-1,true) end
 end
 if not installBackground() then snapshots={};return false,'Не удалось установить хук меню паузы.' end
 enabled=true;return true
end
return {enable=enable,disable=disable,tick=function()
 if enabled then updateSounds(memory.getuint8(MENU_ACTIVE,true)~=0) end
end,shutdown=disable}

end

local function createOldGraphics(api)
 local bit=require('bit')
 local signature=string.char(0xe8,0xb9,0xe8,0xf6,0xff,0x8b,0xc8,0xe8,0xef,0,0xf7,0xff,0xe9,0x49,0xac,0xf6,0xff)
 local original=signature:sub(8,12)
 local patch=string.rep(string.char(0x90),5)
 local fields={skybox={offset=12,length=1},water={offset=4,length=4},shadows={offset=8,length=4}}
 local saved={}
 local base,available,applied=nil,false,false
 local reason='Проверка arizona.asi ещё не выполнена.'
 local crcTable
 local function crc32(data)
  if not crcTable then
   crcTable={}
   for i=0,255 do
    local c=i
    for _=1,8 do c=bit.bxor(bit.rshift(c,1),bit.band(c,1)==1 and 0xedb88320 or 0) end
    crcTable[i]=c
   end
  end
  local crc=bit.tobit(0xffffffff)
  for i=1,#data do crc=bit.bxor(bit.rshift(crc,8),crcTable[bit.band(bit.bxor(crc,data:byte(i)),255)]) end
  return bit.bnot(crc)
 end
 local function u16(s,i)local a,b=s:byte(i,i+1);return a+b*256 end
 local function u32(s,i)local a,b,c,d=s:byte(i,i+3);return a+b*256+c*65536+d*16777216 end
 local function fail(s)available=false;reason=s;return false,s end
 local function sameModule()return base~=nil and api.handle()==base end
 local function probe()
  if applied or next(saved) then return true end
  local path=api.root()..'\\arizona.asi'
  local data=api.file(path)
  if not data then return fail('В папке игры нет arizona.asi. Отключать нечего.') end
  if #data~=7226080 or crc32(data)~=bit.tobit(0xdec32e71) then
   return fail('Другая версия arizona.asi. Изменения не применяются.')
  end
  base=api.handle()
  if base==nil then return fail('arizona.asi есть в папке, но не загружена игрой.') end
  local function normal(s)return s:gsub('/','\\'):gsub('\\+$',''):lower() end
  if normal(api.path(base) or '')~=normal(path) then
   return fail('Загружена arizona.asi не из корня игры. Изменения не применяются.')
  end
  local dos=api.read(base,0,64)
  if #dos~=64 or dos:sub(1,2)~='MZ' then return fail('Не удалось проверить загруженный модуль.') end
  local peOffset=u32(dos,61)
  if peOffset<64 or peOffset>4096 then return fail('Неизвестный заголовок arizona.asi.') end
  local pe=api.read(base,peOffset,84)
  if #pe~=84 or pe:sub(1,4)~='PE\0\0' or u16(pe,5)~=0x14c or u32(pe,9)~=0x6ac7a712 or u32(pe,81)~=0x8ba000 then
   return fail('Загружена неподдерживаемая сборка arizona.asi.')
  end
  if api.read(base,0xa9000,17)~=signature or
   api.read(base,0x190fb,5)~=string.char(0xe9,0x20,0x50,0x09,0) or
   api.read(base,0x13c5a,5)~=string.char(0xe9,0xc1,0x99,0x12,0) or
   api.read(base,0x13d620,7)~=string.char(0xb8,0x80,0xe1,0x7e,0,0xff,0xe0) then
   return fail('Код PostEffects изменён или занят другим модом. Изменения не применяются.')
  end
  available=true;reason='Совместимая arizona.asi найдена.'
  return true
 end
 local function enable()
  if applied then return true end
  if not available then local ok,why=probe();if not ok then return false,why end end
  if not sameModule() or api.read(base,0xa9000,17)~=signature then return fail('Код модуля изменился. Перезапусти игру.') end
  api.write(base,0xa9007,patch)
  if api.read(base,0xa9007,5)~=patch then return fail('Не удалось отключить постэффекты.') end
  applied=true;reason='Постэффекты Arizona отключены.'
  return true
 end
 local function disable()
  if not applied then return true end
  if not sameModule() then applied=false;return fail('Модуль arizona.asi был выгружен.') end
  if api.read(base,0xa9007,5)~=patch then
   return fail('Другой мод изменил код PostEffects. Чужие изменения не перезаписаны.')
  end
  api.write(base,0xa9007,original)
  if api.read(base,0xa9007,5)~=original then return fail('Не удалось восстановить постэффекты.') end
  applied=false;reason='Постэффекты Arizona восстановлены.'
  return true
 end

 local postEnable,postDisable=enable,disable
 local function setting(kind,value)
  local field=fields[kind]
  if not field then return false,'Неизвестная настройка графики.' end
  if value and saved[kind] and kind~='skybox' then return true end
  if not value and not saved[kind] then return true end
  if not available then local ok,why=probe();if not ok then return false,why end end
  if not sameModule() then return fail('Модуль arizona.asi изменился. Перезапусти игру.') end
  local bytes=api.settingsRead(base)
  if type(bytes)~='string' or #bytes~=16 then return fail('API графических настроек недоступен.') end
  local first=field.offset+1
  local current=bytes:sub(first,field.offset+field.length)
  local zero=string.rep(string.char(0),field.length)

  if value and saved[kind] and current==zero then return true end
  if not value and current~=zero then
   if kind=='skybox' then

    saved[kind]=nil;return true
   end
   return false,'Настройку изменил другой мод. Чужое значение не перезаписано.'
  end
  local target=value and zero or saved[kind]
  local updated=bytes:sub(1,first-1)..target..bytes:sub(first+field.length)

  if value and not saved[kind] then saved[kind]=current end
  api.settingsWrite(base,updated)
  local actual=api.settingsRead(base)
  if not actual or actual:sub(first,field.offset+field.length)~=target then
   return false,'Клиент не применил настройку графики.'
  end
  if not value then saved[kind]=nil end
  reason='Настройки графики применены.'
  return true
 end
 enable=function(kind)if kind and kind~='postfx' then return setting(kind,true) end;return postEnable() end
 disable=function(kind)if kind and kind~='postfx' then return setting(kind,false) end;return postDisable() end
 local function shutdown()
  for _,kind in ipairs({'skybox','water','shadows'}) do pcall(disable,kind) end
  return postDisable()
 end
 return {probe=probe,enable=enable,disable=disable,shutdown=shutdown,
  available=function()return available end,
  active=function(kind)if kind and kind~='postfx' then return saved[kind]~=nil end;return applied end,
  reason=function()return reason end}
end

ffi.cdef[[
unsigned long __stdcall GetModuleFileNameA(void*, char*, unsigned long);
int __stdcall VirtualProtect(void*, size_t, unsigned long, unsigned long*);
int __stdcall FlushInstructionCache(void*, const void*, size_t);
]]
local graphics=createOldGraphics({
 root=function()return getGameDirectory() end,
 file=function(path)local f=io.open(path,'rb');if not f then return nil end;local s=f:read('*a');f:close();return s end,
 handle=function()return ffi.C.GetModuleHandleA('arizona.asi') end,
 path=function(h)
  local b=ffi.new('char[32768]');local n=ffi.C.GetModuleFileNameA(h,b,32768)
  if n==0 or n>=32768 then return nil end
  return ffi.string(b,n)
 end,
 read=function(h,rva,n)return ffi.string(ffi.cast('const uint8_t*',h)+rva,n) end,
 settingsRead=function(h)
  local get=ffi.C.GetProcAddress(h,'arizona_settings_get')
  local set=ffi.C.GetProcAddress(h,'arizona_settings_set')
  if get==nil or set==nil then return nil end
  if ffi.cast('uintptr_t',get)~=ffi.cast('uintptr_t',h)+0x294b or
     ffi.cast('uintptr_t',set)~=ffi.cast('uintptr_t',h)+0x14a3d then return nil end
  local p=ffi.cast('const void*(__cdecl*)(void)',get)()
  if ffi.cast('uintptr_t',p)~=ffi.cast('uintptr_t',h)+0x337df0 then return nil end
  return ffi.string(p,16)
 end,
 settingsWrite=function(h,s)
  assert(#s==16,'Invalid settings size')
  local set=ffi.C.GetProcAddress(h,'arizona_settings_set')
  assert(set~=nil and ffi.cast('uintptr_t',set)==ffi.cast('uintptr_t',h)+0x14a3d,'Settings API changed')
  local b=ffi.new('uint8_t[16]');ffi.copy(b,s,16)
  ffi.cast('void(__cdecl*)(const void*)',set)(b)
 end,
 write=function(h,rva,s)
  local p=ffi.cast('uint8_t*',h)+rva
  local old=ffi.new('unsigned long[1]')
  if ffi.C.VirtualProtect(p,#s,0x40,old)==0 then error('VirtualProtect отказал в доступе') end
  ffi.copy(p,s,#s)
  local restored=ffi.new('unsigned long[1]')
  local ok=ffi.C.VirtualProtect(p,#s,old[0],restored)
  local flushed=ffi.C.FlushInstructionCache(ffi.cast('void*',-1),p,#s)
  if ok==0 or flushed==0 then print('[Arizona Legacy] Не удалось обновить защиту/кеш кода PostEffects.') end
 end
})

local function createOldNametags(api)
 local active=false
 local reason='Неймтеги ещё не проверены.'
 local plan={}
 local modules
 local function hex(s)return (s:gsub('%x%x',function(v)return string.char(tonumber(v,16))end)) end
 local function u32(s)local a,b,c,d=s:byte(1,4);return a+b*256+c*65536+d*16777216 end
 local function jump(from,to)
  local n=(to-from-5)%4294967296
  return string.char(0xe9,n%256,math.floor(n/256)%256,math.floor(n/65536)%256,math.floor(n/16777216)%256)
 end
 local function same()
  return modules and api.handle('_chat.asi')==modules.chat and api.handle('samp.dll')==modules.samp
 end
 local function fail(s)reason=s;return false,s end
 local function chatJump(bytes,from)
  if not bytes or #bytes<5 or bytes:byte(1)~=0xe9 then return false end
  local rel=u32(bytes:sub(2,5));if rel>=2147483648 then rel=rel-4294967296 end
  return api.executable(modules.chat,from+5+rel,1)
 end
 local function probe()
  if active then return same() or fail('Модули неймтегов выгружены. Перезапусти игру.') end
  plan={};modules={chat=api.handle('_chat.asi'),samp=api.handle('samp.dll')}
  if not modules.chat or not modules.samp then return fail('Нужны загруженные _chat.asi и samp.dll из совместимой сборки Arizona.') end
  local function add(module,off,expected,target,allowHook)
   local h=modules[module];local n=#target
   if not api.executable(h,h+off,n) then return false end
   local before=api.read(h+off,n)
   local valid=before==target
   for _,s in ipairs(expected) do if before==hex(s) then valid=true end end
   if allowHook and api.executable(h,h+off,5) and chatJump(api.read(h+off,5),h+off) then valid=true end
   if not valid then return false end
   plan[#plan+1]={address=h+off,before=before,after=target}
   return true
  end

  local sites={
   {'chat',0x35740,{'55'},hex('c3')},
   {'chat',0x36db7,{'83c4109090'},hex('e804edffff')},
   {'chat',0x36e08,{'83c4109090'},hex('e8b3ecffff')},
   {'chat',0x36a33,{'e98d01000090'},hex('0f848c010000')},
   {'chat',0x39268,{'e91801000090'},hex('0f8417010000')},
   {'samp',0x74c30,{'c3'},hex('55')},
   {'samp',0x74c44,{'e95e02000090'},hex('0f845d020000')},
   {'samp',0x666a0,{},hex('668b442404'),true},
   {'samp',0x73b20,{},hex('55')},
   {'samp',0x73b34,{},hex('0f843c020000')},
   {'samp',0x66760,{},hex('83')}
  }
  for _,s in ipairs(sites) do
   if not add(unpack(s)) then return fail('Код неймтегов отличается от скрипта morph или изменён другим модом. Изменения не применены.') end
  end
  for _,s in ipairs({{0xf3d0,0x464c0},{0xf580,0x46690},{0x11c0,0x47fc0},{0x12d0,0x48000}}) do
   local dest=modules.chat+s[2]
   if not api.executable(modules.chat,dest,1) or not add('samp',s[1],{},jump(modules.samp+s[1],dest),true) then
    return fail('Неподдерживаемые хуки _chat.asi / SA-MP. Неймтеги не изменены.')
   end
  end
  if not add('samp',0x1340,{},hex('c3'),true) then return fail('Неподдерживаемый обработчик _chat.asi. Неймтеги не изменены.') end
  reason='Совместимый код неймтегов найден.';return true
 end
 local function restore()
  if not active then return true end
  if not same() then return fail('Модули неймтегов выгружены: запись отменена.') end
  local conflict=false
  for i=#plan,1,-1 do
   local p=plan[i]
   if p.before~=p.after then
    local current=api.read(p.address,#p.after)
    if current==p.after then
     local ok=pcall(api.write,p.address,p.before);if not ok then conflict=true end
    elseif current~=p.before then conflict=true end
   end
  end
  if conflict then return fail('Часть кода неймтегов изменена другим модом. Чужие изменения не перезаписаны.') end
  active=false;reason='Используются исходные неймтеги Arizona.';return true
 end
 local function enable()
  if active then return true end
  local ok,why=probe();if not ok then return false,why end

  for _,p in ipairs(plan) do
   if not same() or api.read(p.address,#p.before)~=p.before then return fail('Код неймтегов изменился во время проверки.') end
  end
  active=true
  for _,p in ipairs(plan) do
   if p.before~=p.after then
    local success=pcall(api.write,p.address,p.after)
    if not success or api.read(p.address,#p.after)~=p.after then
     restore();return fail('Не удалось применить неймтеги. Выполнен откат собственных изменений.')
    end
   end
  end
  reason='Включены стандартные неймтеги SA-MP.';return true
 end
 return {probe=probe,enable=enable,disable=restore,shutdown=restore,active=function()return active end,reason=function()return reason end}
end
local nametags=createOldNametags({
 handle=function(name)
  local h=ffi.C.GetModuleHandleA(name)
  return h~=nil and tonumber(ffi.cast('uintptr_t',h)) or nil
 end,
 executable=function(h,address,n)
  local p=ffi.cast('const uint8_t*',h)
  if ffi.string(p,2)~='MZ' then return false end
  local off=tonumber(ffi.cast('const uint32_t*',p+0x3c)[0])
  if off<64 or off>4096 or ffi.string(p+off,4)~='PE\0\0' then return false end
  if ffi.cast('const uint16_t*',p+off+4)[0]~=0x14c then return false end
  local count=tonumber(ffi.cast('const uint16_t*',p+off+6)[0])
  local size=tonumber(ffi.cast('const uint16_t*',p+off+20)[0])
  if count<1 or count>96 or size<96 or size>512 then return false end
  local sections=p+off+24+size
  for i=0,count-1 do
   local s=sections+i*40
   local start=tonumber(ffi.cast('const uint32_t*',s+12)[0])
   local length=tonumber(ffi.cast('const uint32_t*',s+8)[0])
   local flags=tonumber(ffi.cast('const uint32_t*',s+36)[0])
   if require('bit').band(flags,0x20000000)~=0 and address>=h+start and address+n<=h+start+length then return true end
  end
  return false
 end,
 read=function(address,n)return ffi.string(ffi.cast('const uint8_t*',address),n) end,
 write=function(address,bytes)
  local p=ffi.cast('uint8_t*',address);local old=ffi.new('unsigned long[1]')
  if ffi.C.VirtualProtect(p,#bytes,0x40,old)==0 then error('VirtualProtect отказал в доступе') end
  ffi.copy(p,bytes,#bytes)
  local out=ffi.new('unsigned long[1]')
  local restored=ffi.C.VirtualProtect(p,#bytes,old[0],out)
  local flushed=ffi.C.FlushInstructionCache(ffi.cast('void*',-1),p,#bytes)
  if restored==0 or flushed==0 then error('Не удалось обновить защиту или кеш кода неймтегов') end
 end
})

local function createNativeTab(api)
 local builds={
  [0x31df13]={name='SA-MP 0.3.7 R1',ref=0x21a0b4,enable=0x6ad30,close=0x6a320},
  [0xcc4d0]={name='SA-MP 0.3.7 R3-1',ref=0x26e894,enable=0x6ec80,close=0x6e270},
  [0xcbc90]={name='SA-MP 0.3.7 R5-1',ref=0x26eb4c,enable=0x6f3d0,close=0x6e9e0}
 }
 local backend,held,owned=nil,false,false
 local reason='Штатный TAB ещё не проверен.'
 local function probe()
  local entry=api.entry()
  local b=builds[entry]
  if not b then backend=nil;reason='Эта версия SA-MP не поддерживается штатным TAB.';return false,reason end
  backend=api.bind(b)
  if not backend then reason='Штатный список игроков SA-MP не инициализирован.';return false,reason end
  reason='Штатный TAB: '..b.name..'.'
  return true
 end
 local function close()
  if owned and backend then backend.close() end
  held=false;owned=false
 end
 local function key(down,allowed)
  if not down then

   local consume=held
   held=false;return consume
  end
  if held then return true end
  if not allowed or not backend then return false end
  if owned then
   backend.close();owned=false
  else
   if backend.isOpen() then return false end
   backend.open();owned=true
  end
  held=true
  return true
 end
 return {probe=probe,key=key,close=close,available=function()return backend~=nil end,reason=function()return reason end}
end
local nativeTab=createNativeTab({
 entry=function()
  local h=ffi.C.GetModuleHandleA('samp.dll');if h==nil then return nil end
  local p=ffi.cast('const uint8_t*',h)
  if ffi.string(p,2)~='MZ' then return nil end
  local pe=tonumber(ffi.cast('const uint32_t*',p+0x3c)[0])
  if pe<64 or pe>4096 or ffi.string(p+pe,4)~='PE\0\0' then return nil end
  if ffi.cast('const uint16_t*',p+pe+4)[0]~=0x14c then return nil end
  return tonumber(ffi.cast('const uint32_t*',p+pe+40)[0])
 end,
 bind=function(b)
  local h=ffi.C.GetModuleHandleA('samp.dll');if h==nil then return nil end
  local p=ffi.cast('uint8_t*',h)
  local object=ffi.cast('void**',p+b.ref)[0];if object==nil then return nil end
  local enable=ffi.cast('void(__thiscall*)(void*)',p+b.enable)
  local close=ffi.cast('void(__thiscall*)(void*, bool)',p+b.close)
  local function current()return ffi.C.GetModuleHandleA('samp.dll')==h and ffi.cast('void**',p+b.ref)[0]==object end
  return {
   isOpen=function()return current() and ffi.cast('const int*',object)[0]~=0 end,
   open=function()if current() then enable(object) end end,
   close=function()if current() then close(object,true) end end
  }
 end
})

local house=createHouse(makeEnv('house'))
local war=createWar(makeEnv('war'))
local pause=createPause(setmetatable({}, {__index=_G}))
local open=new.bool(false)
local previewZoom
local previewZoomOpen=new.bool(false)
local previewCloseRequested=false
local previewOpenRequested=false
local tabIndex=8
local positioning=false
local positionBackup
local featureUI={}
for key,value in pairs(cfg.features) do featureUI[key]=new.bool(value) end
local errors={}

local billboards={module=nil,pending=cfg.features.billboards,error='',reconnect=false}
do
 local ok,mod=pcall(require,'ArizonaLegacy.billboards')
 if ok then billboards.module=mod else billboards.error=tostring(mod) end
end
function billboards.tick()
 local mod=billboards.module
 if billboards.pending~=nil then
  local desired=billboards.pending;billboards.pending=nil
  local ok,why=false,billboards.error
  if mod then ok,why=mod.enable(desired) end
  if not ok then
   billboards.error=tostring(why or 'Не удалось загрузить модуль билбордов.')
   cfg.features.billboards=false;featureUI.billboards[0]=false;saveConfig()
   notice('Билборды: '..billboards.error)
  else billboards.error='' end
 end
 if mod and mod.active() then
  local ok,why=mod.tick()
  if not ok then
   billboards.error=tostring(why);cfg.features.billboards=false;featureUI.billboards[0]=false;saveConfig()
   notice('Билборды: '..billboards.error)
  end
 end
end
local function billboardEvent(name,...)
 local mod=billboards.module
 if mod and mod.events[name] then return mod.events[name](...) end
end
function sampev.onCreateObject(...)return billboardEvent('onCreateObject',...)end
function sampev.onSetObjectMaterial(...)return billboardEvent('onSetObjectMaterial',...)end
function sampev.onSetObjectMaterialText(...)return billboardEvent('onSetObjectMaterialText',...)end
function sampev.onDestroyObject(...)return billboardEvent('onDestroyObject',...)end
function sampev.onGamemodeRestart(...)return billboardEvent('onGamemodeRestart',...)end

local inventory={engine=nil,error='',hostOpen=false}
function inventory.init()
 local env=setmetatable({}, {__index=_G})
 env._G=env
 env.script_name=function()end;env.script_author=function()end;env.script_version=function()end
 env.consumeWindowMessage=function(...)
  inventory.consumed=true
  if type(consumeWindowMessage)=='function' then consumeWindowMessage(...) end
 end
 local path=getWorkingDirectory()..'/lib/ArizonaLegacy/old_inventory.lua'
 local chunk,why=loadfile(path)
 if not chunk then inventory.error='Не найден модуль инвентаря: '..tostring(why);return false end
 setfenv(chunk,env)
 local ok,engine=pcall(chunk)
 if not ok then inventory.error=tostring(engine);return false end
 inventory.engine=engine
 local started,err=pcall(engine.start)
 if not started or not engine.api.state.ready then
  inventory.error=tostring(err or 'Не удалось запустить нативный инвентарь.')
  engine.api.state.enabled=false
  print('[Arizona Legacy inventory] '..inventory.error)
  return false
 end
 local state=engine.native.settings
 if not state.ui then
  inventory.error='Не удалось загрузить интерфейс инвентаря: '..tostring(state.guiError)
  engine.api.state.enabled=false;pcall(engine.shutdown,thisScript(),false);return false
 end

 if state.ui and state.ui.frame then state.ui.frame:Unsubscribe();state.ui.frame=nil end
 if state.ui then state.ui.open=function()end end
 state.legacyEmbedded=true
 inventory.settings=state
 inventory.models={inventory=state.inventoryModel,
  editor=dofile(getWorkingDirectory()..'/resource/ArizonaLegacy/popup_editor.lua'),
  cooldown=state.cooldownModel}
 return true
end
function inventory.syncHost(value)
 if inventory.hostOpen==value then
  local state=inventory.settings
  if value and state and not state.opened and not sampIsDialogActive() then state.open('themes') end
  return
 end
 inventory.hostOpen=value
 local state=inventory.settings
 if state then
  if value then state.open('themes') else state.close(true) end
 end
end
function inventory.tick()
 local e=inventory.engine
 if e and e.api.state.ready then
  inventory.syncHost(open[0] and not positioning)
  e.tick()
 end
end
function inventory.message(...)
 if not inventory.engine or not inventory.engine.api.state.ready then return false end
 inventory.consumed=false;inventory.engine.message(...);return inventory.consumed
end
function inventory.shutdown(script,quit)
 if inventory.engine then inventory.engine.shutdown(script,quit) end
end
function inventory.enable(value)
 if not inventory.settings then return end
 inventory.engine.command(value and 'on' or 'off')
end
function inventory.preview()
 if not inventory.engine then return end

 open[0]=false;inventory.syncHost(false)
 inventory.engine.command('preview')
end

inventory.pending={}
function inventory.action(kind,value)
 if not inventory.settings then return end
 if kind=='preview' then inventory.pending.preview=true
 else inventory.settings.enqueue(kind,value) end
end
local inventoryBaseTick=inventory.tick
function inventory.tick()
 if inventory.pending.preview then
  inventory.pending.preview=nil
  if inventory.engine.isPreview() then inventory.engine.command('previewoff')
  else inventory.preview() end
 end
 inventoryBaseTick()
end

local function safe(name,fn,...)
 if errors[name] then return end
 local ok,result=pcall(fn,...)
 if not ok then errors[name]=tostring(result);notice('Ошибка '..name..': '..tostring(result));return end
 return result
end

local injecting=false
local function evalCef(code)
 local bs=raknetNewBitStream()
 raknetBitStreamWriteInt8(bs,17);raknetBitStreamWriteInt32(bs,0)
 raknetBitStreamWriteInt16(bs,#code);raknetBitStreamWriteInt8(bs,0);raknetBitStreamWriteString(bs,code)
 injecting=true
 local ok,err=pcall(raknetEmulPacketReceiveBitStream,220,bs)
 injecting=false;raknetDeleteBitStream(bs)
 if not ok then error(err) end
end
local function applyMicIcon(enabled)
 local js=([=[
(function(enabled){try{
 var key='__arizonaLegacyMic', s=window[key];
 if(!s) s=window[key]={entries:[],timer:null};
 if(!enabled){
  if(s.timer){clearInterval(s.timer);s.timer=null;}
  s.entries.forEach(function(e){
   if(e.el.style.getPropertyValue('display')==='none' && e.el.style.getPropertyPriority('display')==='important'){
    if(e.value) e.el.style.setProperty('display',e.value,e.priority);
    else e.el.style.removeProperty('display');
   }
  });
  s.entries=[];return;
 }
 function scan(){
  s.entries=s.entries.filter(function(e){return document.documentElement.contains(e.el);});

  var selectors='[class*="voice"],[class*="Voice"],[class*="micro"],[class*="Micro"],[class*="mic-"],[class*="-mic"],[class="mic"],[id*="voice"],[id*="micro"],[id="mic"],[id*="mic-"],[id*="-mic"],[id*="Voice"],[id*="Micro"],[class*="микроф"],[id*="микроф"],[aria-label*="micro"],[aria-label*="Micro"],[aria-label*="микроф"]';
  document.querySelectorAll(selectors).forEach(function(el){
   var cls=typeof el.className==='string'?el.className:(el.className&&el.className.baseVal)||'';
   var name=(cls+' '+(el.id||'')+' '+(el.getAttribute('aria-label')||'')).toLowerCase();
   if(!/(voice|micro|(^|[\s_-])mic([\s_-]|$)|микроф|azvoice)/.test(name))return;
   if(/(settings|setting|modal|dialog|panel|list|slider|volume|input|настрой)/.test(name))return;
   if(/^(INPUT|TEXTAREA|SELECT|OPTION|AUDIO|VIDEO|BODY|HTML)$/.test(el.tagName))return;
   if(el.querySelector('input,textarea,select,[contenteditable="true"]'))return;
   var found=null;
   for(var i=0;i<s.entries.length;i++)if(s.entries[i].el===el){found=s.entries[i];break;}
   if(!found){
    var box=el.getBoundingClientRect();
    if(box.width<=0 || box.height<=0 || box.width>160 || box.height>160)return;

    found={el:el,value:el.style.getPropertyValue('display'),priority:el.style.getPropertyPriority('display')};
    s.entries.push(found);
   }
   if(el.style.getPropertyValue('display')!=='none' || el.style.getPropertyPriority('display')!=='important')
    el.style.setProperty('display','none','important');
  });
 }
 scan();if(!s.timer)s.timer=setInterval(scan,1500);
}catch(e){console.log('Arizona Legacy microphone',e);}})(%s);

]=]):format(tostring(enabled))
 evalCef(js)
end
local function applyCef()
 local js=([=[
(function(){try{
 var w=window, esc=%s, tab=%s;
 if(!w.__arizonaLegacy) w.__arizonaLegacy={};
 var s=w.__arizonaLegacy;
 if(s.timer){clearInterval(s.timer);s.timer=null;}
 if(!tab && s.wrapper){
  if(w.executeEvent===s.wrapper) w.executeEvent=s.original;
  s.wrapper=null;s.original=null;
 }
 if(!s.nativeCalls) s.nativeCalls=[];
 if(!tab && s.nativeCalls.length){
  s.nativeCalls.forEach(function(f){try{f.call(w.cef,true);}catch(e){}});
  s.nativeCalls=[];
 }
 function flags(){
  if(tab && w.cef){
   Object.keys(w.cef).forEach(function(name){
    var clean=name.replace(/[^a-z]/gi,'').toLowerCase(), fn=w.cef[name];
    if(typeof fn==='function' && /^(handle|toggle|show|enable|set)(cef)?(scoreboard|tab|playerlist)(enabled|visible)?$/.test(clean)){
     try{fn.call(w.cef,false);if(s.nativeCalls.indexOf(fn)<0)s.nativeCalls.push(fn);}catch(e){}
    }
   });
  }
  if(esc && w.cef && typeof w.cef.HandleGameMenu==='function') w.cef.HandleGameMenu(false);
  var exec=s.original||w.executeEvent;
  if(typeof exec==='function'){
   exec.call(w,'event.mainMenu.setMainMenuDisabled',JSON.stringify([esc]));
   exec.call(w,'event.scoreboard.setDisabled',JSON.stringify([tab]));
   exec.call(w,'event.scoreboard.setScoreboardDisabled',JSON.stringify([tab]));
  }
 }
 flags();
 if(tab && !s.wrapper && typeof w.executeEvent==='function'){
  s.original=w.executeEvent;
  var original=s.original;
  s.wrapper=function(evt,args){
   var e=String(evt).toLowerCase();
   if(/^event\.(scoreboard|playerlist|playertab)\./.test(e) &&
    /show|toggle|enable|visibility|visible/.test(e)){
    var a;try{a=JSON.parse(args);}catch(err){}
    if(!a || a[0]!==false) return;
   }
   return original.apply(this,arguments);
  };
  w.executeEvent=s.wrapper;
 }
 if(esc||tab) s.timer=setInterval(flags,tab?2000:10000);
}catch(e){console.log('Arizona Legacy',e);}})();
]=]):format(tostring(cfg.features.oldesc),tostring(cfg.features.tab))
 evalCef(js)
end
setWarCefVisibility=function(visible)
 evalCef("window.executeEvent && window.executeEvent('event.hud.setWarStatsVisibility', '["..tostring(visible).."]');")
end

local dialogs={}
local function initDialogs()
 local mod=ffi.C.GetModuleHandleA('vorbisFile.dll')
 if mod==nil then return false,'vorbisFile.dll не загружена.' end
 local toggle=ffi.C.GetProcAddress(mod,'ToggleCefDialogs')
 local query=ffi.C.GetProcAddress(mod,'AreCefDialogsEnabled')
 if toggle==nil or query==nil then return false,'В vorbisFile.dll нет API старых диалогов.' end
 dialogs.toggle=ffi.cast('void(__cdecl*)(int)',toggle)
 dialogs.query=ffi.cast('int(__cdecl*)(void)',query)
 dialogs.original=dialogs.query()
 return true
end
local dialogAvailable,dialogReason=false,''
local timeAvailable=false
local function setFeature(key,value)
 if key=='billboards' then
  billboards.pending=value;billboards.reconnect=true
 elseif key=='hide_mic' then
  local ok,why=pcall(applyMicIcon,value)
  if not ok then featureUI[key][0]=cfg.features[key];notice('Не удалось изменить иконку микрофона: '..tostring(why));return end
 elseif key=='nametags' then
  local ok,why
  if value then ok,why=nametags.enable() else ok,why=nametags.disable() end
  if not ok then featureUI[key][0]=nametags.active();notice(why);return end
 elseif key=='graphics' or key:match('^graphics_') then
  local kind=key=='graphics' and 'postfx' or key:sub(10)
  local ok,why
  if value then ok,why=graphics.enable(kind) else ok,why=graphics.disable(kind) end
  if not ok then featureUI[key][0]=graphics.active(kind);notice(why);return end
 elseif key=='tab' then
  if value then
   local ok,why=nativeTab.probe()
   if not ok then featureUI.tab[0]=false;notice(why);return end
  else nativeTab.close() end
 elseif key=='pause' then
  if value then
   local ok,reason=pause.enable()
   if not ok then featureUI[key][0]=false;notice(reason);return end
  else pause.disable() end
 elseif key=='dialogs' then
  if not dialogAvailable then featureUI[key][0]=false;notice(dialogReason);return end
  dialogs.toggle(value and 0 or dialogs.original)
 elseif key=='time' and value and not timeAvailable then
  featureUI[key][0]=false;notice('Для старого /time нужна библиотека arizona-events.');return
 elseif key=='house' then house.setEnabled(value) end
 cfg.features[key]=value;featureUI[key][0]=value
 if ready and (key=='oldesc' or key=='tab') then safe('CEF',applyCef) end
 saveConfig()
end
local function formatMoney(value)
 local n=math.floor(value);local s=string.format('%.0f',n):reverse():gsub('(%d%d%d)','%1.'):reverse()
 return (s:gsub('^%.',''))
end
local function moneyTags(text)
 if type(text)~='string' then return text end
 local function build(m,kk,k) return formatMoney((tonumber(m) or 0)*1e9+(tonumber(kk) or 0)*1e6+(tonumber(((k or ''):gsub('%.',''))) or 0)) end
 text=text:gsub(':M:%s*(%d+)%s*:KK:%s*(%d+)%s*:K:%s*([%d%.]+)',build)
 text=text:gsub(':M:%s*(%d+)%s*:KK:%s*(%d+)',function(m,kk)return build(m,kk)end)
 text=text:gsub(':M:%s*(%d+)%s*:K:%s*([%d%.]+)',function(m,k)return build(m,nil,k)end)
 text=text:gsub(':KK:%s*(%d+)%s*:K:%s*([%d%.]+)',function(kk,k)return build(nil,kk,k)end)
 text=text:gsub(':M:%s*(%d+)',function(m)return build(m)end)
 text=text:gsub(':KK:%s*(%d+)',function(kk)return build(nil,kk)end)
 return (text:gsub(':K:%s*([%d%.]+)',function(k)return build(nil,nil,k)end))
end
function sampev.onShowDialog(id,style,title,b1,b2,text)
 if ready and cfg.features.dialogs and dialogAvailable and style==6 then
  return {id,1,moneyTags(title),b1,b2,moneyTags(text)}
 end
end
function sampev.onSendGiveDamage(...) if ready then return safe('war.damage',war.damage,...) end end
function sampev.onPlayerDeathNotification(...) if ready then return safe('war.death',war.death,...) end end
local function parseCef(bs)
 raknetBitStreamIgnoreBits(bs,8)
 if raknetBitStreamReadInt8(bs)~=17 then return end
 raknetBitStreamIgnoreBits(bs,32)
 local length=raknetBitStreamReadInt16(bs)
 local encoded=raknetBitStreamReadInt8(bs)
 if length<=0 or length>32767 then return end
 local raw=encoded~=0 and raknetBitStreamDecodeString(bs,length+encoded) or raknetBitStreamReadString(bs,length)
 if type(raw)=='string' then return utf(raw) end
end
function onReceivePacket(id,bs)
 if not ready or injecting or id~=220 then return end
 local offset=raknetBitStreamGetReadOffset(bs)
 local ok,str=pcall(parseCef,bs)
 raknetBitStreamSetReadOffset(bs,offset)
 if not ok or not str then return end
 local h=safe('house.packet',house.handleCef,str)
 local w=safe('war.packet',war.handleCef,str)
 if h==false or w==false then return false end
end
local cefPending=false
function onSendPacket(id,bs)
 if not ready or id~=220 then return end
 local offset=raknetBitStreamGetReadOffset(bs)
 local ok,found=pcall(function()
  raknetBitStreamIgnoreBits(bs,8)
  if raknetBitStreamReadInt8(bs)~=18 then return false end
  local n=raknetBitStreamReadInt16(bs)
  return n>0 and n<4096 and raknetBitStreamReadString(bs,n):find('onSvelteAppVersion',1,true)~=nil
 end)
 raknetBitStreamSetReadOffset(bs,offset)
 if ok and found then cefPending=true end
end
local function finishPosition(cancel)
 if not positioning then return end
 if cancel and positionBackup then war.move(positionBackup[1],positionBackup[2]) end
 war.savePosition();positioning=false;positionBackup=nil;sampToggleCursor(false)
 open[0]=true
end
function onWindowMessage(msg,key)
 if not ready then return end
 if msg==0x1C or msg==0x06 or msg==0x05 then inventory.message(msg,key) end
 if positioning then
  if msg==0x201 then finishPosition(false);consumeWindowMessage(true,false) end
  if msg==0x100 and key==27 then finishPosition(true);consumeWindowMessage(true,false) end
  return
 end
 if previewZoom and key==27 and (msg==0x100 or msg==0x101) then
  if msg==0x101 then previewCloseRequested=true end
  consumeWindowMessage(true,false);return
 end
 if open[0] and key==27 and (msg==0x100 or msg==0x101) then
  if msg==0x101 then open[0]=false end
  consumeWindowMessage(true,false);return
 end
 if inventory.message(msg,key) then return end
 if cfg.features.tab and key==9 and (msg==0x100 or msg==0x101) then
  local blocked=open[0] or previewZoom~=nil or isPauseMenuActive() or sampIsChatInputActive() or sampIsDialogActive()
  local ok,consume=pcall(nativeTab.key,msg==0x100,not blocked)
  if not ok then notice('Штатный TAB: '..tostring(consume))
  elseif consume then consumeWindowMessage(true,false);return end
 end
 if msg==0x100 and key==27 and cfg.features.oldesc then cefPending=true end
end

local titles={[2]='Меню паузы',[3]='Дома и бизнесы',[4]='Старый /time',[5]='Старые диалоги',[6]='Таблички каптов',[7]='Старый TAB',[8]='Старая графика',[9]='Старый инвентарь',[10]='Старые неймтеги',[11]='Прочее'}
local styleNames={'Old Getto War','Diamond RP','Advance RP','Evolve RP','Old Fam War'}
local sectionHints={
 [2]='Обычный ESC заменяет CEF-меню. Картинки и звуки GTA SA меняют его оформление — для них включи обе функции.',
 [3]='Владелец, цена и состояние дверей в классической панели. После включения заново подойди к дому или бизнесу.',
 [4]='Дата, время и отыгранные минуты в стиле GTA SA. Открывается командой /time.',
 [5]='Классические окна SA-MP вместо CEF, с обычным отображением денежных сумм.',
 [6]='Выбери оформление и проверь его кнопкой «Тестовый показ». При перемещении: ЛКМ — сохранить, ESC — отменить.',
 [7]='Привычный список игроков с ID, ником, счётом и пингом. TAB — открыть, повторное нажатие — закрыть.',
 [11]='Скрывает только значок микрофона под мини-картой. Голосовой чат продолжает работать. Сними галочку, чтобы вернуть значок.',
 [10]='Стандартные неймтеги SA-MP вместо оформления Arizona. Сними галочку, чтобы вернуть исходный вид.',
 [8]='Отключает выбранные эффекты Arizona. Сними галочку, чтобы вернуть прежние настройки. Штатная графика GTA SA не отключается.'
}

local muted=imgui.ImVec4(.60,.60,.60,1)
local text=imgui.ImVec4(.91,.91,.91,1)
local warEnabledUI=new.bool(false)
local ui={alpha=0,pageAlpha=1,visible=false,nav={0,0,0,0,0,0,0,0,0,0,0}}
local palette={
 {imgui.Col.WindowBg,imgui.ImVec4(.087,.087,.087,1)},
 {imgui.Col.ChildBg,imgui.ImVec4(0,0,0,0)},
 {imgui.Col.PopupBg,imgui.ImVec4(.087,.087,.087,1)},
 {imgui.Col.TitleBg,imgui.ImVec4(.087,.087,.087,1)},
 {imgui.Col.TitleBgActive,imgui.ImVec4(.087,.087,.087,1)},
 {imgui.Col.TitleBgCollapsed,imgui.ImVec4(.087,.087,.087,1)},
 {imgui.Col.ModalWindowDimBg,imgui.ImVec4(0,0,0,.70)},
 {imgui.Col.Text,text},{imgui.Col.Border,imgui.ImVec4(.22,.22,.22,1)},
 {imgui.Col.Button,imgui.ImVec4(.145,.145,.145,1)},
 {imgui.Col.ButtonHovered,imgui.ImVec4(.205,.205,.205,1)},
 {imgui.Col.ButtonActive,imgui.ImVec4(.26,.26,.26,1)},
 {imgui.Col.FrameBg,imgui.ImVec4(.20,.20,.20,1)},
 {imgui.Col.FrameBgHovered,imgui.ImVec4(.27,.27,.27,1)},
 {imgui.Col.FrameBgActive,imgui.ImVec4(.32,.32,.32,1)},
 {imgui.Col.CheckMark,imgui.ImVec4(.91,.91,.91,1)},
 {imgui.Col.Separator,imgui.ImVec4(.19,.19,.19,1)},
 {imgui.Col.Header,imgui.ImVec4(.23,.23,.23,1)},
 {imgui.Col.HeaderHovered,imgui.ImVec4(.27,.27,.27,1)},
 {imgui.Col.HeaderActive,imgui.ImVec4(.30,.30,.30,1)}
}
local creditFont
local sectionAuthors={[3]='buldozer',[5]='quesada',[6]='pedosik',[7]='mentaletion',[9]='hayashi blood',[10]='morph'}
local function gap(h) imgui.Dummy(imgui.ImVec2(0,h or 8)) end
local function sectionHint(value)
 imgui.PushStyleColor(imgui.Col.Text,muted)
 imgui.TextWrapped(value)
 imgui.PopStyleColor()
end

local function drawAuthor(index)
 local author=sectionAuthors[index];if not author then return end
 gap(4)
 if creditFont then imgui.PushFont(creditFont) end
 imgui.TextColored(muted,'Оригинальный автор: '..author)
 if creditFont then imgui.PopFont() end
end

local function packed(g,a)
 local c=math.floor(g*255+.5)
 return c+c*256+c*65536+math.floor((a or 1)*255+.5)*16777216
end

local previewOrder={'old_tab','old_dialogs','old_time','house_biz','pause_classic','pause_vanilla','graphics_before','graphics_after','inventory_default','inventory_dark','nametags_before','nametags_after','mic_before','mic_after','billboards_before','billboards_after'}
local previewAssets={
 billboards_before={width=1006,height=284},billboards_after={width=994,height=243},
 mic_before={width=440,height=246},mic_after={width=404,height=229},
 nametags_before={width=299,height=111},nametags_after={width=198,height=73},
 old_tab={width=808,height=605},old_dialogs={width=396,height=261},
 old_time={width=960,height=233},house_biz={width=645,height=366},
 pause_classic={width=960,height=540},pause_vanilla={width=960,height=540},
 graphics_before={width=960,height=540},graphics_after={width=960,height=540},
 inventory_default={width=851,height=580,path=getWorkingDirectory()..'/resource/ArizonaLegacy/theme_previews/default.png'},
 inventory_dark={width=847,height=578,path=getWorkingDirectory()..'/resource/ArizonaLegacy/theme_previews/dark.png'}
}
local previewRoot=getWorkingDirectory()..'\\resource\\ArizonaLegacy\\previews\\'
local function loadPreviewTextures()
 for _,key in ipairs(previewOrder) do
  local item=previewAssets[key]
  local path=item.path or (previewRoot..key..'.png')
  if not item.texture then
   if type(imgui.CreateTextureFromFile)=='function' and doesFileExist(path) then
    local ok,texture=pcall(imgui.CreateTextureFromFile,path)
    if ok and texture~=nil then item.texture=texture
    else item.error='Не удалось загрузить изображение.' end
   else item.error='Не найден файл предпросмотра.' end
   if item.error then print('[Arizona Legacy] '..key..': '..item.error..' '..path) end
  end
 end
end
local function releasePreviewTextures()
 for _,key in ipairs(previewOrder) do
  local item=previewAssets[key]
  if item.texture then
   if type(imgui.ReleaseTexture)=='function' then pcall(imgui.ReleaseTexture,item.texture) end
   item.texture=nil
  end
 end
end
local miscTab=2
local previewByTab={[3]='house_biz',[4]='old_time',[5]='old_dialogs',[7]='old_tab'}
local function previewForTab()
 if tabIndex==2 then return cfg.features.pause and 'pause_vanilla' or 'pause_classic' end
 return previewByTab[tabIndex]
end
local function fitPreview(item,width,height)
 local scale=math.min(math.max(1,width-20)/item.width,math.max(1,height-20)/item.height,1.4)
 return math.max(1,item.width*scale),math.max(1,item.height*scale)
end
local function coverPreview(item,width,height,aspect)
 local w=math.max(1,width-20)
 local h=w/aspect
 if h>height-20 then h=math.max(1,height-20);w=h*aspect end
 local source=item.width/item.height
 local u0,v0,u1,v1=0,0,1,1
 if source>aspect then
  local visible=aspect/source;u0=(1-visible)/2;u1=1-u0
 elseif source<aspect then
  local visible=source/aspect;v0=(1-visible)/2;v1=1-v0
 end
 return w,h,u0,v0,u1,v1
end
local function drawPreviewCard(key,maxHeight,allowZoom,fixedWidth,coverAspect)
 local item=previewAssets[key]
 if not item or not item.texture then
  if item then sectionHint('Предпросмотр недоступен. Скопируй папку resource из архива вместе со скриптом.') end
  return
 end
 local available=imgui.GetContentRegionAvail()
 local frameWidth=math.max(40,fixedWidth or available.x)
 local height=fixedWidth and maxHeight or math.max(80,math.min(maxHeight or 300,available.y-6))
 local imageWidth,imageHeight=fitPreview(item,frameWidth,height)
 local u0,v0,u1,v1=0,0,1,1
 if coverAspect then
  imageWidth,imageHeight,u0,v0,u1,v1=coverPreview(item,frameWidth,height,coverAspect)
 end
 local frameHeight=imageHeight+20
 local p=imgui.GetCursorScreenPos()
 local clicked=imgui.InvisibleButton('##preview_'..key,imgui.ImVec2(frameWidth,frameHeight))
 local d=imgui.GetWindowDrawList()
 local alpha=imgui.GetStyle().Alpha
 local b=imgui.ImVec2(p.x+frameWidth,p.y+frameHeight)
 d:AddRectFilled(p,b,packed(.055,alpha),8)
 local x=p.x+(frameWidth-imageWidth)/2
 local y=p.y+10
 d:AddImageRounded(item.texture,imgui.ImVec2(x,y),imgui.ImVec2(x+imageWidth,y+imageHeight),
  imgui.ImVec2(u0,v0),imgui.ImVec2(u1,v1),packed(1,alpha),5)
 d:AddRect(p,b,packed(.23,alpha),8)

 if allowZoom then
  local c=packed(.78,alpha);local a=imgui.ImVec2(p.x+frameWidth-23,p.y+8)
  d:AddLine(imgui.ImVec2(a.x,a.y+5),a,c,1)
  d:AddLine(a,imgui.ImVec2(a.x+5,a.y),c,1)
  d:AddLine(imgui.ImVec2(a.x+8,a.y+3),imgui.ImVec2(a.x+8,a.y+8),c,1)
  d:AddLine(imgui.ImVec2(a.x+8,a.y+8),imgui.ImVec2(a.x+3,a.y+8),c,1)
 end
 if clicked and allowZoom then
  previewZoom=key;previewZoomOpen[0]=true;previewCloseRequested=false

  previewOpenRequested=true
 end
end
local function drawPreviewPopup()
 if not previewZoom then return end
 if previewOpenRequested then
  imgui.OpenPopup('Предпросмотр##ArizonaLegacy')
  previewOpenRequested=false
 end
 local sw,sh=getScreenResolution()
 local item=previewAssets[previewZoom]
 local style=imgui.GetStyle()

 local padding=style.WindowPadding
 local framePadding=style.FramePadding
 local spacing=style.ItemSpacing
 local titleHeight=imgui.CalcTextSize('Предпросмотр').y+framePadding.y*2
 local overhead=padding.y*2+titleHeight+20+32+spacing.y*2
 local maxImageWidth=math.max(1,math.min(1040,sw-48-padding.x*2-20))
 local maxImageHeight=math.max(1,math.min(640,sh-48-overhead))
 local scale=math.min(1.4,maxImageWidth/item.width,maxImageHeight/item.height)
 local cardWidth=item.width*scale+20
 local cardHeight=item.height*scale+20
 imgui.SetNextWindowPos(imgui.ImVec2(sw/2,sh/2),imgui.Cond.Always,imgui.ImVec2(.5,.5))
 if imgui.BeginPopupModal('Предпросмотр##ArizonaLegacy',previewZoomOpen,
  imgui.WindowFlags.NoResize+imgui.WindowFlags.NoCollapse+imgui.WindowFlags.AlwaysAutoResize) then
  drawPreviewCard(previewZoom,cardHeight,false,cardWidth)
  if imgui.Button('Закрыть',imgui.ImVec2(cardWidth,32)) or previewCloseRequested then
   imgui.CloseCurrentPopup();previewZoomOpen[0]=false
  end
  imgui.EndPopup()
 end
 if not previewZoomOpen[0] then previewZoom=nil;previewCloseRequested=false end
end

local function icon(kind,x,y,size,gray,alpha)
 local d=imgui.GetWindowDrawList();local c=packed(gray or .7,alpha or ui.alpha)
 local function p(a,b)return imgui.ImVec2(x+a*size,y+b*size)end
 local function line(a,b,e,f)d:AddLine(p(a,b),p(e,f),c,1.3)end
 local function rect(a,b,e,f)d:AddRect(p(a,b),p(e,f),c,0,0,1.3)end
 local function circle(a,b,r)d:AddCircle(p(a,b),r*size,c,16,1.3)end
 if kind==1 then
  line(.1,.45,.5,.1);line(.5,.1,.9,.45);line(.23,.39,.23,.9);line(.77,.39,.77,.9);line(.23,.9,.77,.9);rect(.43,.62,.58,.9)
 elseif kind==2 then rect(.23,.17,.38,.83);rect(.62,.17,.77,.83)
 elseif kind==3 then
  line(.08,.42,.5,.1);line(.5,.1,.92,.42);rect(.2,.42,.8,.9);rect(.42,.63,.59,.9)
 elseif kind==4 then circle(.5,.5,.4);line(.5,.22,.5,.5);line(.5,.5,.70,.61)
 elseif kind==5 then rect(.12,.15,.88,.71);line(.3,.71,.3,.91);line(.3,.91,.52,.71);line(.29,.34,.71,.34);line(.29,.51,.6,.51)
 elseif kind==6 then rect(.14,.56,.29,.88);rect(.43,.35,.58,.88);rect(.72,.13,.87,.88)
 elseif kind==7 then circle(.36,.29,.15);circle(.76,.34,.12);line(.08,.88,.08,.70);line(.08,.70,.24,.56);line(.24,.56,.50,.56);line(.50,.56,.64,.70);line(.64,.7,.64,.88);line(.72,.60,.9,.75);line(.9,.75,.9,.88)
 elseif kind==11 then
  circle(.23,.5,.07);circle(.5,.5,.07);circle(.77,.5,.07)
 elseif kind==10 then
  rect(.10,.16,.90,.47);line(.25,.30,.75,.30);circle(.5,.66,.10);line(.27,.91,.34,.81);line(.34,.81,.66,.81);line(.66,.81,.73,.91)
 elseif kind==9 then rect(.12,.18,.88,.82);line(.12,.62,.34,.40);line(.34,.40,.58,.68);line(.58,.68,.72,.53);line(.72,.53,.88,.71);circle(.69,.36,.07)
 elseif kind==8 then rect(.16,.16,.84,.84);line(.30,.36,.70,.36);line(.30,.51,.70,.51);line(.30,.66,.56,.66)
 end
end
local function page(index)
 if tabIndex~=index then tabIndex=index;ui.pageAlpha=.50 end
end
local function featureRow(key,label)
 gap(4)
 if imgui.Checkbox(label..'##'..key,featureUI[key]) then safe('toggle.'..key,setFeature,key,featureUI[key][0]) end
end

local discordURL='https://discord.gg/gbJbDppnUf'
ffi.cdef[[void* __stdcall ShellExecuteA(void*, const char*, const char*, const char*, const char*, int);]]
local function openDiscord()
 local shell=ffi.load('shell32')
 local result=shell.ShellExecuteA(nil,'open',discordURL,nil,nil,1)
 if tonumber(ffi.cast('intptr_t',result))<=32 then
  notice('Не удалось открыть Discord. Ссылка: '..discordURL)
 end
end
local function sidebarFooter(side)

 local y=imgui.GetCursorPosY()
 local remaining=imgui.GetContentRegionAvail().y
 imgui.SetCursorPosY(math.max(y+12,y+remaining-64))
 local p=imgui.GetCursorScreenPos();local w=side-12
 local clicked=imgui.InvisibleButton('##discord',imgui.ImVec2(w,52))
 local hovered=imgui.IsItemHovered();local alpha=imgui.GetStyle().Alpha
 local d=imgui.GetWindowDrawList()
 local b=imgui.ImVec2(p.x+w,p.y+52)
 d:AddRectFilled(p,b,packed(hovered and .17 or .115,alpha),8)
 d:AddRect(p,b,packed(hovered and .44 or .29,alpha),8,0,1)

 local c=packed(.82,alpha)
 d:AddRect(imgui.ImVec2(p.x+12,p.y+16),imgui.ImVec2(p.x+32,p.y+32),c,5,0,1.3)
 d:AddCircle(imgui.ImVec2(p.x+18,p.y+24),1.3,c,8,1.3)
 d:AddCircle(imgui.ImVec2(p.x+26,p.y+24),1.3,c,8,1.3)
 d:AddLine(imgui.ImVec2(p.x+17,p.y+32),imgui.ImVec2(p.x+14,p.y+36),c,1.3)
 d:AddText(imgui.ImVec2(p.x+43,p.y+8),packed(.94,alpha),'Discord')
 d:AddText(imgui.ImVec2(p.x+43,p.y+29),packed(.68,alpha),'Моды и обновления')
 local ax,ay=p.x+w-16,p.y+13
 d:AddLine(imgui.ImVec2(ax-5,ay+5),imgui.ImVec2(ax,ay),c,1.2)
 d:AddLine(imgui.ImVec2(ax-5,ay),imgui.ImVec2(ax,ay),c,1.2)
 d:AddLine(imgui.ImVec2(ax,ay),imgui.ImVec2(ax,ay+5),c,1.2)
 if clicked then safe('discord.open',openDiscord) end
end

local inventoryPage='themes'
local inventoryDetail='layout'
local inventoryControls={}
local inventoryLabels={
 scale='Общий масштаб',offsetX='Смещение X',offsetY='Смещение Y',leftX='Левая панель X',leftY='Левая панель Y',bagX='Сумка X',bagY='Сумка Y',
 cellInset='Отступ в ячейке',iconScale='Размер иконок',iconOpacity='Непрозрачность иконок',panelOpacity='Непрозрачность панелей',labelScale='Размер подписей',counterScale='Размер количества',borderWidth='Толщина рамки',
 showCounters='Показывать количество',showPortrait='Показывать персонажа',customColors='Своя палитра',
 panelColor='Фон панелей',headerColor='Шапка',buttonColor='Кнопки',cellColor='Ячейки',hoverColor='Наведение',textColor='Текст',counterColor='Количество',borderColor='Рамка',
 letterWidth='Ширина букв',letterHeight='Высота букв',width='Ширина меню',rowHeight='Высота строки',gap='Промежуток',bgColor='Фон',closeColor='Кнопка Close',closeHoverColor='Close: наведение',
 size='Размер шрифта',weight='Толщина шрифта',outline='Обводка',shadow='Тень',color='Цвет таймера',enabled='Показывать КД',fit='Вписывать в ячейку'
}
local function invChoice(label,id,selected,width)
 local pushed=selected and true or false
 if pushed then imgui.PushStyleColor(imgui.Col.Button,imgui.ImVec4(inventory.light and .76 or .24,inventory.light and .76 or .24,inventory.light and .76 or .24,1)) end
 local clicked=imgui.Button(label..'##'..id,imgui.ImVec2(width or -1,30))
 if pushed then imgui.PopStyleColor() end
 return clicked
end
local function invTabs(items,current,prefix)
 local w=(imgui.GetContentRegionAvail().x-6*(#items-1))/#items
 for i,item in ipairs(items) do
  if i>1 then imgui.SameLine(0,6) end
  if invChoice(item[2],prefix..item[1],current==item[1],w) then current=item[1] end
 end
 return current
end
local function invControl(kind,key)
 local state=inventory.settings
 local values=kind=='inventory' and state.inventory or kind=='editor' and state.editor or state.cooldown
 local model=inventory.models[kind]
 local id=kind..'_'..key
 local label=inventoryLabels[key] or key
 if not inventoryControls[id] then inventoryControls[id]=ffi.new('float[3]') end
 local p=inventoryControls[id]
 if key:find('Color',1,true) or key=='color' then
  local value=values[key];p[0]=math.floor(value/65536)%256/255;p[1]=math.floor(value/256)%256/255;p[2]=value%256/255
  imgui.Text(label);imgui.SetNextItemWidth(-1)
  if imgui.ColorEdit3('##inv_'..id,p) then
   local function c(v)return math.max(0,math.min(255,math.floor(v*255+.5)))end
   inventory.action(kind,{key=key,value=c(p[0])*65536+c(p[1])*256+c(p[2])})
  end
 elseif key=='showCounters' or key=='showPortrait' or key=='customColors' or key=='enabled' or key=='fit' then
  local v=new.bool(values[key]==1)
  if imgui.Checkbox(label..'##inv_'..id,v) then inventory.action(kind,{key=key,value=v[0] and 1 or 0}) end
 else
  p[0]=values[key]
  local range=model.ranges[key]
  imgui.Text(label);imgui.SetNextItemWidth(-1)
  if imgui.SliderFloat('##inv_'..id,p,range[1],range[2],'%.2f') then
   inventory.action(kind,{key=key,value=tonumber(p[0])})
  end
 end
end
local function invGrid(kind,fields,rowHeight)
 local half=math.floor((imgui.GetContentRegionAvail().x-12)/2)
 local rows=math.ceil(#fields/2)
 local height=rows*math.max(76,rowHeight or 76)+4
 imgui.BeginChild('inv_grid_'..kind..'_'..fields[1]..'_left',imgui.ImVec2(half,height),false)
 for i=1,#fields,2 do invControl(kind,fields[i]);gap(6) end
 imgui.EndChild();imgui.SameLine(0,12)
 imgui.BeginChild('inv_grid_'..kind..'_'..fields[1]..'_right',imgui.ImVec2(0,height),false)
 for i=2,#fields,2 do invControl(kind,fields[i]);gap(6) end
 imgui.EndChild()
end
local function invInventoryActions()
 local state=inventory.settings
 gap(4)
 local choices={{'default','Исходный'},{'dark','Тёмный'},{'soft','Сиреневый'}}
 local w=(imgui.GetContentRegionAvail().x-12)/3
 for i,v in ipairs(choices) do
  if i>1 then imgui.SameLine(0,6) end
  if invChoice(v[2],'preset_'..v[1],false,w) then inventory.action('inventoryAction',v[1]) end
 end
 for i,v in ipairs({{'undo','Отменить'},{'redo','Вернуть'},{'save','Сохранить'}}) do
  if i>1 then imgui.SameLine(0,6) end
  if invChoice(v[2],'history_'..v[1],false,w) then inventory.action(v[1]=='save' and 'inventorySave' or 'inventoryAction',v[1]) end
 end
end
local function drawInventory()
 local state=inventory.settings
 if not state then
  sectionHint('Инвентарь недоступен: '..(inventory.error~='' and inventory.error or 'Инициализация…'))
  return
 end
 local enabled=new.bool(inventory.engine.api.state.enabled)
 if imgui.Checkbox('Старый инвентарь##inventory_enabled',enabled) then inventory.action('toggle') end
 imgui.SameLine()
 if imgui.Button(inventory.engine.isPreview() and 'Закрыть тест##inv_test' or 'Тестовый показ##inv_test',imgui.ImVec2(-1,31)) then inventory.action('preview') end
 gap(4)
 inventoryPage=invTabs({{'themes','Темы'},{'fonts','Шрифты'},{'inventory','Инвентарь'},{'editor','Действия'},{'cooldown','Таймеры КД'}},inventoryPage,'inv_page_')
 gap(6)
 drawAuthor(9)
 imgui.BeginChild('inventory_customization',imgui.ImVec2(0,-1),false)
 if inventoryPage=='themes' then
  local half=math.floor((imgui.GetContentRegionAvail().x-12)/2)
  for i,v in ipairs({{'default','Оригинальная','inventory_default'},{'dark','Тёмная','inventory_dark'}}) do
   if i>1 then imgui.SameLine(0,12) end
   imgui.BeginChild('inv_theme_'..v[1],imgui.ImVec2(i==1 and half or 0,252),false)
   drawPreviewCard(v[3],190,true,half)
   if invChoice(state.theme==v[1] and (v[2]..' · выбрана') or v[2],'inv_theme_apply_'..v[1],state.theme==v[1],half) then inventory.action('theme',v[1]) end
   imgui.EndChild()
  end
 elseif inventoryPage=='fonts' then
  sectionHint('Шрифт количества предметов. Меню действий использует игровой шрифт GTA.')
  local half=math.floor((imgui.GetContentRegionAvail().x-12)/2)
  local options=state.legacyOptions.fonts.options
  for col=1,2 do
   if col==2 then imgui.SameLine(0,12) end
   imgui.BeginChild('inv_fonts_'..col,imgui.ImVec2(col==1 and half or 0,300),false)
   for i=col,#options,2 do
    local option=options[i]
    if invChoice(option.name,'inv_font_'..option.id,state.font==option.id,-1) then inventory.action('font',option.id) end
   end
   imgui.EndChild()
  end
 elseif inventoryPage=='inventory' then
  inventoryDetail=invTabs({{'layout','Размер и позиция'},{'details','Детали'},{'colors','Палитра'}},inventoryDetail,'inv_detail_')
  gap(4)
  if inventoryDetail=='layout' then
   invGrid('inventory',{'scale','offsetX','offsetY','leftX','leftY','bagX','bagY'})
  elseif inventoryDetail=='details' then
   invGrid('inventory',{'iconScale','iconOpacity','labelScale','counterScale','cellInset','borderWidth'})
   invGrid('inventory',{'showCounters','showPortrait'},44)
  else
   invControl('inventory','customColors');gap(4)
   invGrid('inventory',inventory.models.inventory.colors,66)
   invControl('inventory','panelOpacity')
  end
  invInventoryActions()
 elseif inventoryPage=='editor' then
  sectionHint('Меню действий предмета: размеры, положение и все цвета.')
  invGrid('editor',{'letterWidth','letterHeight','width','rowHeight','gap','offsetX','offsetY'})
  invGrid('editor',inventory.models.editor.colors,66)
  if invChoice('Сбросить меню действий','inv_editor_reset',false,-1) then inventory.action('editorReset') end
 elseif inventoryPage=='cooldown' then
  invGrid('cooldown',{'enabled','fit'},44)
  invGrid('cooldown',{'size','weight','outline','shadow','offsetX','offsetY'})
  local w=(imgui.GetContentRegionAvail().x-12)/3
  for i,name in ipairs({'Tahoma','Arial','Verdana'}) do
   if i>1 then imgui.SameLine(0,6) end
   if invChoice(name,'inv_cd_font_'..i,state.cooldown.font==i,w) then inventory.action('cooldown',{key='font',value=i}) end
  end
  invControl('cooldown','color')
  if invChoice('Сбросить таймеры КД','inv_cd_reset',false,-1) then inventory.action('cooldownReset') end
 end
 if state.error and state.error~='' then sectionHint(utf(state.error)) end
 imgui.EndChild()
end

local function moveWar()
 if not war.enabled() then notice('Сначала включи табличку.');return end
 if not war.isPreview() then war.preview() end
 positionBackup={war.posX[0],war.posY[0]};positioning=true;open[0]=false;sampToggleCursor(true)
end
imgui.OnInitialize(function()
 imgui.GetIO().IniFilename=nil
 local io=imgui.GetIO()
 local fonts={getFolderPath(0x14)..'\\tahoma.ttf',getFolderPath(0x14)..'\\arial.ttf'}
 for _,path in ipairs(fonts) do
  if doesFileExist(path) then io.Fonts:AddFontFromFileTTF(path,15,nil,io.Fonts:GetGlyphRangesCyrillic());creditFont=io.Fonts:AddFontFromFileTTF(path,12,nil,io.Fonts:GetGlyphRangesCyrillic());break end
 end
 local s=imgui.GetStyle()
 s.WindowRounding=12;s.ChildRounding=8;s.FrameRounding=6;s.GrabRounding=6
 s.WindowBorderSize=1;s.FrameBorderSize=0;s.WindowPadding=imgui.ImVec2(20,18)
 s.FramePadding=imgui.ImVec2(12,8);s.ItemSpacing=imgui.ImVec2(10,6)
 loadPreviewTextures()
end)
imgui.OnFrame(function()
 local visible=ready and open[0] and not positioning and not isPauseMenuActive()
 if not visible then ui.visible=false end
 return visible
end,function()
 local dt=math.min(imgui.GetIO().DeltaTime or 1/60,.05)
 if not ui.visible then ui.alpha=.15;ui.visible=true end
 local k=math.min(1,dt*20)
 ui.alpha=ui.alpha+(1-ui.alpha)*k
 ui.pageAlpha=ui.pageAlpha+(1-ui.pageAlpha)*k
 local sw,sh=getScreenResolution()
 local width,height=math.min(900,sw-24),math.min(570,sh-24)
 local side=math.min(212,math.floor(width*.25))
 imgui.SetNextWindowSize(imgui.ImVec2(width,height),imgui.Cond.Always)
 imgui.SetNextWindowPos(imgui.ImVec2(sw/2,sh/2),imgui.Cond.FirstUseEver,imgui.ImVec2(.5,.5))
 for _,c in ipairs(palette) do imgui.PushStyleColor(c[1],c[2]) end

 local style=imgui.GetStyle()
 local savedWindowAlpha=style.Alpha
 style.Alpha=ui.alpha
 imgui.Begin('Arizona Legacy',open,imgui.WindowFlags.NoTitleBar+imgui.WindowFlags.NoResize+imgui.WindowFlags.NoCollapse)
 local logo=imgui.GetCursorScreenPos();icon(8,logo.x,logo.y+2,25,.85)
 local headerX=imgui.GetCursorPosX()
 local headerY=imgui.GetCursorPosY()
 imgui.SetCursorPosY(headerY+5);imgui.SetCursorPosX(headerX+38);imgui.Text('ARIZONA LEGACY')
 imgui.SetCursorPosY(headerY);imgui.SetCursorPosX(width-62)
 local closePos=imgui.GetCursorScreenPos()
 if imgui.InvisibleButton('##close',imgui.ImVec2(28,28)) then open[0]=false end
 local closeDraw=imgui.GetWindowDrawList()
 closeDraw:AddRectFilled(closePos,imgui.ImVec2(closePos.x+28,closePos.y+28),packed(imgui.IsItemHovered() and .23 or .145,ui.alpha),6)

 local cx,cy=closePos.x+14,closePos.y+14
 closeDraw:AddLine(imgui.ImVec2(cx-4,cy-4),imgui.ImVec2(cx+4,cy+4),packed(.86,ui.alpha),1.4)
 closeDraw:AddLine(imgui.ImVec2(cx+4,cy-4),imgui.ImVec2(cx-4,cy+4),packed(.86,ui.alpha),1.4)
 imgui.SetCursorPosY(headerY+46);imgui.Separator();gap(6)

 imgui.BeginChild('navigation',imgui.ImVec2(side,-1),false)
 local navSpacing=style.ItemSpacing
 style.ItemSpacing=imgui.ImVec2(navSpacing.x,3)
 for _,i in ipairs({9,2,3,4,5,6,7,8,10,11}) do
  if i==9 or i==2 then
   if i~=9 then gap(4) end
   imgui.TextColored(muted,i==9 and 'ЭКСКЛЮЗИВ' or 'ИНТЕРФЕЙС И ВИЗУАЛ')
  end
  local title=titles[i]
  local target=tabIndex==i and 1 or 0
  ui.nav[i]=ui.nav[i]+(target-ui.nav[i])*k
  local v=.105+.11*ui.nav[i]
  imgui.PushStyleColor(imgui.Col.Button,imgui.ImVec4(v,v,v,1))
  local p=imgui.GetCursorScreenPos()
  if imgui.Button('##nav'..i,imgui.ImVec2(side-12,30)) then page(i) end
  imgui.PopStyleColor()
  icon(i==8 and 9 or i==9 and 8 or i,p.x+11,p.y+6,17,.53+.38*ui.nav[i])
  imgui.GetWindowDrawList():AddText(imgui.ImVec2(p.x+39,p.y+7),packed(.62+.32*ui.nav[i],ui.alpha),title)
 end
 style.ItemSpacing=navSpacing
 sidebarFooter(side)
 imgui.EndChild();imgui.SameLine()
 inventory.light=false
 imgui.BeginChild('content',imgui.ImVec2(0,-1),false)
 local savedPageAlpha=style.Alpha
 style.Alpha=ui.alpha*ui.pageAlpha
 if tabIndex==9 then
  drawInventory()
 elseif tabIndex==2 then
  featureRow('oldesc','Обычное меню вместо CEF')
  featureRow('pause','Картинки GTA SA и звуки')
 elseif tabIndex==3 then
  featureRow('house','Старое меню бизнесов/домов')
 elseif tabIndex==4 then
  featureRow('time','Старый /time')
 elseif tabIndex==5 then
  featureRow('dialogs','Старые диалоги')
 elseif tabIndex==6 then
  warEnabledUI[0]=war.enabled()
  if imgui.Checkbox('Показывать табличку',warEnabledUI) then safe('war.toggle',war.setEnabled,warEnabledUI[0]) end
  gap(4)
  local available=imgui.GetContentRegionAvail().x
  local listWidth=math.max(145,math.floor(available*.43))
  imgui.BeginChild('war_styles',imgui.ImVec2(listWidth,210),false)
  for i,name in ipairs(styleNames) do
   local p=imgui.GetCursorScreenPos()
   local rowWidth=listWidth-8
   local rowHeight=34
   if imgui.InvisibleButton('##style'..i,imgui.ImVec2(rowWidth,rowHeight)) then safe('war.choose',war.choose,i) end
   local selected=war.index()==i
   local hovered=imgui.IsItemHovered()
   local d=imgui.GetWindowDrawList()
   local alpha=style.Alpha
   local a=imgui.ImVec2(p.x+1,p.y+1)
   local b=imgui.ImVec2(p.x+rowWidth-1,p.y+rowHeight-1)
   d:AddRectFilled(a,b,packed(selected and .23 or (hovered and .17 or .11),alpha),6)
   d:AddRect(a,b,packed(selected and .43 or (hovered and .32 or .22),alpha),6,0,1)
   local size=imgui.CalcTextSize(name)
   d:AddText(imgui.ImVec2(p.x+14,p.y+(rowHeight-size.y)/2),packed(selected and .94 or .72,alpha),name)
  end
  imgui.EndChild();imgui.SameLine()
  imgui.BeginChild('war_options',imgui.ImVec2(0,210),false)
  if war.index()==1 then
   if imgui.Checkbox('Доп. таблица',war.extra) then safe('war.extra',war.saveExtra) end
  end
  if imgui.Checkbox('Основной фон',war.boxes) then safe('war.boxes',war.saveExtra) end
  gap(2)
  if imgui.Button(war.isPreview() and 'Остановить тест' or 'Тестовый показ',imgui.ImVec2(-1,34)) then safe('war.preview',war.preview) end
  if imgui.Button('Изменить позицию',imgui.ImVec2(-1,34)) then safe('war.position',moveWar) end
  if imgui.Button('Сбросить позицию',imgui.ImVec2(-1,34)) then safe('war.reset',war.reset) end
  imgui.EndChild()
 elseif tabIndex==7 then
  featureRow('tab','Старый TAB')
  if not nativeTab.available() then sectionHint(nativeTab.reason()) end
 elseif tabIndex==11 then
  local half=math.floor((imgui.GetContentRegionAvail().x-8)/2)
  for i,label in ipairs({'Микрофон','Билборды'})do
   if i>1 then imgui.SameLine(0,8)end
   if miscTab==i then imgui.PushStyleColor(imgui.Col.Button,imgui.ImVec4(.23,.23,.23,1))end
   local clicked=imgui.Button(label..'##misc_page_'..i,imgui.ImVec2(half,32))
   if miscTab==i then imgui.PopStyleColor()end
   if clicked then miscTab=i end
  end
  gap(8)
  if miscTab==1 then
   featureRow('hide_mic','Скрыть иконку микрофона')
  else
   featureRow('billboards','Оригинальные билборды GTA SA')
   sectionHint('Возвращает оригинальные билборды из GTA SA.')
   gap(6)
   imgui.PushStyleColor(imgui.Col.Text,imgui.ImVec4(.95,.84,.30,1))
   imgui.TextWrapped('Перезайди на сервер после включения/отключения для смены содержимого билборда.')
   imgui.PopStyleColor()
   if billboards.error~='' then
    gap(6);sectionHint('Не удалось применить настройку. Подробности: ArizonaLegacy_billboards_fix.log и moonloader.log.')
   end
  end
 elseif tabIndex==10 then
  featureRow('nametags','Старые неймтеги')
  sectionHint(nametags.reason())
 elseif tabIndex==8 then
  if graphics.available() or graphics.active() then
   local width=imgui.GetContentRegionAvail().x
   local half=math.floor((width-12)/2)
   imgui.BeginChild('graphics_left',imgui.ImVec2(half,92),false)
   featureRow('graphics','Убрать постэффекты')
   featureRow('graphics_skybox','Убрать скайбокс')
   imgui.EndChild();imgui.SameLine(0,12)
   imgui.BeginChild('graphics_right',imgui.ImVec2(0,92),false)
   featureRow('graphics_water','Убрать кастомную воду')
   featureRow('graphics_shadows','Убрать кастомные тени')
   imgui.EndChild()
  else
   sectionHint(graphics.reason())
  end
 end
 if tabIndex==5 and not dialogAvailable then
  sectionHint('Старые диалоги недоступны: клиент не предоставляет нужный API.')
 elseif tabIndex==4 and not timeAvailable then
  sectionHint('Для старого /time установи библиотеку arizona-events и перезапусти игру.')
 elseif tabIndex~=9 and (tabIndex~=11 or miscTab==1) then
  sectionHint(sectionHints[tabIndex])
 end
 if tabIndex==11 then
  gap(10)
  if miscTab==2 then
   local half=math.floor((imgui.GetContentRegionAvail().x-12)/2)
   local cardHeight=math.max((half-20)*284/1006,(half-20)*243/994)+20
   imgui.BeginChild('billboards_before_card',imgui.ImVec2(half,cardHeight+28),false)
   imgui.Text('До');drawPreviewCard('billboards_before',cardHeight,true,half,1006/284)
   imgui.EndChild();imgui.SameLine(0,12)
   imgui.BeginChild('billboards_after_card',imgui.ImVec2(0,cardHeight+28),false)
   imgui.Text('После');drawPreviewCard('billboards_after',cardHeight,true,half,1006/284)
   imgui.EndChild()
  else
  local half=math.floor((imgui.GetContentRegionAvail().x-12)/2)
  local cardHeight=math.min(200,math.max(120,(half-20)*246/440+20))
  imgui.BeginChild('mic_before_card',imgui.ImVec2(half,cardHeight+28),false)
  imgui.Text('До');drawPreviewCard('mic_before',cardHeight,true,half)
  imgui.EndChild();imgui.SameLine(0,12)
  imgui.BeginChild('mic_after_card',imgui.ImVec2(0,cardHeight+28),false)
  imgui.Text('После');drawPreviewCard('mic_after',cardHeight,true,half)
  imgui.EndChild()
  end
 end
 if tabIndex==10 then
  gap(6)
  local half=math.floor((imgui.GetContentRegionAvail().x-12)/2)
  local cardHeight=170
  imgui.BeginChild('nametags_before_card',imgui.ImVec2(half,cardHeight+28),false)
  imgui.Text('До');drawPreviewCard('nametags_before',cardHeight,true,half)
  imgui.EndChild();imgui.SameLine(0,12)
  imgui.BeginChild('nametags_after_card',imgui.ImVec2(0,cardHeight+28),false)
  imgui.Text('После');drawPreviewCard('nametags_after',cardHeight,true,half)
  imgui.EndChild()
 end
 if tabIndex==8 then
  gap(6)
  local half=math.floor((imgui.GetContentRegionAvail().x-12)/2)
  local cardHeight=math.min(190,math.max(80,(half-20)*540/960+20))
  imgui.BeginChild('graphics_before_card',imgui.ImVec2(half,cardHeight+28),false)
  imgui.Text('До');drawPreviewCard('graphics_before',cardHeight,true,half)
  imgui.EndChild();imgui.SameLine(0,12)
  imgui.BeginChild('graphics_after_card',imgui.ImVec2(0,cardHeight+28),false)
  imgui.Text('После');drawPreviewCard('graphics_after',cardHeight,true,half)
  imgui.EndChild()
 end
 local previewKey=previewForTab()
 if previewKey then gap(6);drawPreviewCard(previewKey,300,true) end
 if tabIndex~=9 then drawAuthor(tabIndex) end
 drawPreviewPopup()
 style.Alpha=savedPageAlpha
 imgui.EndChild()
 imgui.End()
 style.Alpha=savedWindowAlpha
 imgui.PopStyleColor(#palette)
end)
local oldTimeHandler,acef
local function initTime()
 local ok,lib=pcall(require,'arizona-events')
 if not ok then return end
 acef=lib;timeAvailable=true;oldTimeHandler=acef.onArizonaDisplay
 acef.onArizonaDisplay=function(packet)
  if ready and cfg.features.time and type(packet)=='table' and type(packet.text)=='string' then
   local played=tonumber(packet.text:match('"playedHour"%s*:%s*(%d+)'))
   if played then
    local stamp=os.time()+3*3600
    local t=os.date('!*t',stamp)
    printStyledString(('~y~%02d %s~n~~w~%02d:%02d~n~ ~g~ Played ~w~%d min.'):format(t.day,os.date('!%B',stamp),t.hour,t.min,math.floor(played/60)),1500,2)
    local bs=raknetNewBitStream()
    raknetBitStreamWriteInt8(bs,220);raknetBitStreamWriteInt8(bs,0);raknetBitStreamWriteInt8(bs,27);raknetBitStreamWriteInt8(bs,64)
    raknetSendBitStream(bs);raknetDeleteBitStream(bs);return false
   end
  end
  if oldTimeHandler then return oldTimeHandler(packet) end
 end
end
local terminating=false
function onScriptTerminate(script,quit)
 if script~=thisScript() or terminating then return end
 terminating=true
 if billboards.module then pcall(billboards.module.shutdown) end
 pcall(inventory.shutdown,script,quit)
 pcall(nativeTab.close)
 if ready and cfg.features.hide_mic then pcall(applyMicIcon,false) end
 pcall(nametags.shutdown)
 pcall(graphics.shutdown)
 pcall(releasePreviewTextures)
 if positioning then pcall(sampToggleCursor,false) end
 pcall(pause.shutdown);pcall(house.shutdown);pcall(war.shutdown);pcall(restoreWarServerDraws)
 if dialogAvailable and cfg.features.dialogs then pcall(dialogs.toggle,dialogs.original) end
 if acef then acef.onArizonaDisplay=oldTimeHandler end
 if ready and (cfg.features.oldesc or cfg.features.tab) then
  cfg.features.oldesc=false;cfg.features.tab=false;pcall(applyCef)
 end
end
function main()
 if not isSampLoaded() or not isSampfuncsLoaded() then print('[Arizona Legacy] SA-MP / SAMPFUNCS required');return end

 safe('billboards.start',billboards.tick)
 while not isSampAvailable() do wait(100) end
 dialogAvailable,dialogReason=initDialogs();initTime()
 safe('inventory.init',inventory.init)
 ready=true
 safe('nametags.probe',nametags.probe)
 if cfg.features.nametags then setFeature('nametags',true) end
 safe('graphics.probe',graphics.probe)
 for _,key in ipairs({'graphics','graphics_skybox','graphics_water','graphics_shadows'}) do
  if cfg.features[key] then
   local kind=key=='graphics' and 'postfx' or key:sub(10)
   local ok,why=graphics.enable(kind)
   if not ok then notice(why) end
   featureUI[key][0]=graphics.active(kind)
  end
 end
 safe('tab.probe',nativeTab.probe)
 if cfg.features.tab and not nativeTab.available() then
  cfg.features.tab=false;featureUI.tab[0]=false;saveConfig()
 end
 safe('house.init',house.init);safe('war.init',war.init)
 house.setEnabled(cfg.features.house)
 if cfg.features.pause then setFeature('pause',true) end
 if cfg.features.dialogs then setFeature('dialogs',true) end
 if cfg.features.time and not timeAvailable then cfg.features.time=false;featureUI.time[0]=false;saveConfig() end
 local function toggle() nativeTab.close();if positioning then finishPosition(false) else open[0]=not open[0] end end
 sampRegisterChatCommand('lg',toggle)
 if inventory.settings then
  lua_thread.create(function()
   while not terminating do
    wait(20)
    safe('inventory.tick',inventory.tick)
   end
  end)
 end
 wait(1500)
 if cfg.features.hide_mic then safe('mic.start',applyMicIcon,true) end
 if cfg.features.oldesc or cfg.features.tab then safe('CEF',applyCef) end
 status=''
 local lastSlow=0;local lastCef=os.clock();local lastSkyboxCheck=0;local lastMic=os.clock();local lastBillboards=-1
 while true do
  wait((positioning or cfg.features.pause) and 0 or 50)
  if cfg.features.pause then safe('pause.tick',pause.tick) end
  if positioning then
   local x,y=getCursorPos();local w,h=getScreenResolution()
   safe('war.move',war.move,math.max(0,math.min(620,x/w*640)),math.max(0,math.min(425,y/h*448)))
  end
  local now=os.clock()
  if billboards.pending~=nil or now-lastBillboards>=.2 then
   lastBillboards=now;safe('billboards.tick',billboards.tick)
  end
  if cfg.features.hide_mic and now-lastMic>=10 then
   lastMic=now;safe('mic.refresh',applyMicIcon,true)
  end
  if now-lastSkyboxCheck>=.25 then
   lastSkyboxCheck=now
   if cfg.features.graphics_skybox and graphics.active('skybox') then

    local ok,why=graphics.enable('skybox')
    if not ok then status=tostring(why) end
   end
  end
  if now-lastSlow>=.1 then
   lastSlow=now
   if cfg.features.house then safe('house.tick',house.tick) end
   if cfg.war.active_table then safe('war.tick',war.tick) end
   if dialogAvailable and cfg.features.dialogs then
    local ok,state=pcall(dialogs.query)
    if ok and state~=0 then safe('dialogs.tick',dialogs.toggle,0) end
   end
  end
  if cefPending or (now-lastCef>10 and (cfg.features.oldesc or cfg.features.tab)) then
   cefPending=false;lastCef=now;safe('CEF',applyCef)
  end
 end
end

function onD3DPresent()
 if inventory.settings then safe('inventory.present',inventory.engine.present) end
end
function onD3DDeviceLost()
 if inventory.settings then safe('inventory.lost',inventory.engine.lost) end
end
function onD3DDeviceReset()
 if inventory.settings then safe('inventory.reset',inventory.engine.resetDevice) end
end

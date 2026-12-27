-- Правка для Fam Helper: если папки ArzMarket нет, названия предметов берутся из lib/pride_fam/mods/item_names.lua
-- InvSell: клик в скупке, поиск по предложениям лавки. /invsell
script_name('InvSell')
script_version('1.8')
script_author('andergr0ynd')
script_description('Продажа из инвентаря и поиск товаров в лавке')

local encoding = require 'encoding'
encoding.default = 'CP1251'
local u8 = encoding.UTF8
local hasJson, json = pcall(require, 'dkjson')
local decode = hasJson and json.decode or decodeJson
local PLAYER, SELL, BUY = 1, 13, 28
local clicked,mode=nil,0
local enabled, visible = true, false
local slots = {[PLAYER]={}, [SELL]={}, [BUY]={}}
local dirty, sending, needNames = false, false, false
local lastError = -60
local function warn(where)
    if os.clock()-lastError >= 10 then
        print('[InvSell] '..where)
        lastError=os.clock()
    end
end
local function reset(all)
    slots[BUY],slots[SELL]={},{}
    clicked,mode=nil,0
    if all then slots[PLAYER]={} end
    visible,dirty=false,true
end

local function number(v)
    local n=tonumber(v)
    if n and n>=0 and n<=2147483647 and n==math.floor(n) then return n end
end

local traced={}
local function trace(s)
    local now=os.clock()
    if not traced[s] or now-traced[s]>10 then
        print('[InvSell] '..s)
        traced[s]=now
    end
end
local function apply(block, batch)
    if type(block)~='table' or type(block.data)~='table' then return end
    local body,action=block.data,tonumber(block.action)
    local kind=tonumber(body.type)
    if not slots[kind] then return end
    if kind~=PLAYER then dirty=true end
    local items=body.items
    if action==1 and body.slot~=nil then
        local slot=number(body.slot)
        if slot then slots[kind][slot]=nil end
        return
    end
    if type(items)~='table' then return end
    -- В одном событии бывает несколько блоков. Последующие части дополняют слоты.
    -- Лавка передаёт оба списка ещё до setLavkaVisible. Порядок не указывает вкладку.
    if kind~=PLAYER and action==0 and not batch[kind] then
        local zero=false
        for _,item in pairs(items) do
            if type(item)=='table' and tonumber(item.slot)==0 then zero=true;break end
        end
        if zero or not next(items) then slots[kind]={} end
    end
    batch[kind]=true
    for _,item in pairs(items) do
        if type(item)=='table' then
            local index,id=number(item.slot),number(item.item)
            if index then
                if id and id>0 and tonumber(item.amount)~=0 then
                    slots[kind][index]={id=id,price=number(item.price or item.cost)}
                else
                    slots[kind][index]=nil
                end
            end
        end
    end
end

local function event(name,payload)
    if name:match('setLavkaVisible$') then
        local value=payload:match('^%s*%[%s*(%w+)') or payload:match('^%s*(%w+)')
        if value=='false' or value=='0' then reset(false)
        elseif value=='true' or value=='1' then visible,dirty=true,true end
    elseif name:match('playerInventory$') then
        local ok,data=pcall(decode,payload)
        if not ok or type(data)~='table' then
            warn('Inventory JSON not decoded')
            return
        end
        local batch={}
        if data.data then apply(data,batch)
        else for _,block in ipairs(data) do apply(block,batch) end end
    end
end

local function receive(text)
    if not text:find('playerInventory',1,true) and not text:find('setLavkaVisible',1,true) then return end
    local name,payload=text:match('^([%w_.]+)|(.*)$')
    if name then event(name,payload);return end
    for ev,q,body in text:gmatch([[executeEvent%s*%(%s*['"]([^'"]+)['"]%s*,%s*(['"`])(.-)%2%s*%)]]) do
        if q=='"' then
            local ok,str=pcall(decode,'"'..body..'"')
            if ok and type(str)=='string' then body=str end
        end
        event(ev,body)
    end
end

-- Выбираем самое выгодное предложение, только когда известны все цены.
local function target(slot)
    if not enabled or not visible then return end
    local own=slots[PLAYER][slot]
    if not own then return end
    local first,best,price,unknown
    for pos,row in pairs(slots[BUY]) do
        if row.id==own.id then
            if not first or pos<first then first=pos end
            if not row.price then unknown=true
            elseif not price or row.price>price or (row.price==price and pos<best) then
                best,price=pos,row.price
            end
        end
    end
    return unknown and first or best
end

local function readPacket(bs,outgoing)
    local offset=raknetBitStreamGetReadOffset(bs)
    local ok,text,sid=pcall(function()
        raknetBitStreamSetReadOffset(bs,8)
        local kind=raknetBitStreamReadInt8(bs)
        if outgoing and kind~=18 then return end
        if not outgoing and kind~=17 and kind~=18 then return end
        local id=kind==17 and raknetBitStreamReadInt32(bs) or 0
        local n=raknetBitStreamReadInt16(bs)
        if n<0 then n=n+65536 end
        if n==0 then return end
        if kind==17 and raknetBitStreamReadInt8(bs)~=0 then
            return raknetBitStreamDecodeString(bs,n+1),id
        end
        if n*8>raknetBitStreamGetNumberOfUnreadBits(bs) then return end
        local value=raknetBitStreamReadString(bs,n)
        if kind==18 and raknetBitStreamGetNumberOfUnreadBits(bs)>=32 then id=raknetBitStreamReadInt32(bs) end
        return value,id
    end)
    raknetBitStreamSetReadOffset(bs,offset)
    if ok and type(text)=='string' then return text,sid end
    if not ok then warn('packet read error') end
end

local function writePacket(text,sid)
    local bs=raknetNewBitStream()
    local ok,result=pcall(function()
        raknetBitStreamWriteInt8(bs,220)
        raknetBitStreamWriteInt8(bs,18)
        raknetBitStreamWriteInt16(bs,#text)
        raknetBitStreamWriteString(bs,text)
        raknetBitStreamWriteInt32(bs,sid)
        return raknetSendBitStream(bs)
    end)
    pcall(raknetDeleteBitStream,bs)
    return ok and result~=false
end

local function outgoing(text,sid)
    local raw=text:match('^clickOnBlock|(%b{})%s*$')
    if not raw then return end
    local ok,click=pcall(decode,raw)
    if not ok or type(click)~='table' then return end
    local typ=tonumber(click.type)
    if typ==SELL or typ==BUY then clicked,dirty=typ,true;return end
    if typ~=PLAYER or mode==SELL then return end
    local slot=target(number(click.slot))
    if not slot then return end
    local message=('clickOnBlock|{"slot": %d, "type": 28}'):format(slot)
    sending=true
    local sent,result=pcall(writePacket,message,sid or 0)
    sending=false
    if sent and result then return false end
    warn('Shop click failed, forwarding original click')
end

-- Один обработчик на направление. Пакеты arizona-events повторно не обрабатываем.
addEventHandler('onReceivePacket',function(id,bs)
    if id~=220 then return end
    local text=readPacket(bs,false)
    if text and not pcall(receive,text) then warn('Inventory event failed') end
end)
addEventHandler('onSendPacket',function(id,bs)
    if id~=220 or sending then return end
    local text,sid=readPacket(bs,true)
    if text and text:sub(1,11)=='invsell-ui|' then
        local signal=text:sub(12)
        if signal=='ready' then needNames,dirty=true,true
        elseif signal=='mode 0' or signal=='mode 13' or signal=='mode 28' then
            mode=tonumber(signal:sub(6))
            trace(signal)
        elseif signal=='mounted' or signal=='init failed' then trace(signal) end
        return false
    end
    if text and enabled and visible then return outgoing(text,sid) end
end)


local catalog
local function loadNames()
    local dir=getWorkingDirectory()..'\\ArzMarket\\'
    local versions={37,36,35,34,33,0}
    local ok,lfs=pcall(require,'lfs')
    if ok then
        pcall(function()
            for file in lfs.dir(dir) do
                local n=tonumber(file:match('^items_data(%d+)%.json$'))
                if n and n>37 then versions[#versions+1]=n end
            end
        end)
        table.sort(versions,function(a,b)return a>b end)
    end
    for _,version in ipairs(versions) do
        local f=io.open(dir..'items_data'..version..'.json','rb')
        if f then
            local raw=f:read(3000001)
            f:close()
            if raw and #raw<=3000000 then
                local valid,names=pcall(decode,raw)
                if valid and type(names)=='table' and next(names) then return names end
            end
        end
    end
    local okNames,names=pcall(dofile,getWorkingDirectory()..'\\lib\\pride_fam\\mods\\item_names.lua')
    if okNames and type(names)=='table' then return names end
    return {}
end

local function display(code)
    local text='(()=>{'..code..'})()'
    assert(#text<32000)
    local bs=raknetNewBitStream()
    local ok,result=pcall(function()
        raknetBitStreamWriteInt8(bs,17)
        raknetBitStreamWriteInt32(bs,0)
        raknetBitStreamWriteInt16(bs,#text)
        raknetBitStreamWriteInt8(bs,0)
        raknetBitStreamWriteString(bs,text)
        return raknetEmulPacketReceiveBitStream(220,bs)
    end)
    pcall(raknetDeleteBitStream,bs)
    if not ok or result==false then warn('CEF UI unavailable') end
end

local panel=[==[
try {
const KEY='__invSell18';
if(window[KEY]){window[KEY].sync();window.cef.SendMessage('invsell-ui|ready',0);return}
const names=Object.create(null);
const send=s=>{if(window.cef)window.cef.SendMessage('invsell-ui|'+s,0)};
const fold=s=>String(s).toLowerCase().replace(/\u0451/g,'\u0435').trim();
let shop,grid,watch,bar,input,counter,frame,oldScroll=0,mode=0,offers={},orders={},clicked=0;
const cells=g=>g.querySelectorAll('.inventory-grid__grid > .inventory-item-hoc');
function itemId(cell){
  const img=cell.querySelector('.inventory-item__image');
  if(!img)return '';
  const src=img.getAttribute('src')||img.getAttribute('data-src')||'';
  const m=src.match(/\/(\d+)\.(?:webp|png|jpe?g)(?:[?#]|$)/i);
  return m?m[1]:'';
}
function current(g){
  if(!g||!g.offsetHeight)return 0;
  const tabs=[...shop.querySelectorAll('.shop__buttons .shop__button')].filter(e=>e.getClientRects().length);
  for(const t of tabs){
    if(tabs.length>1&&!t.querySelector('.inventory-button--green,[aria-selected=true]')&&!t.matches('[aria-selected=true],.active'))continue;
    const label=fold(t.textContent);
    if(label==='\u043f\u0440\u043e\u0434\u0430\u0442\u044c'||label==='\u0441\u043a\u0443\u043f\u043a\u0430')return 28;
    if(label==='\u043a\u0443\u043f\u0438\u0442\u044c'||label==='\u043f\u0440\u043e\u0434\u0430\u0436\u0430')return 13;
  }
  if(tabs.length>1)return 0;
  let sell=0,buy=0;
  cells(g).forEach((el,i)=>{
    const id=itemId(el);if(!id)return;
    if(String(offers[i])===id)sell++;
    if(String(orders[i])===id)buy++;
  });
  if(buy!==sell)return buy>sell?28:13;
  if(clicked)return clicked;
  if(Object.keys(orders).length&&!Object.keys(offers).length)return 28;
  if(Object.keys(offers).length&&!Object.keys(orders).length)return 13;
  return 0;
}
function filter(){
  if(!bar)return;
  const q=fold(input.value),parts=q.split(/\s+/);
  let total=0,hits=0;
  cells(grid).forEach((el,i)=>{
    const id=itemId(el)||String(offers[i]||'');
    const key=fold((names[id]||'')+' '+id);
    const match=id&&parts.every(t=>key.includes(t));
    if(id)total++;
    if(match)hits++;
    el.toggleAttribute('data-invsell-hide',!!q&&!match);
  });
  counter.textContent=q?hits+' / '+total:'';
}
function remove(){
  if(!bar)return;
  grid.querySelectorAll('[data-invsell-hide]').forEach(e=>e.removeAttribute('data-invsell-hide'));
  if(input.value)grid.scrollTop=oldScroll;
  bar.remove();bar=input=counter=null;
}
function mount(){
  const ref=shop.querySelector('.shop__button .inventory-button');
  const label=shop.querySelector('.inventory-button__text')||grid;
  const font=getComputedStyle(label);
  const height=Math.round(ref&&ref.offsetHeight||grid.clientWidth*.094);
  const gap=Math.max(3,Math.round(height*.12));
  const size=Math.max(12,Math.min(height*.42,parseFloat(font.fontSize)||16));
  const row=height+gap*2;
  const available=grid.offsetHeight-row;
  if(available<80)return;
  const x=grid.querySelector('.inventory-item-hoc');
  const inset=x?Math.max(0,Math.round(x.getBoundingClientRect().left-grid.getBoundingClientRect().left)):gap;
  const width=(grid.querySelector('.shop__grid-wrapper')||grid).clientWidth-2*inset;
  bar=document.createElement('div');bar.id='invsell-filter';
  bar.style.cssText='display:flex;align-items:center;box-sizing:border-box;pointer-events:auto;';
  Object.assign(bar.style,{height:height+'px',margin:gap+'px 0 '+gap+'px '+inset+'px',width:width+'px',
    padding:'0 '+Math.round(height*.30)+'px',gap:Math.round(height*.22)+'px',
    background:'#333',borderRadius:ref?getComputedStyle(ref).borderRadius:'5px',
    fontFamily:font.fontFamily.includes('Times')?'Arial,sans-serif':font.fontFamily,fontWeight:font.fontWeight,fontSize:size+'px',color:'rgba(255,255,255,.92)'});
  const style=document.createElement('style');
  style.textContent='#invsell-filter + .shop__grid{box-sizing:border-box!important;height:'+available+'px!important;min-height:0!important}'+
    '#invsell-filter + .shop__grid [data-invsell-hide]{display:none!important}'+
    '#invsell-filter input::placeholder{color:rgba(255,255,255,.64)}#invsell-filter:focus-within{box-shadow:inset 0 0 0 1px #ffffff60}';
  const icon=document.createElementNS('http://www.w3.org/2000/svg','svg');
  icon.setAttribute('viewBox','0 0 24 24');icon.style.cssText='width:1.15em;height:1.15em;opacity:.72;';
  icon.innerHTML='<path fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" d="M17 10a7 7 0 1 1-14 0 7 7 0 1 1 14 0Zm-2 5 6 6"/>';
  input=document.createElement('input');input.type='text';input.autocomplete='off';input.maxLength=80;
  input.placeholder='\u041f\u043e\u0438\u0441\u043a \u043f\u043e \u043d\u0430\u0437\u0432\u0430\u043d\u0438\u044e \u0438\u043b\u0438 ID';input.spellcheck=false;
  input.style.cssText='all:unset;box-sizing:border-box;flex:1;min-width:0;height:100%;font:inherit;color:white;text-align:left;cursor:text;user-select:text;-webkit-user-select:text;';
  counter=document.createElement('span');counter.style.cssText='font-size:.84em;opacity:.75;white-space:nowrap';
  const reset=document.createElement('button');reset.type='button';reset.title='\u041e\u0447\u0438\u0441\u0442\u0438\u0442\u044c';reset.textContent='\u00d7';
  reset.style.cssText='all:unset;display:none;cursor:pointer;color:#fff;font-size:1.35em;';
  input.oninput=()=>{
    if(input.value&&reset.style.display==='none')oldScroll=grid.scrollTop;
    reset.style.display=input.value?'block':'none';
    filter();grid.scrollTop=input.value?0:oldScroll;
  };
  reset.onclick=()=>{input.value='';input.oninput();input.focus()};
  bar.onclick=e=>{if(e.target!==input)input.focus()};
  bar.onkeydown=e=>{
    if(e.key==='Escape'){e.preventDefault();reset.click();input.blur()}
    e.stopPropagation();
  };
  for(const evt of ['keyup','keypress','mousedown','mouseup','click','dblclick','wheel'])bar.addEventListener(evt,e=>e.stopPropagation());
  bar.append(style,icon,input,counter,reset);
  grid.parentElement.insertBefore(bar,grid);
  send('mounted');
}
function sync(){
  const next=document.querySelector('.inventory__shop-wrapper .shop');
  if(next!==shop){
    if(watch)watch.disconnect();remove();shop=next;
    if(shop){
      watch=new MutationObserver(changes=>{
        if(changes.some(c=>!bar||!bar.contains(c.target)))schedule();
      });
      watch.observe(shop,{attributes:true,attributeFilter:['class','src','aria-selected'],childList:true,subtree:true});
    }
  }
  const g=shop&&shop.querySelector('.shop__grid--lavka,.shop__grid');
  if(grid!==g||(bar&&!bar.isConnected)){remove();grid=g}
  const value=current(grid);
  if(value!==mode){mode=value;send('mode '+mode)}
  if(mode!==13){remove();return}
  if(!bar)mount();
  if(input&&input.value)filter();
}
function schedule(){if(!frame)frame=requestAnimationFrame(()=>{frame=0;sync()})}
function resize(){remove();schedule()}
const timer=setInterval(()=>{if(shop!==document.querySelector('.inventory__shop-wrapper .shop'))sync()},300);
window.addEventListener('resize',resize);
window[KEY]={sync,lists(a,b,c){offers=a;orders=b;clicked=c;schedule()},add(data){Object.assign(names,data);if(input&&input.value)schedule()},destroy(){
  clearInterval(timer);window.removeEventListener('resize',resize);if(frame)cancelAnimationFrame(frame);
  if(watch)watch.disconnect();remove();delete window[KEY]
}};
sync();send('ready');
}catch(e){window.cef.SendMessage('invsell-ui|init failed',0)}
]==]

-- CEF принимает код через однобайтовый канал. Передаём строки JSON в ASCII.
local function quoteName(name)
    local encode=hasJson and json.encode or encodeJson
    return (encode(name):gsub('[\194-\244][\128-\191]+',function(s)
        local cp=s:byte(1)%(2^(7-#s))
        for i=2,#s do cp=cp*64+s:byte(i)-128 end
        if cp<65536 then return ('\\u%04x'):format(cp) end
        cp=cp-65536
        return ('\\u%04x\\u%04x'):format(55296+math.floor(cp/1024),56320+cp%1024)
    end))
end

local function slotMap(kind)
    local entries={}
    for index,row in pairs(slots[kind]) do
        entries[#entries+1]=('"%d":%d'):format(index,row.id)
    end
    return '{'..table.concat(entries,',')..'}'
end
local packets
local function dictionary()
    if packets then return packets end
    catalog=catalog or loadNames()
    local out,part,size={},{},0
    local function flush()
        if size==0 then return end
        out[#out+1]='if(window.__invSell18)window.__invSell18.add({'..table.concat(part,',')..'});'
        size,part=0,{}
    end
    for id,name in pairs(catalog) do
        if tostring(id):match('^%d+$') and type(name)=='string' and #name<512 then
            local row='"'..id..'":'..quoteName(name)
            if size+#row>23500 then flush() end
            part[#part+1]=row;size=size+#row+1
        end
    end
    flush()
    packets=out
    return packets
end
local cleanup='if(window.__invSell18)window.__invSell18.destroy();'
function onScriptTerminate(script)
    if script==thisScript() then pcall(display,cleanup) end
end
function main()
    while not isSampAvailable() do wait(100) end
    local init=true
    sampRegisterChatCommand('invsell',function()
        enabled=not enabled
        if enabled then init=true else pcall(display,cleanup) end
        sampAddChatMessage(u8:decode('[InvSell] '..(enabled and 'Включён' or 'Выключен')),0xFF66CCFF)
    end)
    local connected,nextPart=false,nil
    while true do
        local online=sampGetGamestate()==3
        if connected and not online then reset(true);nextPart=nil end
        if online and not connected then init=true end
        connected=online
        if enabled and online then
            if init then
                init=false
                pcall(display,panel)
            end
            if needNames then
                needNames=false
                local ok=pcall(dictionary)
                if ok then nextPart=1;trace('CEF search ready, catalog parts '..#packets) else warn('Catalog unavailable') end
            end
            if nextPart then
                local chunk=packets[nextPart]
                if chunk then pcall(display,chunk);nextPart=nextPart+1 else nextPart=nil end
            end
            if dirty then
                dirty=false
                local data=slotMap(SELL)..','..slotMap(BUY)..','..tostring(clicked or 0)
                pcall(display,'if(window.__invSell18)window.__invSell18.lists('..data..');else{'..panel..'}')
            end
        end
        wait(nextPart and 10 or 120)
    end
end


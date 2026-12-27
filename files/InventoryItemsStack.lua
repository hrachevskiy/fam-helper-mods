script_name('Inventory AutoStack')
script_version('1.0-pf1')
-- Правки для Fam Helper: кнопка появляется без перезагрузки скриптов и убирается при выключении,
-- служебные сообщения не уходят на сервер, итог пишется в чат по-русски.

local JS = ([==[(() => {
    const KEY = "__inventoryAutoStack";
    const VERSION = "pf1";
    const EVENT = "event.inventory.playerInventory";
    const GRID =
        ".inventory-main__grid > .inventory-grid > .inventory-grid__grid";
    const RESPONSE_TIMEOUT = 300;
    const MOVE_DELAY = 150;
    const ITEMS_URL =
        "https://server-api.arizona.games/client/json/table/get?project=arizona&server=0&key=inventory_items";
    const CUSTOM_STACK_LIMITS = new Map([
        [594, 15000],
        [595, 15000],
        [596, 6000],
        [597, 6000],
        [598, 6000],
        [599, 6000],
        [600, 6000],
        [674, 6000],
        [3561, 6000],
        [566, 1000000],
        [4032, 500],
    ]);
    const previous = window[KEY];
    if (previous?.version === VERSION) return;
    let stackLimits = previous?.apiStackLimits || null;
    previous?.dispose();
    document.getElementById("stack-items")?.remove();

    const slots = new Map();
    let running = false;
    let disposed = false;
    let pending = null;
    let button = null;
    let activeGrid = null;
    let hasSnapshot = false;
    let nextRunAt = 0;
    let loadingController = null;
    const hooks = [];
    const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

    async function loadStackLimits() {
        if (stackLimits) return;
        const controller = new AbortController();
        loadingController = controller;
        const timer = setTimeout(() => controller.abort(), 8000);
        try {
            const response = await window.fetch(ITEMS_URL, {
                signal: controller.signal,
                credentials: "omit",
            });
            if (!response.ok)
                throw new Error(`Inventory table: HTTP ${response.status}`);
            const rows = await response.json();
            if (!Array.isArray(rows))
                throw new Error("Invalid inventory table");
            const limits = new Map();
            rows.forEach((row, index) => {
                if (!row || row.stack == null) return;
                const id = Number(row.id ?? index);
                const max = Number(row.stack);
                if (
                    Number.isInteger(id) &&
                    id > 0 &&
                    Number.isSafeInteger(max) &&
                    max >= 0
                ) {
                    limits.set(id, max);
                }
            });
            if (!limits.size) throw new Error("Empty inventory stack limits");
            stackLimits = limits;
        } finally {
            clearTimeout(timer);
            if (loadingController === controller) loadingController = null;
        }
    }

    function canStack(item) {
        if (!item || item.available === 0 || item.blackout) return false;
        const amount = Number(item.amount);
        const id = Number(item.item);
        const max = CUSTOM_STACK_LIMITS.get(id) ?? stackLimits?.get(id);
        return (
            max > 1 &&
            Number.isSafeInteger(amount) &&
            amount > 0 &&
            amount < max
        );
    }

    function setStatus(text) {
        if (!button || disposed) return;
        button.title = `${running ? "\u041e\u0441\u0442\u0430\u043d\u043e\u0432\u0438\u0442\u044c \u0430\u0432\u0442\u043e\u0441\u0442\u0430\u043a" : "\u0421\u043b\u043e\u0436\u0438\u0442\u044c \u043e\u0434\u0438\u043d\u0430\u043a\u043e\u0432\u044b\u0435 \u043f\u0440\u0435\u0434\u043c\u0435\u0442\u044b"} \u00b7 ${text}`;
        button.setAttribute("aria-label", button.title);
        button.setAttribute("aria-pressed", String(running));
    }

    function stop() {
        running = false;
        loadingController?.abort();
        if (pending) pending.finish("stopped");
    }

    function receive(name, payload) {
        if (name !== EVENT && name !== "event.setActiveView") return;
        const parsed =
            typeof payload === "string" ? JSON.parse(payload) : payload;
        const packets = Array.isArray(parsed) ? parsed : [parsed];
        if (name !== EVENT) {
            if (name === "event.setActiveView" && packets[0] !== "Inventory") {
                stop();
                slots.clear();
                hasSnapshot = false;
            }
            return;
        }
        for (const packet of packets) {
            const data = packet?.data;
            if (
                !data ||
                Number(data.type) !== 1 ||
                ![0, 2].includes(Number(packet.action)) ||
                !Array.isArray(data.items)
            )
                continue;
            if (Number(packet.action) === 0) hasSnapshot = true;
            for (const item of data.items) {
                const slot = Number(item.slot);
                if (!Number.isInteger(slot) || slot < 0) continue;
                slots.set(slot, { ...item, slot });
                if (
                    pending &&
                    Number(packet.action) === 2 &&
                    (slot === pending.from.slot || slot === pending.to.slot)
                ) {
                    pending.seen.add(slot);
                }
            }
            if (pending) pending.check();
        }
    }

    function installHooks() {
        for (const name of ["executeEvent"]) {
            const original = window[name];
            if (
                typeof original !== "function" ||
                hooks.some((h) => h.wrapped === original)
            )
                continue;
            const wrapped = function (event, payload) {
                const result = original.apply(this, arguments);
                if (!disposed) {
                    try {
                        receive(event, payload);
                    } catch (error) {
                        console.warn("[AutoStack] Invalid event", error);
                    }
                }
                return result;
            };
            hooks.push({ name, original, wrapped });
            window[name] = wrapped;
        }
    }

    function seedFromDOM(grid) {
        grid.querySelectorAll(".inventory-item-hoc").forEach((el, slot) => {
            if (slots.has(slot)) return;
            const alt =
                el
                    .querySelector(".inventory-item__image")
                    ?.getAttribute("alt") || "";
            const match = alt.match(/^id[:\s]*(\d+)$/i);
            if (!match) return;
            const label =
                el
                    .querySelector(".inventory-item__amount")
                    ?.textContent.trim() || "";
            slots.set(slot, {
                slot,
                item: Number(match[1]),
                amount: /^\d+$/.test(label) ? Number(label) : 1,
            });
        });
    }

    function createQueue() {
        const current = [...slots.values()]
            .filter(canStack)
            .sort((a, b) => a.slot - b.slot);
        const queue = [];
        for (let j = current.length - 1; j > 0; j--) {
            const from = current[j];
            for (let i = 0; i < j; i++) {
                const to = current[i];
                if (Number(from.item) !== Number(to.item)) continue;
                queue.push({
                    from: from.slot,
                    to: to.slot,
                    item: Number(from.item),
                });
            }
        }
        return queue;
    }

    function move(from, to) {
        return new Promise((resolve, reject) => {
            let timer;
            const request = {
                from,
                to,
                seen: new Set(),
                finish(result) {
                    clearTimeout(timer);
                    if (pending === request) pending = null;
                    resolve(result);
                },
                check() {
                    if (
                        !request.seen.has(from.slot) ||
                        !request.seen.has(to.slot)
                    )
                        return;
                    const source = slots.get(from.slot);
                    const target = slots.get(to.slot);
                    const remaining =
                        source?.item == null ? 0 : Number(source.amount);
                    const removed = Number(from.amount) - remaining;
                    const added = Number(target?.amount) - Number(to.amount);
                    if (
                        Number(target?.item) === Number(to.item) &&
                        (source?.item == null ||
                            Number(source.item) === Number(from.item)) &&
                        removed > 0 &&
                        removed === added
                    ) {
                        request.finish("merged");
                    } else {
                        request.finish("unchanged");
                    }
                },
            };
            pending = request;
            nextRunAt = Date.now() + RESPONSE_TIMEOUT;
            timer = setTimeout(() => {
                const changed = [from, to].some((before) => {
                    const after = slots.get(before.slot);
                    return (
                        Number(after?.item || 0) !== Number(before.item || 0) ||
                        Number(after?.amount || 0) !==
                            Number(before.amount || 0)
                    );
                });
                request.finish(changed ? "incomplete" : "timeout");
            }, RESPONSE_TIMEOUT);
            try {
                window.cef.SendMessage(
                    'inventory.moveItem|{"from":{"slot":'+from.slot+',"type":1},"to":{"slot":'+to.slot+',"type":1}}',
                    0,
                );
            } catch (error) {
                clearTimeout(timer);
                pending = null;
                reject(error);
            }
        });
    }

    async function start() {
        if (running) {
            stop();
            return;
        }
        if (activeGrid) return;
        const grid = document.querySelector(GRID);
        if (!grid || typeof window.cef?.SendMessage !== "function") return;
        if (!hooks.some((h) => window[h.name] === h.wrapped)) {
            setStatus("\u041d\u0435\u0442 \u043e\u0431\u0440\u0430\u0431\u043e\u0442\u0447\u0438\u043a\u0430 \u0441\u043e\u0431\u044b\u0442\u0438\u0439");
            return;
        }
        if (!hasSnapshot && grid.closest(".inventory-main__grid--paginated")) {
            setStatus("\u041f\u0435\u0440\u0435\u043e\u0442\u043a\u0440\u043e\u0439 \u0438\u043d\u0432\u0435\u043d\u0442\u0430\u0440\u044c");
            return;
        }
        if (!grid.closest(".inventory-main__grid--paginated"))
            seedFromDOM(grid);
        running = true;
        activeGrid = grid;
        let merged = 0;
        let failed = false;
        let status = "\u0413\u043e\u0442\u043e\u0432\u043e";
        try {
            window.cef.SendMessage("pf.autostack|start", 0);
            setStatus("\u0417\u0430\u0433\u0440\u0443\u0437\u043a\u0430 \u043b\u0438\u043c\u0438\u0442\u043e\u0432 \u0441\u0442\u0430\u043a\u0430");
            await loadStackLimits();
            if (!running || disposed) return;
            setStatus("\u0421\u0442\u043e\u043f \u00b7 0");
            await sleep(Math.max(MOVE_DELAY, nextRunAt - Date.now()));
            const queue = createQueue();
            for (const pair of queue) {
                if (!running || disposed) break;
                if (
                    document.querySelector(GRID) !== grid ||
                    !grid.getClientRects().length
                ) {
                    stop();
                    break;
                }
                const from = slots.get(pair.from);
                const to = slots.get(pair.to);
                if (
                    ![from, to].every(
                        (item) =>
                            canStack(item) && Number(item.item) === pair.item,
                    )
                )
                    continue;
                const next = { from: { ...from }, to: { ...to } };
                setStatus(`\u0421\u0442\u043e\u043f \u00b7 ${merged}`);
                const result = await move(next.from, next.to);
                if (result === "incomplete") {
                    status = "\u041d\u0435\u043f\u043e\u043b\u043d\u044b\u0439 \u043e\u0442\u0432\u0435\u0442 \u2014 \u043f\u043e\u0432\u0442\u043e\u0440\u0438";
                    break;
                }
                if (result === "merged") {
                    merged++;
                }
                await sleep(MOVE_DELAY);
            }
            if (!running) status = "\u041e\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043e";
        } catch (error) {
            failed = running;
            status = !running
                ? "\u041e\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043e"
                : !stackLimits
                  ? "\u041d\u0435 \u0437\u0430\u0433\u0440\u0443\u0436\u0435\u043d\u044b \u043b\u0438\u043c\u0438\u0442\u044b \u0441\u0442\u0430\u043a\u0430"
                  : "\u041e\u0448\u0438\u0431\u043a\u0430 \u0430\u0432\u0442\u043e\u0441\u0442\u0430\u043a\u0430";
            if (running) console.error("[AutoStack]", error);
        } finally {
            if (!running) status = "\u041e\u0441\u0442\u0430\u043d\u043e\u0432\u043b\u0435\u043d\u043e";
            running = false;
            activeGrid = null;
            setStatus(`${status} \u00b7 ${merged}`);
            window.cef.SendMessage("pf.autostack|finish|" + merged + "|" + (failed ? 1 : 0), 0);
        }
    }

    function mount() {
        if (disposed) return;
        installHooks();
        const grid = document.querySelector(GRID);
        if (activeGrid && grid !== activeGrid) stop();
        if (button?.isConnected) return;
        const parent = grid
            ?.closest(".inventory-window")
            ?.querySelector(".inventory-window__header-controls");
        if (!parent) return;
        button = document.createElement("button");
        button.id = "stack-items";
        button.type = "button";
        button.style.cssText =
            "border:none;outline:none;background:none;cursor:pointer";
        const icon = document.createElement("i");
        icon.className = "inventory-info-button__icon icon-active";
        button.appendChild(icon);
        button.addEventListener("click", start);
        setStatus("\u0410\u0432\u0442\u043e\u0441\u0442\u0430\u043a");
        parent.insertBefore(button, parent.querySelector(".ui-close"));
    }

    const observer = new MutationObserver(mount);
    window[KEY] = {
        version: VERSION,
        stop,
        get apiStackLimits() {
            return stackLimits;
        },
        get stackLimits() {
            return new Map([...(stackLimits || []), ...CUSTOM_STACK_LIMITS]);
        },
        dispose() {
            disposed = true;
            stop();
            observer.disconnect();
            button?.remove();
            for (const hook of hooks.slice().reverse()) {
                if (window[hook.name] === hook.wrapped)
                    window[hook.name] = hook.original;
            }
        },
    };
    observer.observe(document.body, { childList: true, subtree: true });
    mount();
})();]==]):gsub('\r', ''):gsub('\n%s+', '\n')
local OFF = 'window.__inventoryAutoStack?.dispose(); delete window.__inventoryAutoStack;'

-- JavaScript в интерфейс Аризоны (пакет 220/17, только для своего клиента).
-- Одна посылка до 32767 байт, на сервер ничего не уходит.
local function evalcef(code)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 17)
    raknetBitStreamWriteInt32(bs, 0)
    raknetBitStreamWriteInt16(bs, #code)
    raknetBitStreamWriteInt8(bs, 0)
    raknetBitStreamWriteString(bs, code)
    raknetEmulPacketReceiveBitStream(220, bs)
    raknetDeleteBitStream(bs)
end

-- сервер открыл инвентарь: после перезагрузки страницы код пропадает, ставим его снова
local function inventoryOpened(bs)
    raknetBitStreamResetReadPointer(bs)
    raknetBitStreamIgnoreBits(bs, 8)
    local text = ''
    if raknetBitStreamReadInt8(bs) == 17 then
        raknetBitStreamIgnoreBits(bs, 32)
        local length = raknetBitStreamReadInt16(bs)
        local encoded = raknetBitStreamReadInt8(bs)
        -- событие открытия окна короткое, большие пакеты не разбираем
        if length > 0 and length <= 512 then
            text = encoded ~= 0 and raknetBitStreamDecodeString(bs, length + encoded) or raknetBitStreamReadString(bs, length)
        end
    end
    raknetBitStreamResetReadPointer(bs)
    return text:find('event.setActiveView', 1, true) ~= nil and text:find('"Inventory"', 1, true) ~= nil
end

function main()
    while not isSampAvailable() do wait(100) end
    wait(1000)
    evalcef(JS)
    wait(-1)
end

function onReceivePacket(id, bs)
    if id == 220 and inventoryOpened(bs) then evalcef(JS) end
end

function onScriptTerminate(scr, quitGame)
    if scr == thisScript() and not quitGame then pcall(evalcef, OFF) end
end

-- сообщения от кнопки читаем сами и на сервер не пускаем
function onSendPacket(id, bs)
    if id ~= 220 then return end
    raknetBitStreamResetReadPointer(bs)
    raknetBitStreamIgnoreBits(bs, 8)
    local str = ''
    if raknetBitStreamReadInt8(bs) == 18 then
        local length = raknetBitStreamReadInt16(bs)
        if length > 0 and length <= 64 then str = raknetBitStreamReadString(bs, length) end
    end
    raknetBitStreamResetReadPointer(bs)
    if str:sub(1, 13) ~= 'pf.autostack|' then return end
    local n, failed = str:match('finish|(%d+)|(%d)')
    if n then
        local text = failed == '1' and 'Не получилось сложить предметы, нажми кнопку ещё раз.'
            or (n == '0' and 'Складывать нечего.' or 'Готово, сложено стопок: ' .. n .. '.')
        sampAddChatMessage('[Автостак] {FFFFFF}' .. text, 0xF2C14E)
    end
    return false
end

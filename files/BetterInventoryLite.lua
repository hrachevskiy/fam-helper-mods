script_name('Better Inventory Lite')
script_author('Cosmo')
script_version('1.0-pf1')
-- Правки для Fam Helper: код уходит одной посылкой, при выключении стиль снимается полностью.

local JS = ([==[
(() => {
  if (window.__betterInventoryLite) return;
  const item_scope = ":is(.inventory-window, .inventory-item-hoc--dragged, .inventory-item-wrapper--dragged, .move-anim-ghost, .inventory-item__tooltip)";
  const style = document.createElement("style");
  style.id = "better-inventory-lite";
  style.textContent = `
    ${item_scope},
    ${item_scope} *,
    ${item_scope}::before,
    ${item_scope}::after,
    ${item_scope} *::before,
    ${item_scope} *::after,
    ${item_scope} *::-webkit-scrollbar,
    ${item_scope} *::-webkit-scrollbar-thumb,
    ${item_scope} *::-webkit-scrollbar-track,
    ${item_scope} *::-webkit-scrollbar-track-piece,
    ${item_scope} *::-webkit-scrollbar-corner {
      animation: none !important;
      transition: none !important;
      scroll-behavior: auto !important;
      filter: none !important;
      -webkit-backdrop-filter: none !important;
      backdrop-filter: none !important;
      box-shadow: none !important;
      text-shadow: none !important;
      border-radius: 0 !important;
      background-image: none !important;
      mix-blend-mode: normal !important;
      background-blend-mode: normal !important;
      will-change: auto !important;
    }

    .inventory-window .trade__loader .loader {
      animation: spin 1.5s linear infinite !important;
      border-radius: 50% !important;
    }

    .inventory-window .workshop__progress-bar-current,
    .inventory-window .potions__progress-bar-current {
      transition: width var(--transition-time, 0ms) linear !important;
    }

    ${item_scope} {
      --inv-bg-color: 19, 21, 22 !important;
    }

    ${item_scope} .inventory-main,
    ${item_scope} .character,
    ${item_scope} .inventory-info,
    ${item_scope} .inventory-info-button__context,
    ${item_scope} .inventory-item__tooltip-background,
    ${item_scope} .inventory-overview__loadout,
    ${item_scope} .inventory-overview__bottom-button {
      background-color: #131516 !important;
    }

    ${item_scope} .inventory-window__header,
    ${item_scope} .character-vehicle__loadout {
      background-color: #25292d !important;
    }

    ${item_scope} .inventory-window__header-control-palette {
      display: none !important;
    }

    ${item_scope} .inventory-window__header--gold {
      background-color: #be8636 !important;
    }

    ${item_scope} .inventory-search {
      margin: 0 !important;
      padding: max(calc((var(--global-scale)*5*var(--global-scale) - var(--global-scale)*5*var(--global-scale)*0.44)/(var(--global-scale)*1920 - var(--global-scale)*800))*100vw + calc((var(--global-scale)*5*var(--global-scale)*0.44 - (var(--global-scale)*5*var(--global-scale) - var(--global-scale)*5*var(--global-scale)*0.44)/(var(--global-scale)*1920 - var(--global-scale)*800)*800*var(--global-scale))*1px),1px) !important;
    }

    ${item_scope} .inventory-search__search {
      width: 100% !important;
      margin: 0 !important;
      padding: 0 !important;
      border: 1px solid #404448 !important;
      background-color: #191b1d !important;
      cursor: text;
    }

    ${item_scope} .inventory-search__search:focus-within {
      border-color: #8a9096 !important;
    }

    ${item_scope} .inventory-search__search-field {
      align-self: stretch !important;
      flex: 1 1 0 !important;
      width: 0 !important;
      min-width: 0 !important;
      height: auto !important;
      padding: 0 12px !important;
    }

    ${item_scope} .inventory-search__search-icon,
    ${item_scope} .inventory-search__search-close,
    ${item_scope} .inventory-search__search-cancel {
      min-height: 0 !important;
      height: 100% !important;
    }

    @supports (color: hsl(from red h s calc(l * 0.9))) {
    ${item_scope} .inventory-item,
    ${item_scope} .inventory-item__background {
      background-color: hsl(from var(--bg, #131516) h s calc(l * 0.9)) !important;
    }
    }

    ${item_scope} .inventory-item--active:not(:has(.inventory-item__image)),
    ${item_scope} .inventory-item--active:not(:has(.inventory-item__image)) .inventory-item__background {
      background-color: #131516 !important;
    }

    ${item_scope} .inventory-item__gradient {
      display: none !important;
    }

    ${item_scope} .inventory-item--hoverable:hover {
      outline: 1px solid #b9bdc2;
      outline-offset: -1px;
    }

    ${item_scope} .inventory-item__activity-icon,
    ${item_scope} .inventory-item__animated-background {
      display: none !important;
    }

    ${item_scope} .inventory-item__color {
      width: auto !important;
      height: 2px !important;
      left: -1px !important;
      right: -1px !important;
      top: -1px !important;
      z-index: 1 !important;
    }

    ${item_scope} .inventory-item__pinned-icon {
      left: auto !important;
      right: 10% !important;
      top: 10% !important;
    }

    ${item_scope} .inventory-item__amount,
    ${item_scope} .inventory-item__timer {
      background-color: transparent !important;
    }

    ${item_scope} .inventory-button--red,
    ${item_scope} .inventory-button--blue-red {
      background-color: #a72d3e !important;
    }

    ${item_scope} .inventory-button--green {
      background-color: #357a3a !important;
    }

    ${item_scope} .inventory-button--white-grey {
      background-color: #d0d0d0 !important;
    }

    ${item_scope} .inventory-overview__character-skin {
      background-image: var(--character-skin) !important;
    }
  `;

  const handleWheel = event => {
    if (event.defaultPrevented || !event.cancelable || event.ctrlKey || event.shiftKey || event.deltaY === 0) {
      return;
    }

    let node = event.target instanceof Element ? event.target : null;
    const root = node !== null ? node.closest(".inventory-window") : null;
    if (root === null) {
      return;
    }

    while (node !== null) {
      const computed = node.scrollHeight > node.clientHeight ? getComputedStyle(node) : null;
      if (computed !== null && /^(auto|scroll)$/.test(computed.overflowY)) {
        if (document.querySelector(".inventory-item-hoc--dragged, .inventory-item-wrapper--dragged") !== null) {
          return;
        }
        let distance = event.deltaY;
        if (event.deltaMode === 1) {
          distance *= parseFloat(computed.lineHeight) || 16;
        } else if (event.deltaMode === 2) {
          distance *= node.clientHeight;
        }

        event.preventDefault();
        node.scrollTop += distance;
        return;
      }

      if (node === root) {
        return;
      }
      node = node.parentElement;
    }
  };

  const handleSearchClick = event => {
    const target = event.target instanceof Element ? event.target : null;
    const search = target !== null ? target.closest(".inventory-window .inventory-search__search") : null;
    if (search === null || target.closest(".inventory-search__search-close, .inventory-search__search-cancel") !== null) {
      return;
    }

    const input = search.querySelector(".inventory-search__search-field");
    if (input !== null && document.activeElement !== input) {
      input.focus({ preventScroll: true });
    }
  };

  document.addEventListener("wheel", handleWheel, { passive: false });
  document.addEventListener("click", handleSearchClick);
  document.head.appendChild(style);
  window.__betterInventoryLite = {
    destroy() {
      document.removeEventListener("wheel", handleWheel);
      document.removeEventListener("click", handleSearchClick);
      style.remove();
      delete window.__betterInventoryLite;
    }
  };
})();
]==]):gsub('\r', ''):gsub('\n%s+', '\n')
local OFF = 'if (window.__betterInventoryLite) window.__betterInventoryLite.destroy();'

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

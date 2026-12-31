--!strict
-- WheelSwitch: mouse wheel switches weapons, or radio stations in a vehicle while no gun is out.
-- Aiming through a scope: wheel = zoom.
-- With the phone out: wheel = left / right (up / down inside an app), left click = select, right click = back.
-- Needs WheelSwitch.dll (VODKA\mods), which counts the wheel notches. It does not
-- depend on VODKA's own "Scroll wheel switches weapons" and does not change it:
-- while this script handles the wheel it only mutes the two game actions VODKA
-- would use, so one notch never switches twice. In Larp More Better, which turns the
-- wheel into D-pad presses, the DLL keeps a notch from it while this script handles it.
local VERSION = "1.3.8"
local function log(m: string)
    vise.log("wheelswitch: " .. m)
end
if not vise.native.available() then
    log("no natives, not running")
    return
end

local PAGE_ADDR = 0x57534D000000
local UNARMED = 0x5595784F -- weaponspec_unarmed_default
local RADIO_OFF = 0x077E9145
local SETTLE_S = 1.2 -- a new weapon / station needs a moment before the game reports it
local ACTIONS = { vise.joaat("INPUT_NEXT_WEAPON"), vise.joaat("INPUT_PREV_WEAPON") }
local OPEN_WHEEL = vise.joaat("INPUT_OPEN_WHEEL_MENU")

-- Wheel order; true = one-handed, usable from a vehicle. The game names carried
-- weapons by their weaponspec hash (joaat "weaponspec_pistol_military_default"),
-- not by the weapon type (WEAPON_PISTOL_MILITARY). Throwables and tools are left out.
local WEAPONS: { { any } } = {
    { 0xA856495A, false }, -- Aluminum Bat - Melee
    { 0x29E48687, false }, -- Baseball Bat - Melee
    { 0x304358ED, false }, -- Baton - Melee
    { 0xE9578D10, false }, -- Brass Knuckles - Melee
    { 0x8D6185FC, false }, -- Bushcraft Knife - Melee
    { 0x98E79C22, false }, -- Chef's Knife - Melee
    { 0xF59F9D17, false }, -- Claw Hammer - Melee
    { 0xD5B28DE0, false }, -- Cleaver - Melee
    { 0x92B24A47, false }, -- Club Hammer - Melee
    { 0x4969611C, false }, -- Combat Knife - Melee
    { 0xD39BACD9, false }, -- Crowbar - Melee
    { 0xEC26DA4A, false }, -- Diving Knife - Melee
    { 0xBB98E9A9, false }, -- EDC Knife - Melee
    { 0x1F1A340C, false }, -- Fillet Knife - Melee
    { 0x6B992EEE, false }, -- Hunting Knife - Melee
    { 0xED6E6008, false }, -- Machete - Melee
    { 0x72E7B75C, false }, -- Mallet - Melee
    { 0x2EDAFB4B, false }, -- Pipe - Melee
    { 0xDC972F17, false }, -- Pipe Wrench - Melee
    { 0x25DCBACC, false }, -- Pool Cue - Melee
    { 0xFB1F3128, false }, -- Shovel - Melee
    { 0x027DF103, false }, -- Sledgehammer - Melee
    { 0x44B3E022, false }, -- Spade - Melee
    { 0xA17B7528, false }, -- Survival Knife - Melee
    { 0x3DEF9F33, false }, -- Switchblade - Melee
    { 0xC64CC482, false }, -- Torque Wrench - Melee
    { 0x8A545EC9, false }, -- Vegetable Knife - Melee
    { 0x6531E559, false }, -- Wrench - Melee
    { 0x3BB4EDF6, false }, -- Claw Hammer - Melee
    { 0x573FE73A, false }, -- Claw Hammer - Melee
    { 0x2ADA4BA0, false }, -- Pipe Wrench - Melee
    { 0x57DF654F, false }, -- Shovel - Melee
    { 0xCD41EFD4, false }, -- Shovel - Melee
    { 0x535741A4, false }, -- Wrench - Melee
    { 0x63701876, true }, -- Duke 1922 - Pistol
    { 0x29EB8AE0, true }, -- Fairview Kalinga .50 - Pistol
    { 0xB46F4EFE, true }, -- Girardi ES18 - Pistol
    { 0x362C337E, true }, -- Girardi ES9 - Pistol
    { 0x5875B5DC, true }, -- Klose K17 - Pistol
    { 0x58A6DAA2, true }, -- Klose K17 MCD - Pistol
    { 0x9FCAD864, true }, -- Schlamm DRX - Pistol
    { 0xA0F6D6A7, true }, -- Scorpio Nipper .38 - Pistol
    { 0x7F0243FE, true }, -- Pistol
    { 0x63900E61, true }, -- Duke Mustang .357 - Revolver
    { 0xB0942FB7, true }, -- Hawk & Little .38 - Revolver
    { 0x796A1F2A, true }, -- Hawk & Little Morgan - Revolver
    { 0xA96D4140, true }, -- Scorpio Akulus - Revolver
    { 0x40C2BFB8, true }, -- Wortham WCR1 - Revolver
    { 0xCECD88AB, true }, -- Arras Flasher - Flare gun
    { 0xF591E1D5, true }, -- Coil Shocker - Stun gun
    { 0x3B209582, true }, -- Deever Tech DSG - SMG
    { 0x241C85A2, true }, -- Wortham W-10 - SMG
    { 0x817F229B, true }, -- Zhang Wu Type 9 - SMG
    { 0x78F78BAD, false }, -- AdB PD-90 - SMG
    { 0x5EA6E528, false }, -- BZI Vatra - SMG
    { 0x42A2194A, false }, -- Schlamm DW-9 - SMG
    { 0x9B877501, false }, -- Vom Feuer VF5 - SMG
    { 0xEDDA1BF8, false }, -- Vom Feuer VF5C - SMG
    { 0x73C0E6BD, false }, -- Fortune & Son Gorse 425 - Shotgun
    { 0xF238661C, false }, -- Fortune & Son Moreland 850 - Shotgun
    { 0x2E40179C, false }, -- Girardi AZ1200 - Shotgun
    { 0xA4C51AAE, false }, -- Girardi Super400 - Shotgun
    { 0x218CBD7D, false }, -- Girardi Verro - Shotgun
    { 0x8A47693C, false }, -- Goodwin Comshot 12 - Shotgun
    { 0x62315124, false }, -- Kozlov KVGA-12 - Shotgun
    { 0x6EE185AC, false }, -- Mason & Keen Longshot - Shotgun
    { 0xDD26FA33, false }, -- Mason & Keen Shortstraw - Shotgun
    { 0x3A7F4DE1, false }, -- Shrewsbury Drifter - Shotgun
    { 0xF6A49C8C, false }, -- Shrewsbury Hobo - Shotgun
    { 0xE33BF980, false }, -- Shotgun
    { 0xD20C3144, false }, -- AdB FRA - Rifle
    { 0x298D4E30, false }, -- Duke 556 - Rifle
    { 0x1CDD313E, false }, -- Hillinger Heathen - Rifle
    { 0x01B42DD9, false }, -- Kozlov Hind - Rifle
    { 0x5DD5E66D, false }, -- Kozlov KZ-59 - Rifle
    { 0xB371B958, false }, -- Vom Feuer VF-G1 - Rifle
    { 0xE685E32F, false }, -- Hawk & Little Mediator - Rifle
    { 0xACBF3E81, false }, -- Hillinger M306 - Rifle
    { 0xCF339C0D, false }, -- Hillinger M306 TMR - Rifle
    { 0x77080F3E, false }, -- Wortham W-14 - Rifle
    { 0x5694B416, false }, -- Wortham W-22 - Rifle
    { 0xA13BCF8E, false }, -- Assault Rifle
    { 0xF6F083A9, false }, -- Fairview FF-50 - Sniper rifle
    { 0x2F824957, false }, -- Fairview FF-SR - Sniper rifle
    { 0x13A8DC79, false }, -- Fortune & Son Laird 350 - Sniper rifle
    { 0x3DB03763, false }, -- Shrewsbury SM-69 - Sniper rifle
    { 0xC4E9D4ED, false }, -- Shrewsbury SMS-01 - Sniper rifle
    { 0xD1882243, false }, -- AdB M350 Combat MG - Machine gun
    { 0xF2FB85F4, false }, -- Goodwin LMG 6 - Machine gun
    { 0x9C7767FE, false }, -- Arras Bullhead - Speargun
    { 0x7115D13A, false }, -- Deever Tech GLR40 - Launcher
    { 0x1FEF3CBD, false }, -- Hauners H-AT RPG - Launcher
    { 0x9A605B86, false }, -- Hillinger Boomer - Launcher
    { 0x5DDF8E20, false }, -- Hauners H-AT (Homing) - Launcher
}

-- ---------------------------------------------------------------- settings
local function stored(key: string, default: boolean): boolean
    local v = vise.storage.get(key)
    return if type(v) == "boolean" then v else default
end
local opt: { [string]: boolean } = {
    weapons = stored("weapons", true),
    radio = stored("radio", true),
    unarmed = stored("unarmed", false),
    reverse = stored("reverse", false),
    station = stored("station", true),
    phone = stored("phone", true),
    scope = stored("scope", true),
}
-- Sensitivity = wheel notches needed for one step.
local LEVELS = { "High (every notch)", "Medium (2 notches)", "Low (3 notches)", "Very low (4 notches)" }
local function stored_level(key: string): number
    local v = vise.storage.get(key)
    return if type(v) == "number" and LEVELS[v] ~= nil then v else 1
end
local notches: { [string]: number } = { weapon = stored_level("weapon_notches"), radio = stored_level("radio_notches") }

-- Station label sizes: icon and text height on a 1080-line screen.
local SIZES = {
    { name = "Small", icon = 48, text = 20 },
    { name = "Medium", icon = 64, text = 24 },
    { name = "Large", icon = 80, text = 27 },
    { name = "Very large", icon = 96, text = 30 },
}
local stored_size = vise.storage.get("station_size")
local size = if type(stored_size) == "number" and SIZES[stored_size] ~= nil then stored_size else 2
local preview = false -- show the label once so the new size can be seen

local bridge: any = nil
local okmenu, MenuBridge = pcall(require, "menu_bridge")
if okmenu and type(MenuBridge) == "table" then
    bridge = (MenuBridge :: any).new()
    local page = bridge:add_menu("wheelswitch", "Mouse Wheel Switch and Phone", "Mouse wheel: weapons, radio in vehicles, and the phone.")
    local function toggle(key: string, title: string, text: string)
        page:add_toggle(key, title, text, opt[key], function(value: boolean)
            opt[key] = value
            vise.storage.set(key, value)
            log(key .. ": " .. (if value then "ON" else "OFF"))
        end)
    end
    toggle("weapons", "Wheel switches weapons", "Scroll down = next weapon, up = previous. Off leaves the wheel to VODKA or LMB. Default: On.")
    toggle("radio", "Wheel changes radio in vehicles", "On: in a vehicle the wheel changes the radio station while your gun is hidden, and switches guns while a gun is out. Off: it always switches guns. Default: On.")
    toggle("phone", "Wheel and mouse control the phone", "With the phone out: the wheel moves left and right, and up and down inside apps. Left click selects, right click goes back. Not in calls or the phone's camera. Default: On.")
    toggle("scope", "Wheel zooms scopes", "While you aim through a scope that can zoom: scroll up = closer, down = back. Your guns are not switched then. Off: the wheel switches guns there too. Default: On.")
    toggle("unarmed", "Include empty hands", "Putting the weapon away is one of the steps. Default: Off.")
    toggle("reverse", "Reverse wheel direction", "Scroll up = next, down = previous. Default: Off.")
    toggle("station", "Show radio station", "Shows the station's icon and name at the top of the screen when the wheel changes the station. Default: On.")
    local function sensitivity(key: string, title: string)
        local id = key .. "_sensitivity"
        local function label(): string
            return title .. ": " .. LEVELS[notches[key]]
        end
        page:add_action(id, label(), "Click to change how far you scroll for one step: High, Medium, Low, Very low. Default: High.", function()
            notches[key] = notches[key] % #LEVELS + 1
            vise.storage.set(key .. "_notches", notches[key])
            page:set_label(id, label())
            log(label())
        end)
    end
    local function size_label(): string
        return "Radio station size: " .. SIZES[size].name
    end
    page:add_action("station_size", size_label(), "Click to change the size of the station's icon and name: Small, Medium, Large, Very large. In a vehicle the new size is shown for a moment. Default: Medium.", function()
        size = size % #SIZES + 1
        vise.storage.set("station_size", size)
        page:set_label("station_size", size_label())
        preview = true
        log(size_label())
    end)
    sensitivity("weapon", "Weapon sensitivity")
    sensitivity("radio", "Radio sensitivity")
    bridge:sync(true)
else
    log("VISE menu bridge unavailable, using saved settings")
end

-- ---------------------------------------------------------------- helpers
local complained: { [string]: boolean } = {}
local function call(name: string, sig: string, ...: any): any
    local ok, r = pcall(vise.native.call, name, sig, ...)
    if ok then
        return r
    end
    if not complained[name] then
        complained[name] = true
        log(name .. " failed: " .. tostring(r))
    end
    return nil
end
local last_note = ""
local function note(m: string) -- on change only
    if m ~= last_note then
        last_note = m
        log(m)
    end
end

local scene_until = 0.0
pcall(function()
    vise.events.on("hotcoffee_scene", function(p: any)
        scene_until = if type(p) == "table" and p.active == false then 0.0 else vise.time.clock() + 1.5
    end)
end)

local seen_up, seen_down, seen_ignored = -1, -1, 0
local pointer_visible = false
local hook_ready = false
local in_lmb, notches_seen = false, 0
local can_turn = false -- the DLL can press the page keys (1.2.5)
-- Notches since the last tick (down positive), or nil without the DLL.
local function wheel_steps(): number?
    local ok, page = pcall(function(): buffer?
        return vise.memory.read(PAGE_ADDR, 40)
    end)
    if not ok or page == nil or buffer.len(page) < 40 or buffer.readstring(page, 0, 8) ~= "WHEELSW1" then
        return nil
    end
    hook_ready, in_lmb = buffer.readu32(page, 20) == 1, buffer.readu32(page, 24) == 1
    local up, down, ignored = buffer.readu32(page, 8), buffer.readu32(page, 12), buffer.readu32(page, 16)
    local steps = if seen_up < 0 then 0 else (down - seen_down) - (up - seen_up)
    if seen_up >= 0 and ignored ~= seen_ignored then
        note("wheel ignored: mouse pointer visible")
    end
    pointer_visible = buffer.readu32(page, 32) == 2 -- a DLL older than 1.2.0 leaves it 0
    can_turn = buffer.readu32(page, 36) == 1
    seen_up, seen_down, seen_ignored = up, down, ignored
    notches_seen = up + down + ignored
    return steps
end

local REST_S = 1.0 -- a pause this long forgets a half-finished step
local rest, rest_at, rest_for = 0, 0.0, ""
-- Turns notches into steps at the chosen sensitivity.
local function to_steps(moved: number, key: string): number
    local c = vise.time.clock()
    if key ~= rest_for or c - rest_at > REST_S or (moved > 0) ~= (rest > 0) then
        rest = 0
    end
    rest_for, rest_at = key, c
    rest += moved
    local steps = if rest > 0 then rest // notches[key] else -(-rest // notches[key])
    rest -= steps * notches[key]
    return steps
end

-- ---------------------------------------------------------------- weapons
local want: number? = nil -- weapon asked for and not in hand yet
local want_from, want_at, want_forced = 0, 0.0, false
-- In a vehicle the hands are reported empty while one gun goes away and the next comes out.
local GUN_HOLD_S = 1.5
local gun_last, gun_at = 0, -100.0 -- the gun last seen out in a vehicle

local function held(ped: string): number
    local b = buffer.create(8)
    if call("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", ped, b, 0, false) ~= true then
        return UNARMED
    end
    return buffer.readu32(b, 0)
end
local function equip(ped: string, hash: number, now: boolean)
    call("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", ped, hash, now, 0, false, false, 4)
end
local function step(list: { number }, current: number, steps: number): number
    local at = table.find(list, current)
    if at == nil then
        at = if steps > 0 then 0 else 1 -- not in the list: start at its first / last entry
    end
    return list[((at :: number) - 1 + steps) % #list + 1]
end
local function switch_weapon(ped: string, steps: number, seated: boolean)
    local list: { number } = {}
    if opt.unarmed then
        table.insert(list, UNARMED)
    end
    for _, w in WEAPONS do
        if (w[2] or not seated) and call("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", ped, w[1], 0, false) == true then
            table.insert(list, w[1])
        end
    end
    local current = held(ped)
    local from = want or current -- fast scrolling counts on from the weapon being drawn
    if want == nil and (current == UNARMED or current == 0) and vise.time.clock() - gun_at < GUN_HOLD_S then
        from = gun_last
    end
    if #list == 0 or (#list == 1 and list[1] == from) then
        note("no other weapon to switch to")
        return
    end
    local target = step(list, from, steps)
    if target == from then
        return
    end
    want, want_from, want_at, want_forced = target, current, vise.time.clock(), false
    if target == UNARMED then
        gun_at = -100
    elseif seated then
        gun_last, gun_at = target, want_at
    end
    equip(ped, target, false)
    note(string.format("weapon 0x%08X -> 0x%08X (%d to choose from)", from, target, #list))
end
local function follow_weapon(ped: string)
    if want == nil then
        return
    end
    local now = held(ped)
    if now == want then
        want = nil
    elseif vise.time.clock() - want_at > SETTLE_S then
        if now == want_from and not want_forced then
            want_forced, want_at = true, vise.time.clock()
            equip(ped, want :: number, true)
        else
            if now == want_from then
                log(string.format("the game refused weapon 0x%08X", want :: number))
            end
            want = nil
        end
    end
end

-- ---------------------------------------------------------------- station label
-- Icon and name at the top middle, drawn as game sprites (they show with frame
-- generation). Both come from the running game: the station's record has its text label
-- and the key of its picture; VISE has the game load the picture. Nothing is shipped.
local SHOW_S, FADE_S = 2.2, 0.3
local WARM_S = 10 -- how long to wait for the game's font on the first ride
local TOP = 40
local SPRITE_SIG = "u64,u64,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"
local okd, sprites: any = pcall(require, "ui_kit_draw")
if not okd or type(sprites) ~= "table" then
    log("no station label: ui_kit_draw is missing (" .. tostring(sprites) .. ")")
    sprites = nil
end
-- Tequila's native engine shows the wrong parts of the font sheet VISE builds from the
-- game's files (scrambled letters); the kit's own font is fine there. Its game program has
-- a section ".pcdata" that the original does not have. Everywhere else, and whenever this
-- cannot be read, the game's own font stays.
local kit_font: boolean? = nil -- nil = not looked yet
local function native_tequila(): boolean
    local okb, base = pcall(vise.native.call, "VISE::_GAME_IMAGE_BASE", "->u64")
    if not okb or (type(base) ~= "string" and type(base) ~= "number") then
        return false
    end
    local ok, found = pcall(function(): boolean
        local head = vise.memory.read(base :: any, 4096) :: buffer
        local pe = buffer.readu32(head, 60)
        local first = pe + 24 + buffer.readu16(head, pe + 20)
        for i = 0, buffer.readu16(head, pe + 6) - 1 do
            if buffer.readstring(head, first + i * 40, 7) == ".pcdata" then
                return true
            end
        end
        return false
    end)
    return ok and found
end
if sprites ~= nil and type(sprites.hooks) == "table" then -- an older ui_kit has no hooks
    local hooks: any = sprites.hooks
    hooks.game_atlas = function(): (any, any)
        if kit_font == nil then
            kit_font = native_tequila()
            if kit_font then
                log("Tequila native: station names in the kit's own font")
            end
        end
        if kit_font then
            return nil, "Tequila native shows its letters scrambled"
        end
        local ui: any = (vise :: any).gameui
        local get: any = if type(ui) == "table" then ui.game_atlas else nil
        if get == nil then
            return nil, "game ui bridge unavailable"
        end
        return (get :: any)()
    end
end
type Station = { name: string, key: string? }
local stations: { [number]: Station } = {}
local holds: { [string]: boolean } = {} -- pictures VISE holds for us
local label: Station? = nil
local label_until = 0.0
local warm_until: number? = nil

local function station_info(hash: number): Station
    local known = stations[hash]
    if known ~= nil then
        return known
    end
    local rec = buffer.create(32)
    call("AUDIO::_GET_RADIO_STATION_INFO", "u32,buf->", hash, rec)
    local found = buffer.readu32(rec, 0) == hash
    local lo, hi = buffer.readu32(rec, 8), buffer.readu32(rec, 12)
    local text = buffer.create(128)
    local n = call("VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", if found then buffer.readu32(rec, 4) else hash, text, 128)
    if type(n) ~= "number" or n <= 0 then -- the stations' labels are normally their own hash
        n = call("VISE::_GET_TEXT_LABEL", "u32,buf,i32->i32", hash, text, 128)
    end
    local station: Station = {
        name = if type(n) == "number" and n > 0 then buffer.readstring(text, 0, math.min(n, 127)) else "Radio",
        key = if found and (lo ~= 0 or hi ~= 0) then string.format("0x%08X%08X", hi, lo) else nil,
    }
    stations[hash] = station
    log(string.format("station 0x%08X: %s, picture %s", hash, station.name, tostring(station.key)))
    return station
end
-- vise.gameui.<name>(key), or nil and the reason (an older VISE may not have it).
local function gameui_call(name: string, key: string): (any, any)
    local ok, a, b = pcall(function(): (any, any)
        return (vise :: any).gameui[name](key)
    end)
    if ok then
        return a, b
    end
    return nil, a
end
-- true: can be drawn; false: loading; nil: there is none.
local function picture(key: string?): boolean?
    if key == nil then
        return nil
    end
    local loaded, why = gameui_call("texture_set", key)
    if loaded ~= nil then
        holds[key] = true
        return loaded == true
    end
    if not complained[key] then
        complained[key] = true
        log("picture " .. key .. " not available: " .. tostring(why))
    end
    return nil
end
local function release_pictures(keep: { [string]: boolean }?)
    for key in holds do
        if keep == nil or not keep[key] then
            holds[key] = nil
            gameui_call("texture_set_release", key)
        end
    end
end
vise.on_unload(function(_reason: string)
    release_pictures(nil)
    if in_lmb then
        pcall(vise.storage.set, "lmb", "0:0")
    end
end)

-- Shows a station; its neighbours in the list are loaded ahead for the next notch.
local function show_station(list: { number }, hash: number)
    if not opt.station or sprites == nil then
        return
    end
    label = station_info(hash)
    label_until = vise.time.clock() + SHOW_S
    local keep: { [string]: boolean } = {}
    for _, h in { hash, step(list, hash, 1), step(list, hash, -1) } do
        local key = station_info(h).key
        if key ~= nil then
            keep[key] = true
        end
    end
    release_pictures(keep)
    for key in keep do
        picture(key)
    end
end

local function draw_label(s: Station, alpha: number)
    local W = sprites.width()
    local icon_h, text_h = SIZES[size].icon, SIZES[size].text
    local gap = math.floor(icon_h * 0.15 + 0.5)
    local icon = picture(s.key)
    local wide = sprites.measure(s.name, text_h, "bold")
    local panel = 2 * math.ceil((math.max(wide, if icon ~= nil then icon_h else 0) + text_h * 1.6) / 2) -- whole pixels: no seams
    local text_y = TOP + gap + (if icon ~= nil then icon_h + math.floor(gap * 0.6) else 0)
    sprites.set_alpha(alpha)
    sprites.round_rect(math.floor((W - panel) / 2), TOP, panel, math.ceil(text_y - TOP + text_h * 1.5), math.floor(text_h * 0.45), { 0, 0, 0, 0.55 })
    if icon == true and sprites.backend() == "game" then
        call("GRAPHICS::_DRAW_SPRITE_WITH_UV", SPRITE_SIG, s.key, s.key, 0.5, (TOP + gap + icon_h / 2) / 1080,
            icon_h / W, icon_h / 1080, 0, 255, 255, 255, math.floor(alpha * 255 + 0.5), 0, 0, 1, 1)
    end
    sprites.text(s.name, W / 2, text_y, { size = text_h, face = "bold", align = "center" })
    sprites.set_alpha(1)
end
-- Once per tick, last: sprites live for one game frame.
local function label_tick(dt: number, seated: boolean)
    if sprites == nil then
        return
    end
    local now = vise.time.clock()
    if preview then
        preview = false
        local hash = if seated and opt.station then call("AUDIO::_GET_PLAYER_RADIO_STATION_HASH", "->u32") or 0 else 0
        if hash ~= 0 and hash ~= RADIO_OFF then
            label, label_until = station_info(hash), now + SHOW_S
        end
    end
    local left = label_until - now
    if label ~= nil and (left <= 0 or not seated or not opt.station) then
        label = nil
        release_pictures(nil)
    end
    -- The first frames load the kit and the game's font: do that before a label needs them.
    local warm = false
    if seated and opt.radio and opt.station then
        if warm_until == nil then
            warm_until = now + WARM_S
        end
        warm = now < (warm_until :: number) and (sprites.backend() == nil or (not kit_font and sprites.font_source() ~= "game"))
    end
    if label == nil and not warm then
        return
    end
    local ok, e = pcall(function()
        sprites.begin_frame(dt)
        if label ~= nil and not sprites.state.skipped then
            draw_label(label :: Station, math.clamp(left / FADE_S, 0, 1))
        end
        sprites.end_frame()
    end)
    if not ok then
        log("station label switched off: " .. tostring(e))
        sprites = nil
        release_pictures(nil)
    end
end

-- ---------------------------------------------------------------- radio
-- AUDIO::_CHANGE_ENTITY_RADIO_STATION does not take a station (it answered false for
-- every one). A station goes in the settings block of _PUSH_PLAYER_RADIO_OVERRIDE,
-- filled in like the game's own code does it when the player picks a station: priority
-- 4, radio on. Picking a station in the game later clears it again. If the game does
-- not follow, the same is tried once with the priority of scripts (8).
local PRIORITIES = { 4, 8 }
local priority = 1 -- index into PRIORITIES; the one that worked is kept
local CHECK_S = 1.5
local tuned: number? = nil
local tuned_at = -100.0
local check_at: number? = nil
local tries = 0

local function station_now(): number
    return call("AUDIO::_GET_PLAYER_RADIO_STATION_HASH", "->u32") or 0
end
local function tune(ped: string, station: number): boolean
    local b = buffer.create(64) -- 0..7 is a header the game skips; the rest is zero = not set
    buffer.writeu32(b, 0x08, PRIORITIES[priority])
    buffer.writeu32(b, 0x0C, station)
    buffer.writeu32(b, 0x1C, 1) -- radio on
    buffer.writei32(b, 0x24, -1)
    buffer.writei32(b, 0x28, -1)
    buffer.writeu8(b, 0x2C, 1)
    buffer.writeu8(b, 0x30, 1)
    if call("AUDIO::_PUSH_PLAYER_RADIO_OVERRIDE", "buf->b", b) == true then
        return true
    end
    local vehicle = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    return type(vehicle) == "string" and vise.native.handle_valid(vehicle)
        and call("AUDIO::_PUSH_ENTITY_RADIO_OVERRIDE", "h,buf->b", vehicle, b) == true
end

local function change_station(ped: string, steps: number)
    if call("AUDIO::DOES_PLAYER_VEH_HAVE_RADIO", "->b") ~= true then
        note("this vehicle has no radio")
        return
    end
    local list: { number } = {}
    for i = 0, math.min(call("AUDIO::GET_NUM_UNLOCKED_RADIO_STATIONS", "->i32") or 0, 64) - 1 do
        local hash = call("AUDIO::GET_RADIO_STATION_NAME", "i32->u32", i)
        if type(hash) == "number" and hash ~= 0 and hash ~= RADIO_OFF and table.find(list, hash) == nil then
            table.insert(list, hash)
        end
    end
    if #list == 0 then
        note("the game lists no radio stations")
        return
    end
    local now = station_now()
    local from = if tuned ~= nil and vise.time.clock() - tuned_at < CHECK_S then tuned :: number else now
    local target = step(list, from, steps)
    tuned, tuned_at, tries = target, vise.time.clock(), 0
    check_at = tuned_at + CHECK_S
    local ok = tune(ped, target)
    show_station(list, target)
    note(string.format("radio 0x%08X -> 0x%08X (%d of %d, accepted: %s)", now, target, table.find(list, target) or 0, #list, tostring(ok)))
end
-- Did the game follow? Otherwise try the other priority once.
local function follow_station(ped: string)
    if check_at == nil or vise.time.clock() < (check_at :: number) then
        return
    end
    check_at = nil
    local now = station_now()
    if now == tuned then
        note(string.format("radio plays 0x%08X (priority %d)", now, PRIORITIES[priority]))
    elseif tries < #PRIORITIES - 1 then
        tries += 1
        priority = priority % #PRIORITIES + 1
        tuned_at = vise.time.clock()
        check_at = tuned_at + CHECK_S
        note(string.format("radio still 0x%08X, trying priority %d: %s", now, PRIORITIES[priority], tostring(tune(ped, tuned :: number))))
    else
        note(string.format("radio stayed on 0x%08X", now))
        label_until = 0
    end
end

-- ---------------------------------------------------------------- main
-- The phone's own state (-1 = away). _IS_PED_MOBILE_PHONE_ACTIVE turns false again while
-- the home screen is still open, so it cannot be used for this.
local PHONE_AWAY, PHONE_SCREEN = -1, 9 -- 9 = home screen and apps; calls have their own states
local PHONE_COMING = -2 -- ours: the phone is in use, but the game gives no state (yet)
local COMING_S = 0.4
local task_since: number? = nil
local task_had_state = false
-- Taken out for a message, the phone opens straight in the chats, and its state stays -1 all the
-- time (seen live: the wheel changed guns there). Only the ped's phone task tells of it. The task
-- also runs on for a moment after the state is over; that is the phone being put away.
-- Is the phone's screen up? Read from the game's own list of screens (build 1.0.2.1, read only):
-- the phone state can be -1 or run ahead of what is on screen. Nil when it cannot be read.
-- These reads are slow (measured in Tequila native: 4 ms for the byte, 7 ms for the list), so ask
-- only while the phone may be out, never on every tick. The answer is kept for KEEP_S.
local screen_up: () -> boolean?
do
    local LIST, PHONE_APP, UP = 0x0999ABD8, 0xC44A10D7, 2
    local KEEP_S, RETRY_S, NEW_S = 0.25, 5.0, 2.0
    local base: number? = nil
    local app: number? = nil
    local looked, asked, read_at = -100.0, -100.0, -100.0
    local answer: boolean? = nil
    local function pointer(at: number): number
        local b = vise.memory.read(at, 8) :: buffer
        local p = buffer.readu32(b, 0) + buffer.readu32(b, 4) * 4294967296
        assert(p > 65536 and p < 140737488355328)
        return p
    end
    local function find()
        if base == nil then
            local raw: any = vise.native.call("VISE::_GAME_IMAGE_BASE", "->u64")
            base = assert(tonumber(raw))
        end
        local list = pointer((base :: number) + LIST)
        local rows = pointer(list + 0x20)
        local count = math.min(buffer.readu16(vise.memory.read(list + 0x28, 2) :: buffer, 0), 64)
        local b = vise.memory.read(rows, count * 16) :: buffer
        for i = 0, count - 1 do
            if buffer.readu32(b, i * 16) == PHONE_APP then
                app = pointer(rows + i * 16 + 8)
                return
            end
        end
    end
    function screen_up(): boolean?
        local now = vise.time.clock()
        if now - asked > NEW_S then
            app, looked, read_at = nil, -100.0, -100.0 -- taken out again: look it up afresh
        end
        asked = now
        if now - read_at < KEEP_S then
            return answer
        end
        read_at, answer = now, nil
        if app == nil then
            if now - looked < RETRY_S then
                return nil
            end
            looked = now
            pcall(find)
        end
        if app ~= nil then
            local ok, b = pcall(vise.memory.read, (app :: number) + 0x3A, 1)
            if ok and b ~= nil then
                answer = buffer.readu8(b :: buffer, 0) == UP
            else
                app = nil
            end
        end
        return answer
    end
end
local function phone_state(ped: string): number
    local state = call("MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", ped)
    if type(state) == "number" and state ~= PHONE_AWAY then
        task_had_state = true
        return state
    end
    if call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", ped, false) ~= true then
        task_since, task_had_state = nil, false
        return PHONE_AWAY
    end
    local up = screen_up()
    if up ~= nil then
        return if up then PHONE_SCREEN else PHONE_AWAY
    elseif task_had_state then
        return PHONE_AWAY
    end
    local now = vise.time.clock()
    local since = task_since or now
    task_since = since
    return if now - since >= COMING_S then PHONE_SCREEN else PHONE_COMING
end
local function busy(ped: string, radio: boolean): string?
    if vise.time.clock() < scene_until then
        return "scene"
    elseif call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) == true then
        return "dead"
    elseif vise.input.is_down("TAB") or call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, OPEN_WHEEL) == true then
        return "weapon wheel open"
    elseif phone_state(ped) ~= PHONE_AWAY then
        return "phone"
    elseif radio then
        return nil
    elseif call("CAMERA::IS_GAMEPLAY_CAM_RENDERING", "->b") == false then
        return "cutscene"
    elseif call("WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED", "h,u32->b", ped, 0) == true then
        return "the game does not allow weapon changes here"
    end
    return nil
end

-- ---------------------------------------------------------------- scopes
-- Aiming through a scope the wheel zooms. The game zooms on the left stick (read from its live
-- control table: SNIPER_ZOOM_IN_ONLY / OUT_ONLY = stick up / down, the SECONDARY pair = D-pad; the
-- plain SNIPER_ZOOM_IN / OUT are not mapped at all). A notch holds the input until the picture
-- has zoomed by one step, and the first notch finds out which of these the game takes.
local scope_tick: (hand: number, steps: number) -> boolean
do
    local SNIPERS = { [0xF6F083A9] = true, [0x2F824957] = true, [0x13A8DC79] = true, [0x3DB03763] = true, [0xC4E9D4ED] = true }
    local SCOPE_FOV = 35 -- seen live: scope 25.9 and 12.3, iron sights 42 to 50
    local COMING = 0.5 -- a sniper rifle on its way to the eye: notches wait for the scope
    local STEP, HOLD_S = 1.15, 0.3
    local OWED = 4
    local AXIS = vise.joaat("INPUT_SNIPER_ZOOM")
    local WAYS: { { any } } = { -- zoom in: input, value; zoom out: input, value
        { vise.joaat("INPUT_SNIPER_ZOOM_IN_ONLY"), 1, vise.joaat("INPUT_SNIPER_ZOOM_OUT_ONLY"), 1 },
        { AXIS, -1, AXIS, 1 },
        { AXIS, 1, AXIS, -1 },
        { vise.joaat("INPUT_SNIPER_ZOOM_IN_SECONDARY"), 1, vise.joaat("INPUT_SNIPER_ZOOM_OUT_SECONDARY"), 1 },
    }
    type Push = { closer: boolean, way: number, from: number, at: number }
    local push: Push? = nil
    local owed = 0 -- notches still to do, closer positive
    local way: number? = nil -- the one that works
    local zooms: { [number]: boolean } = {} -- weapons seen zooming
    local dead: { [string]: boolean } = {} -- weapon, zoom and direction without an effect
    -- Seen live: turned back at the end of the zoom, the first press did nothing and the next one worked.
    local last_closer: boolean? = nil
    local retried, rest_until = false, 0.0
    local aim_since: number? = nil
    local last_at, last_fov = -100.0, 0.0
    local function key(hand: number, fov: number, closer: boolean): string
        return string.format("%X:%d:%s", hand, math.floor(fov + 0.5), if closer then "in" else "out")
    end
    local function finish(hand: number, p: Push, fov: number)
        if way ~= p.way then
            way = p.way
            log(string.format("scope: zoom input %d works", p.way))
        end
        zooms[hand] = true
        last_closer, retried = p.closer, false
        note(string.format("scope: zoom %.1f -> %.1f", p.from, fov))
        push = nil
        owed -= if p.closer then 1 else -1
    end
    local function follow(hand: number, p: Push, fov: number, now: number)
        local change = if p.closer then p.from / fov else fov / p.from
        if change >= STEP then
            finish(hand, p, fov)
        elseif now - p.at > HOLD_S then
            if change > 1.03 then
                finish(hand, p, fov) -- the last bit before the end
            elseif way == nil and p.way < #WAYS then
                p.way, p.from, p.at = p.way + 1, fov, now
            elseif way ~= nil and last_closer ~= nil and last_closer ~= p.closer and not retried then
                retried, push, rest_until = true, nil, now + 0.1
                note("scope: no answer after turning back, once more")
            else
                push, owed = nil, 0
                last_closer, retried = p.closer, false
                dead[key(hand, fov, p.closer)] = true
                note(string.format("scope: 0x%08X no further %s at %.1f", hand, if p.closer then "in" else "out", fov))
            end
        end
    end
    -- True while the wheel belongs to the scope.
    function scope_tick(hand: number, steps: number): boolean
        local now = vise.time.clock()
        local fov = call("CAMERA::GET_FINAL_RENDERED_CAM_FOV", "->f32")
        local aiming = opt.scope and hand ~= UNARMED and hand ~= 0 and type(fov) == "number" and fov > 0.5
            and (call("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", 0) == true or (last_fov <= SCOPE_FOV and call("CAMERA::IS_AIM_CAM_ACTIVE", "->b") == true))
        if not aiming or now - last_at > 0.4 then
            push, owed, aim_since = nil, 0, nil
        end
        local still = math.abs(fov or 0) > 0 and math.abs(fov - last_fov) < 0.01 * fov
        last_at, last_fov = now, if aiming then fov else 100
        if not aiming then
            return false
        end
        local since = aim_since or now
        aim_since = since
        if fov > SCOPE_FOV then
            push = nil
            if SNIPERS[hand] and now - since < COMING then
                owed = math.clamp(owed - steps, -OWED, OWED)
                return true
            end
            owed = 0
            return false
        end
        -- A scope that moves in neither direction has no zoom: the wheel keeps switching guns there.
        if not SNIPERS[hand] and not zooms[hand] and dead[key(hand, fov, true)] and dead[key(hand, fov, false)] then
            return false
        end
        if steps ~= 0 then
            if (steps < 0) ~= (owed > 0) then
                owed = 0
                push = nil
            end
            owed = math.clamp(owed - steps, -OWED, OWED)
        end
        if push ~= nil then
            follow(hand, push :: Push, fov, now)
        elseif owed ~= 0 and still and now >= rest_until then
            push = { closer = owed > 0, way = way or 1, from = fov, at = now }
        end
        if push ~= nil then
            local p = push :: Push
            local w = WAYS[p.way]
            call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, if p.closer then w[1] else w[3], if p.closer then w[2] else w[4])
        end
        return true
    end
end

-- The phone reads these; the arrow keys, Enter and Backspace arrive as the same ones.
local PHONE_LEFT, PHONE_RIGHT = vise.joaat("INPUT_GAME_MENU_LEFT"), vise.joaat("INPUT_GAME_MENU_RIGHT")
local PHONE_UP, PHONE_DOWN = vise.joaat("INPUT_GAME_MENU_UP"), vise.joaat("INPUT_GAME_MENU_DOWN")
local PHONE_SELECT, PHONE_BACK = vise.joaat("INPUT_GAME_MENU_ACCEPT"), vise.joaat("INPUT_GAME_MENU_CANCEL")
local PHONE_OPTION = vise.joaat("INPUT_GAME_MENU_OPTION") -- Space on the home screen: the Reminders list
-- What the mouse buttons would do besides.
local PHONE_MUTED = { vise.joaat("INPUT_ATTACK"), vise.joaat("INPUT_AIM"), vise.joaat("INPUT_INTERACT_LOCKON"), vise.joaat("INPUT_VEH_AIM"), vise.joaat("INPUT_VEH_ATTACK") }
local PRESS_TICKS, GAP_TICKS = 2, 2 -- the game must see each press start and end
local PHONE_SETTLE_S = 0.3 -- a click from before the phone was up is not for it
local presses: { number } = {}
local press_ticks, gap_ticks = 0, 0
local phone_since: number? = nil
local app_open = false -- an app is on the phone, not the home screen
local touched = false -- an icon had the focus, or something was selected, since the home screen came up
local home_known = false -- VISE has seen a home screen in this game
local select_at = -100.0 -- when something was last selected on the home screen
local held_app: number? = nil -- an open add-on app whose home icon still counts as focused
local depth = 0 -- how far the clicks have gone in from the home screen: an app, a page in it
local by_clicks, blind_told = false, false -- VISE cannot tell home screen and app apart: go by what the player opens and closes
local key_select, key_back, own_press_at = false, false, -100.0
-- With a reminder waiting, the home screen comes up with the Reminders card selected, above the icons. Right and
-- left do nothing there, only down leads to the first icon. VISE reports no focus then, or takes the first icon as
-- focused (measured live). So the first notch is checked: when it moved no icon, the way is down.
type Probe = { down: boolean, from: number?, at: number, since: number? }
local probe: Probe? = nil
local icons_sure = false -- an icon has really had the focus since the phone came up
local PROBE_S, READY_S = 0.12, 1.2 -- the phone takes no input in its first moment
local fill_seen: number? = nil -- VISE's count of home screens filled
local filled_at, away_since = -100.0, -50.0 -- the last one, and when the phone was last put away
local phone_was_out = false
-- Apps past the first 16 are on further pages of the home screen. VISE turns them on the real
-- Down key in the bottom row and Up in the top row, not on the game's inputs, so the DLL presses it.
type Turn = { from: number, forward: boolean, till: number, lost: number? }
local turning: Turn? = nil
local TURN_S = 2.0
-- Notches wait here, down positive, until the phone has taken the ones before.
local OWED_MAX = 8
local owed = 0
local click_waits = false -- a left click made while notches were still owed
type Expect = { from: number?, to: number, since: number? }
local expect: Expect? = nil -- where the last press should put the focus
local ARRIVE_S = 0.15
local kit_page = false -- a phone-kit web page is on the phone; it has its own controls
pcall(function()
    vise.events.on("phone_kit.to_host", function(p: any)
        if type(p) == "table" and (p.t == "open" or p.t == "close") then
            kit_page = p.t == "open"
        end
    end)
end)

-- VISE's phone part can be ready and still never find the home screen (a player on Tequila 1.0). A phone opened by a
-- message as the first thing in a session looks the same. So it is remembered whether this launcher ever showed a home
-- screen: if not, or once the phone was out without one, the clicks decide.
local home_ever = vise.storage.get("home") == true
local outs_unseen = 0
local function home_unseen(): boolean
    return not home_known and (fill_seen or 0) == 0 and (not home_ever or outs_unseen > 0)
end

local function phone_drop()
    if phone_since ~= nil and not home_known and (fill_seen or 0) == 0 then
        outs_unseen += 1
    end
    phone_since, press_ticks, gap_ticks = nil, 0, 0
    app_open, touched, select_at, held_app, depth = false, false, -100, nil, 0
    turning, owed, click_waits, expect = nil, 0, false, nil
    probe, icons_sure = nil, false
    table.clear(presses)
end
-- Every tick: was a home screen filled since the phone was last put away?
local function watch_home(ped: string)
    local now = vise.time.clock()
    local is_out = phone_state(ped) ~= PHONE_AWAY
    if phone_was_out and not is_out then
        away_since = now
    end
    phone_was_out = is_out
    local ui: any = (vise :: any).gameui
    local phone: any = if type(ui) == "table" then ui.phone else nil
    if type(phone) ~= "table" or phone.screen_state == nil then
        return
    end
    local ok, s = pcall(phone.screen_state)
    local fills = if ok and type(s) == "table" then s.home_fill_generation else nil
    if type(fills) == "number" and fills ~= fill_seen then
        if fill_seen ~= nil then
            filled_at = now
        end
        fill_seen = fills
    end
    if not home_ever and (home_known or (fill_seen or 0) > 0) then
        home_ever = true
        pcall(vise.storage.set, "home", true)
    end
end
-- True when the phone's screen takes the wheel and the clicks.
local function phone_takes(ped: string): boolean
    local state = phone_state(ped)
    if state == PHONE_AWAY then
        kit_page = false
    end
    return opt.phone and state == PHONE_SCREEN and not kit_page and vise.time.clock() >= scene_until
        and call("MOBILE::_IS_CELL_CAM_ACTIVE_FOR_PED", "h->b", ped) ~= true
end
-- Home screen or app? Measured in the game: VISE's selected_app names the focused icon and
-- finds none 0.5 to 1.5 s after an app opens, until the player is back. But it also finds none
-- on a home screen where nothing was moved yet, and nothing else tells the two apart, so
-- there the player's own select press has to.
-- An add-on app may keep the focus events of its own page to itself (VISF's Fappages does).
-- Then its home icon counts as focused all the time the app is open, so a selected add-on icon
-- means "in the app" until the player goes back or the focus moves to another icon.
-- VISE's phone part can be missing: it switches itself off where a launcher has changed the game code it
-- checks (reported for LMB 0.9.1, Clancy and Coroq). Then is_open is always false, the fill count stays 0
-- and selected_app answers "not_supported", which must not be taken for an open app.
local function vise_blind(phone: any): boolean
    if type(phone) ~= "table" or phone.selected_app == nil then
        return true
    end
    local ok, app, why = pcall(phone.selected_app)
    return not ok or (type(app) ~= "table" and (why == "not_supported" or why == "game ui bridge unavailable"))
end
local APP_LOAD_S = 2
local function in_app(now: number): boolean
    local ui: any = (vise :: any).gameui
    local phone: any = if type(ui) == "table" then ui.phone else nil
    by_clicks = vise_blind(phone)
    if by_clicks then
        if not blind_told then
            blind_told = true
            log("phone: VISE does not see the home screen here, going by clicks")
        end
        return depth > 0
    end
    if phone.is_open ~= nil then
        local ok, home = pcall(phone.is_open)
        if ok and home == true then
            home_known = true
        elseif ok and filled_at >= away_since then
            -- There is a home screen, but VISE has lost it: the phone was taken out again within
            -- about 1.5 s, and the old screen's late end was taken for the new one's (VISE 1.2.0,
            -- its pull request 582). Only the player's own clicks are left to go by.
            by_clicks = true
            return depth > 0
        elseif ok and home_unseen() then
            by_clicks = true
            if not blind_told then
                blind_told = true
                log("phone: VISE has not found the home screen here, going by clicks")
            end
            return depth > 0
        elseif ok and (home_known or fill_seen ~= nil) then
            -- Opened straight in an app, by a message for example. A home screen is registered before
            -- the phone is up (seen live), so this also holds for the first time the phone is out.
            touched = false
            return true
        end
    end
    local ok, app, why = pcall(phone.selected_app)
    if ok and type(app) == "table" then
        touched = true
        if now - select_at < APP_LOAD_S then
            held_app = if app.custom == true then app.id else nil
            return true
        elseif held_app ~= app.id then
            held_app = nil
        end
        return held_app ~= nil
    elseif ok and why == "not_found" then
        return touched
    end
    return ok and app_open -- the home screen is just being filled: as before
end
local function press(action: number, times: number)
    for _ = 1, times do
        if #presses < 4 then
            table.insert(presses, action)
        end
    end
end
-- The home screen's page, its number of pages, its icons and the focused one (all from 0).
local function home_page(): (number?, number, number, number?)
    local ui: any = (vise :: any).gameui
    local phone: any = if type(ui) == "table" then ui.phone else nil
    if type(phone) ~= "table" or phone.home_status == nil or phone.home_apps == nil then
        return nil, 0, 0, nil
    end
    local ok, s = pcall(phone.home_status)
    local ok2, rows = pcall(phone.home_apps)
    if not ok or not ok2 or type(s) ~= "table" or type(rows) ~= "table" then
        return nil, 0, 0, nil
    end
    local ok3, app = pcall(phone.selected_app)
    return s.page_index, s.page_count, #rows, if ok3 and type(app) == "table" then app.slot else nil
end
-- The wheel goes past the last or first icon: asks the DLL for the page key.
local function ask_page(page: number, forward: boolean, now: number): boolean
    local ok, old = pcall(vise.storage.get, "turn")
    local count = if ok and type(old) == "string" then tonumber(string.match(old, "^%d+")) else nil
    if not pcall(vise.storage.set, "turn", string.format("%d:%s", ((count or 0) + 1) % 1000000, if forward then "d" else "u")) then
        return false
    end
    turning = { from = page, forward = forward, till = now + TURN_S, lost = nil }
    note(if forward then "phone: next page" else "phone: page before")
    return true
end
-- Has the focus arrived where the last press sent it? Else a fast spin would run past the edge.
local function arrived(now: number): boolean
    local e = expect
    if e == nil then
        return true
    end
    local _, _, _, slot = home_page()
    local since = e.since or now
    e.since = since
    if slot == e.to or (e.from ~= nil and slot ~= nil and slot ~= e.from) or now - since > ARRIVE_S then
        expect = nil
        return true
    end
    return false
end
-- One of the notches still owed becomes a press, or a page turn.
local function take_step(now: number)
    local forward = owed > 0
    local one = if forward then 1 else -1
    if app_open then
        owed -= one
        note("phone: up / down in an app")
        press(if forward then PHONE_DOWN else PHONE_UP, 1)
        return
    end
    local page, pages, icons, slot = home_page()
    local at_end = slot ~= nil and slot == (if forward then icons - 1 else 0)
    owed -= one
    if at_end and can_turn and page ~= nil and (if forward then page + 1 < pages else page > 0) and ask_page(page, forward, now) then
        return
    end
    note("phone: left / right on the home screen")
    if slot ~= nil and slot > 0 then
        icons_sure = true
    elseif forward and (not icons_sure or slot == nil) and not by_clicks and page ~= nil then
        press(PHONE_RIGHT, 1)
        probe = { down = false, from = slot, at = now, since = nil }
        return
    end
    press(if forward then PHONE_RIGHT else PHONE_LEFT, 1)
    if at_end then
        owed = 0 -- nothing further that way
    elseif slot ~= nil then
        expect = { from = slot, to = slot + one, since = nil }
    end
end
-- True while it is still open whether the first notch reached the icons.
local function probing(now: number): boolean
    local p = probe
    if p == nil then
        return false
    end
    local up_at = phone_since or now
    local _, _, _, slot = home_page()
    local since = p.since or now
    p.since = since
    if slot ~= nil and slot > 0 then
        if p.down then
            press(PHONE_UP, 1) -- it was on the icons after all: back up the row
            expect = { from = nil, to = 0, since = nil }
        end
    elseif slot == 0 and p.from == nil and p.at - up_at >= READY_S then
        -- the focus has just come to the first icon
    elseif now - since < PROBE_S then
        return true
    elseif not p.down then
        if p.at - up_at >= READY_S then
            note("phone: on the Reminders card, down to the icons")
            press(PHONE_DOWN, 1)
            probe = { down = true, from = slot, at = now, since = nil }
        elseif now - up_at >= READY_S then
            press(PHONE_RIGHT, 1) -- the first one may have come too early
            probe = { down = false, from = slot, at = now, since = nil }
        end
        return true
    end
    probe, icons_sure = nil, true
    return false
end
-- On a further page, Up in the top row is VISE's key for the page before. With a reminder waiting the game takes the
-- same press to go up to the Reminders card; VISE then sees the focus move and does not turn, so there was no way
-- back to the first page. The game does not get Up there. VISE reads the key itself and is not affected.
local function keep_up_for_page()
    local ui: any = (vise :: any).gameui
    local phone: any = if type(ui) == "table" then ui.phone else nil
    if type(phone) ~= "table" or phone.home_status == nil or phone.selected_app == nil then
        return
    end
    local ok, s = pcall(phone.home_status)
    if not ok or type(s) ~= "table" or type(s.page_index) ~= "number" or s.page_index <= 0 then
        return
    end
    local ok2, app = pcall(phone.selected_app)
    if ok2 and type(app) == "table" and type(app.slot) == "number" and app.slot < 4 then
        call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, PHONE_UP, false)
    end
end
-- VISE keeps the column. The wheel goes on from the first icon, or back from the last.
local function turn_wait(turn: Turn, now: number)
    local page, _, icons, slot = home_page()
    if page ~= nil and page ~= turn.from and slot ~= nil then
        press(if turn.forward then PHONE_LEFT else PHONE_RIGHT, math.min(if turn.forward then slot else icons - 1 - slot, 3))
        turning, expect = nil, { from = nil, to = if turn.forward then 0 else icons - 1, since = nil }
        return
    end
    local lost = if page == turn.from and slot == nil then turn.lost or now else nil
    turn.lost = lost
    if now > turn.till or (lost ~= nil and now - lost > 0.4) then
        note(if lost ~= nil then "phone: the page did not turn, the focus left the icons" else "phone: the page did not turn")
        if lost ~= nil and not turn.forward then
            press(PHONE_DOWN, 1) -- from the Reminders card back to the icons
        end
        turning, touched, owed, click_waits = nil, false, 0, false
    end
end
local function phone_tick(steps: number)
    local now = vise.time.clock()
    if phone_since == nil then
        phone_since = now
        note("phone: wheel and mouse control it")
        local ui: any = (vise :: any).gameui
        if not task_had_state and (home_unseen() or vise_blind(if type(ui) == "table" then ui.phone else nil)) then
            depth = 2 -- opened by a message, straight in a chat: back, back, home
        end
    end
    for _, action in PHONE_MUTED do
        call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
    end
    local was_open = app_open
    if turning ~= nil then
        app_open = false
        turn_wait(turning :: Turn, now)
    else
        app_open = in_app(now)
    end
    if not app_open and not by_clicks then
        keep_up_for_page()
    end
    if app_open ~= was_open then
        owed, expect, probe = 0, nil, nil -- they were meant for the other screen
    end
    if not app_open then
        depth = 0
    elseif depth == 0 then
        depth = 1
    end
    -- The Reminders list has no focused icon, just like a home screen where nothing was moved yet:
    -- only the key that opens it tells. If it does not open, the icon's focus soon says so.
    if not app_open and turning == nil and call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, PHONE_OPTION) == true then
        touched, depth = true, 1
    end
    -- The player's own keys (Enter, Backspace) count like the clicks. This script's presses read the same.
    local sel = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, PHONE_SELECT) == true
    local back = call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, PHONE_BACK) == true
    if by_clicks and now - own_press_at > 0.25 then
        if sel and not key_select then
            depth = math.min(depth + 1, 2)
        elseif back and not key_back then
            depth = math.max(depth - 1, 0)
        end
    end
    key_select, key_back = sel, back
    -- Asked every tick, so that an old click is not found later.
    local left, right = vise.input.just_pressed("LMB"), vise.input.just_pressed("RMB")
    if left and pointer_visible then
        log("phone: click ignored: mouse pointer visible")
    end
    if turning ~= nil then
        left, right = false, false
    elseif pointer_visible then
        left = false -- it may be for a menu; going back is safe, and the player must get out
    end
    if (left or right) and now - (phone_since :: number) < PHONE_SETTLE_S then
        log("phone: click ignored: the phone has just come up")
    end
    if now - (phone_since :: number) >= PHONE_SETTLE_S then
        if steps ~= 0 then
            if (steps > 0) ~= (owed > 0) then
                owed = 0 -- turned the other way: the rest is not wanted any more
            end
            owed = math.clamp(owed + steps, -OWED_MAX, OWED_MAX)
        end
        if right then
            owed, click_waits, probe = 0, false, nil
        elseif left then
            click_waits = true
        end
        if turning == nil and #presses == 0 and gap_ticks == 0 and not probing(now) and arrived(now) and owed ~= 0 then
            take_step(now)
        end
        left = click_waits and owed == 0 and turning == nil and probe == nil
        if left then
            click_waits = false
            note("phone: select")
            press(PHONE_SELECT, 1)
            depth = math.min(depth + 1, 2)
        end
        if right then
            note("phone: back")
            press(PHONE_BACK, 1)
            depth = math.max(depth - 1, 0)
        end
        if right or call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, PHONE_BACK) == true then
            select_at, held_app = -100, nil
        end
        if not app_open and (left or call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, PHONE_SELECT) == true) then
            touched, select_at = true, now
        end
    end
    if gap_ticks > 0 then
        gap_ticks -= 1
    elseif #presses > 0 then
        if presses[1] == PHONE_SELECT or presses[1] == PHONE_BACK then
            own_press_at = now
        end
        call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, presses[1], 1)
        press_ticks += 1
        if press_ticks >= PRESS_TICKS then
            table.remove(presses, 1)
            press_ticks, gap_ticks = 0, GAP_TICKS
        end
    end
end

-- phone-kit pages (Leonida Estates). phone-kit takes the phone's buttons from the game and listens
-- to a gamepad only, so with mouse and keyboard there was no sure way out of a page. Its own pad
-- messages do the same: wheel = up / down, left click = A, right click = B. Holding right click or
-- Backspace closes the page through phone-kit's own exit message, which also works when the page hangs.
local kit_tick: (steps: number) -> ()
local kit_drop: () -> ()
do
    local HOLD_S = 0.6
    local since: number? = nil
    local held_since: number? = nil
    local left_over = 0
    local function pad(button: string)
        pcall(vise.events.emit, "phone_kit.to_host", { t = "pad", b = button })
    end
    function kit_drop()
        since, held_since, left_over = nil, nil, 0
    end
    function kit_tick(steps: number)
        local now = vise.time.clock()
        if since == nil then
            since = now
            note("phone: wheel and mouse control a phone-kit page")
        end
        for _, action in PHONE_MUTED do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
        end
        local left, right = vise.input.just_pressed("LMB"), vise.input.just_pressed("RMB")
        if pointer_visible or now - (since :: number) < PHONE_SETTLE_S then
            held_since, left_over = nil, 0
            return
        end
        if steps ~= 0 then
            if (steps > 0) ~= (left_over > 0) then
                left_over = 0
            end
            left_over = math.clamp(left_over + steps, -OWED_MAX, OWED_MAX)
        end
        if right then
            left_over = 0
            pad("b")
        elseif left_over ~= 0 then
            pad(if left_over > 0 then "down" else "up")
            left_over -= if left_over > 0 then 1 else -1
        end
        if left then
            pad("a")
        end
        if vise.input.is_down("RMB") or vise.input.is_down("BACKSPACE") then
            local from = held_since or now
            held_since = from
            if now - from >= HOLD_S then
                held_since = nil
                log("phone: page closed by holding back")
                pcall(vise.events.emit, "phone_kit.host", { t = "exit" })
            end
        else
            held_since = nil
        end
    end
end

-- LMB only: tells the DLL whether this script handles the wheel, and how far it has counted.
local handles_wheel = false
local told, told_at, told_own = "", -100.0, false
local function tell_dll()
    if not in_lmb then
        return
    end
    local state = (if handles_wheel then "1:" else "0:") .. string.format("%d", notches_seen)
    local now = vise.time.clock()
    if state ~= told and (handles_wheel ~= told_own or now - told_at > 0.2) then
        told, told_at, told_own = state, now, handles_wheel
        pcall(vise.storage.set, "lmb", state)
    end
end

-- True while the game stands still or this script has just missed a moment (pause menu, loading).
local last_clock, last_timer, still_since = -1.0, -1, 0.0
local function paused(): boolean
    local now, timer = vise.time.clock(), call("MISC::GET_GAME_TIMER", "->i32")
    local gap = last_clock >= 0 and now - last_clock > 0.75
    if timer ~= last_timer then
        still_since = now
    end
    last_clock, last_timer = now, timer
    return gap or (type(timer) == "number" and now - still_since > 0.3)
end

local started, dll_told = false, false
local in_seat = false
local started_at = 0.0
local function main_tick(_dt: number)
    if not started then
        started, started_at = true, vise.time.clock()
        log(string.format("ready (%s, weapons %s, radio in vehicles %s, phone %s)", VERSION,
            if opt.weapons then "ON" else "OFF", if opt.radio then "ON" else "OFF", if opt.phone then "ON" else "OFF"))
    end
    if bridge ~= nil then
        bridge:poll()
        if bridge:is_dirty() then
            bridge:sync()
        end
    end
    local steps = wheel_steps()
    if steps == nil or not hook_ready then
        if not dll_told and vise.time.clock() - started_at > 20 then
            dll_told = true
            log(if steps == nil then "WheelSwitch.dll is not loaded: the wheel is not used" else "WheelSwitch.dll found no game window")
        end
        return
    end
    if dll_told or last_note == "" then
        dll_told = false
        note(if in_lmb then "wheel reader connected (Larp More Better)" else "wheel reader connected")
    end
    if paused() then
        return -- turned in a menu: not meant for weapons or radio
    end
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if type(ped) ~= "string" or not vise.native.handle_valid(ped) then
        return
    end
    local seated = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) == true
    in_seat = seated
    watch_home(ped)
    if phone_takes(ped) then
        handles_wheel, want = true, nil
        for _, action in ACTIONS do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
        end
        phone_tick(if opt.reverse then -steps else steps)
        return
    end
    phone_drop()
    -- A click that neither the phone nor a page of phone-kit gets: say why.
    if not kit_page and (vise.input.just_pressed("LMB") or vise.input.just_pressed("RMB"))
        and phone_state(ped) ~= PHONE_AWAY and screen_up() == true then
        log(string.format("phone: click not taken: state %d, switch %s, camera %s, scene %s", phone_state(ped), tostring(opt.phone),
            tostring(call("MOBILE::_IS_CELL_CAM_ACTIVE_FOR_PED", "h->b", ped)), tostring(vise.time.clock() < scene_until)))
    end
    if opt.phone and kit_page and phone_state(ped) == PHONE_SCREEN and vise.time.clock() >= scene_until then
        handles_wheel, want = true, nil
        for _, action in ACTIONS do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
        end
        kit_tick(if opt.reverse then -steps else steps)
        return
    end
    kit_drop()
    local hand = held(ped)
    if not seated and busy(ped, true) == nil and scope_tick(hand, if opt.reverse then -steps else steps) then
        handles_wheel, want = true, nil
        for _, action in ACTIONS do
            call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
        end
        return
    end
    local gun_out = hand ~= UNARMED and hand ~= 0
    -- In a vehicle the game reports empty hands until the gun is pulled out.
    if not seated then
        gun_at = -100
    elseif gun_out and want ~= UNARMED then
        gun_last, gun_at = hand, vise.time.clock()
    end
    local switching = seated and ((want ~= nil and want ~= UNARMED) or vise.time.clock() - gun_at < GUN_HOLD_S)
    local radio = seated and opt.radio and not ((gun_out or switching) and opt.weapons)
    if not radio and not opt.weapons then
        want = nil
        return -- the wheel is the launcher's
    end
    for _, action in ACTIONS do
        call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
    end
    follow_weapon(ped)
    if seated then
        follow_station(ped)
    else
        check_at = nil
    end
    if steps == 0 and not in_lmb then
        return
    end
    local why = busy(ped, radio)
    handles_wheel = why == nil
    if steps == 0 then
        return
    end
    if opt.reverse then
        steps = -steps
    end
    if why ~= nil then
        note("wheel ignored: " .. why)
        return
    end
    steps = to_steps(steps, if radio then "radio" else "weapon")
    if steps == 0 then
        return
    elseif radio then
        change_station(ped, steps)
    else
        switch_weapon(ped, steps, seated)
    end
end
vise.on_tick(function(dt: number)
    in_seat, handles_wheel = false, false
    main_tick(dt)
    tell_dll()
    label_tick(dt, in_seat)
end)

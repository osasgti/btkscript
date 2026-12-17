-- Creative Growtopia version of btk.lua (Osas BTK Proxy)
-- Changes from the original, following cgt-docs.txt:
--   * No RunThread: it starts a separate sandbox that cannot see this script's
--     tables or functions. Long work is queued as jobs and run by the main loop.
--   * MakeRequest is unavailable inside hooks, so webhooks are queued as jobs.
--   * GetPlayerList -> Client.GetPlayers, GetObjectList -> Client.GetObjects.
--   * ImGui -> retained UI.* controls + OnUI hook.
--   * onworldtouch -> OnInput (PointerDown) + Client.ScreenToWorld.
--     OnInput cannot block the touch, so the click still reaches the game.
--   * ChangeValue("[C] Modfly") -> EditToggle("Ghost Fly").
--   * os.date is not exposed: webhook embeds have no timestamp.
--   * GetPlayerItems -> GetPlayerInfo().backpack.selected.

local scriptEnabled = false
local ID_BLACK = 11550
local ID_BGL = 7188
local ID_DL = 1796
local ID_WL = 242
local ID_GEMS = 112
local ID_BET_BLOCK = 1422
local ID_CHAND = 5640
local START_WEBHOOK = "https://discord.com/api/webhooks/1562412696354168863/3SLl3XTe_lm2JCqBebVtcAGi1o2u5mf6lot2nHH6phK6qADwl9tbBwyefg3b-6QFp6zh"
local INVALID_START_WEBHOOK = "https://discord.com/api/webhooks/1541792771214671934/iJxcqkCdc3-wUgwgBwBDeQZyVdnv9eYUr4AIOs1rXou8WCTwBOEDXJ0nYXSYEA9vXYW3"
local ROOM_WEBHOOK = "https://discord.com/api/webhooks/1541790695025811496/IQ7P7kE6QHXOIEyVxa86GEgq4IFXLfh60k3jUF9n0I5xpVSzcUHgooGusrRbQ-sKOpyK"

local roomCenters = {
    [1] = { x = 50, y = 34 },
    [2] = { x = 50, y = 16 },
    [3] = { x = 36, y = 29 },
    [4] = { x = 64, y = 29 },
    [5] = { x = 36, y = 23 },
    [6] = { x = 64, y = 23 }
}

local shadowFarmPositions = {
    [1] = { x = 44, y = 37 },
    [2] = { x = 56, y = 13 },
    [3] = { x = 33, y = 26 },
    [4] = { x = 67, y = 26 },
    [5] = { x = 30, y = 20 },
    [6] = { x = 70, y = 20 }
}

local MAGPLANT_POS = { x = 50, y = 25 } -- chandelier magplant
local currentRoom = nil
local D1Pos, D2Pos, W1Pos, W2Pos, P1Pos, P2Pos, DonPos, R1Pos, R2Pos, PH = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil

---------------------------------------------------------------------------
-- Job queue (replaces RunThread)
---------------------------------------------------------------------------
local jobs = {}

local function queue(fn)
    jobs[#jobs + 1] = fn
end

local function runJobs()
    while #jobs > 0 do
        local job = table.remove(jobs, 1)
        local ok, err = pcall(job)
        if not ok then LogToConsole("`4[BTK] job error: " .. tostring(err)) end
    end
end

---------------------------------------------------------------------------
-- Client helpers
---------------------------------------------------------------------------
local function players()
    return Client.GetPlayers() or {}
end

local function objects()
    return Client.GetObjects() or {}
end

local function setModfly(enabled)
    EditToggle("Ghost Fly", enabled)
end

local function rect(x1, x2, y1, y2)
    local positions = {}
    for y = y1, y2 do
        for x = x1, x2 do
            table.insert(positions, {x = x, y = y})
        end
    end
    return positions
end

local function positionsForRoom(roomNumber)
    local center = roomCenters[roomNumber]
    local cx, cy = center.x, center.y

    if roomNumber == 2 then
        -- Room 2: display box di x-4 / x+4 (sejajar center) hanya untuk deteksi room.
        -- Bet ditaruh di kotak kuning x-3 / x+3, satu baris di bawah center.
        return {
            check1 = { x = cx - 4, y = cy }, check2 = { x = cx + 4, y = cy },
            d1 = { x = cx - 3, y = cy + 1 }, d2 = { x = cx + 3, y = cy + 1 },
            w1 = { x = cx - 4, y = cy + 1 }, w2 = { x = cx + 4, y = cy + 1 },
            p1 = {{ x = cx - 5, y = cy - 1 }, { x = cx - 4, y = cy - 1 }, { x = cx - 3, y = cy - 1 }},
            p2 = {{ x = cx + 5, y = cy - 1 }, { x = cx + 4, y = cy - 1 }, { x = cx + 3, y = cy - 1 }},
            don = {{ x = cx - 2, y = cy - 3 }, { x = cx - 1, y = cy - 3 }, { x = cx, y = cy - 3 }, { x = cx + 1, y = cy - 3 }, { x = cx + 2, y = cy - 3 }},
            r1 = rect(cx - 6, cx - 3, cy - 1, cy + 1),
            r2 = rect(cx + 3, cx + 6, cy - 1, cy + 1),
            center = { x = cx, y = cy }
        }
    end

    if roomNumber == 1 then
        return {
            d1 = { x = cx - 3, y = cy - 1 }, d2 = { x = cx + 3, y = cy - 1 },
            w1 = { x = cx - 4, y = cy - 1 }, w2 = { x = cx + 4, y = cy - 1 },
            p1 = {{ x = cx - 5, y = cy + 1 }, { x = cx - 4, y = cy + 1 }, { x = cx - 3, y = cy + 1 }},
            p2 = {{ x = cx + 5, y = cy + 1 }, { x = cx + 4, y = cy + 1 }, { x = cx + 3, y = cy + 1 }},
            don = {{ x = cx - 2, y = cy + 3 }, { x = cx - 1, y = cy + 3 }, { x = cx, y = cy + 3 }, { x = cx + 1, y = cy + 3 }, { x = cx + 2, y = cy + 3 }},
            r1 = rect(cx - 6, cx - 3, cy - 2, cy - 1),
            r2 = rect(cx + 3, cx + 6, cy - 2, cy - 1),
            center = { x = cx, y = cy }
        }
    end

    return {
        d1 = { x = cx - 3, y = cy + 1 }, d2 = { x = cx + 3, y = cy + 1 },
        w1 = { x = cx - 4, y = cy + 1 }, w2 = { x = cx + 4, y = cy + 1 },
        p1 = {{ x = cx - 1, y = cy - 1 }, { x = cx - 1, y = cy }, { x = cx - 1, y = cy + 1 }},
        p2 = {{ x = cx + 1, y = cy - 1 }, { x = cx + 1, y = cy }, { x = cx + 1, y = cy + 1 }},
        don = {{ x = cx - 2, y = cy - 3 }, { x = cx - 1, y = cy - 3 }, { x = cx, y = cy - 3 }, { x = cx + 1, y = cy - 3 }, { x = cx + 2, y = cy - 3 }},
        r1 = rect(cx - 6, cx - 3, cy - 1, cy + 1),
        r2 = rect(cx + 3, cx + 6, cy - 1, cy + 1),
        center = { x = cx, y = cy }
    }
end

local function setRoom(roomNumber)
    local positions = positionsForRoom(roomNumber)
    currentRoom = roomNumber
    D1Pos, D2Pos = positions.d1, positions.d2
    W1Pos, W2Pos = positions.w1, positions.w2
    P1Pos, P2Pos, DonPos = positions.p1, positions.p2, positions.don
    R1Pos, R2Pos, PH = positions.r1, positions.r2, positions.center
end

local function safeTile(x, y)
    local ok, tile = pcall(GetTile, x, y)
    if ok then return tile end
    return nil
end

local function detectRoom()
    local world = GetWorld()
    local worldName = world and tostring(world.name or ""):upper() or ""
    if worldName ~= "BTK" and worldName ~= "WIN" then
        return false, "Script was run outside worlds BTK or WIN"
    end

    local player = GetLocal()
    if not player or not player.pos or player.netid == -1 then
        return false, "Local player position was unavailable"
    end

    local playerX = math.floor(player.pos.x / 32)
    local playerY = math.floor(player.pos.y / 32)
    local matchedRoom = nil

    for roomNumber, center in pairs(roomCenters) do
        if playerX == center.x and playerY == center.y then
            matchedRoom = roomNumber
            break
        end
    end

    if not matchedRoom then
        return false, string.format("Player was at (%d, %d), not a room center", playerX, playerY)
    end

    local positions = positionsForRoom(matchedRoom)
    local c1 = positions.check1 or positions.d1
    local c2 = positions.check2 or positions.d2
    local d1 = safeTile(c1.x, c1.y)
    local d2 = safeTile(c2.x, c2.y)
    local validBetBlocks = { [ID_BET_BLOCK] = true, [4994] = true }
    if not d1 or not d2 or not validBetBlocks[d1.fg] or not validBetBlocks[d2.fg] then
        LogToConsole(string.format("`4[BTK DEBUG] Room %d center (%d, %d) - fg di sekitar center:", matchedRoom, playerX, playerY))
        for dy = -3, 3 do
            local row = {}
            for dx = -7, 7 do
                local t = safeTile(playerX + dx, playerY + dy)
                table.insert(row, string.format("%d", t and t.fg or -1))
            end
            LogToConsole(string.format("`0dy %+d: %s", dy, table.concat(row, " ")))
        end
        LogToConsole("`0(kolom dari kiri = dx -7 sampai +7)")
        return false, string.format(
            "BTK layout invalid: bet tiles (%d, %d) and (%d, %d) hold fg %s and %s, expected %d",
            c1.x, c1.y, c2.x, c2.y,
            d1 and tostring(d1.fg) or "nil", d2 and tostring(d2.fg) or "nil", ID_BET_BLOCK
        )
    end

    setRoom(matchedRoom)
    return true
end

local p1BetDL, p2BetDL = 0, 0
local p1Name, p2Name = "nil", "nil"
local p1UserID, p2UserID = 0, 0
local totalPrizeDL = 0
local currentTaxDL = 0
local SPECIAL_LOSER_USER_ID = 777
local winnerSide = nil
local p1Gems, p2Gems = 0, 0
local gameLogs = {}
local dropWin = false
local forcedWinner = nil -- BJ sets the winner instead of comparing gems
local hudFlash = nil -- {side, untilT}: winner flash on the HUD
local gameMode = "BTK" -- "BTK" or "BJ"
local tpClick = false
local pull = false
local kick = false
local spamEnabled = false
local spamRunning = false
local spamMessage = ""
local type25SpamAllowed = false
local nextSpamTime = os.time() + 7
local startWebhookSent = false
local takeRunning = false
local currencyCommandRunning = false
local autoConvertPaused = false
local ignoreCollectedMessages = false
local pendingInventoryChecks = {}

local function resetBet()
    p1BetDL, p2BetDL = 0, 0
    p1Name, p2Name = "nil", "nil"
    p1UserID, p2UserID = 0, 0
    totalPrizeDL = 0
    currentTaxDL = 0
    winnerSide = nil
    p1Gems, p2Gems = 0, 0
    dropWin = false
end

local function inv(id)
    for _, item in ipairs(GetInventory() or {}) do
        if item.id == id then
            return tonumber(item.amount) or 0
        end
    end
    return 0
end

local function inventoryAmount(itemID)
    return inv(itemID)
end

local function cleanName(name)
    local cleaned = tostring(name or "Unknown")
        :gsub("`.", "")
        :gsub("%s*%(%d+%)%s*$", "")
    while cleaned:match("%s*%[[^%]]+%]%s*$") do
        cleaned = cleaned:gsub("%s*%[[^%]]+%]%s*$", "")
    end
    cleaned = cleaned:gsub("%s+[oO][fF]%s+[lL][eE][gG][eE][nN][dD]%s*$", "")
    cleaned = cleaned:gsub("^%s*@+%s*", "")
    return (cleaned:gsub("^%s*(.-)%s*$", "%1"))
end

local function playerNameInArea(area)
    local localPlayer = GetLocal()
    local localNetID = localPlayer and (localPlayer.netid or localPlayer.netID) or nil
    local localUserID = localPlayer and localPlayer.userid or nil

    for _, player in ipairs(players()) do
        local netID = player.netid or player.netID
        if player.pos and netID ~= localNetID and (not localUserID or player.userid ~= localUserID) then
            local playerX = math.floor(player.pos.x / 32)
            local playerY = math.floor(player.pos.y / 32)
            for _, position in ipairs(area or {}) do
                if playerX == position.x and playerY == position.y then
                    return cleanName(player.name), tonumber(player.userid) or 0
                end
            end
        end
    end

    return "nil", 0
end

local function jsonEscape(value)
    return (tostring(value or "")
        :gsub("\\", "\\\\")
        :gsub("\"", "\\\"")
        :gsub("\n", "\\n")
        :gsub("\r", ""))
end

-- Must run on the main worker (not inside a hook): MakeRequest is blocked in callbacks.
local function postWebhook(url, payload)
    local ok, err = pcall(MakeRequest, url, "POST", { ["Content-Type"] = "application/json" }, payload)
    if not ok then LogToConsole("`4[BTK] webhook failed: " .. tostring(err)) end
end

local function sendInvalidStartWebhook(reason)
    local player = GetLocal()
    local world = GetWorld()
    local playerX, playerY = -1, -1
    if player and player.pos then
        playerX = math.floor(player.pos.x / 32)
        playerY = math.floor(player.pos.y / 32)
    end

    local description = string.format(
        "**%s** (`%d`) ran the Manual BTK script from an invalid location.\n\n" ..
        "World: `%s`\nPosition: `(%d, %d)`\nReason: %s",
        cleanName(player and player.name),
        (player and player.userid) or 0,
        (world and world.name) or "Unknown",
        playerX,
        playerY,
        reason or "Unknown"
    )

    local payload = string.format(
        '{"embeds":[{"title":"Invalid Manual BTK Start","description":"%s","color":15548997}]}',
        jsonEscape(description)
    )
    postWebhook(INVALID_START_WEBHOOK, payload)
end

local function sendStartWebhook(bankBGL)
    if startWebhookSent or not currentRoom then return end
    startWebhookSent = true

    local player = GetLocal()
    local description = string.format(
        "**%s** (`%d`) has started the BTK script in Room %d.\n\n" ..
        "<:blc:1282591669883244596> In Inventory: %d\n" ..
        "<:bgl:1327480606136991816> In Inventory: %d\n" ..
        "<a:dl:1435231345839312896> In Inventory: %d\n\n" ..
        "<:bgl:1327480606136991816> In Bank: %d",
        cleanName(player and player.name),
        (player and player.userid) or 0,
        currentRoom,
        inventoryAmount(ID_BLACK),
        inventoryAmount(ID_BGL),
        inventoryAmount(ID_DL),
        bankBGL or 0
    )

    local payload = string.format(
        '{"content":"@everyone","allowed_mentions":{"parse":["everyone"]},"embeds":[{"title":"Manual BTK Started","description":"%s","color":5763719}]}',
        jsonEscape(description)
    )
    postWebhook(START_WEBHOOK, payload)
end

local function formatSmartDL(dl)
    local black = math.floor(dl / 10000)
    local bgl = math.floor((dl % 10000) / 100)
    local d = dl % 100
    local parts = {}
    if black > 0 then table.insert(parts, black .. " BLACK") end
    if bgl > 0 then table.insert(parts, bgl .. " BGL") end
    if d > 0 then table.insert(parts, d .. " DL") end
    return #parts > 0 and table.concat(parts, " ") or "0 DL"
end

-- Dialog theme (border / background RGBA), same idea as Beyond Bot's Proxy.lua
local DIALOG_BORDER = "255,90,170,255"
local DIALOG_BG = "24,20,28,230"

local function CreateDialog(text)
    -- Inject the theme unless the dialog already sets its own colours.
    if not text:find("set_bg_color|", 1, true) then
        text = "set_border_color|" .. DIALOG_BORDER .. "\nset_bg_color|" .. DIALOG_BG .. "\n" .. text
    end
    SendVariantList({[0] = "OnDialogRequest", [1] = text})
end

local function menubar()
    local menuDialog = [[
set_default_color|`o
text_scaling_string|jjjjjjjjjjjjjjjjjjjjjjjjjjjj|
add_label_with_icon|big|`@Osas `0Commands``|left|5770|
add_smalltext|`8Currency drop shortcuts. Type them in chat.|left|
add_spacer|small|
add_label_with_icon|small|`9/wd <amount>  `0Drop World Lock|left|242|
add_label_with_icon|small|`1/dd <amount>  `0Drop Diamond Lock|left|1796|
add_label_with_icon|small|`e/bd <amount>  `0Drop Blue Gem Lock|left|7188|
add_label_with_icon|small|`b/bdl <amount>  `0Drop Black Gem Lock|left|11550|
add_spacer|small|
add_smalltext|`8Converts automatically when you're short.|left|
add_quick_exit||
end_dialog|menud|Close||
]]
    CreateDialog(menuDialog)
end

local function updateBar()
    local dialog = table.concat({
        "set_default_color|`o",
        "text_scaling_string|jjjjjjjjjjjjjjjjjjjjjjjjjjjj|",
        "add_label_with_icon|big|`@Osas `0BTK Proxy``  `8v1.0.7 CGT|left|11550|",
        "add_smalltext|`8Room `0" .. tostring(currentRoom or "?") .. "  `8-  `2[ RUNNING ]|left|",
        "add_spacer|small|",
        "add_label_with_icon|small|`@Balance|left|1368|",
        "add_label_with_icon|small|`b" .. inventoryAmount(ID_BLACK) .. " `0Black Gem Lock|left|" .. ID_BLACK .. "|",
        "add_label_with_icon|small|`e" .. inventoryAmount(ID_BGL) .. " `0Blue Gem Lock|left|" .. ID_BGL .. "|",
        "add_label_with_icon|small|`1" .. inventoryAmount(ID_DL) .. " `0Diamond Lock|left|" .. ID_DL .. "|",
        "add_label_with_icon|small|`9" .. inventoryAmount(ID_CHAND) .. " `0Chandelier|left|" .. ID_CHAND .. "|",
        "add_spacer|small|",
        "add_label_with_icon|small|`2What's new|left|758|",
        "add_smalltext|`8- `0New look for window, chat and dialogs|left|",
        "add_smalltext|`8- `0Live status bar and game table|left|",
        "add_spacer|small|",
        "add_button|menuu|`@Commands|noflags|0|0|",
        "add_quick_exit||",
        "end_dialog|hsj|Close||",
    }, "\n")
    CreateDialog(dialog)
end

local function cLog(str)
    LogToConsole("`0[`@Osas`0] " .. str)
end

local function returnHostPosition()
    if not PH then return end
    -- Raw move packet instead of FindPath (instant, same as the tax move).
    SetLocalPos(PH.x * 32, PH.y * 32)
    SendPacketRaw(false, {
        type = 0,
        x = PH.x * 32,
        y = PH.y * 32,
        px = -1,
        py = -1,
        state = 48
    })
end

local function deployShadowFarm()
    local position = shadowFarmPositions[currentRoom]
    if not position then return false end

    FindPath(position.x, position.y)
    Sleep(700)
    SendPacket(2, "action|dialog_return\ndialog_name|shadowfarm\nbuttonClicked|deploy")
    Sleep(700)
    returnHostPosition()
    Sleep(500)
    return true
end

local function place(x, y)
    SendPacketRaw(false, {
        type = 3,
        value = ID_CHAND,
        px = x,
        py = y,
        x = x * 32,
        y = y * 32
    })
end

local function textoverlay(text)
    SendVariantList({[0] = "OnTextOverlay", [1] = text})
end

local function inventoryValueDL()
    return inv(ID_BLACK) * 10000 + inv(ID_BGL) * 100 + inv(ID_DL)
end

local function takeChandeliers(requiredAmount)
    requiredAmount = math.max(1, tonumber(requiredAmount) or 1)

    if inv(ID_CHAND) >= requiredAmount then
        cLog("`9[MAG] `0Already have " .. inv(ID_CHAND) .. " chandeliers, not going to the magplant")
        if PH then FindPath(PH.x, PH.y) end
        return true
    end

    -- Stand directly above the magplant and wait until we're really there
    -- (FindPath only starts the walk), then wrench it.
    local standX, standY = MAGPLANT_POS.x, MAGPLANT_POS.y - 1
    local function fgAt(x, y)
        local ok, t = pcall(GetTile, x, y)
        return (ok and t) and tostring(t.fg) or "?"
    end
    cLog(string.format("`9[MAG] `0Walking to (%d, %d) above magplant (%d, %d). Magplant tile fg=%s, stand tile fg=%s",
        standX, standY, MAGPLANT_POS.x, MAGPLANT_POS.y, fgAt(MAGPLANT_POS.x, MAGPLANT_POS.y), fgAt(standX, standY)))
    local arrived = false
    for attempt = 1, 30 do -- up to ~6 s
        if attempt == 1 or attempt % 10 == 0 then FindPath(standX, standY) end
        Sleep(200)
        local me = GetLocal()
        if me and me.pos and math.floor(me.pos.x / 32) == standX and math.floor(me.pos.y / 32) == standY then
            arrived = true
            break
        end
    end
    do
        local me = GetLocal()
        local mx = me and me.pos and math.floor(me.pos.x / 32) or -1
        local my = me and me.pos and math.floor(me.pos.y / 32) or -1
        cLog(string.format("`9[MAG] `0%s at (%d, %d)", arrived and "`2Arrived`0" or "`4Stopped`0", mx, my))
    end
    if not arrived then
        textoverlay("`4[ERROR] `0Could not reach the magplant")
        if PH then FindPath(PH.x, PH.y) end
        return inv(ID_CHAND) >= requiredAmount
    end
    Sleep(300)
    SendPacketRaw(false, { type = 3, value = 32, x = MAGPLANT_POS.x * 32, y = MAGPLANT_POS.y * 32, px = MAGPLANT_POS.x, py = MAGPLANT_POS.y, netid = 0, state = 0 })
    Sleep(500)
    SendPacket(2, "action|dialog_return\ndialog_name|magplant_edit\nx|" .. MAGPLANT_POS.x .. "|\ny|" .. MAGPLANT_POS.y .. "|\nbuttonClicked|getRemote")
    for _ = 1, 10 do
        if inv(ID_CHAND) >= requiredAmount then break end
        Sleep(500)
    end
    if PH then FindPath(PH.x, PH.y) end
    return inv(ID_CHAND) >= requiredAmount
end

local function convertDLToBGL()
    while not autoConvertPaused and inv(ID_DL) >= 100 do
        local before = inv(ID_DL)
        SendPacket(2, "action|dialog_return\ndialog_name|telephone\nnum|53785|\nx|" .. PH.x .. "|\ny|" .. PH.y .. "|\nbuttonClicked|bglconvert")
        Sleep(1000)
        if inv(ID_DL) >= before then break end
    end
end

local function convertBGLToBlack()
    while not autoConvertPaused and inv(ID_BGL) >= 100 do
        local beforeBGL = inv(ID_BGL)
        local beforeBlack = inv(ID_BLACK)
        SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bgl")
        Sleep(1000)
        if inv(ID_BGL) >= beforeBGL and inv(ID_BLACK) <= beforeBlack then break end
    end
end

local function convertWLToDL()
    while not autoConvertPaused and inv(ID_WL) >= 100 do
        local before = inv(ID_WL)
        SendPacketRaw(false, {type = 10, value = ID_WL})
        Sleep(600)
        if inv(ID_WL) >= before then break end
    end
end

local function placeChandeliers()
    local tiles = {}
    for _, tile in ipairs(P1Pos) do table.insert(tiles, tile) end
    for _, tile in ipairs(P2Pos) do table.insert(tiles, tile) end

    for _, tile in ipairs(tiles) do
        local worldTile = safeTile(tile.x, tile.y)
        if worldTile and worldTile.fg == 0 then
            if inv(ID_CHAND) <= 0 then return false end
            place(tile.x, tile.y)
            Sleep(300)
        end
    end

    return true
end

local function sendRoomGameWebhook(host, hostID, room, n1, id1, n2, id2, bet1, bet2, g1, g2, winner)
    local description = string.format(
        "Host: **%s** (`%d`)\nRoom: `%d`\nPlayer 1: **%s** (`%d`)\nPlayer 2: **%s** (`%d`)\nBet: `%s` vs `%s`\nGems: `%d - %d`\nWinner: **%s**",
        host, hostID, room, n1, id1, n2, id2, bet1, bet2, g1, g2, winner
    )
    local payload = string.format(
        '{"embeds":[{"title":"Manual BTK Game Log","description":"%s","color":3447003}]}',
        jsonEscape(description)
    )
    postWebhook(ROOM_WEBHOOK, payload)
end

local function refreshLogsUI() end -- defined after UI is built
local setProgress = function() end -- defined after UI is built

local function logGame()
    local winner = "Draw"
    if winnerSide == "left" then
        winner = "Left (P1: " .. p1Name .. ")"
    elseif winnerSide == "right" then
        winner = "Right (P2: " .. p2Name .. ")"
    end
    local mark = winnerSide == "left" and "<" or (winnerSide == "right" and ">" or "=")
    local log = string.format("#%d  %s %d %s %d %s  |  %s",
        #gameLogs + 1, p1Name, p1Gems, mark, p2Gems, p2Name, formatSmartDL(p1BetDL))
    table.insert(gameLogs, 1, log)
    refreshLogsUI()

    -- Snapshot values now; the webhook job runs later from the queue.
    local player = GetLocal()
    local host = cleanName(player and player.name)
    local hostID = (player and player.userid) or 0
    local room = currentRoom or 0
    local n1, id1, n2, id2 = p1Name, p1UserID, p2Name, p2UserID
    local bet1, bet2 = formatSmartDL(p1BetDL), formatSmartDL(p2BetDL)
    local g1, g2 = p1Gems, p2Gems
    queue(function()
        sendRoomGameWebhook(host, hostID, room, n1, id1, n2, id2, bet1, bet2, g1, g2, winner)
    end)
end

local function ngomong(text)
    SendPacket(2, "action|input\n|text|`0[`@Osas`0] " .. text)
end

local function announceCollected(amount, color, name)
    if amount <= 0 then return end
    local msg = "`2[COLLECT] `0Collected `2" .. amount .. " " .. color .. name
    ngomong(msg)
    cLog(msg)
    textoverlay(msg)
end

local function pickupAt(tile)
    for _, o in ipairs(objects()) do
        if math.floor(o.pos.x / 32) == tile.x and math.floor(o.pos.y / 32) == tile.y then
            SendPacketRaw(false, {type = 11, value = o.oid, x = o.pos.x, y = o.pos.y})
        end
    end
end

local function pickupFromList(posList)
    for _, pos in ipairs(posList) do
        pickupAt(pos)
        Sleep(200)
    end
end

local function parseCollectedBet(tile)
    local total = 0
    for _, o in ipairs(objects()) do
        local ox, oy = math.floor(o.pos.x / 32), math.floor(o.pos.y / 32)
        if ox == tile.x and oy == tile.y then
            if o.id == ID_BLACK then total = total + o.amount * 10000
            elseif o.id == ID_BGL then total = total + o.amount * 100
            elseif o.id == ID_DL then total = total + o.amount end
        end
    end
    return total
end

local function getGems(posList)
    local total = 0
    for _, o in ipairs(objects()) do
        if o.id == ID_GEMS then
            local ox, oy = math.floor(o.pos.x / 32), math.floor(o.pos.y / 32)
            for _, pos in ipairs(posList) do
                if ox == pos.x and oy == pos.y then
                    total = total + o.amount
                    break
                end
            end
        end
    end
    return total
end

local function isCollidable(x, y)
    local tile = safeTile(x, y)
    return tile == nil or tile.collidable
end

-- CGT can't face left, so always stand on the LEFT of the display and face
-- right: the drop then lands on the display.
local function drop(x, y)
    local me = GetLocal()
    local lx, ly = math.floor(me.pos.x / 32), math.floor(me.pos.y / 32)
    if math.abs(lx - x) > 8 or math.abs(ly - y) > 8 then return end
    if isCollidable(x, y) or isCollidable(x - 1, y) then return end

    local sx, sy = x - 1, y
    SetLocalPos(sx * 32, sy * 32)
    SendPacketRaw(false, {
        type = 0,
        x = sx * 32,
        y = sy * 32,
        px = -1,
        py = -1,
        state = 32 -- facing right
    })
end

local function dropTaxCurrency(amount)
    local black = math.floor(amount / 10000)
    local remaining = amount % 10000
    local bgl = math.floor(remaining / 100)
    remaining = remaining % 100
    local dl = math.floor(remaining)
    local wl = math.floor((remaining - dl) * 100 + 0.5)

    if black > 0 and inv(ID_BLACK) >= black then
        SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BLACK .. "|\nitem_count|" .. black)
        Sleep(600)
    end

    if bgl > 0 then
        if inv(ID_BGL) < bgl and inv(ID_BLACK) > 0 then
            SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bluegl")
            Sleep(1000)
        end
        if inv(ID_BGL) >= bgl then
            SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BGL .. "|\nitem_count|" .. bgl)
            Sleep(600)
        end
    end

    if dl > 0 then
        if inv(ID_DL) < dl and inv(ID_BGL) > 0 then
            SendPacketRaw(false, {type = 10, value = ID_BGL})
            Sleep(1000)
        end
        if inv(ID_DL) >= dl then
            SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_DL .. "|\nitem_count|" .. dl)
            Sleep(600)
        end
    end

    if wl > 0 then
        if inv(ID_WL) < wl and inv(ID_DL) > 0 then
            SendPacketRaw(false, {type = 10, value = ID_DL})
            Sleep(1000)
        end
        if inv(ID_WL) >= wl then
            SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_WL .. "|\nitem_count|" .. wl)
            Sleep(600)
        end
    end
end

local MAX_DROPPED_STACKS = 20
local ITEMS_PER_STACK = 250
local TAX_ARRIVE_DELAY = 500 -- ms to wait after moving before dropping tax

local function taxCurrencyAmounts(amount)
    local black = math.floor(amount / 10000)
    local remaining = amount % 10000
    local bgl = math.floor(remaining / 100)
    remaining = remaining % 100
    local dl = math.floor(remaining)
    local wl = math.floor((remaining - dl) * 100 + 0.5)

    return {
        [ID_BLACK] = black,
        [ID_BGL] = bgl,
        [ID_DL] = dl,
        [ID_WL] = wl
    }
end

local function donationTileHasSpace(tile, amount)
    local stackCount = 0
    local freeSpaceByItem = {}

    for _, object in ipairs(objects()) do
        local objectX = math.floor(object.pos.x / 32)
        local objectY = math.floor(object.pos.y / 32)
        if objectX == tile.x and objectY == tile.y then
            local objectAmount = tonumber(object.amount) or 0
            stackCount = stackCount + 1
            freeSpaceByItem[object.id] = (freeSpaceByItem[object.id] or 0)
                + math.max(0, ITEMS_PER_STACK - objectAmount)
        end
    end

    for itemID, dropAmount in pairs(taxCurrencyAmounts(amount)) do
        if dropAmount > 0 then
            local amountNeedingNewStacks = math.max(0, dropAmount - (freeSpaceByItem[itemID] or 0))
            stackCount = stackCount + math.ceil(amountNeedingNewStacks / ITEMS_PER_STACK)
            if stackCount > MAX_DROPPED_STACKS then
                return false
            end
        end
    end

    return stackCount <= MAX_DROPPED_STACKS
end

-- Face right (CGT can't face left) at the given tile.
local function faceRightAt(x, y)
    SendPacketRaw(false, {
        type = 0,
        x = x * 32,
        y = y * 32,
        px = -1,
        py = -1,
        state = 32
    })
end

local function tryDonateAt(tile, remainingTax)
    if not donationTileHasSpace(tile, remainingTax) then return remainingTax end

    -- Move with a raw movement packet (same as the prize drop) instead of
    -- FindPath, and move the local avatar too so client and server agree.
    -- Stand on the LEFT of the donation display and face right.
    local tx, ty = tile.x - 1, tile.y
    SetLocalPos(tx * 32, ty * 32)
    faceRightAt(tx, ty)
    Sleep(TAX_ARRIVE_DELAY)

    local player = GetLocal()
    local playerX = player and player.pos and math.floor(player.pos.x / 32) or -1
    local playerY = player and player.pos and math.floor(player.pos.y / 32) or -1

    if playerX == tx and playerY == ty then
        local before = inventoryValueDL() + inv(ID_WL) / 100
        faceRightAt(tx, ty)
        Sleep(300)
        dropTaxCurrency(remainingTax)
        Sleep(1200)
        local after = inventoryValueDL() + inv(ID_WL) / 100
        local dropped = math.max(0, before - after)
        remainingTax = math.max(0, remainingTax - dropped)
    end
    return remainingTax
end

local function donateTaxShare(tax, share)
    if not tax or tax <= 0 then return true end
    if not DonPos then return false end

    local remainingTax = tax * (share or 0.5)
    local epsilon = 0.009

    table.sort(DonPos, function(a, b) return a.x < b.x end)

    -- Second pass handles delayed inventory updates or a tile that became full.
    for _ = 1, 2 do
        for _, tile in ipairs(DonPos) do
            if remainingTax <= epsilon then return true end
            remainingTax = tryDonateAt(tile, remainingTax)
        end
    end

    return remainingTax <= epsilon
end

---------------------------------------------------------------------------
-- Currency drop commands (/bd /wd /bdl /dd)
---------------------------------------------------------------------------
local function cmdDropBGL(amount)
    while inv(ID_BGL) < amount and inv(ID_BLACK) > 0 do
        local beforeBGL = inv(ID_BGL)
        local beforeBlack = inv(ID_BLACK)
        SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bluegl")
        Sleep(350)
        if inv(ID_BGL) <= beforeBGL and inv(ID_BLACK) >= beforeBlack then break end
    end

    if inv(ID_BGL) >= amount then
        Sleep(100)
        SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BGL .. "|\nitem_count|" .. amount)
        Sleep(200)
        local msg = "`2[DROP] `0Dropped `2" .. amount .. " `eBlue Gem Lock"
        ngomong(msg); cLog(msg); textoverlay(msg)
    else
        ngomong("`4[ERROR] `0Not enough `eBGL `0or `bBlack `0to convert.")
    end
end

local function cmdDropWL(amount)
    while inv(ID_WL) < amount and inv(ID_DL) > 0 do
        local before = inv(ID_WL)
        SendPacketRaw(false, {type = 10, value = ID_DL})
        Sleep(600)
        if inv(ID_WL) <= before then break end
    end

    if inv(ID_WL) >= amount then
        SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_WL .. "|\nitem_count|" .. amount)
        local msg = "`2[DROP] `0Dropped `2" .. amount .. " `9World Lock"
        ngomong(msg); cLog(msg); textoverlay(msg)
        Sleep(300)
    else
        ngomong("`4[ERROR] `0Not enough `9WL `0or `1DL`0.")
    end
end

local function cmdDropDL(amount)
    while inv(ID_DL) < amount and inv(ID_BGL) > 0 do
        local before = inv(ID_DL)
        SendPacketRaw(false, {type = 10, value = ID_BGL})
        Sleep(600)
        if inv(ID_DL) <= before then break end
    end

    if inv(ID_DL) >= amount then
        SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_DL .. "|\nitem_count|" .. amount)
        local msg = "`2[DROP] `0Dropped `2" .. amount .. " `1Diamond Lock"
        ngomong(msg); cLog(msg); textoverlay(msg)
        Sleep(300)
    else
        ngomong("`4[ERROR] `0Not enough `1DL `0or `eBGL`0.")
    end
end

local function queueCurrencyCommand(fn, amount)
    if currencyCommandRunning then return end
    currencyCommandRunning = true
    autoConvertPaused = true
    queue(function()
        fn(amount)
        autoConvertPaused = false
        currencyCommandRunning = false
    end)
end

AddHook("OnSendPacket", "manual_drop_and_pull", function(kind, str)
    if not scriptEnabled then return false end
    if not str then return false end

    local cmd, amount = str:match("text|%s*/(%a+)%s*(%d*)")
    amount = tonumber(amount)

    if cmd == "bd" and amount and amount > 0 then
        queueCurrencyCommand(cmdDropBGL, amount)
        return true
    elseif cmd == "wd" and amount and amount > 0 then
        queueCurrencyCommand(cmdDropWL, amount)
        return true
    elseif cmd == "bdl" and amount and amount > 0 then
        SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BLACK .. "|\nitem_count|" .. amount)
        local msg = "`2[DROP] `0Dropped `2" .. amount .. " `bBlack Gem Lock"
        ngomong(msg); cLog(msg); textoverlay(msg)
        return true
    elseif cmd == "dd" and amount and amount > 0 then
        queueCurrencyCommand(cmdDropDL, amount)
        return true
    elseif cmd == "menu" or str:find("buttonClicked|menuu") or str:find("buttonClicked|socialmenu") then
        menubar()
        return true
    end
    return false
end)

---------------------------------------------------------------------------
-- Fast pull / kick / TP click (OnInput replaces onworldtouch)
---------------------------------------------------------------------------
local function fastPlayerAction(worldX, worldY, action)
    local WRENCH_ID = 32
    local MAX_TOUCH_DISTANCE = 24
    local TOUCH_OFFSET_X = 12
    local TOUCH_OFFSET_Y = 10

    local info = GetPlayerInfo()
    local selectedItem = info and info.backpack and tonumber(info.backpack.selected) or 0
    if selectedItem ~= WRENCH_ID then
        pcall(SetItemSelected, WRENCH_ID)
    end

    local localPlayer = GetLocal()
    local localNetID = localPlayer and (localPlayer.netid or localPlayer.netID) or nil
    local target = nil
    local closestDistance = MAX_TOUCH_DISTANCE * MAX_TOUCH_DISTANCE

    for _, player in ipairs(players()) do
        local netID = player.netid or player.netID
        if player.pos and netID and netID ~= localNetID then
            local dx = (player.pos.x + TOUCH_OFFSET_X) - worldX
            local dy = (player.pos.y + TOUCH_OFFSET_Y) - worldY
            local distance = dx * dx + dy * dy
            if distance <= closestDistance then
                target = player
                closestDistance = distance
            end
        end
    end

    if not target then return false end

    local netID = target.netid or target.netID
    local name = target.name or "Unknown"
    if action == "pull" then
        local userID = tonumber(target.userid) or 0
        if userID > 0 then
            pendingInventoryChecks[userID] = { name = cleanName(name), requestedAt = os.time() }
        end
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. netID .. "|\nbuttonClicked|viewinv")
        Sleep(200)
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. netID .. "|\nbuttonClicked|pull")
        ngomong("`9[PULL] `0Gas? `2" .. name)
    else
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. netID .. "|\nbuttonClicked|" .. action)
        ngomong("`4[KICK] `0Kicked `4" .. name)
        textoverlay("`4[KICK] `0" .. name)
    end
    return true
end

local INPUT = Input.GetTypes()

AddHook("OnInput", "tp_click_handler", function(kind, sx, sy)
    if not scriptEnabled then return end
    if kind ~= INPUT.PointerDown then return end
    if not (pull or kick or tpClick) then return end

    local wx, wy = Client.ScreenToWorld(sx, sy)
    if not wx then return end

    local doKick, doPull, doTp = kick, pull, tpClick
    queue(function()
        if doKick and fastPlayerAction(wx, wy, "kick") then return end
        if doPull and fastPlayerAction(wx, wy, "pull") then return end
        if doTp then
            FindPath(math.floor(wx / 32), math.floor(wy / 32))
        end
    end)
end)

AddHook("OnSendPacketRaw", "gate_auto_spam_raw_packet_type", function(packet)
    if not packet then return false end
    local packetType = tonumber(packet.type)
    if packetType == 18 then
        type25SpamAllowed = false
    elseif packetType == 25 then
        type25SpamAllowed = true
    end
    return false
end)

AddHook("OnVariant", "handle_telephone_dialog", function(var)
    if not scriptEnabled then return false end
    if var[0] == "OnConsoleMessage" then
        local console = tostring(var[1] or "")
        if ignoreCollectedMessages and console:find("`oCollected", 1, true) then
            return true
        end
        if console:find("`oCollected", 1, true) then
            local names = {
                {"Black Gem Lock", "`b"},
                {"Blue Gem Lock", "`e"},
                {"Diamond Lock", "`1"},
                {"World Lock", "`9"}
            }
            for _, entry in ipairs(names) do
                local amount = console:match("(%d+)%s+CreativePS%s+" .. entry[1])
                if amount then
                    announceCollected(tonumber(amount) or 0, entry[2], entry[1])
                    return true
                end
            end
        end
    end

    if var[0] == "OnSDBroadcast" then
        cLog("`4#BLOCKED SDB")
        return true
    end

    local dialog = tostring(var[1] or "")
    if var[0] == "OnDialogRequest" and dialog:find("'s Inventory", 1, true) then
        local userID = tonumber(dialog:match("embed_data|userID|(%d+)")) or 0
        local pending = pendingInventoryChecks[userID]
        if pending then
            pendingInventoryChecks[userID] = nil

            local lockAmounts = { [ID_WL] = 0, [ID_DL] = 0, [ID_BGL] = 0, [ID_BLACK] = 0 }
            for itemID, amount in dialog:gmatch("staticframe|(%d+)|([%d,]+)|") do
                itemID = tonumber(itemID)
                if lockAmounts[itemID] ~= nil then
                    lockAmounts[itemID] = lockAmounts[itemID] + (tonumber((amount:gsub(",", ""))) or 0)
                end
            end

            local bankText = dialog:match("Blue Gem Locks in the Bank:%s*([^|\r\n]*)") or ""
            bankText = bankText:gsub("`.", ""):gsub(",", "")
            local bankBGL = tonumber(bankText:match("%d+")) or 0
            local totalBGL = lockAmounts[ID_BGL] + bankBGL
            local totalWL = lockAmounts[ID_BLACK] * 1000000
                + totalBGL * 10000
                + lockAmounts[ID_DL] * 100
                + lockAmounts[ID_WL]
            local balance, denomination, color
            if lockAmounts[ID_BLACK] > 0 then
                balance, denomination, color = string.format("%.2f", totalWL / 1000000), "BLACK", "`b"
            elseif totalBGL > 0 then
                balance, denomination, color = string.format("%.2f", totalWL / 10000), "BGL", "`e"
            elseif lockAmounts[ID_DL] > 0 then
                balance, denomination, color = string.format("%.2f", totalWL / 100), "DL", "`1"
            else
                balance, denomination, color = tostring(totalWL), "WL", "`9"
            end
            local balanceMessage = string.format("`9[BALANCE] `0%s: %s%s %s", pending.name, color, balance, denomination)

            textoverlay(balanceMessage)
            cLog(string.format(
                "%s `0| `bBLACK: %d `0| `eBGL: %d inventory + %d bank `0| `1DL: %d `0| `9WL: %d",
                balanceMessage, lockAmounts[ID_BLACK], lockAmounts[ID_BGL], bankBGL,
                lockAmounts[ID_DL], lockAmounts[ID_WL]
            ))
            return true
        end
    end

    if var[0] == "OnDialogRequest" and dialog:lower():find("bgl bank", 1, true) then
        local found = dialog:match("You have [`%w%s%p]-`%$(%d+)``")
            or dialog:match("%$([%d,]+)%s*BGL")
        local bankBGL = tonumber((tostring(found or "0"):gsub(",", ""))) or 0
        queue(function() sendStartWebhook(bankBGL) end)
        return true
    end

    if var[0] == "OnDialogRequest" and dialog:lower():find("exchange for 100 diamond lock", 1, true) then
        return true
    end

    if var[0] == "OnDialogRequest" and dialog:lower():find("get remote", 1, true) then
        return true
    end
    return false
end)

---------------------------------------------------------------------------
-- Take / Gems / Drop actions
---------------------------------------------------------------------------
local function compressCurrency()
    while inv(ID_DL) >= 100 do
        local beforeDL = inv(ID_DL)
        SendPacket(2, "action|dialog_return\ndialog_name|telephone\nnum|53785|\nx|" .. PH.x .. "|\ny|" .. PH.y .. "|\nbuttonClicked|bglconvert")
        Sleep(500)
        if inv(ID_DL) >= beforeDL then break end
    end

    while inv(ID_BGL) >= 100 do
        local beforeBGL = inv(ID_BGL)
        local beforeBlack = inv(ID_BLACK)
        SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bgl")
        Sleep(500)
        if inv(ID_BGL) >= beforeBGL and inv(ID_BLACK) <= beforeBlack then break end
    end
end

local runBJ -- defined below (BJ section)
local function doTake()
    if totalPrizeDL > 0 then
        ngomong("`4[ERROR] `0A bet is already saved. Press `2Drop `0to finish the game.")
        return
    elseif not currentRoom then
        textoverlay("`4[ERROR] `0Stand on a room center first")
        return
    elseif currencyCommandRunning then
        textoverlay("`4[WAIT] `0Drop command is still running")
        return
    end

    p1Name, p1UserID = playerNameInArea(R1Pos)
    p2Name, p2UserID = playerNameInArea(R2Pos)
    p1BetDL = parseCollectedBet(D1Pos) + parseCollectedBet(W1Pos)
    p2BetDL = parseCollectedBet(D2Pos) + parseCollectedBet(W2Pos)

    if p1BetDL <= 0 or p2BetDL <= 0 then
        totalPrizeDL, currentTaxDL = 0, 0
        textoverlay("`4[ERROR] `0Both players must drop a bet")
        return
    elseif p1BetDL ~= p2BetDL then
        totalPrizeDL, currentTaxDL = 0, 0
        ngomong("`4[ERROR] `0Bets must be equal: `2" .. formatSmartDL(p1BetDL) .. " `0VS `2" .. formatSmartDL(p2BetDL))
        return
    end

    autoConvertPaused = true
    if not takeChandeliers() then
        textoverlay("`4[ERROR] `0Could not take chandeliers from Magplant")
        autoConvertPaused = false
        return
    end

    local expectedTotal = p1BetDL + p2BetDL
    local inventoryBefore = inventoryValueDL()
    ignoreCollectedMessages = true

    local remainingBet = expectedTotal
    setProgress(0, "Taking bets...")
    for _ = 1, 50 do
        pickupAt(D1Pos)
        pickupAt(W1Pos)
        pickupAt(D2Pos)
        pickupAt(W2Pos)
        Sleep(250)

        -- Compress collected currency immediately so a full inventory can
        -- continue taking the remaining stacks.
        compressCurrency()

        remainingBet = parseCollectedBet(D1Pos) + parseCollectedBet(W1Pos)
            + parseCollectedBet(D2Pos) + parseCollectedBet(W2Pos)
        setProgress(1 - remainingBet / expectedTotal, "Taking bets...")
        if remainingBet <= 0 then break end
    end
    setProgress(nil)

    Sleep(300)
    local collectedTotal = inventoryValueDL() - inventoryBefore
    ignoreCollectedMessages = false

    if remainingBet > 0 or collectedTotal ~= expectedTotal then
        totalPrizeDL, currentTaxDL = 0, 0
        textoverlay("`4[ERROR] `0Pickup incomplete: expected `2" .. expectedTotal .. " DL`0, got `4" .. collectedTotal .. " DL`0, left `4" .. remainingBet .. " DL")
    else
        local tax = math.ceil(expectedTotal * 0.05)
        currentTaxDL = tax
        totalPrizeDL = expectedTotal - tax
        pickupFromList(P1Pos)
        pickupFromList(P2Pos)
        Sleep(300)
        local betDisplay = string.format("`2%s `0VS `2%s", formatSmartDL(p1BetDL), formatSmartDL(p2BetDL))
        local prizeDisplay = formatSmartDL(totalPrizeDL)
        local msg = "`9BET: " .. betDisplay .. " `b[TAX: `55%`b] `b[WIN = `c" .. prizeDisplay .. "`b]"
        ngomong(msg); cLog(msg); textoverlay(msg)
        Sleep(300)
        if gameMode == "BJ" then
            autoConvertPaused = false
            takeRunning = false
            runBJ()
        else
            placeChandeliers()
        end
    end
    autoConvertPaused = false
end

-- TEST ONLY: pretend both players bet 10 DL and run the normal Drop.
-- Uses real locks from your inventory (19 DL prize + tax share).
local TEST_BET_DL = 10
local function startTestDrop()
    if takeRunning or totalPrizeDL > 0 or dropWin then
        textoverlay("`4[ERROR] `0Finish the current game first")
        return
    end
    if not currentRoom then
        textoverlay("`4[ERROR] `0Stand on a room center first")
        return
    end
    p1Name, p1UserID = playerNameInArea(R1Pos)
    p2Name, p2UserID = playerNameInArea(R2Pos)
    if p1Name == "nil" then p1Name = "Test P1" end
    if p2Name == "nil" then p2Name = "Test P2" end
    p1BetDL, p2BetDL = TEST_BET_DL, TEST_BET_DL
    local total = p1BetDL + p2BetDL
    currentTaxDL = math.ceil(total * 0.05)
    totalPrizeDL = total - currentTaxDL
    winnerSide = nil
    cLog("`9[TEST] `0Test drop: " .. TEST_BET_DL .. " DL vs " .. TEST_BET_DL .. " DL, prize " .. formatSmartDL(totalPrizeDL))
    textoverlay("`9[TEST] `0Dropping winner for a 10 DL vs 10 DL game")
    dropWin = true
end

local function announceGems(g1, g2)
    if g1 > g2 then
        ngomong(string.format("`2[WIN] `0Kiri `2%d (gems) `0- `4%d (gems) `0Kanan `4[LOSE]", g1, g2))
    elseif g2 > g1 then
        ngomong(string.format("`4[LOSE] `0Kiri `4%d (gems) `0- `2%d (gems) `0Kanan `2[WIN]", g1, g2))
    else
        ngomong(string.format("`9[DRAW] `0Kiri `9%d (gems) `0- `9%d (gems) `0Kanan `9[DRAW]", g1, g2))
    end
end

local function dropPrize()
    autoConvertPaused = true
    setModfly(true)

    p1Gems = getGems(P1Pos)
    p2Gems = getGems(P2Pos)
    pickupFromList(P1Pos)
    pickupFromList(P2Pos)
    Sleep(500)

    local forced = forcedWinner
    forcedWinner = nil
    if forced == "left" or (not forced and p1Gems > p2Gems) then
        winnerSide = "left"
        textoverlay("`2[WIN] `0KIRI")
        hudFlash = { side = "left", untilT = os.time() + 4 }
        ngomong(string.format("`2[WIN] `0Kiri `2%d (gems) `0- `4%d (gems) `0Kanan `4[LOSE]", p1Gems, p2Gems))
    elseif forced == "right" or (not forced and p2Gems > p1Gems) then
        winnerSide = "right"
        textoverlay("`2[WIN] `0KANAN")
        hudFlash = { side = "right", untilT = os.time() + 4 }
        ngomong(string.format("`4[LOSE] `0Kiri `4%d (gems) `0- `2%d (gems) `0Kanan `2[WIN]", p1Gems, p2Gems))
    else
        textoverlay("`9[DRAW] `0Chandeliers placed back")
        announceGems(p1Gems, p2Gems)
    end

    if not winnerSide then
        Sleep(500)
        placeChandeliers()
        returnHostPosition()
        autoConvertPaused = false
        setModfly(false)
        return
    end
    Sleep(800)

    setProgress(0.1, "Paying winner...")
    local pos = (winnerSide == "left") and W1Pos or W2Pos
    drop(pos.x, pos.y)
    Sleep(400)

    local blk = math.floor(totalPrizeDL / 10000)
    if blk > 0 then
        while inv(ID_BLACK) < blk do
            if inv(ID_BGL) < 100 and inv(ID_DL) >= 100 then
                local beforeDL = inv(ID_DL)
                SendPacket(2, "action|dialog_return\ndialog_name|telephone\nnum|53785|\nx|" .. PH.x .. "|\ny|" .. PH.y .. "|\nbuttonClicked|bglconvert")
                Sleep(600)
                if inv(ID_DL) >= beforeDL then break end
            elseif inv(ID_BGL) >= 100 then
                local beforeBlack = inv(ID_BLACK)
                SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bgl")
                Sleep(600)
                if inv(ID_BLACK) <= beforeBlack then break end
            else
                break
            end
        end

        if inv(ID_BLACK) >= blk then
            SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BLACK .. "|\nitem_count|" .. blk)
            totalPrizeDL = totalPrizeDL - blk * 10000
            Sleep(400)
        end
    end

    local bgl = math.floor(totalPrizeDL / 100)
    if bgl > 0 then
        while inv(ID_BGL) < bgl and inv(ID_BLACK) > 0 do
            local beforeBGL = inv(ID_BGL)
            local beforeBlack = inv(ID_BLACK)
            SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bluegl")
            Sleep(600)
            if inv(ID_BGL) <= beforeBGL and inv(ID_BLACK) >= beforeBlack then break end
        end

        if inv(ID_BGL) >= bgl then
            SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BGL .. "|\nitem_count|" .. bgl)
            totalPrizeDL = totalPrizeDL - bgl * 100
            Sleep(400)
        end
    end

    local dl = totalPrizeDL % 100
    if dl > 0 then
        while inv(ID_DL) < dl and inv(ID_BGL) > 0 do
            local beforeDL = inv(ID_DL)
            local beforeBGL = inv(ID_BGL)
            SendPacketRaw(false, {type = 10, value = ID_BGL})
            Sleep(600)
            if inv(ID_DL) <= beforeDL and inv(ID_BGL) >= beforeBGL then break end
        end

        if inv(ID_DL) >= dl then
            SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_DL .. "|\nitem_count|" .. dl)
            totalPrizeDL = totalPrizeDL - dl
            Sleep(400)
        end
    end

    setProgress(0.7, "Dropping tax...")
    local loserUserID = (winnerSide == "left") and p2UserID or p1UserID
    local donationShare = (loserUserID == SPECIAL_LOSER_USER_ID) and 0.2 or 0.5
    if donateTaxShare(currentTaxDL, donationShare) then
        currentTaxDL = 0
        returnHostPosition()
        Sleep(600)
    else
        textoverlay("`4[WARNING] `0Tax not fully dropped, staying here")
        ngomong("`4[WARNING] `0Tax donation drop failed, staying here.")
    end

    setProgress(nil)
    logGame()
    autoConvertPaused = false
    setModfly(false)
end

-- CGT: BJ already runs inside a main-loop job, so pay out directly.
local function bjPayout(side)
    forcedWinner = side
    dropPrize()
end

-- ===================================================================== BJ
-- Blackjack-style BTK. Each player has one chandelier tile (3rd tile of
-- their side). Every round the HOST places a fresh chandelier for each
-- player who "hit" (manual); the script waits for it, then the players punch.
-- Gems pile up on the tile. Closest to 21 wins.
--   * exactly 21 wins, over 21 busts, both bust -> lower total wins
--   * after each round players type g (hit) or s (stand); tie = both hit
--   * no answer = stand
--   * punching the other player's chandelier = instant loss
--   * not punching in time = loss (both idle in round 1 = refund,
--     both idle later = decided on current gems)
--   * a draw replays the hand (max 3 replays, then refund)
local BJ_TARGET = 21
local BJ_MAX_ROUNDS = 3
local BJ_PUNCH_TIME = 60   -- seconds to punch each round
local BJ_CHOICE_TIME = 30  -- seconds to answer g / s
local BJ_MAX_REPLAYS = 3

local bj = { active = false, round = 0, inRound = false, choice = {}, autoLose = nil, t1 = nil, t2 = nil, g1 = 0, g2 = 0 }

local function bjTiles()
    return P1Pos[3], P2Pos[3]
end

local function bjTileEmpty(tile)
    local ok, t = pcall(GetTile, tile.x, tile.y)
    return ok and t and t.fg == 0
end

-- Returns "left" / "right" / "draw" when decided, nil to keep playing.
local function bjJudge(g1, g2, final)
    if g1 == BJ_TARGET and g2 ~= BJ_TARGET then return "left" end
    if g2 == BJ_TARGET and g1 ~= BJ_TARGET then return "right" end
    if g1 > BJ_TARGET and g2 <= BJ_TARGET then return "right" end
    if g2 > BJ_TARGET and g1 <= BJ_TARGET then return "left" end
    if g1 > BJ_TARGET and g2 > BJ_TARGET then
        if g1 < g2 then return "left" elseif g2 < g1 then return "right" end
        return "draw"
    end
    if final then
        if g1 > g2 then return "left" elseif g2 > g1 then return "right" end
        return "draw"
    end
    return nil
end

local function bjSay(text)
    ngomong("`b[BJ] `0" .. text)
end

-- Drop each player's own bet back to their side (no tax).
local function bjRefund()
    bjSay("`9Refunding both bets")
    for _, side in ipairs({"left", "right"}) do
        local bet = side == "left" and p1BetDL or p2BetDL
        local pos = side == "left" and W1Pos or W2Pos
        if bet > 0 then
            winnerSide = side
            drop(pos.x, pos.y)
            Sleep(500)
            dropTaxCurrency(bet)
            Sleep(600)
        end
    end
    winnerSide = nil
    returnHostPosition()
    resetBet()
end

local function bjEnd()
    bj.active, bj.inRound, bj.round, bj.autoLose = false, false, 0, nil
    bj.choice, bj.standing, bj.phase = {}, {}, nil
end

runBJ = function()
    if not P1Pos or not P2Pos then return end
    bj.active, bj.autoLose = true, nil
    local t1, t2 = bjTiles()
    bj.t1, bj.t2 = t1, t2
    -- BTK chandeliers are not used in BJ: clear the other tiles' gems first.
    pickupFromList(P1Pos)
    pickupFromList(P2Pos)

    for replay = 0, BJ_MAX_REPLAYS do
        if replay > 0 then
            bjSay("`9DRAW `0- replaying the hand (" .. replay .. "/" .. BJ_MAX_REPLAYS .. ")")
            pickupAt(t1)
            pickupAt(t2)
            Sleep(600)
        end
        local standing = { left = false, right = false }
        local result = nil
        local g1, g2 = 0, 0

        for round = 1, BJ_MAX_ROUNDS do
            bj.round = round
            local hitL, hitR = not standing.left, not standing.right
            -- Manual: the host places the chandeliers; wait until they're there.
            bj.standing = { left = standing.left, right = standing.right }
            bj.needL, bj.needR = hitL, hitR
            if (hitL and bjTileEmpty(t1)) or (hitR and bjTileEmpty(t2)) then
                bj.phase = "place"
                local who = (hitL and hitR) and "both sides" or (hitL and "Kiri" or "Kanan")
                textoverlay("`9[BJ] `0Place the chandelier on " .. who)
                cLog("`9[BJ] `0Round " .. round .. ": place the chandelier on " .. who)
                while bj.active and ((hitL and bjTileEmpty(t1)) or (hitR and bjTileEmpty(t2))) do
                    Sleep(300)
                end
                Sleep(300)
            end
            bj.needL, bj.needR = false, false

            bj.inRound = true
            bj.standing = { left = standing.left, right = standing.right }
            bj.phase, bj.deadline = "punch", os.time() + BJ_PUNCH_TIME
            bjSay(string.format("`9Round %d `0- punch your chandelier! `8(%ds)", round, BJ_PUNCH_TIME))
            local waited = 0
            while waited < BJ_PUNCH_TIME do
                if bj.autoLose then break end
                local doneL = (not hitL) or bjTileEmpty(t1)
                local doneR = (not hitR) or bjTileEmpty(t2)
                if doneL and doneR then break end
                if waited > 0 and waited % 15 == 0 then
                    bjSay(string.format("`9Round %d `0- `4%ds left `0to punch", round, BJ_PUNCH_TIME - waited))
                end
                Sleep(1000)
                waited = waited + 1
            end
            bj.inRound = false
            bj.phase = nil
            Sleep(800) -- let the gems land

            if bj.autoLose then
                local loser = bj.autoLose
                result = loser == "left" and "right" or "left"
                bjSay("`4" .. (loser == "left" and "Kiri" or "Kanan") .. " punched the other chandelier! `4AUTO LOSE")
                break
            end

            g1, g2 = getGems({t1}), getGems({t2})
            bj.g1, bj.g2 = g1, g2
            local idleL = hitL and not bjTileEmpty(t1)
            local idleR = hitR and not bjTileEmpty(t2)
            if idleL and not idleR then
                bjSay("`4Kiri didn't punch `0- Kanan `2AUTO WIN")
                result = "right"
                break
            elseif idleR and not idleL then
                bjSay("`4Kanan didn't punch `0- Kiri `2AUTO WIN")
                result = "left"
                break
            elseif idleL and idleR then
                if round == 1 then result = "refund" else result = bjJudge(g1, g2, true) end
                bjSay("`4Nobody punched")
                break
            end

            bjSay(string.format("`0Kiri `2%d `0- `2%d `0Kanan  `8(target %d)", g1, g2, BJ_TARGET))
            result = bjJudge(g1, g2, round == BJ_MAX_ROUNDS)
            if result then break end

            -- Hit or stand
            bj.choice = {}
            if g1 == g2 then
                bj.choice.left, bj.choice.right = "g", "g"
                bjSay("`9Tied `0- both players hit")
            else
                local askL, askR = not standing.left, not standing.right
                bj.phase, bj.deadline = "choice", os.time() + BJ_CHOICE_TIME
                bjSay(string.format("`0Say `2g `0(hit) or `4s `0(stand) `8(%ds)", BJ_CHOICE_TIME))
                local t = 0
                while t < BJ_CHOICE_TIME do
                    if (not askL or bj.choice.left) and (not askR or bj.choice.right) then break end
                    Sleep(1000)
                    t = t + 1
                end
            end
            bj.phase = nil
            if not standing.left then standing.left = bj.choice.left ~= "g" end
            if not standing.right then standing.right = bj.choice.right ~= "g" end
            bj.standing = { left = standing.left, right = standing.right }
            bjSay(string.format("`0Kiri: %s  `0Kanan: %s",
                standing.left and "`4STAND" or "`2HIT", standing.right and "`4STAND" or "`2HIT"))
            if standing.left and standing.right then
                result = bjJudge(g1, g2, true)
                break
            end
        end

        if result == nil then result = bjJudge(g1, g2, true) end
        bj.g1, bj.g2 = g1, g2

        if result == "refund" then
            bjEnd()
            bjRefund()
            return
        elseif result == "left" or result == "right" then
            bjEnd()
            bjPayout(result)
            return
        end
        -- draw: loop replays
    end

    bjSay("`9Too many draws")
    bjEnd()
    bjRefund()
end

-- BJ chat: "g" / "s" from the two players
AddHook("OnVariant", "btk_bj_chat", function(var)
    if not bj.active or var[0] ~= "OnTalkBubble" then return false end
    local msg = tostring(var[2] or ""):gsub("`.", ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
    if msg ~= "g" and msg ~= "s" then return false end
    local ok, player = pcall(GetPlayer, tonumber(var[1]))
    if not ok or not player then return false end
    local uid = tonumber(player.userid) or 0
    if uid ~= 0 and uid == p1UserID and not bj.choice.left then bj.choice.left = msg
    elseif uid ~= 0 and uid == p2UserID and not bj.choice.right then bj.choice.right = msg end
    return false
end)

-- BJ punches: hitting the other side's chandelier = auto lose; outsiders get kicked
AddHook("ProcessTankUpdatePacket", "btk_bj_punch", function(packet)
    if not bj.active or not bj.inRound or bj.autoLose or not packet then return false end
    if tonumber(packet.type) ~= 3 or tonumber(packet.value) ~= 18 then return false end
    local px, py = tonumber(packet.px), tonumber(packet.py)
    local onL = bj.t1 and px == bj.t1.x and py == bj.t1.y
    local onR = bj.t2 and px == bj.t2.x and py == bj.t2.y
    if not onL and not onR then return false end
    local ok, player = pcall(GetPlayer, tonumber(packet.netid))
    if not ok or not player then return false end
    local uid = tonumber(player.userid) or 0
    local me = GetLocal()
    if me and tonumber(me.userid) == uid then return false end
    if uid == p1UserID and onR then bj.autoLose = "left"
    elseif uid == p2UserID and onL then bj.autoLose = "right"
    elseif uid ~= p1UserID and uid ~= p2UserID then
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. tostring(packet.netid) .. "|\nbuttonClicked|kick")
    end
    return false
end)

-- ===================================================================== HUD
-- In-world HUD drawn on top of the arena. Platform code passes two
-- drawing functions that take WORLD pixel coordinates:
--   rect(x1, y1, x2, y2, color, filled)   text(x, y, string, color)
-- Colours are {r, g, b, a} with 0..255 channels.
local HUD = {
    white  = {240, 240, 245, 255},
    muted  = {170, 170, 180, 255},
    pink   = {255, 90, 170, 255},
    green  = {90, 230, 115, 255},
    red    = {255, 100, 100, 255},
    yellow = {255, 215, 80, 255},
    blue   = {90, 170, 255, 255},
    panel  = {18, 14, 22, 200},
    flash  = {90, 230, 115, 70},
}

local function hudCenter(text, cx, y, s, col)
    text(cx - #s * 3.5, y, s, col) -- ~7 px per character
end

local function drawBtkHud(rect, text, g1, g2)
    if not PH or not P1Pos or not P2Pos then return end
    local now = os.time()
    local CW = 7          -- approx. character width in px
    local cx = PH.x * 32 + 16
    local top = (PH.y - 5) * 32

    local function width(s) return #s * CW end
    local function centered(s, x, y, col) text(x - width(s) / 2, y, s, col) end
    -- Rounded-looking pill: dark shadow, fill, then text
    local function pill(s, x, y, bg, fg)
        local w = width(s) + 12
        rect(x - w / 2 + 2, y + 2, x + w / 2 + 2, y + 18, {0, 0, 0, 90}, true)
        rect(x - w / 2, y, x + w / 2, y + 16, bg, true)
        text(x - width(s) / 2, y + 1, s, fg)
    end

    -- Winner flash
    if hudFlash and now < hudFlash.untilT then
        local tiles = hudFlash.side == "left" and P1Pos or P2Pos
        for _, t in ipairs(tiles) do
            rect(t.x * 32, t.y * 32, t.x * 32 + 32, t.y * 32 + 32, HUD.flash, true)
        end
        local w = hudFlash.side == "left" and W1Pos or W2Pos
        if w then rect(w.x * 32 - 4, w.y * 32 - 4, w.x * 32 + 36, w.y * 32 + 36, HUD.green, false) end
        pill((hudFlash.side == "left" and "KIRI" or "KANAN") .. " WINS!", cx, top - 26, HUD.green, {15, 30, 18, 255})
    elseif hudFlash then
        hudFlash = nil
    end

    if not (totalPrizeDL > 0 or bj.active) then return end

    -- ---------- banner ----------
    local W, H = 260, 74
    local x1, y1, x2, y2 = cx - W / 2, top - 8, cx + W / 2, top - 8 + H
    rect(x1 + 3, y1 + 3, x2 + 3, y2 + 3, {0, 0, 0, 110}, true)      -- shadow
    rect(x1, y1, x2, y2, HUD.panel, true)                           -- body
    rect(x1, y1, x2, y1 + 18, {120, 30, 80, 220}, true)             -- header strip
    rect(x1, y1, x2, y2, HUD.pink, false)                           -- border

    local title = bj.active and string.format("BJ  -  ROUND %d  -  TARGET %d", bj.round, BJ_TARGET) or "BTK  -  HIGHEST GEMS WIN"
    centered(title, cx, y1 + 2, HUD.white)

    -- score row:  Kiri   14  :  17   Kanan
    local c1 = g1 > g2 and HUD.green or (g1 < g2 and HUD.red or HUD.yellow)
    local c2 = g2 > g1 and HUD.green or (g2 < g1 and HUD.red or HUD.yellow)
    if bj.active then
        c1 = g1 > BJ_TARGET and HUD.red or (g1 == BJ_TARGET and HUD.green or HUD.white)
        c2 = g2 > BJ_TARGET and HUD.red or (g2 == BJ_TARGET and HUD.green or HUD.white)
    end
    local sy = y1 + 24
    local s1, s2 = tostring(g1), tostring(g2)
    text(x1 + 10, sy, "KIRI", HUD.muted)
    text(x2 - 10 - width("KANAN"), sy, "KANAN", HUD.muted)
    text(cx - 14 - width(s1), sy, s1, c1)
    centered(":", cx, sy, HUD.muted)
    text(cx + 14, sy, s2, c2)

    -- divider + prize
    rect(x1 + 10, sy + 18, x2 - 10, sy + 19, {255, 90, 170, 90}, true)
    centered("PRIZE  " .. formatSmartDL(totalPrizeDL), cx, sy + 24, HUD.green)

    -- ---------- BJ phase strip under the banner ----------
    if bj.active and bj.phase then
        local py = y2 + 6
        if bj.phase == "place" then
            pill("WAITING FOR HOST TO PLACE", cx, py, HUD.yellow, {40, 30, 5, 255})
            for _, need in ipairs({{bj.needL, bj.t1}, {bj.needR, bj.t2}}) do
                local t = need[2]
                if need[1] and t then
                    rect(t.x * 32 - 3, t.y * 32 - 3, t.x * 32 + 35, t.y * 32 + 35, HUD.yellow, false)
                    pill("PLACE", t.x * 32 + 16, t.y * 32 + 8, HUD.yellow, {40, 30, 5, 255})
                end
            end
        elseif bj.deadline then
            local total = bj.phase == "punch" and BJ_PUNCH_TIME or BJ_CHOICE_TIME
            local left = math.max(0, bj.deadline - now)
            local col = left <= 10 and HUD.red or (bj.phase == "punch" and HUD.pink or HUD.blue)
            local label = (bj.phase == "punch" and "PUNCH!" or "SAY  g = HIT   s = STAND") .. "   " .. left .. "s"
            -- countdown bar
            rect(x1, py, x2, py + 6, HUD.panel, true)
            rect(x1, py, x1 + W * (left / total), py + 6, col, true)
            centered(label, cx, py + 9, col)
        end
    end

    -- ---------- name tags ----------
    local function tag(tiles, name, bet)
        local t = tiles[1]
        local n = (name ~= "nil" and name ~= "" and name) or "-"
        pill(n .. "  |  " .. formatSmartDL(bet), t.x * 32 + 16, t.y * 32 - 40, HUD.panel, HUD.white)
    end
    tag(P1Pos, p1Name, p1BetDL)
    tag(P2Pos, p2Name, p2BetDL)

    -- ---------- BJ bars + HIT / STAND ----------
    if bj.active and bj.t1 and bj.t2 then
        local function bar(t, g, standing)
            local bw, bh = 72, 10
            local bx, by = t.x * 32 + 16 - bw / 2, t.y * 32 + 38
            local frac = math.min(g, BJ_TARGET) / BJ_TARGET
            local col = g > BJ_TARGET and HUD.red
                or (g == BJ_TARGET and HUD.green)
                or (g >= BJ_TARGET - 3 and HUD.yellow)
                or HUD.blue
            rect(bx + 2, by + 2, bx + bw + 2, by + bh + 2, {0, 0, 0, 90}, true)
            rect(bx, by, bx + bw, by + bh, HUD.panel, true)
            if frac > 0 then rect(bx, by, bx + bw * frac, by + bh, col, true) end
            -- tick at 18 (danger zone starts)
            local tx = bx + bw * ((BJ_TARGET - 3) / BJ_TARGET)
            rect(tx, by, tx + 1, by + bh, {255, 255, 255, 120}, true)
            rect(bx, by, bx + bw, by + bh, HUD.muted, false)
            centered(g .. " / " .. BJ_TARGET .. (g > BJ_TARGET and "  BUST" or (g == BJ_TARGET and "  BLACKJACK" or "")),
                t.x * 32 + 16, by + bh + 3, col)
            if bj.round > 0 and bj.standing and bj.phase ~= "place" then
                if standing then
                    pill("STAND", t.x * 32 + 16, t.y * 32 - 60, HUD.red, {40, 8, 8, 255})
                else
                    pill("HIT", t.x * 32 + 16, t.y * 32 - 60, HUD.green, {10, 35, 15, 255})
                end
            end
        end
        bar(bj.t1, g1, bj.standing and bj.standing.left)
        bar(bj.t2, g2, bj.standing and bj.standing.right)
    end
end

---------------------------------------------------------------------------
-- UI (replaces ImGui)
---------------------------------------------------------------------------
local WIN = "btk"

local function buildUI()
    UI.Window(WIN, {title = "Osas BTK Proxy", width = 400, height = 600})

    UI.Text("st_state", {parent = WIN, text = "BTK HOSTER  |  Room ?   [ IDLE ]"})
    UI.Separator("sep_state", {parent = WIN})
    UI.Text("st_players", {parent = WIN, text = "-  vs  -"})
    UI.Text("st_bet", {parent = WIN, text = "Bet: -"})
    UI.Text("st_gems", {parent = WIN, text = "Gems  Kiri 0 - 0 Kanan"})
    UI.Text("st_inv", {parent = WIN, text = "Inventory: -"})
    UI.Progress("st_progress", {parent = WIN, text = "", value = 0, visible = false})

    UI.Separator("sep0", {parent = WIN})
    UI.Text("hdr_controls", {parent = WIN, text = "CONTROLS"})
    UI.Combo("cmb_mode", {parent = WIN, text = "Game mode", items = "BTK|BJ (21)", value = 1})
    UI.Button("btn_take", {parent = WIN, text = "Take", width = 110, height = 70})
    UI.SameLine("sl2", {parent = WIN})
    UI.Button("btn_gems", {parent = WIN, text = "Gems", width = 110, height = 70, enabled = false})
    UI.SameLine("sl3", {parent = WIN})
    UI.Button("btn_drop", {parent = WIN, text = "Drop", width = 110, height = 70, enabled = false})
    UI.Button("btn_center", {parent = WIN, text = "Return Center", width = 228, height = 34})
    UI.SameLine("sl1", {parent = WIN})
    UI.Button("btn_reset", {parent = WIN, text = "Reset Bet", width = 110, height = 34})
    UI.Button("btn_testdrop", {parent = WIN, text = "Test Drop Winner (10 DL vs 10 DL)", width = 346, height = 30})

    UI.Separator("sep2", {parent = WIN})
    UI.Text("hdr_cheats", {parent = WIN, text = "CLICK ACTIONS   [ OFF ]"})
    UI.Checkbox("chk_pull", {parent = WIN, text = "Fast Pull", value = false})
    UI.SameLine("sl4", {parent = WIN})
    UI.Checkbox("chk_kick", {parent = WIN, text = "Fast Kick", value = false})
    UI.SameLine("sl5", {parent = WIN})
    UI.Checkbox("chk_tp", {parent = WIN, text = "TP Click", value = false})
    UI.Checkbox("chk_overlay", {parent = WIN, text = "Show tile overlay", value = true})
    UI.Separator("sep_spam", {parent = WIN})
    UI.Text("hdr_spam", {parent = WIN, text = "AUTO SPAM   [ IDLE ]"})
    UI.Checkbox("chk_spam", {parent = WIN, text = "Enabled", value = false})
    UI.Input("inp_spam", {parent = WIN, text = "Message", value = "", visible = false})
    UI.Button("btn_spam", {parent = WIN, text = "Start Spam", width = 120, height = 30, visible = false})

    UI.Separator("sep3", {parent = WIN})
    UI.Text("hdr_logs", {parent = WIN, text = "GAME HISTORY   [ 0 GAMES ]"})
    UI.Text("txt_logs", {parent = WIN, text = "No games yet."})
end

setProgress = function(fraction, label)
    if fraction == nil then
        UI.Set("st_progress", {visible = false, value = 0, text = ""})
    else
        UI.Set("st_progress", {visible = true, value = math.max(0, math.min(1, fraction)), text = label or ""})
    end
end

local showOverlay = true
local lastStatus = 0

local function overlayTile(tile, r, g, b, label)
    local x, y = tile.x * 32, tile.y * 32
    Render.Rect({x = x, y = y, x2 = x + 32, y2 = y + 32, filled = false, thickness = 2, r = r, g = g, b = b, a = 220, world = true})
    if label then
        Render.Text({x = x + 4, y = y - 18, text = label, r = r, g = g, b = b, a = 255, world = true})
    end
end

-- Called from the main loop about twice a second.
local function refreshStatus()
    local now = os.time()
    local g1 = P1Pos and getGems(P1Pos) or 0
    local g2 = P2Pos and getGems(P2Pos) or 0
    local hasBet = totalPrizeDL > 0 and not bj.active

    local badge = bj.active and ("[ BJ R" .. bj.round .. "  " .. bj.g1 .. " - " .. bj.g2 .. " ]")
        or (takeRunning and "[ TAKING ]" or (hasBet and "[ LIVE ]" or "[ IDLE ]"))
    UI.Set("st_state", {text = "BTK HOSTER  |  Room " .. tostring(currentRoom or "?") .. "   " .. badge})
    UI.Set("hdr_controls", {text = hasBet and ("CONTROLS   [ PRIZE " .. formatSmartDL(totalPrizeDL) .. " ]") or "CONTROLS"})
    UI.Set("hdr_cheats", {text = "CLICK ACTIONS   " .. ((pull and "[ PULL ]") or (kick and "[ KICK ]") or (tpClick and "[ TP ]") or "[ OFF ]")})
    UI.Set("hdr_spam", {text = "AUTO SPAM   " .. (spamRunning and "[ RUNNING ]" or "[ IDLE ]")})
    UI.Set("hdr_logs", {text = "GAME HISTORY   [ " .. #gameLogs .. " GAMES ]"})
    UI.Set("st_players", {text = (p1Name ~= "nil" and p1Name or "-") .. "   vs   " .. (p2Name ~= "nil" and p2Name or "-")})
    if hasBet then
        UI.Set("st_bet", {text = "Bet " .. formatSmartDL(p1BetDL) .. " vs " .. formatSmartDL(p2BetDL)
            .. "  >  Win " .. formatSmartDL(totalPrizeDL) .. " (tax " .. formatSmartDL(currentTaxDL) .. ")"})
    else
        UI.Set("st_bet", {text = "Bet: -"})
    end
    local lead = g1 > g2 and "  < Kiri leads" or (g2 > g1 and "  Kanan leads >" or "  tied")
    UI.Set("st_gems", {text = "Gems  Kiri " .. g1 .. " - " .. g2 .. " Kanan" .. lead})
    UI.Set("st_inv", {text = string.format("Inventory  %d Black | %d BGL | %d DL | %d Chand",
        inv(ID_BLACK), inv(ID_BGL), inv(ID_DL), inv(ID_CHAND))})

    UI.Set("btn_take", {enabled = not takeRunning and totalPrizeDL <= 0 and not bj.active, text = takeRunning and "Taking..." or "Take"})
    UI.Set("btn_gems", {enabled = hasBet})
    UI.Set("btn_drop", {enabled = hasBet})
    UI.Set("btn_testdrop", {enabled = not hasBet and not takeRunning and not bj.active})
    UI.Set("cmb_mode", {enabled = totalPrizeDL <= 0 and not takeRunning and not bj.active})

    Render.Begin()
    if showOverlay and D1Pos then
        overlayTile(D1Pos, 255, 90, 170, "P1 bet")
        overlayTile(W1Pos, 255, 90, 170)
        overlayTile(D2Pos, 255, 90, 170, "P2 bet")
        overlayTile(W2Pos, 255, 90, 170)
        local c1 = g1 > g2 and {90, 230, 115} or (g1 < g2 and {255, 100, 100} or {255, 215, 80})
        local c2 = g2 > g1 and {90, 230, 115} or (g2 < g1 and {255, 100, 100} or {255, 215, 80})
        for i, t in ipairs(P1Pos) do overlayTile(t, c1[1], c1[2], c1[3], i == 1 and (g1 .. " gems") or nil) end
        for i, t in ipairs(P2Pos) do overlayTile(t, c2[1], c2[2], c2[3], i == 1 and (g2 .. " gems") or nil) end
    end
    if showOverlay then
        pcall(drawBtkHud,
            function(x1, y1, x2, y2, c, filled)
                Render.Rect({x = x1, y = y1, x2 = x2, y2 = y2, filled = filled and true or false, thickness = 2,
                    r = c[1], g = c[2], b = c[3], a = c[4], world = true})
            end,
            function(x, y, str, c)
                Render.Text({x = x, y = y, text = str, r = c[1], g = c[2], b = c[3], a = c[4], world = true})
            end,
            g1, g2)
    end
    Render.Present()
    lastStatus = now
end

refreshLogsUI = function()
    local shown = {}
    for i = 1, math.min(#gameLogs, 6) do shown[#shown + 1] = gameLogs[i] end
    UI.Set("txt_logs", {text = #shown > 0 and table.concat(shown, "\n") or "No games yet."})
end

local function asBool(value)
    return value == true or value == 1 or value == "1" or value == "true"
end

AddHook("OnUI", "btk_ui_events", function(id, event, value)
    if not scriptEnabled then return end

    if id == "btn_center" and event == "click" then
        queue(function()
            if PH then
                returnHostPosition()
                textoverlay("`2[CENTER] `0Returned to Room " .. currentRoom)
            end
        end)
    elseif id == "btn_reset" and event == "click" then
        if bj.active then
            textoverlay("`4[WAIT] `0BJ game is running")
        elseif takeRunning then
            textoverlay("`4[WAIT] `0Take is still running")
        else
            resetBet()
            textoverlay("`2[RESET] `0Bet reset")
        end
    elseif id == "cmb_mode" and event == "change" then
        if totalPrizeDL > 0 or takeRunning or bj.active then
            UI.Set("cmb_mode", {value = gameMode == "BJ" and 2 or 1})
        else
            gameMode = (tonumber(value) == 2) and "BJ" or "BTK"
        end
    elseif id == "btn_testdrop" and event == "click" then
        startTestDrop()
    elseif id == "btn_take" and event == "click" then
        if not takeRunning then
            takeRunning = true
            queue(function()
                doTake()
                takeRunning = false
            end)
        end
    elseif id == "btn_gems" and event == "click" then
        if totalPrizeDL <= 0 then
            ngomong("`4[ERROR] `0Game is not started.")
        else
            announceGems(getGems(P1Pos), getGems(P2Pos))
        end
    elseif id == "btn_drop" and event == "click" then
        if totalPrizeDL == 0 then
            ngomong("`4[ERROR] `0No bet collected.")
        else
            dropWin = true
        end
    elseif id == "chk_pull" and event == "change" then
        pull = asBool(value)
        if pull then kick = false; UI.Set("chk_kick", {value = false}) end
    elseif id == "chk_kick" and event == "change" then
        kick = asBool(value)
        if kick then pull = false; UI.Set("chk_pull", {value = false}) end
    elseif id == "chk_overlay" and event == "change" then
        showOverlay = asBool(value)
    elseif id == "chk_tp" and event == "change" then
        tpClick = asBool(value)
    elseif id == "chk_spam" and event == "change" then
        spamEnabled = asBool(value)
        UI.Set("inp_spam", {visible = spamEnabled})
        UI.Set("btn_spam", {visible = spamEnabled})
        if not spamEnabled then
            spamRunning = false
            spamMessage = ""
            nextSpamTime = os.time() + 7
            UI.Set("inp_spam", {value = ""})
            UI.Set("btn_spam", {text = "Start Spam"})
        end
    elseif id == "inp_spam" and event == "change" then
        spamMessage = tostring(value or "")
    elseif id == "btn_spam" and event == "click" then
        local control = UI.Get("inp_spam")
        if control then spamMessage = tostring(control.value or "") end
        if spamMessage ~= "" then
            spamRunning = true
            type25SpamAllowed = true
            nextSpamTime = os.time()
            UI.Set("btn_spam", {text = "Spam Running"})
        end
    end
end)

---------------------------------------------------------------------------
-- Startup
---------------------------------------------------------------------------
local valid, reason = detectRoom()
if valid then
    scriptEnabled = true
    setModfly(false)
    buildUI()
    deployShadowFarm()
    ngomong("`2[START] `0Osas BTK Proxy is `2running")
    updateBar()
    takeChandeliers()
    Sleep(1000)
    SendPacket(2, "action|dialog_return\ndialog_name|popup\nbuttonClicked|bgls")
    Sleep(5000)
    runJobs()
    if not startWebhookSent then
        sendStartWebhook(0)
    end
else
    textoverlay("`4" .. tostring(reason))
    sendInvalidStartWebhook(reason)
    return
end

---------------------------------------------------------------------------
-- Main loop (also keeps hooks alive)
---------------------------------------------------------------------------
local lastRefreshTick = 0
while true do
    runJobs()

    lastRefreshTick = lastRefreshTick + 1
    if lastRefreshTick >= 10 then -- about every 500 ms
        lastRefreshTick = 0
        pcall(refreshStatus)
    end

    if spamEnabled and spamRunning and type25SpamAllowed
        and spamMessage ~= "" and os.time() >= nextSpamTime then
        ngomong(spamMessage)
        nextSpamTime = os.time() + 7
    end

    if not autoConvertPaused and inv(ID_WL) >= 100 then
        convertWLToDL()
    end

    if not autoConvertPaused and inv(ID_DL) >= 100 then
        convertDLToBGL()
    end

    if not autoConvertPaused and inv(ID_BGL) >= 100 then
        convertBGLToBlack()
    end

    if dropWin then
        dropWin = false
        dropPrize()
    end

    Sleep(50)
end

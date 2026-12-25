local showUI = true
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

local function detectRoom()
    local world = GetWorld()
    local worldName = world and tostring(world.name or ""):upper() or ""
    if worldName ~= "BTK" and worldName ~= "WIN" then
        return false, "Script was run outside worlds BTK or WIN"
    end

    local player = GetLocal()
    if not player or not player.pos then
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
    local d1 = GetTile(c1.x, c1.y)
    local d2 = GetTile(c2.x, c2.y)
    local validBetBlocks = { [ID_BET_BLOCK] = true, [4994] = true }
    if not d1 or not d2 or not validBetBlocks[d1.fg] or not validBetBlocks[d2.fg] then
        -- Debug: tampilkan fg tile di sekitar center (offset dx,dy dari center)
        LogToConsole(string.format("`4[BTK DEBUG] Room %d center (%d, %d) - fg di sekitar center:", matchedRoom, playerX, playerY))
        for dy = -3, 3 do
            local row = {}
            for dx = -7, 7 do
                local t = GetTile(playerX + dx, playerY + dy)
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
local gameRows = {}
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

local function inventoryAmount(itemID)
    for _, item in pairs(GetInventory() or {}) do
        if item.id == itemID then return item.amount or 0 end
    end
    return 0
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
    return cleaned:gsub("^%s*(.-)%s*$", "%1")
end

local function playerNameInArea(area)
    local localPlayer = GetLocal()
    local localNetID = localPlayer and (localPlayer.netid or localPlayer.netID) or nil
    local localUserID = localPlayer and localPlayer.userid or nil

    for _, player in pairs(GetPlayerList() or {}) do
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
    return tostring(value or "")
        :gsub("\\", "\\\\")
        :gsub("\"", "\\\"")
        :gsub("\n", "\\n")
        :gsub("\r", "")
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
        '{"embeds":[{"title":"Invalid Manual BTK Start","description":"%s","color":15548997,"timestamp":"%s"}]}',
        jsonEscape(description),
        os.date("!%Y-%m-%dT%H:%M:%SZ")
    )
    MakeRequest(INVALID_START_WEBHOOK, "POST", { ["Content-Type"] = "application/json" }, payload)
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
        '{"content":"@everyone","allowed_mentions":{"parse":["everyone"]},"embeds":[{"title":"Manual BTK Started","description":"%s","color":5763719,"timestamp":"%s"}]}',
        jsonEscape(description),
        os.date("!%Y-%m-%dT%H:%M:%SZ")
    )
    MakeRequest(START_WEBHOOK, "POST", { ["Content-Type"] = "application/json" }, payload)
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
        "add_label_with_icon|big|`@Osas `0BTK Proxy``  `8v1.0.7|left|11550|",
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

local function path(x, y)
    SendPacketRaw(false, {
        px = x,
        py = y,
        x = x * 32,
        y = y * 32
    })
end

local function returnHostPosition()
    if not PH then return end
    FindPath(PH.x, PH.y, 1000)
    Sleep(300)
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

    FindPath(position.x, position.y, 1000)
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
        value = 5640,
        px = x,
        py = y,
        x = x * 32,
        y = y * 32
    })
end

local function placeBlockTile(x, y)
    place(x, y)
end

local function textoverlay(text)
    SendVariantList({[0] = "OnTextOverlay", [1] = text})
end

local function inv(id)
    for _, item in pairs(GetInventory()) do
        if item.id == id then
            return item.amount
        end
    end
    return 0
end

local function inventoryValueDL()
    return inv(ID_BLACK) * 10000 + inv(ID_BGL) * 100 + inv(ID_DL)
end

local function takeChandeliers(requiredAmount)
    requiredAmount = math.max(1, tonumber(requiredAmount) or 1)

    if inv(ID_CHAND) >= requiredAmount then
        cLog("`9[MAG] `0Already have " .. inv(ID_CHAND) .. " chandeliers, not going to the magplant")
        if PH then FindPath(PH.x, PH.y, 1000) end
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
    if PH then FindPath(PH.x, PH.y, 1000) end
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
        local worldTile = GetTile(tile.x, tile.y)
        if worldTile and worldTile.fg == 0 then
            if inv(ID_CHAND) <= 0 then return false end
            place(tile.x, tile.y)
            Sleep(300)
        end
    end

    return true
end

local function sendRoomGameWebhook()
    local player = GetLocal()
    local winner = "Draw"
    if winnerSide == "left" then
        winner = "Left (P1: " .. p1Name .. ")"
    elseif winnerSide == "right" then
        winner = "Right (P2: " .. p2Name .. ")"
    end
    local description = string.format(
        "Host: **%s** (`%d`)\nRoom: `%d`\nPlayer 1: **%s** (`%d`)\nPlayer 2: **%s** (`%d`)\nBet: `%s` vs `%s`\nGems: `%d - %d`\nWinner: **%s**",
        cleanName(player and player.name),
        (player and player.userid) or 0,
        currentRoom,
        p1Name,
        p1UserID,
        p2Name,
        p2UserID,
        formatSmartDL(p1BetDL),
        formatSmartDL(p2BetDL),
        p1Gems,
        p2Gems,
        winner
    )
    local payload = string.format(
        '{"embeds":[{"title":"Manual BTK Game Log","description":"%s","color":3447003,"timestamp":"%s"}]}',
        jsonEscape(description),
        os.date("!%Y-%m-%dT%H:%M:%SZ")
    )
    MakeRequest(ROOM_WEBHOOK, "POST", { ["Content-Type"] = "application/json" }, payload)
end

local function logGame()
    local winner = "Draw"
    if winnerSide == "left" then
        winner = "Left (P1: " .. p1Name .. ")"
    elseif winnerSide == "right" then
        winner = "Right (P2: " .. p2Name .. ")"
    end
    local log = string.format(
        "== GAME %d ==\nPlayer 1: %s (%d)\nPlayer 2: %s (%d)\nBet: %s vs %s\nGems: %d - %d\nWinner: %s",
        #gameLogs + 1,
        p1Name,
        p1UserID,
        p2Name,
        p2UserID,
        formatSmartDL(p1BetDL),
        formatSmartDL(p2BetDL),
        p1Gems,
        p2Gems,
        winner
    )
    table.insert(gameLogs, 1, log)
    table.insert(gameRows, 1, {
        n = #gameLogs, p1 = p1Name, p2 = p2Name, winner = winnerSide,
        bet = formatSmartDL(p1BetDL), g1 = p1Gems, g2 = p2Gems
    })
    RunThread(sendRoomGameWebhook)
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
    for _, o in pairs(GetObjectList()) do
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
    for _, o in pairs(GetObjectList()) do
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
    for _, o in pairs(GetObjectList()) do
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

local function drop(x, y)
    local lx, ly = math.floor(GetLocal().pos.x / 32), math.floor(GetLocal().pos.y / 32)
    if math.abs(lx - x) > 8 or math.abs(ly - y) > 8 then return end
    if GetTile(x, y).collidable then return end

    local z = 0

    if winnerSide == "left" then
        z = -1
    elseif winnerSide == "right" then
        z = 1
    else
        if not GetTile(x + 1, y).collidable then z = 1
        elseif not GetTile(x - 1, y).collidable then z = -1
        else return end
    end

    SendPacketRaw(false, {
        type = 0,
        x = (x + z) * 32,
        y = y * 32,
        px = -1,
        py = -1,
        state = (z == 1 and 48 or 32)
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

    for _, object in pairs(GetObjectList() or {}) do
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
            local amountNeedingNewStacks = math.max(
                0,
                dropAmount - (freeSpaceByItem[itemID] or 0)
            )
            stackCount = stackCount
                + math.ceil(amountNeedingNewStacks / ITEMS_PER_STACK)

            if stackCount > MAX_DROPPED_STACKS then
                return false
            end
        end
    end

    return stackCount <= MAX_DROPPED_STACKS
end

local function faceLeftAt(x, y)
    pcall(function()
        local player = GetLocal()
        if player then player.isleft = true end
    end)

    SendPacketRaw(false, {
        type = 0,
        x = x * 32,
        y = y * 32,
        px = -1,
        py = -1,
        state = 48
    })
end

local function donateTaxShare(tax, share)
    if not tax or tax <= 0 then return true end
    if not DonPos then return false end

    local remainingTax = tax * (share or 0.5)
    local epsilon = 0.009

    table.sort(DonPos, function(a, b)
        return a.x < b.x
    end)

    for _, tile in ipairs(DonPos) do
        if remainingTax <= epsilon then return true end

        if donationTileHasSpace(tile, remainingTax) then
            FindPath(tile.x + 1, tile.y, 1000)
            Sleep(900)

            local player = GetLocal()
            local playerX = player and player.pos
                and math.floor(player.pos.x / 32) or -1
            local playerY = player and player.pos
                and math.floor(player.pos.y / 32) or -1

            if playerX == tile.x + 1 and playerY == tile.y then
                local before = inventoryValueDL() + inv(ID_WL) / 100
                faceLeftAt(tile.x + 1, tile.y)
                Sleep(700)
                dropTaxCurrency(remainingTax)
                Sleep(1200)

                local after = inventoryValueDL() + inv(ID_WL) / 100
                local dropped = math.max(0, before - after)
                remainingTax = math.max(0, remainingTax - dropped)

                if remainingTax <= epsilon then return true end
            end
        end
    end

    -- One extra pass handles delayed inventory updates or a tile that became
    -- full during the first attempt. Only the still-missing amount is dropped.
    for _, tile in ipairs(DonPos) do
        if remainingTax <= epsilon then return true end

        if donationTileHasSpace(tile, remainingTax) then
            FindPath(tile.x + 1, tile.y, 1000)
            Sleep(900)

            local player = GetLocal()
            local playerX = player and player.pos
                and math.floor(player.pos.x / 32) or -1
            local playerY = player and player.pos
                and math.floor(player.pos.y / 32) or -1

            if playerX == tile.x + 1 and playerY == tile.y then
                local before = inventoryValueDL() + inv(ID_WL) / 100
                faceLeftAt(tile.x + 1, tile.y)
                Sleep(700)
                dropTaxCurrency(remainingTax)
                Sleep(1200)

                local after = inventoryValueDL() + inv(ID_WL) / 100
                local dropped = math.max(0, before - after)
                remainingTax = math.max(0, remainingTax - dropped)
            end
        end
    end

    return remainingTax <= epsilon
end

AddHook("onsendpacket", "manual_drop_and_pull", function(type, str)
    if not scriptEnabled then return end
    if not str then return end

    local cmd, amount = str:match("text|%s*/(%a+)%s*(%d*)")
    amount = tonumber(amount)

    if cmd == "bd" and amount and amount > 0 then
        if currencyCommandRunning then return true end
        currencyCommandRunning = true
        autoConvertPaused = true

        RunThread(function()
            while inv(ID_BGL) < amount and inv(ID_BLACK) > 0 do
                local beforeBGL = inv(ID_BGL)
                local beforeBlack = inv(ID_BLACK)
                SendPacket(2, "action|dialog_return\ndialog_name|info_box\nbuttonClicked|make_bluegl")
                Sleep(350)

                if inv(ID_BGL) <= beforeBGL and inv(ID_BLACK) >= beforeBlack then
                    break
                end
            end

            if inv(ID_BGL) >= amount then
                Sleep(100)
                SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BGL .. "|\nitem_count|" .. amount)
                Sleep(200)

                local msg = "`2[DROP] `0Dropped `2" .. amount .. " `eBlue Gem Lock"
                ngomong(msg)
                cLog(msg)
                textoverlay(msg)
            else
                ngomong("`4[ERROR] `0Not enough `eBGL `0or `bBlack `0to convert.")
            end

            autoConvertPaused = false
            currencyCommandRunning = false
        end)
        return true

    elseif cmd == "wd" and amount and amount > 0 then
        if currencyCommandRunning then return true end
        currencyCommandRunning = true
        autoConvertPaused = true
        RunThread(function()
            while inv(ID_WL) < amount and inv(ID_DL) > 0 do
                local before = inv(ID_WL)
                SendPacketRaw(false, {type = 10, value = ID_DL})
                Sleep(600)
                if inv(ID_WL) <= before then break end
            end

            if inv(ID_WL) >= amount then
                SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_WL .. "|\nitem_count|" .. amount)
                local msg = "`2[DROP] `0Dropped `2" .. amount .. " `9World Lock"
                ngomong(msg)
                cLog(msg)
                textoverlay(msg)
                Sleep(300)
            else
                ngomong("`4[ERROR] `0Not enough `9WL `0or `1DL`0.")
            end

            autoConvertPaused = false
            currencyCommandRunning = false
        end)
        return true

    elseif cmd == "bdl" and amount and amount > 0 then
        SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_BLACK .. "|\nitem_count|" .. amount)
        local msg = "`2[DROP] `0Dropped `2" .. amount .. " `bBlack Gem Lock"
        ngomong(msg)
        cLog(msg)
        textoverlay(msg)
        return true

    elseif cmd == "dd" and amount and amount > 0 then
        if currencyCommandRunning then return true end
        currencyCommandRunning = true
        autoConvertPaused = true
        RunThread(function()
            while inv(ID_DL) < amount and inv(ID_BGL) > 0 do
                local before = inv(ID_DL)
                SendPacketRaw(false, {type = 10, value = ID_BGL})
                Sleep(600)
                if inv(ID_DL) <= before then break end
            end

            if inv(ID_DL) >= amount then
                SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|" .. ID_DL .. "|\nitem_count|" .. amount)
                local msg = "`2[DROP] `0Dropped `2" .. amount .. " `1Diamond Lock"
                ngomong(msg)
                cLog(msg)
                textoverlay(msg)
                Sleep(300)
            else
                ngomong("`4[ERROR] `0Not enough `1DL `0or `eBGL`0.")
            end

            autoConvertPaused = false
            currencyCommandRunning = false
        end)
        return true

    elseif cmd == "menu" or str:find("buttonClicked|menuu") or str:find("buttonClicked|socialmenu") then
        menubar()
        return true
    end

end)

local function fastPlayerAction(position, mouseDown, enabled, action)
    local WRENCH_ID = 32
    local MAX_TOUCH_DISTANCE = 24
    local TOUCH_OFFSET_X = 12
    local TOUCH_OFFSET_Y = 10

    if not enabled or not mouseDown then return false end
    if not position or not position.x or not position.y then return false end

    -- Pilih wrench otomatis untuk pull maupun kick (dulu pull langsung
    -- gagal kalau item yang terbaca bukan wrench).
    local success, playerItems = pcall(GetPlayerItems)
    local selectedItem = success and playerItems and playerItems.backpack
        and tonumber(playerItems.backpack.selected) or 0
    if selectedItem ~= WRENCH_ID then
        pcall(SetItemSelected, WRENCH_ID)
    end

    local localPlayer = GetLocal()
    local localNetID = localPlayer and (localPlayer.netid or localPlayer.netID) or nil
    local target = nil
    local closestDistance = MAX_TOUCH_DISTANCE * MAX_TOUCH_DISTANCE

    for _, player in pairs(GetPlayerList() or {}) do
        local netID = player.netid or player.netID
        if player.pos and netID and netID ~= localNetID then
            local dx = (player.pos.x + TOUCH_OFFSET_X) - position.x
            local dy = (player.pos.y + TOUCH_OFFSET_Y) - position.y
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
            pendingInventoryChecks[userID] = {
                name = cleanName(name),
                requestedAt = os.time()
            }
        end
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. netID .. "|\nbuttonClicked|viewinv")
        RunThread(function()
            Sleep(200)
            SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. netID .. "|\nbuttonClicked|pull")
        end)
    else
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nnetID|" .. netID .. "|\nbuttonClicked|" .. action)
    end
    if action == "kick" then
        ngomong("`4[KICK] `0Kicked `4" .. name)
        textoverlay("`4[KICK] `0" .. name)
    else
        ngomong("`9[PULL] `0Gas? `2" .. name)
    end
    return true
end

local function fastPull(position, mouseDown)
    return fastPlayerAction(position, mouseDown, pull, "pull")
end

local function fastKick(position, mouseDown)
    return fastPlayerAction(position, mouseDown, kick, "kick")
end

AddHook("onworldtouch", "tp_click_handler", function(pos, mouseDown)
    if not scriptEnabled then return end
    if fastKick(pos, mouseDown) then return true end
    if fastPull(pos, mouseDown) then return true end
    if tpClick and mouseDown then
        local tileX = math.floor(pos.x / 32)
        local tileY = math.floor(pos.y / 32)
        RunThread(function()
            FindPath(tileX, tileY, 1000)
        end)
        return true
    end
end)

AddHook("OnSendPacketRaw", "gate_auto_spam_raw_packet_type", function(packet)
    if not packet then return end
    local packetType = tonumber(packet.type)
    if packetType == 18 then
        type25SpamAllowed = false
    elseif packetType == 25 then
        type25SpamAllowed = true
    end
end)

AddHook("onvariant", "handle_telephone_dialog", function(var)
    if not scriptEnabled then return end
    if var[0] == "OnConsoleMessage" then
        local console = tostring(var[1] or "")
        if ignoreCollectedMessages and console:find("`oCollected", 1, true) then
            return true
        end
        if console:find("`oCollected", 1, true) then
            local amount = console:match("(%d+)%s+CreativePS%s+Black Gem Lock")
            if amount then
                announceCollected(tonumber(amount) or 0, "`b", "Black Gem Lock")
                return true
            end

            amount = console:match("(%d+)%s+CreativePS%s+Blue Gem Lock")
            if amount then
                announceCollected(tonumber(amount) or 0, "`e", "Blue Gem Lock")
                return true
            end

            amount = console:match("(%d+)%s+CreativePS%s+Diamond Lock")
            if amount then
                announceCollected(tonumber(amount) or 0, "`1", "Diamond Lock")
                return true
            end

            amount = console:match("(%d+)%s+CreativePS%s+World Lock")
            if amount then
                announceCollected(tonumber(amount) or 0, "`9", "World Lock")
                return true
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

            local lockAmounts = {
                [ID_WL] = 0,
                [ID_DL] = 0,
                [ID_BGL] = 0,
                [ID_BLACK] = 0
            }
            for itemID, amount in dialog:gmatch("staticframe|(%d+)|([%d,]+)|") do
                itemID = tonumber(itemID)
                if lockAmounts[itemID] ~= nil then
                    lockAmounts[itemID] = lockAmounts[itemID]
                        + (tonumber((amount:gsub(",", ""))) or 0)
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
                balanceMessage,
                lockAmounts[ID_BLACK],
                lockAmounts[ID_BGL],
                bankBGL,
                lockAmounts[ID_DL],
                lockAmounts[ID_WL]
            ))
            return true
        end
    end

    if var[0] == "OnDialogRequest" and dialog:lower():find("bgl bank", 1, true) then
        local found = dialog:match("You have [`%w%s%p]-`%$(%d+)``")
            or dialog:match("%$([%d,]+)%s*BGL")
        local bankBGL = tonumber((tostring(found or "0"):gsub(",", ""))) or 0
        RunThread(function() sendStartWebhook(bankBGL) end)
        return true
    end

    if var[0] == "OnDialogRequest" and dialog:lower():find("exchange for 100 diamond lock", 1, true) then
        return true
    end

    if var[0] == "OnDialogRequest" and dialog:lower():find("get remote", 1, true) then
        return true
    end
end)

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

-- Bothax: the main loop does the payout; hand it the winner and wait.
local function bjPayout(side)
    forcedWinner = side
    dropWin = true
    local t = 0
    while (dropWin or forcedWinner) and t < 120000 do Sleep(200); t = t + 200 end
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

local function runBJ()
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
AddHook("onvariant", "btk_bj_chat", function(var)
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
AddHook("OnProcessTankUpdatePacket", "btk_bj_punch", function(packet)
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

local function startTake()
                takeRunning = true
                RunThread(function()
                    if totalPrizeDL > 0 then
                        ngomong("`4[ERROR] `0A bet is already saved. Press `2Drop `0to finish the game.")
                    elseif not currentRoom then
                        textoverlay("`4[ERROR] `0Stand on a room center first")
                    elseif currencyCommandRunning then
                        textoverlay("`4[WAIT] `0Drop command is still running")
                    else
                        p1Name, p1UserID = playerNameInArea(R1Pos)
                        p2Name, p2UserID = playerNameInArea(R2Pos)
                        p1BetDL = parseCollectedBet(D1Pos) + parseCollectedBet(W1Pos)
                        p2BetDL = parseCollectedBet(D2Pos) + parseCollectedBet(W2Pos)
                        if p1BetDL <= 0 or p2BetDL <= 0 then
                            totalPrizeDL = 0
                            currentTaxDL = 0
                            textoverlay("`4[ERROR] `0Both players must drop a bet")
                        elseif p1BetDL ~= p2BetDL then
                            totalPrizeDL = 0
                            currentTaxDL = 0
                            ngomong("`4[ERROR] `0Bets must be equal: `2" .. formatSmartDL(p1BetDL) .. " `0VS `2" .. formatSmartDL(p2BetDL))
                        else
                            autoConvertPaused = true
                            if not takeChandeliers() then
                                textoverlay("`4[ERROR] `0Could not take chandeliers from Magplant")
                            else
                                local expectedTotal = p1BetDL + p2BetDL
                                local inventoryBefore = inventoryValueDL()
                                ignoreCollectedMessages = true

                                local remainingBet = expectedTotal
                                for _ = 1, 50 do
                                    pickupAt(D1Pos)
                                    pickupAt(W1Pos)
                                    pickupAt(D2Pos)
                                    pickupAt(W2Pos)
                                    Sleep(250)

                                    -- Compress collected currency immediately so a full
                                    -- inventory can continue taking the remaining stacks.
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

                                    remainingBet = parseCollectedBet(D1Pos)
                                        + parseCollectedBet(W1Pos)
                                        + parseCollectedBet(D2Pos)
                                        + parseCollectedBet(W2Pos)
                                    if remainingBet <= 0 then break end
                                end

                                Sleep(300)
                                local collectedTotal = inventoryValueDL() - inventoryBefore
                                ignoreCollectedMessages = false

                                if remainingBet > 0 or collectedTotal ~= expectedTotal then
                                    totalPrizeDL = 0
                                    currentTaxDL = 0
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
                                    ngomong(msg)
                                    cLog(msg)
                                    textoverlay(msg)
                                    Sleep(300)
                                    if gameMode == "BJ" then
                                        takeRunning = false
                                        autoConvertPaused = false
                                        runBJ()
                                    else
                                        placeChandeliers()
                                    end
                                end
                            end
                            autoConvertPaused = false
                        end
                    end
                    takeRunning = false
                end)
end

-- ---------------------------------------------------------------- UI style
local C = {
    brand  = ImVec4(1.00, 0.55, 0.85, 1),
    muted  = ImVec4(0.60, 0.62, 0.68, 1),
    text   = ImVec4(0.92, 0.93, 0.95, 1),
    win    = ImVec4(0.35, 0.90, 0.45, 1),
    lose   = ImVec4(1.00, 0.40, 0.40, 1),
    draw   = ImVec4(1.00, 0.85, 0.30, 1),
    black  = ImVec4(0.75, 0.55, 1.00, 1),
    bgl    = ImVec4(0.35, 0.75, 1.00, 1),
    dl     = ImVec4(0.45, 0.60, 1.00, 1),
}
local BTN = {
    blue  = {ImVec4(0.16, 0.42, 0.80, 1), ImVec4(0.22, 0.52, 0.92, 1), ImVec4(0.12, 0.34, 0.68, 1)},
    green = {ImVec4(0.14, 0.58, 0.32, 1), ImVec4(0.20, 0.70, 0.40, 1), ImVec4(0.10, 0.48, 0.26, 1)},
    red   = {ImVec4(0.72, 0.20, 0.22, 1), ImVec4(0.85, 0.28, 0.30, 1), ImVec4(0.60, 0.16, 0.18, 1)},
    amber = {ImVec4(0.80, 0.58, 0.12, 1), ImVec4(0.92, 0.68, 0.18, 1), ImVec4(0.68, 0.48, 0.08, 1)},
    grey  = {ImVec4(0.25, 0.26, 0.30, 1), ImVec4(0.25, 0.26, 0.30, 1), ImVec4(0.25, 0.26, 0.30, 1)},
}
local COL_BUTTON = (ImGui.Col and ImGui.Col.Button) or 21
local COL_BUTTON_HOVER = (ImGui.Col and ImGui.Col.ButtonHovered) or 22
local COL_BUTTON_ACTIVE = (ImGui.Col and ImGui.Col.ButtonActive) or 23

local function colored(col, text)
    ImGui.TextColored(col, tostring(text))
end

-- Coloured button; falls back to a plain button if styling is unsupported.
-- Disabled button: greyed out and unclickable (uses BeginDisabled when available).
local function disabledButton(label, size)
    local began = type(ImGui.BeginDisabled) == "function" and pcall(ImGui.BeginDisabled, true)
    local pushed = 0
    if pcall(ImGui.PushStyleColor, COL_BUTTON, ImVec4(0.22, 0.22, 0.25, 0.6)) then pushed = pushed + 1 end
    if pcall(ImGui.PushStyleColor, COL_BUTTON_HOVER, ImVec4(0.22, 0.22, 0.25, 0.6)) then pushed = pushed + 1 end
    if pcall(ImGui.PushStyleColor, COL_BUTTON_ACTIVE, ImVec4(0.22, 0.22, 0.25, 0.6)) then pushed = pushed + 1 end
    if pcall(ImGui.PushStyleColor, (ImGui.Col and ImGui.Col.Text) or 0, ImVec4(0.50, 0.50, 0.55, 1)) then pushed = pushed + 1 end
    ImGui.Button(label, size) -- click ignored
    if pushed > 0 then pcall(ImGui.PopStyleColor, pushed) end
    if began then pcall(ImGui.EndDisabled) end
end

local function styledButton(label, size, palette)
    local pushed = 0
    if pcall(ImGui.PushStyleColor, COL_BUTTON, palette[1]) then pushed = pushed + 1 end
    if pcall(ImGui.PushStyleColor, COL_BUTTON_HOVER, palette[2]) then pushed = pushed + 1 end
    if pcall(ImGui.PushStyleColor, COL_BUTTON_ACTIVE, palette[3]) then pushed = pushed + 1 end
    local clicked = ImGui.Button(label, size)
    if pushed > 0 then pcall(ImGui.PopStyleColor, pushed) end
    return clicked
end

-- Small symbols from the icon font (Font Awesome) that Bothax's own menu uses.
-- Untick "Show symbols and pictures" in CHEATS if they appear as ? or empty boxes.
local SYMBOL = {
    on = type(utf8) == "table" and type(utf8.char) == "function",
    home = 0xf015, user = 0xf007, bag = 0xf290, game = 0xf11b, bolt = 0xf0e7, list = 0xf022, take = 0xf2b5,
    star = 0xf005, money = 0xf0d6, pin = 0xf041, reset = 0xf0e2, gear = 0xf085, chat = 0xf0a1, play = 0xf04b,
    lock = 0xf023,
}
local function sym(name, text)
    if not SYMBOL.on then return text end
    return utf8.char(SYMBOL[name]) .. "  " .. text
end

-- Item pictures: the real Growtopia item icons. Bothax can't load the game's
-- images, so their pixels are stored here and drawn as small filled boxes.
-- Without draw support the symbols are used instead.
local PICTURE = {
    broken = false,
    take_big = {rows = {
        "................................", "..............aa................", ".........a....aa................",
        ".........a...aaa................", ".........ab..cdd................", ".........aaa..ddca...aca........",
        ".........adbbcddc..acbdc........", "........eeefeeffdacbfdba........", ".......gghhijhdfdbfffdc.........",
        "......kgeiiijjldffffdba.........", "......kmelhhliildfffdc..........", ".....nmoppeeeliildfdaa..........",
        "....nnmqqkgggeliildfddcccca.....", "...nnrksjqkgggeliihlffddddaaa...", "..nrnotsqjqkgggeliihdffffdaaa...",
        ".nrquumqqqjskggeelilldfddc......", ".nornnmqqqqqokggpellihea........", "nuuunukqjqqsqokgggellhea........",
        "nrngnrmrqqqqoqomggphllfddaa.....", "nngnuvwxvqqqoosrmggelleddaaa....", "nnnurqiexrqqsooormxebegcca......",
        "nunmwwpgrvvoooooovtwege....kvkv.", "nnnkegvovrkvororrvkxgg....vkk.kt", ".nnmqeprkkvkktmmmkktu...tvk....k",
        ".tnnmtkktvo.ro..........vk.....t", ".kttrrtvrv..vqo.....tvkk......vk", "..krrrtmvrr.rq.....tvk.......vk.",
        "...mkt..kkrvrv....kvm......vkk..", ".........mrrtkkkktk.......vk....", "..........kkt...........tkk.....",
        "................................", "................................",
    }, colors = {["a"] = {251, 146, 0}, ["b"] = {252, 154, 7}, ["c"] = {251, 138, 0}, ["d"] = {250, 182, 37}, ["e"] = {204, 137, 38}, ["f"] = {253, 201, 55}, ["g"] = {140, 95, 59}, ["h"] = {216, 193, 116}, ["i"] = {249, 227, 136}, ["j"] = {250, 248, 211}, ["k"] = {99, 113, 151}, ["l"] = {245, 204, 85}, ["m"] = {92, 106, 142}, ["n"] = {20, 103, 178}, ["o"] = {175, 195, 226}, ["p"] = {144, 131, 120}, ["q"] = {225, 229, 232}, ["r"] = {118, 159, 192}, ["s"] = {197, 219, 214}, ["t"] = {111, 125, 164}, ["u"] = {49, 128, 182}, ["v"] = {121, 137, 178}, ["w"] = {175, 163, 146}, ["x"] = {117, 115, 124}}},
    gem_big = {rows = {
        "................................", "......abba......................", ".....bcccddddddbb...............",
        "....adefeeeeegggccdbaaaaa.......", "...acgfhiihhffeeggggccccccdb....", "..bdgfhijkiiiihhhhhhhffeggcda...",
        ".bcefhklllllmnnnnookkihfeffca...", ".bcfhijllllpnnnnnnnnnmookihgd...", ".bcehijjjjlonnnnnnnnnnnnnmhgcb..",
        "..dehijjjjjpppppmmmmmnnnnnhegb..", "..bgehkjjjjjllllllpommmnnnkhgb..", "..bcghijjjjlllllllpmmmmmmmkieda.",
        "...bghikjjjlllllllommmmmmoihfda.", "...acfhijjjllllllpmmmmmmokfegda.", "...acefijjjlllllpmmmmmmoifecaa..",
        "....dceikjjlllllpmmmmmkifecda...", "....adehijjllllpommmokhegcaa....", ".....befhkjllllpmmmoihfgda......",
        ".....bgefkjllllommoihecda.......", ".....bcgfijlllpmmoifecda........", "......agfikllpomohfecba.........",
        "......acefillpmkifgcba..........", "......bdgeijlokheecaa...........", ".......dceijkkffgda.............",
        ".......adehiihegda..............", "........bgfffegba...............", "........bcefecba................",
        ".........dggcba.................", ".........bddba..................", ".........aaa....................",
        "................................", "................................",
    }, colors = {["a"] = {0, 0, 0}, ["b"] = {3, 3, 0}, ["c"] = {40, 30, 1}, ["d"] = {16, 12, 1}, ["e"] = {98, 72, 0}, ["f"] = {123, 92, 0}, ["g"] = {70, 51, 1}, ["h"] = {144, 112, 8}, ["i"] = {168, 139, 16}, ["j"] = {233, 201, 1}, ["k"] = {201, 174, 35}, ["l"] = {255, 233, 4}, ["m"] = {253, 247, 124}, ["n"] = {253, 252, 198}, ["o"] = {232, 215, 75}, ["p"] = {254, 237, 41}}},
    bgl_big = {rows = {
        "......aaaaaaaaaaaaaaaaaaaa......", ".....abbbbbbbbbbbbbbbbbbbba.....", "....abccccccccccccccccccccda....",
        "....abeffggggggggggggggffcba....", "...abeffgbbbbbbbbbbbbbhgffcba...", "...abefgbaaaaaaaaaaaaaabgfcba...",
        "...abegia..............abfcba...", "...abeeja..............abecba...", "...aaaaaaaaaaaaaaaaaaaaaaaaaa...",
        "..acccccccggggggggggggiiiiiiia..", ".acccccccccccccccccccccccccccba.", "accccccccccgccccccgggccccbbbbcba",
        "acccccckkkkcckkkkkcgckkkkcbbbcba", "acccccklllkkcllllkkcklllkkcbbbba", "abbbbclkcclkclkcclkclkcclkcbbcba",
        "aggggclkccccclkcclkclkcccccmmmma", "aggggclkcbbbcllkklkcllkkkcmmmmma", "aagggclkcbbbclllllcbclllkkcmmma.",
        "..aggclkccccclkcccbccccclkcmma..", "...agclkcckkclkcbbbckkcclkcma...", "....aclkkklkclkcbbbclkkklkca....",
        ".....acllllcclkcbbbbcllllca.....", "......accccbccccbbbbbcccca......", ".......aggggbbbbbbbbmmmma.......",
        "........agggbbbbbbbbmmma........", ".........agggbbbbbbbmma.........", "..........aggbbbbbbbma..........",
        "...........aggbbbbbma...........", "............agbbbbma............", ".............agbbma.............",
        "..............abba..............", "...............aa...............",
    }, colors = {["a"] = {35, 50, 124}, ["b"] = {0, 162, 255}, ["c"] = {255, 255, 255}, ["d"] = {5, 171, 237}, ["e"] = {143, 204, 249}, ["f"] = {185, 240, 253}, ["g"] = {0, 255, 255}, ["h"] = {6, 170, 237}, ["i"] = {0, 174, 239}, ["j"] = {18, 162, 233}, ["k"] = {49, 67, 146}, ["l"] = {96, 140, 198}, ["m"] = {27, 102, 255}}},
    black = {rows = {
        "...abbbbbbbbbbbba...", "...cdeeeeeeeeeedc...", "..bfdghffffffhgijb..",
        "..kjglaaaaaaaakgik..", "..amca........andk..", "..nhnnlllllllkabkk..",
        ".giiiiidiiiddiidjec.", "hiiijhfdmffjjmfghcjb", "cdeekhamnclcgkhagnfk",
        "lhhekieecgdlglijjlnb", "kggelgljfklhjcbnmbba", ".lgekijdnfemeeikgla.",
        "..lebhkmcfnhgamlgb..", "...ngnfdmjnlmmhgn...", "....ndjfgmcclhmn....",
        ".....kmfllcclba.....", "......lgncccla......", ".......lfccla.......",
        "........lnla........", ".........bb.........",
    }, colors = {["a"] = {6, 6, 6}, ["b"] = {16, 16, 16}, ["c"] = {63, 63, 63}, ["d"] = {186, 186, 186}, ["e"] = {174, 174, 174}, ["f"] = {106, 106, 106}, ["g"] = {137, 137, 137}, ["h"] = {93, 93, 93}, ["i"] = {224, 224, 224}, ["j"] = {153, 153, 153}, ["k"] = {26, 26, 26}, ["l"] = {44, 44, 44}, ["m"] = {122, 122, 122}, ["n"] = {77, 77, 77}}},
    bgl = {rows = {
        "...abbbbbbbbbbbba...", "...cdddddddddddde...", "..befghhhhhhhhgfgb..",
        "..ighiaaaaaaaaigfi..", "..beca........aejb..", "..kkkkiiiiiiiibbbb..",
        ".lfffffdddfdgdfdgdm.", "kffflkldlkkgglklecgb", "mjjjnkalmmmmlnmalceb",
        "ihhjnfjjmljnlmfjjceb", "nhhjngcglnnkjmaklcca", ".ihdnfjjmljgjjfnlca.",
        "..idnknlmlcelaknln..", "...klklfljccglklk...", "....kggeeecccelk....",
        ".....bhhcccccca.....", "......ihhcccca......", ".......ihccca.......",
        "........ihca........", ".........bb.........",
    }, colors = {["a"] = {29, 62, 152}, ["b"] = {10, 89, 178}, ["c"] = {8, 146, 240}, ["d"] = {182, 246, 254}, ["e"] = {70, 181, 244}, ["f"] = {239, 253, 254}, ["g"] = {127, 241, 254}, ["h"] = {10, 232, 255}, ["i"] = {15, 120, 189}, ["j"] = {191, 216, 240}, ["k"] = {128, 138, 185}, ["l"] = {173, 182, 216}, ["m"] = {90, 134, 199}, ["n"] = {54, 98, 176}}},
    dl = {rows = {
        "...abccccccccccca...", "...cdeffffffffffg...", "..hijjdddddddddkeb..",
        "..bgkclaaaaaaabgfm..", "..bgkl........lgfc..", ".hcighhhhhhhhhhmdma.",
        "lmgddjjjjjjjjjjddjml", "hinefffffffffffffejh", "hinknjkejjjkejjkffjh",
        "hinjclaiallidalckfjh", "hikclhlaaaalblhlcfjh", "hinmlimmlcclhlmcifjh",
        "hikmliedallbilllgfjh", "hiemlimmlhinmcmlcfjh", "hikmlllalcfkalalcfjh",
        "hinjcabiacnndhacjejh", "binkkjeejjnneejjnnjb", "amdknkeknnnneknnnnga",
        ".ciiiiiiiiiiiiiiigc.", "..bhhhhhhhhhhhhhhb..",
    }, colors = {["a"] = {69, 189, 206}, ["b"] = {83, 202, 219}, ["c"] = {112, 205, 219}, ["d"] = {192, 242, 249}, ["e"] = {244, 252, 254}, ["f"] = {255, 255, 255}, ["g"] = {178, 233, 240}, ["h"] = {76, 196, 213}, ["i"] = {161, 228, 237}, ["j"] = {211, 245, 249}, ["k"] = {225, 248, 251}, ["l"] = {41, 163, 181}, ["m"] = {143, 224, 235}, ["n"] = {217, 244, 248}}},
    gem = {rows = {
        "....................", "...abbcaaa..........", "..adeeeefddbcccca...",
        ".adeghgggiiiiefdda..", "abeijjjkllllkggiib..", ".beghhhkllllllllida.",
        ".afihhhjjjjmkkklgfa.", "..bighhjjjjmkkkkgic.", "..ceihhjjjjkkkkgedc.",
        "..adihhjjjmkkkgeda..", "...beghjjjkkkgfda...", "...cfihjjmkkgfba....",
        "....bihjjkkifca.....", "....cfgjmgifc.......", "....adihgedc........",
        ".....beieda.........", ".....cfeba..........", "......bba...........",
        "......aa............", "....................",
    }, colors = {["a"] = {4, 3, 0}, ["b"] = {34, 24, 0}, ["c"] = {14, 11, 1}, ["d"] = {62, 45, 0}, ["e"] = {131, 98, 1}, ["f"] = {100, 74, 0}, ["g"] = {182, 155, 31}, ["h"] = {226, 197, 20}, ["i"] = {146, 113, 9}, ["j"] = {255, 234, 4}, ["k"] = {253, 247, 128}, ["l"] = {253, 252, 206}, ["m"] = {254, 240, 57}}},
    remote = {rows = {
        "....................", ".........a..........", "......a.aa..........",
        "......aaaba..aa.....", ".....cddaeaabba.....", "....cdfgfebeeb......",
        "....hdffgfeeea......", "...ijkccegfeba......", "..iijglccegfeebbaa..",
        ".ijijgglccefeeeba...", "ijiijggjlccefea.....", "immilggjjlcceebaa...",
        "imijhhjjjjncedda....", "iihkhlljjjjndc...nnn", "mihclllnlnnnh..nn..n",
        ".mmlnll.j....nnn...n", ".njlnlnlj...nn....n.", ".....mllnnnnn...nn..",
        ".......l.......nn...", "....................",
    }, colors = {["a"] = {248, 152, 7}, ["b"] = {248, 170, 31}, ["c"] = {148, 98, 45}, ["d"] = {219, 141, 40}, ["e"] = {248, 191, 52}, ["f"] = {227, 208, 144}, ["g"] = {251, 236, 172}, ["h"] = {132, 125, 138}, ["i"] = {47, 130, 187}, ["j"] = {170, 198, 214}, ["k"] = {165, 167, 154}, ["l"] = {126, 139, 175}, ["m"] = {62, 106, 152}, ["n"] = {104, 119, 158}}},
}
do
    local function u32of(c, a)
        return (a << 24) | (c[3] << 16) | (c[2] << 8) | c[1] -- ImGui packs colours as 0xAABBGGRR
    end

    local function drawList()
        for _, name in ipairs({"GetWindowDrawList", "GetForegroundDrawList"}) do
            if type(ImGui[name]) == "function" then
                local ok, dl = pcall(ImGui[name])
                if ok and dl then return dl end
            end
        end
    end

    -- Reads an ImGui x, y value that may come back as two numbers or as an ImVec2.
    local function vec(name)
        if type(ImGui[name]) ~= "function" then return nil end
        local ok, x, y = pcall(ImGui[name])
        if not ok or x == nil then return nil end
        if type(x) == "number" then return x, y end
        local okV, vx, vy = pcall(function() return x.x, x.y end)
        if okV and type(vx) == "number" then return vx, vy end
    end

    -- Without these the window can't be measured, so it gets a fixed size.
    PICTURE.fixed = type(ImGui.GetWindowPos) ~= "function" or type(ImGui.GetWindowSize) ~= "function"
    local clip, topGap = nil, 0

    -- Call right after ImGui.Begin: works out the visible part of the window, so
    -- pictures never show outside it (small, scrolled or closed window).
    function PICTURE.begin(shown)
        clip = nil
        local cx, cy = vec("GetCursorScreenPos")
        if shown == false or not cx then return end
        local x, y = vec("GetWindowPos")
        local w, h = vec("GetWindowSize")
        if x and w then
            topGap = math.max(topGap, math.min(60, cy - y)) -- title bar height (cy is higher up when scrolled)
            if h <= topGap then return end
            clip = {x + 2, y + topGap - 4, x + w - 16, y + h - 4}
        else
            clip = {cx - 8, cy - 4, cx + 376, cy + 510}
        end
    end

    -- Screen position of the next item, or nil when pictures can't be drawn.
    function PICTURE.pos()
        if not SYMBOL.on or PICTURE.broken then return nil end
        if type(ImGui.GetCursorScreenPos) == "function" then
            local ok, x, y = pcall(ImGui.GetCursorScreenPos)
            if ok and type(x) == "number" and type(y) == "number" then return x, y end
            if ok and x then
                local okV, vx, vy = pcall(function() return x.x, x.y end)
                if okV and type(vx) == "number" and type(vy) == "number" then return vx, vy end
            end
        end
        PICTURE.broken = true
        LogToConsole("`4[Osas] item pictures are not supported by this Bothax build, using symbols")
        return nil
    end

    -- Draws one picture with its top-left corner at x, y.
    function PICTURE.draw(name, x, y, size, dim)
        if not clip then return end
        local art, dl = PICTURE[name], drawList()
        local ok, err = pcall(function()
            assert(dl, "no draw list")
            if not art.runs then -- join equal neighbours, so fewer boxes are needed
                local open = {}
                art.runs = {}
                for row, line in ipairs(art.rows) do
                    local col = 1
                    while col <= #line do
                        local ch, first = line:sub(col, col), col
                        while col < #line and line:sub(col + 1, col + 1) == ch do col = col + 1 end
                        if ch ~= "." then
                            local id = first .. ":" .. col .. ch
                            if open[id] and open[id][5] == row - 1 then
                                open[id][5] = row
                            else
                                open[id] = {first - 1, row - 1, col, art.colors[ch], row}
                                art.runs[#art.runs + 1] = open[id]
                            end
                        end
                        col = col + 1
                    end
                end
            end
            local cell = size / #art.rows[1]
            for _, run in ipairs(art.runs) do
                local x1 = math.max(clip[1], math.floor(x + run[1] * cell))
                local y1 = math.max(clip[2], math.floor(y + run[2] * cell))
                local x2 = math.min(clip[3], math.floor(x + run[3] * cell))
                local y2 = math.min(clip[4], math.floor(y + run[5] * cell))
                if x2 > x1 and y2 > y1 then
                    dl:AddRectFilled(ImVec2(x1, y1), ImVec2(x2, y2), u32of(run[4], dim and 90 or 255))
                end
            end
        end)
        if not ok then
            PICTURE.broken = true
            LogToConsole("`4[Osas] item pictures failed, using symbols: " .. tostring(err))
        end
    end

    -- Text with a picture in front of it (the spaces keep room for it).
    function PICTURE.text(name, color, text, symbol)
        local x, y = PICTURE.pos()
        if x then
            colored(color, "       " .. text)
            PICTURE.draw(name, x, y - 2, 20)
        else
            colored(color, symbol and sym(symbol, text) or text)
        end
    end
end

local function header(text, badge, badgeCol)
    ImGui.Spacing()
    colored(C.brand, text)
    if badge and badge ~= "" then
        ImGui.SameLine(0, 8)
        colored(badgeCol or C.draw, badge)
    end
    ImGui.Separator()
    ImGui.Spacing()
end

-- Window theme ("Osas Rose"), modelled on Beyond Bot's Proxy.lua themes.
local THEME_COLORS = {
    {"Text",                 ImVec4(0.96, 0.93, 0.95, 1.00)},
    {"TextDisabled",         ImVec4(0.60, 0.54, 0.58, 1.00)},
    {"WindowBg",             ImVec4(0.08, 0.07, 0.09, 0.96)},
    {"ChildBg",              ImVec4(0.11, 0.09, 0.12, 0.90)},
    {"PopupBg",              ImVec4(0.09, 0.08, 0.10, 0.98)},
    {"Border",               ImVec4(0.85, 0.30, 0.62, 0.55)},
    {"FrameBg",              ImVec4(0.18, 0.12, 0.17, 1.00)},
    {"FrameBgHovered",       ImVec4(0.28, 0.16, 0.24, 1.00)},
    {"FrameBgActive",        ImVec4(0.38, 0.18, 0.30, 1.00)},
    {"TitleBg",              ImVec4(0.09, 0.06, 0.09, 1.00)},
    {"TitleBgActive",        ImVec4(0.52, 0.14, 0.36, 1.00)},
    {"TitleBgCollapsed",     ImVec4(0.09, 0.06, 0.09, 0.80)},
    {"ScrollbarBg",          ImVec4(0.07, 0.06, 0.08, 0.60)},
    {"ScrollbarGrab",        ImVec4(0.62, 0.20, 0.44, 0.85)},
    {"ScrollbarGrabHovered", ImVec4(0.78, 0.26, 0.54, 1.00)},
    {"ScrollbarGrabActive",  ImVec4(0.92, 0.32, 0.64, 1.00)},
    {"CheckMark",            ImVec4(1.00, 0.45, 0.75, 1.00)},
    {"SliderGrab",           ImVec4(0.88, 0.30, 0.62, 1.00)},
    {"SliderGrabActive",     ImVec4(1.00, 0.42, 0.74, 1.00)},
    {"Button",               ImVec4(0.62, 0.17, 0.42, 1.00)},
    {"ButtonHovered",        ImVec4(0.80, 0.24, 0.55, 1.00)},
    {"ButtonActive",         ImVec4(0.48, 0.12, 0.33, 1.00)},
    {"Header",               ImVec4(0.48, 0.14, 0.34, 0.88)},
    {"HeaderHovered",        ImVec4(0.68, 0.20, 0.48, 0.96)},
    {"HeaderActive",         ImVec4(0.82, 0.25, 0.58, 1.00)},
    {"Separator",            ImVec4(0.66, 0.22, 0.48, 0.55)},
    {"Tab",                  ImVec4(0.32, 0.10, 0.23, 0.90)},
    {"TabHovered",           ImVec4(0.76, 0.22, 0.52, 0.96)},
    {"TabActive",            ImVec4(0.60, 0.16, 0.42, 1.00)},
    {"TableHeaderBg",        ImVec4(0.26, 0.10, 0.20, 0.95)},
    {"TableBorderStrong",    ImVec4(0.66, 0.22, 0.48, 0.60)},
    {"TableBorderLight",     ImVec4(0.44, 0.15, 0.32, 0.35)},
}
local COL_ENUM = {
    Text = 0, TextDisabled = 1, WindowBg = 2, ChildBg = 3, PopupBg = 4, Border = 5,
    FrameBg = 7, FrameBgHovered = 8, FrameBgActive = 9, TitleBg = 10, TitleBgActive = 11,
    TitleBgCollapsed = 12, ScrollbarBg = 14, ScrollbarGrab = 15, ScrollbarGrabHovered = 16,
    ScrollbarGrabActive = 17, CheckMark = 18, SliderGrab = 19, SliderGrabActive = 20,
    Button = 21, ButtonHovered = 22, ButtonActive = 23, Header = 24, HeaderHovered = 25,
    HeaderActive = 26, Separator = 27, Tab = 33, TabHovered = 34, TabActive = 35,
    TableHeaderBg = 42, TableBorderStrong = 43, TableBorderLight = 44,
}
local THEME_VARS = { -- float style vars only (ImVec2 vars can break Bothax)
    {"WindowRounding", 8.0}, {"ChildRounding", 6.0}, {"FrameRounding", 5.0},
    {"ScrollbarRounding", 6.0}, {"GrabRounding", 4.0}, {"TabRounding", 5.0},
}
local themeOk = nil -- nil = not probed yet

local function colEnum(name)
    if ImGui.Col and ImGui.Col[name] ~= nil then return ImGui.Col[name] end
    return COL_ENUM[name]
end

local function varEnum(name)
    if ImGui.StyleVar and ImGui.StyleVar[name] ~= nil then return ImGui.StyleVar[name] end
    if ImGui["StyleVar_" .. name] ~= nil then return ImGui["StyleVar_" .. name] end
    return nil
end

local function pushTheme()
    if themeOk == false then return 0, 0 end
    local colors, vars = 0, 0
    for _, entry in ipairs(THEME_COLORS) do
        local id = colEnum(entry[1])
        if id ~= nil and pcall(ImGui.PushStyleColor, id, entry[2]) then colors = colors + 1 end
    end
    if colors == 0 then themeOk = false return 0, 0 end
    if ImGui.PushStyleVar then
        for _, entry in ipairs(THEME_VARS) do
            local id = varEnum(entry[1])
            if id ~= nil and pcall(ImGui.PushStyleVar, id, entry[2]) then vars = vars + 1 end
        end
    end
    themeOk = true
    return colors, vars
end

local function popTheme(colors, vars)
    if vars > 0 then
        if not pcall(ImGui.PopStyleVar, vars) then for _ = 1, vars do pcall(ImGui.PopStyleVar) end end
    end
    if colors > 0 then
        if not pcall(ImGui.PopStyleColor, colors) then for _ = 1, colors do pcall(ImGui.PopStyleColor) end end
    end
end

local liveGems = {p1 = 0, p2 = 0, at = 0}

local function drawStatus()
    -- Refresh live gem counts about 4x per second, not every frame.
    local now = (os.clock or os.time)()
    if P1Pos and now - liveGems.at > 0.25 then
        liveGems.p1, liveGems.p2, liveGems.at = getGems(P1Pos), getGems(P2Pos), now
    end

    local badge, badgeCol = "[ IDLE ]", C.draw
    if bj.active then badge, badgeCol = "[ BJ ROUND " .. bj.round .. " ]", C.bgl
    elseif takeRunning then badge, badgeCol = "[ TAKING ]", C.bgl
    elseif totalPrizeDL > 0 then badge, badgeCol = "[ LIVE ]", C.win end
    header(sym("home", "BTK Hoster  |  Room " .. tostring(currentRoom or "?")), badge, badgeCol)

    header(sym("user", "Players"))
    colored(C.text, p1Name ~= "nil" and p1Name or "-")
    ImGui.SameLine()
    colored(C.muted, " vs ")
    ImGui.SameLine()
    colored(C.text, p2Name ~= "nil" and p2Name or "-")

    if totalPrizeDL > 0 then
        colored(C.muted, "Bet")
        ImGui.SameLine()
        colored(C.bgl, formatSmartDL(p1BetDL) .. "  vs  " .. formatSmartDL(p2BetDL))
        colored(C.muted, "Prize")
        ImGui.SameLine()
        colored(C.win, formatSmartDL(totalPrizeDL))
        ImGui.SameLine()
        colored(C.muted, "(tax " .. formatSmartDL(currentTaxDL) .. ")")
    end

    local g1, g2 = liveGems.p1, liveGems.p2
    local c1 = g1 > g2 and C.win or (g1 < g2 and C.lose or C.draw)
    local c2 = g2 > g1 and C.win or (g2 < g1 and C.lose or C.draw)
    PICTURE.text("gem", C.muted, "Gems  Kiri")
    ImGui.SameLine()
    colored(c1, tostring(g1))
    ImGui.SameLine()
    colored(C.muted, "-")
    ImGui.SameLine()
    colored(c2, tostring(g2))
    ImGui.SameLine()
    colored(C.muted, "Kanan")

    header(sym("bag", "Inventory"))
    PICTURE.text("black", C.black, inv(ID_BLACK) .. " Black", "lock")
    ImGui.SameLine()
    PICTURE.text("bgl", C.bgl, inv(ID_BGL) .. " BGL")
    ImGui.SameLine()
    PICTURE.text("dl", C.dl, inv(ID_DL) .. " DL")
    ImGui.SameLine()
    PICTURE.text("remote", C.muted, inv(ID_CHAND) .. " Chand")
end

-- ---------------------------------------------------------------- tile overlay
-- Same boxes as the CGT version: pink on bet tiles, green/red/yellow on the
-- gem tiles with the gem count above. Uses GetCamera() + an ImGui draw list.
local showOverlay = true
local overlayBroken = false

local function u32(r, g, b, a)
    if type(ImGui.ColorConvertFloat4ToU32) == "function" then
        local ok, v = pcall(ImGui.ColorConvertFloat4ToU32, ImVec4(r / 255, g / 255, b / 255, a / 255))
        if ok and v then return v end
    end
    if type(ImGui.GetColorU32) == "function" then
        local ok, v = pcall(ImGui.GetColorU32, ImVec4(r / 255, g / 255, b / 255, a / 255))
        if ok and v then return v end
    end
    -- ImGui packs colours as 0xAABBGGRR
    return ((a & 0xFF) << 24) | ((b & 0xFF) << 16) | ((g & 0xFF) << 8) | (r & 0xFF)
end

local function overlayDrawList()
    for _, name in ipairs({"GetBackgroundDrawList", "GetForegroundDrawList"}) do
        if type(ImGui[name]) == "function" then
            local ok, dl = pcall(ImGui[name])
            if ok and dl then return dl end
        end
    end
    return nil
end

-- WorldCamera (Bothax docs): pos, center, scale, screensize, viewsize.
-- pos = top-left of the view in world pixels; viewsize = world pixels visible;
-- screensize = screen pixels. Zoom = screensize / viewsize (falls back to scale).
local function cameraZoom(cam)
    if cam.viewsize and cam.screensize and (cam.viewsize.x or 0) > 0 and (cam.viewsize.y or 0) > 0 then
        return cam.screensize.x / cam.viewsize.x, cam.screensize.y / cam.viewsize.y
    end
    local s = tonumber(cam.scale) or 1
    if s == 0 then s = 1 end
    return s, s
end

local function worldToScreen(cam, wx, wy, zx, zy)
    return (wx - cam.pos.x) * zx, (wy - cam.pos.y) * zy
end

local function drawOverlay(g1, g2)
    if not showOverlay or overlayBroken or not D1Pos then return end
    local okCam, cam = pcall(GetCamera)
    if not okCam or not cam or not cam.pos then return end
    local dl = overlayDrawList()
    if not dl then overlayBroken = true return end
    local ratioX, ratioY = cameraZoom(cam)

    local function box(tile, col, label)
        local x1, y1 = worldToScreen(cam, tile.x * 32, tile.y * 32, ratioX, ratioY)
        local x2, y2 = worldToScreen(cam, tile.x * 32 + 32, tile.y * 32 + 32, ratioX, ratioY)
        local ok = pcall(dl.AddRect, dl, ImVec2(x1, y1), ImVec2(x2, y2), col, 0, 0, 2)
        if not ok then overlayBroken = true return end
        if label then pcall(dl.AddText, dl, ImVec2(x1 + 3, y1 - 16), col, label) end
    end

    local pink = u32(255, 90, 170, 230)
    local green, red, yellow = u32(90, 230, 115, 230), u32(255, 100, 100, 230), u32(255, 215, 80, 230)
    local c1 = g1 > g2 and green or (g1 < g2 and red or yellow)
    local c2 = g2 > g1 and green or (g2 < g1 and red or yellow)

    -- HUD (banner, score, BJ bars, name tags, winner flash)
    local function hudRect(x1, y1, x2, y2, c, filled)
        local sx1, sy1 = worldToScreen(cam, x1, y1, ratioX, ratioY)
        local sx2, sy2 = worldToScreen(cam, x2, y2, ratioX, ratioY)
        local col = u32(c[1], c[2], c[3], c[4])
        if filled then pcall(dl.AddRectFilled, dl, ImVec2(sx1, sy1), ImVec2(sx2, sy2), col, 3)
        else pcall(dl.AddRect, dl, ImVec2(sx1, sy1), ImVec2(sx2, sy2), col, 3, 0, 2) end
    end
    local function hudText(x, y, str, c)
        local sx, sy = worldToScreen(cam, x, y, ratioX, ratioY)
        pcall(dl.AddText, dl, ImVec2(sx, sy), u32(c[1], c[2], c[3], c[4]), str)
    end
    pcall(drawBtkHud, hudRect, hudText, g1, g2)

    box(D1Pos, pink, "P1 bet"); box(W1Pos, pink)
    box(D2Pos, pink, "P2 bet"); box(W2Pos, pink)
    for i, t in ipairs(P1Pos) do box(t, c1, i == 1 and (g1 .. " gems") or nil) end
    for i, t in ipairs(P2Pos) do box(t, c2, i == 1 and (g2 .. " gems") or nil) end
end

AddHook("ondraw", "btk_ui", function()
    if not scriptEnabled or not showUI then return end

    pcall(ImGui.SetNextWindowSize, ImVec2(400, 560),
        PICTURE.fixed and ((ImGui.Cond and ImGui.Cond.Always) or 1) or (ImGui.Cond and ImGui.Cond.FirstUseEver) or 4)
    pcall(drawOverlay, liveGems.p1, liveGems.p2)
    local themeColors, themeVars = pushTheme()
    PICTURE.begin((ImGui.Begin("Osas BTK Proxy##btk")))

    drawStatus()
    ImGui.Spacing()

    if ImGui.BeginTabBar("MainTabBar") then

        if ImGui.BeginTabItem(sym("game", "GAME") .. "###GAME") then
            header(sym("gear", "Controls"), totalPrizeDL > 0 and ("[ PRIZE " .. formatSmartDL(totalPrizeDL) .. " ]") or "", C.win)
            local hasBet = totalPrizeDL > 0 and not bj.active
            local w = 112

            colored(C.muted, "Game mode")
            ImGui.SameLine()
            local locked = totalPrizeDL > 0 or takeRunning or bj.active
            for _, m in ipairs({{"BTK", "BTK"}, {"BJ", "BJ (21)"}}) do
                ImGui.SameLine()
                if locked and gameMode ~= m[1] then
                    disabledButton(m[2] .. "##mode", ImVec2(80, 24))
                elseif styledButton(m[2] .. "##mode", ImVec2(80, 24), gameMode == m[1] and BTN.green or BTN.grey) and not locked then
                    gameMode = m[1]
                end
            end
            if bj.active then
                colored(C.bgl, string.format("BJ round %d  |  Kiri %d - %d Kanan  (target %d)", bj.round, bj.g1, bj.g2, BJ_TARGET))
            end

            -- Picture on top of the button, name below it; symbol + name otherwise.
            local function face(name, symbol, text)
                local x, y = PICTURE.pos()
                if not x then return sym(symbol, text), function() end end
                return "\n\n" .. text, function(dim) PICTURE.draw(name, x + (w - 32) / 2, y + 6, 32, dim) end
            end
            local label, paint = face("take_big", "take", takeRunning and "Taking..." or "Take")
            local takeLocked = takeRunning or totalPrizeDL > 0 or bj.active
            local takeClicked = styledButton(label .. "###take", ImVec2(w, 70), takeLocked and BTN.grey or BTN.blue)
            paint(takeLocked)
            if takeClicked and not takeLocked then
                startTake()
            end
            ImGui.SameLine()
            label, paint = face("gem_big", "star", "Gems")
            if not hasBet then
                disabledButton(label .. "###gems", ImVec2(w, 70))
            elseif styledButton(label .. "###gems", ImVec2(w, 70), BTN.amber) then
                local g1, g2 = getGems(P1Pos), getGems(P2Pos)
                if g1 > g2 then
                    ngomong(string.format("`2[WIN] `0Kiri `2%d (gems) `0- `4%d (gems) `0Kanan `4[LOSE]", g1, g2))
                elseif g2 > g1 then
                    ngomong(string.format("`4[LOSE] `0Kiri `4%d (gems) `0- `2%d (gems) `0Kanan `2[WIN]", g1, g2))
                else
                    ngomong(string.format("`9[DRAW] `0Kiri `9%d (gems) `0- `9%d (gems) `0Kanan `9[DRAW]", g1, g2))
                end
            end
            paint(not hasBet)
            ImGui.SameLine()
            label, paint = face("bgl_big", "money", "Drop")
            if not hasBet then
                disabledButton(label .. "###drop", ImVec2(w, 70))
            elseif styledButton(label .. "###drop", ImVec2(w, 70), BTN.green) then
                dropWin = true
            end
            paint(not hasBet)

            ImGui.Spacing()
            if styledButton(sym("pin", "Return Center") .. "###center", ImVec2(w * 2 + 8, 36), BTN.grey) then
                RunThread(function()
                    if PH then
                        returnHostPosition()
                        textoverlay("`2[CENTER] `0Returned to Room " .. currentRoom)
                    end
                end)
            end
            ImGui.SameLine()
            if styledButton(sym("reset", "Reset Bet") .. "###reset", ImVec2(w, 36), BTN.red) then
                if bj.active then
                    textoverlay("`4[WAIT] `0BJ game is running")
                elseif takeRunning then
                    textoverlay("`4[WAIT] `0Take is still running")
                else
                    resetBet()
                    textoverlay("`2[RESET] `0Bet reset")
                end
            end
            ImGui.Spacing()
            if styledButton(sym("money", "Test Drop Winner (10 DL vs 10 DL)") .. "###testdrop", ImVec2(w * 3 + 16, 30), BTN.amber) then
                startTestDrop()
            end
            ImGui.EndTabItem()
        end

        if ImGui.BeginTabItem(sym("bolt", "CHEATS") .. "###CHEATS") then
            header(sym("bolt", "Click Actions"), (pull and "[ PULL ]") or (kick and "[ KICK ]") or (tpClick and "[ TP ]") or "[ OFF ]", (pull or kick or tpClick) and C.win or C.muted)
            local pullChanged
            pullChanged, pull = ImGui.Checkbox("Fast Pull", pull or false)
            if pullChanged and pull then kick = false end
            local kickChanged
            kickChanged, kick = ImGui.Checkbox("Fast Kick", kick or false)
            if kickChanged and kick then pull = false end
            _, tpClick = ImGui.Checkbox("TP Click", tpClick or false)
            _, showOverlay = ImGui.Checkbox("Show tile overlay", showOverlay)
            _, SYMBOL.on = ImGui.Checkbox("Show symbols and pictures", SYMBOL.on)
            if overlayBroken then colored(C.lose, "Overlay not supported by this Bothax build") end

            header(sym("chat", "Auto Spam"), spamRunning and "[ RUNNING ]" or "[ IDLE ]", spamRunning and C.win or C.draw)
            local spamChanged
            spamChanged, spamEnabled = ImGui.Checkbox("Enabled", spamEnabled)
            if spamChanged and not spamEnabled then
                spamRunning = false
                spamMessage = ""
                nextSpamTime = os.time() + 7
            end
            if spamEnabled then
                _, spamMessage = ImGui.InputText("Message", spamMessage or "", 256)
                if styledButton(sym("play", spamRunning and "Running" or "Start Spam") .. "###spam", ImVec2(120, 30), spamRunning and BTN.green or BTN.blue) then
                    if spamMessage ~= "" then
                        spamRunning = true
                        type25SpamAllowed = true
                        nextSpamTime = os.time()
                    end
                end
            end
            ImGui.EndTabItem()
        end

        if ImGui.BeginTabItem(sym("list", "LOGS") .. "###LOGS") then
            header(sym("list", "Game History"), "[ " .. #gameRows .. " GAMES ]", C.bgl)
            if #gameRows == 0 then
                colored(C.muted, "No games yet.")
            elseif type(ImGui.BeginTable) == "function" and ImGui.BeginTable("BtkLogTable", 5) then
                ImGui.TableSetupColumn("#", 0, 0.08)
                ImGui.TableSetupColumn("Kiri", 0, 0.28)
                ImGui.TableSetupColumn("Kanan", 0, 0.28)
                ImGui.TableSetupColumn("Bet", 0, 0.18)
                ImGui.TableSetupColumn("Gems", 0, 0.18)
                ImGui.TableHeadersRow()
                for _, row in ipairs(gameRows) do
                    ImGui.TableNextRow()
                    ImGui.TableNextColumn()
                    colored(C.muted, tostring(row.n))
                    ImGui.TableNextColumn()
                    colored(row.winner == "left" and C.win or (row.winner == "right" and C.lose or C.draw), row.p1)
                    ImGui.TableNextColumn()
                    colored(row.winner == "right" and C.win or (row.winner == "left" and C.lose or C.draw), row.p2)
                    ImGui.TableNextColumn()
                    colored(C.bgl, row.bet)
                    ImGui.TableNextColumn()
                    colored(C.text, row.g1 .. " - " .. row.g2)
                end
                ImGui.EndTable()
            else
                for _, log in ipairs(gameLogs or {}) do
                    ImGui.TextWrapped(log)
                    ImGui.Separator()
                end
            end
            ImGui.EndTabItem()
        end

        ImGui.EndTabBar()
    end

    ImGui.End()
    popTheme(themeColors, themeVars)
end)

RunThread(function()
    local valid, reason = detectRoom()
    if valid then
        scriptEnabled = true
        ChangeValue("[C] Modfly", false)
        deployShadowFarm()
        local info = GetLocal()
        if info then
            ngomong("`2[START] `0Osas BTK Proxy is `2running")
        end
        updateBar()
        takeChandeliers()
        Sleep(1000)
        SendPacket(2, "action|dialog_return\ndialog_name|popup\nbuttonClicked|bgls")
        Sleep(5000)
        if not startWebhookSent then
            sendStartWebhook(0)
        end
    else
        textoverlay("`4" .. tostring(reason))
        sendInvalidStartWebhook(reason)
    end
end)

while true do
    if scriptEnabled and spamEnabled and spamRunning and type25SpamAllowed
        and spamMessage ~= "" and os.time() >= nextSpamTime then
        ngomong(spamMessage)
        nextSpamTime = os.time() + 7
    end

    if scriptEnabled and not autoConvertPaused and inv(ID_WL) >= 100 then
        convertWLToDL()
    end

    if scriptEnabled and not autoConvertPaused and inv(ID_DL) >= 100 then
        convertDLToBGL()
    end

    if scriptEnabled and not autoConvertPaused and inv(ID_BGL) >= 100 then
        convertBGLToBlack()
    end

    if scriptEnabled and dropWin then
        dropWin = false
        autoConvertPaused = true
        ChangeValue("[C] Modfly", true)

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
            ngomong(string.format("`9[DRAW] `0Kiri `9%d (gems) `0- `9%d (gems) `0Kanan `9[DRAW]", p1Gems, p2Gems))
            Sleep(500)

            placeChandeliers()

            returnHostPosition()
            autoConvertPaused = false
            ChangeValue("[C] Modfly", false)
            goto continue
        end
        Sleep(800)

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
                SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|"..ID_BLACK.."|\nitem_count|"..blk)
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
                SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|"..ID_BGL.."|\nitem_count|"..bgl)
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
                SendPacket(2, "action|dialog_return\ndialog_name|drop\nitem_drop|"..ID_DL.."|\nitem_count|"..dl)
                totalPrizeDL = totalPrizeDL - dl
                Sleep(400)
            end
        end

        local loserUserID = (winnerSide == "left") and p2UserID or p1UserID
        local donationShare = (loserUserID == SPECIAL_LOSER_USER_ID) and 0.2 or 0.5
        local taxDropped = donateTaxShare(currentTaxDL, donationShare)
        if taxDropped then
            currentTaxDL = 0
            returnHostPosition()
            Sleep(600)
        else
            textoverlay("`4[WARNING] `0Tax not fully dropped, staying here")
            ngomong("`4[WARNING] `0Tax donation drop failed, staying here.")
        end

        logGame()
        autoConvertPaused = false
        ChangeValue("[C] Modfly", false)
        ::continue::
    end
    Sleep(50)
end

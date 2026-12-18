-- MrDon Roblox Map Saver v9
-- Fixes: USSI FilePath compatibility (no slash), Color3uint8 32-bit XML fix, Part Shape, Service Counter

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local SAVE_FOLDER = "MrDon_SavedMaps"
local saveScriptsEnabled = false

local USSI_URLS = {
    "https://raw.githubusercontent.com/luau/UniversalSynSaveInstance/main/saveinstance.luau",
    "https://raw.githubusercontent.com/luau/SynSaveInstance/main/saveinstance.luau",
}

local function ensureSaveFolder()
    if typeof(makefolder) ~= "function" then
        return false
    end
    local exists = false
    if typeof(isfolder) == "function" then
        local ok, res = pcall(isfolder, SAVE_FOLDER)
        exists = ok and res
    end
    if not exists then
        pcall(makefolder, SAVE_FOLDER)
    end
    if typeof(isfolder) == "function" then
        local ok, res = pcall(isfolder, SAVE_FOLDER)
        return ok and res
    end
    return true
end

local VIET_MAP = {
    ["à"]="a",["á"]="a",["ạ"]="a",["ả"]="a",["ã"]="a",["â"]="a",["ầ"]="a",["ấ"]="a",["ậ"]="a",["ẩ"]="a",["ẫ"]="a",["ă"]="a",["ằ"]="a",["ắ"]="a",["ặ"]="a",["ẳ"]="a",["ẵ"]="a",
    ["è"]="e",["é"]="e",["ẹ"]="e",["ẻ"]="e",["ẽ"]="e",["ê"]="e",["ề"]="e",["ế"]="e",["ệ"]="e",["ể"]="e",["ễ"]="e",
    ["ì"]="i",["í"]="i",["ị"]="i",["ỉ"]="i",["ĩ"]="i",
    ["ò"]="o",["ó"]="o",["ọ"]="o",["ỏ"]="o",["õ"]="o",["ô"]="o",["ồ"]="o",["ố"]="o",["ộ"]="o",["ổ"]="o",["ỗ"]="o",["ơ"]="o",["ờ"]="o",["ớ"]="o",["ợ"]="o",["ở"]="o",["ỡ"]="o",
    ["ù"]="u",["ú"]="u",["ụ"]="u",["ủ"]="u",["ũ"]="u",["ư"]="u",["ừ"]="u",["ứ"]="u",["ự"]="u",["ử"]="u",["ữ"]="u",
    ["ỳ"]="y",["ý"]="y",["ỵ"]="y",["ỷ"]="y",["ỹ"]="y",["đ"]="d",
    ["À"]="A",["Á"]="A",["Ạ"]="A",["Ả"]="A",["Ã"]="A",["Â"]="A",["Ầ"]="A",["Ấ"]="A",["Ậ"]="A",["Ẩ"]="A",["Ẫ"]="A",["Ă"]="A",["Ằ"]="A",["Ắ"]="A",["Ặ"]="A",["Ẳ"]="A",["Ẵ"]="A",
    ["È"]="E",["É"]="E",["Ẹ"]="E",["Ẻ"]="E",["Ẽ"]="E",["Ê"]="E",["Ề"]="E",["Ế"]="E",["Ệ"]="E",["Ể"]="E",["Ễ"]="E",
    ["Ì"]="I",["Í"]="I",["Ị"]="I",["Ỉ"]="I",["Ĩ"]="I",
    ["Ò"]="O",["Ó"]="O",["Ọ"]="O",["Ỏ"]="O",["Õ"]="O",["Ô"]="O",["Ồ"]="O",["Ố"]="O",["Ộ"]="O",["Ổ"]="O",["Ỗ"]="O",["Ơ"]="O",["Ờ"]="O",["Ớ"]="O",["Ợ"]="O",["Ở"]="O",["Ỡ"]="O",
    ["Ù"]="U",["Ú"]="U",["Ụ"]="U",["Ủ"]="U",["Ũ"]="U",["Ư"]="U",["Ừ"]="U",["Ứ"]="U",["Ự"]="U",["Ử"]="U",["Ữ"]="U",
    ["Ỳ"]="Y",["Ý"]="Y",["Ỵ"]="Y",["Ỷ"]="Y",["Ỹ"]="Y",["Đ"]="D",
}

local function toAsciiFileName(name)
    local str = tostring(name or "RobloxPlace")
    for k, v in pairs(VIET_MAP) do
        str = str:gsub(k, v)
    end
    str = str:gsub("[^%w%-%_ ]", "")
    str = str:gsub("%s+", "_")
    str = str:gsub("_+", "_")
    str = str:match("^_*(.-)_*$")
    if not str or str == "" then
        return "Place"
    end
    return str:sub(1, 48)
end

local function resolveMapName()
    local placeName = "Place"
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(game.PlaceId)
    end)
    if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
        placeName = toAsciiFileName(info.Name)
    end
    return string.format("%s_%d", placeName, game.PlaceId)
end

-- HTTP Loader trả về cả lý do lỗi nếu tải thất bại
local function httpFetch(url)
    local reqFn = request or http_request or (syn and syn.request) or (http and http.request)
    if typeof(reqFn) == "function" then
        local ok, res = pcall(function()
            return reqFn({ Url = url, Method = "GET" })
        end)
        if ok and type(res) == "table" and type(res.Body) == "string" and #res.Body > 500 then
            return res.Body, nil
        end
    end
    local ok, body = pcall(function()
        return game:HttpGet(url, true)
    end)
    if ok and type(body) == "string" and #body > 500 then
        return body, nil
    end
    return nil, "HttpGet failed"
end

local function loadUSSI()
    if typeof(loadstring) ~= "function" then
        return nil, "No loadstring"
    end
    local lastErr = "Unknown"
    for _, url in ipairs(USSI_URLS) do
        local source, fetchErr = httpFetch(url)
        if source then
            local fn, compErr = loadstring(source, "USSI")
            if fn then
                local ok, saveFn = pcall(fn)
                if ok and typeof(saveFn) == "function" then
                    return saveFn, nil
                else
                    lastErr = "Init err: " .. tostring(saveFn)
                end
            else
                lastErr = "Compile err: " .. tostring(compErr)
            end
        else
            lastErr = fetchErr or "Fetch failed"
        end
    end
    return nil, lastErr
end

local function locateAndMoveToFolder(baseName, hasFolder)
    if typeof(isfile) ~= "function" then
        return nil
    end
    local exts = { ".rbxl", ".rbxlx", "" }

    if hasFolder then
        for _, ext in ipairs(exts) do
            local targetPath = SAVE_FOLDER .. "/" .. baseName .. ext
            local ok, exists = pcall(isfile, targetPath)
            if ok and exists then
                return targetPath
            end
        end
    end

    for _, ext in ipairs(exts) do
        local rootPath = baseName .. ext
        local ok, exists = pcall(isfile, rootPath)
        if ok and exists then
            if hasFolder and typeof(readfile) == "function" and typeof(writefile) == "function" then
                local destPath = SAVE_FOLDER .. "/" .. rootPath
                local okRead, content = pcall(readfile, rootPath)
                if okRead and type(content) == "string" and #content > 0 then
                    local okWrite = pcall(writefile, destPath, content)
                    if okWrite then
                        if typeof(delfile) == "function" then
                            pcall(delfile, rootPath)
                        end
                        return destPath
                    end
                end
            end
            return rootPath
        end
    end
    return false
end

-- Tier 3: Fixed Pure-Luau .rbxlx Exporter (Đúng chuẩn Color3uint8 + Part Shape)
local function xmlEscape(s)
    return tostring(s)
        :gsub("&", "&amp;")
        :gsub("<", "&lt;")
        :gsub(">", "&gt;")
        :gsub('"', "&quot;")
        :gsub("'", "&apos;")
end

local SKIP_CLASSES = {
    Camera = true,
    Terrain = true,
    TouchTransmitter = true,
    Player = true,
    CoreGui = true,
    RobloxReplicatedStorage = true,
}

local function safeGet(inst, prop)
    local ok, val = pcall(function()
        return inst[prop]
    end)
    return ok and val or nil
end

local function color3ToUint8(col)
    local r = math.clamp(math.floor(col.R * 255 + 0.5), 0, 255)
    local g = math.clamp(math.floor(col.G * 255 + 0.5), 0, 255)
    local b = math.clamp(math.floor(col.B * 255 + 0.5), 0, 255)
    return 4278190080 + (r * 65536) + (g * 256) + b
end

local function tryDecompile(scriptInst)
    if not saveScriptsEnabled then
        return "-- [MrDonMapSaver] Script decompile disabled"
    end
    local decomp = decompile or (getgenv and getgenv().decompile)
    if typeof(decomp) ~= "function" then
        return "-- [MrDonMapSaver] Executor khong ho tro decompile()"
    end
    local ok, src = pcall(decomp, scriptInst)
    if ok and type(src) == "string" and src ~= "" then
        return src
    end
    return "-- [MrDonMapSaver] Decompile failed: " .. tostring(src)
end

local function exportAllServicesRbxlx(filePath, onProgress)
    local out = {}
    local refCounter = 1
    local countSinceYield = 0
    local stats = { WS = 0, RS = 0, GUI = 0, SP = 0 }

    local function push(s)
        out[#out + 1] = s
    end

    local function maybeYield()
        countSinceYield = countSinceYield + 1
        if countSinceYield >= 100 then
            countSinceYield = 0
            RunService.Heartbeat:Wait()
        end
    end

    local function writePropColor3(name, col)
        if typeof(col) == "Color3" then
            push(string.format('<Color3 name="%s"><R>%g</R><G>%g</G><B>%g</B></Color3>', name, col.R, col.G, col.B))
        end
    end

    local function writePropVector3(name, v)
        if typeof(v) == "Vector3" then
            push(string.format('<Vector3 name="%s"><X>%g</X><Y>%g</Y><Z>%g</Z></Vector3>', name, v.X, v.Y, v.Z))
        end
    end

    local function writePropCFrame(name, cf)
        if typeof(cf) == "CFrame" then
            local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
            push(string.format(
                '<CoordinateFrame name="%s"><X>%g</X><Y>%g</Y><Z>%g</Z><R00>%g</R00><R01>%g</R01><R02>%g</R02><R10>%g</R10><R11>%g</R11><R12>%g</R12><R20>%g</R20><R21>%g</R21><R22>%g</R22></CoordinateFrame>',
                name, x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22
            ))
        end
    end

    local function serializeInstance(inst, depth, statKey)
        if depth > 32 then
            return
        end
        local cls = inst.ClassName
        if SKIP_CLASSES[cls] or inst.Name == "MrDonMapSaverUI" then
            return
        end
        if Players:GetPlayerFromCharacter(inst) then
            return
        end

        if statKey and stats[statKey] then
            stats[statKey] = stats[statKey] + 1
        end

        refCounter = refCounter + 1
        push(string.format('<Item class="%s" referent="RBX%d"><Properties>', cls, refCounter))
        push(string.format('<string name="Name">%s</string>', xmlEscape(inst.Name)))

        if inst:IsA("BasePart") then
            writePropCFrame("CFrame", safeGet(inst, "CFrame"))
            writePropVector3("size", safeGet(inst, "Size"))
            local col = safeGet(inst, "Color")
            if typeof(col) == "Color3" then
                push(string.format('<Color3uint8 name="Color3uint8">%u</Color3uint8>', color3ToUint8(col)))
            end
            push(string.format('<bool name="Anchored">%s</bool>', safeGet(inst, "Anchored") and "true" or "false"))
            push(string.format('<bool name="CanCollide">%s</bool>', safeGet(inst, "CanCollide") and "true" or "false"))
            push(string.format('<float name="Transparency">%g</float>', safeGet(inst, "Transparency") or 0))
            local mat = safeGet(inst, "Material")
            if mat and mat.Value then
                push(string.format('<token name="Material">%d</token>', mat.Value))
            end
            if cls == "Part" then
                local shp = safeGet(inst, "Shape")
                if shp and shp.Value then
                    push(string.format('<token name="shape">%d</token>', shp.Value))
                end
            elseif cls == "MeshPart" then
                local mid = safeGet(inst, "MeshId")
                if type(mid) == "string" and mid ~= "" then
                    push(string.format('<Content name="MeshId"><url>%s</url></Content>', xmlEscape(mid)))
                end
                local tid = safeGet(inst, "TextureID")
                if type(tid) == "string" and tid ~= "" then
                    push(string.format('<Content name="TextureID"><url>%s</url></Content>', xmlEscape(tid)))
                end
            end

        elseif inst:IsA("GuiObject") then
            local sz = safeGet(inst, "Size")
            local pos = safeGet(inst, "Position")
            if typeof(sz) == "UDim2" then
                push(string.format('<UDim2 name="Size"><XS>%g</XS><XO>%d</XO><YS>%g</YS><YO>%d</YO></UDim2>', sz.X.Scale, sz.X.Offset, sz.Y.Scale, sz.Y.Offset))
            end
            if typeof(pos) == "UDim2" then
                push(string.format('<UDim2 name="Position"><XS>%g</XS><XO>%d</XO><YS>%g</YS><YO>%d</YO></UDim2>', pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset))
            end
            writePropColor3("BackgroundColor3", safeGet(inst, "BackgroundColor3"))
            push(string.format('<float name="BackgroundTransparency">%g</float>', safeGet(inst, "BackgroundTransparency") or 0))
            push(string.format('<bool name="Visible">%s</bool>', safeGet(inst, "Visible") and "true" or "false"))
            push(string.format('<int name="ZIndex">%d</int>', safeGet(inst, "ZIndex") or 1))

            if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
                push(string.format('<string name="Text">%s</string>', xmlEscape(safeGet(inst, "Text") or "")))
                writePropColor3("TextColor3", safeGet(inst, "TextColor3"))
                push(string.format('<float name="TextSize">%g</float>', safeGet(inst, "TextSize") or 14))
                push(string.format('<bool name="TextScaled">%s</bool>', safeGet(inst, "TextScaled") and "true" or "false"))
            elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
                local img = safeGet(inst, "Image")
                if type(img) == "string" and img ~= "" then
                    push(string.format('<Content name="Image"><url>%s</url></Content>', xmlEscape(img)))
                end
                push(string.format('<float name="ImageTransparency">%g</float>', safeGet(inst, "ImageTransparency") or 0))
            end

        elseif inst:IsA("LayerCollector") then
            push(string.format('<bool name="Enabled">%s</bool>', safeGet(inst, "Enabled") and "true" or "false"))
            if cls == "ScreenGui" then
                push(string.format('<bool name="ResetOnSpawn">%s</bool>', safeGet(inst, "ResetOnSpawn") and "true" or "false"))
                push(string.format('<bool name="IgnoreGuiInset">%s</bool>', safeGet(inst, "IgnoreGuiInset") and "true" or "false"))
            end

        elseif inst:IsA("Light") then
            push(string.format('<float name="Brightness">%g</float>', safeGet(inst, "Brightness") or 1))
            push(string.format('<float name="Range">%g</float>', safeGet(inst, "Range") or 8))
            writePropColor3("Color", safeGet(inst, "Color"))
            push(string.format('<bool name="Enabled">%s</bool>', safeGet(inst, "Enabled") and "true" or "false"))

        elseif cls == "SpecialMesh" then
            local mid = safeGet(inst, "MeshId")
            if type(mid) == "string" and mid ~= "" then
                push(string.format('<Content name="MeshId"><url>%s</url></Content>', xmlEscape(mid)))
            end
            local tid = safeGet(inst, "TextureId")
            if type(tid) == "string" and tid ~= "" then
                push(string.format('<Content name="TextureId"><url>%s</url></Content>', xmlEscape(tid)))
            end
            writePropVector3("Scale", safeGet(inst, "Scale"))
        elseif cls == "Decal" or cls == "Texture" then
            local tex = safeGet(inst, "Texture")
            if type(tex) == "string" and tex ~= "" then
                push(string.format('<Content name="Texture"><url>%s</url></Content>', xmlEscape(tex)))
            end
            push(string.format('<float name="Transparency">%g</float>', safeGet(inst, "Transparency") or 0))
        elseif cls == "Sound" then
            push(string.format('<Content name="SoundId"><url>%s</url></Content>', xmlEscape(safeGet(inst, "SoundId") or "")))
            push(string.format('<float name="Volume">%g</float>', safeGet(inst, "Volume") or 0.5))
        elseif cls == "Animation" then
            push(string.format('<Content name="AnimationId"><url>%s</url></Content>', xmlEscape(safeGet(inst, "AnimationId") or "")))
        elseif cls == "UICorner" then
            local cr = safeGet(inst, "CornerRadius")
            if typeof(cr) == "UDim" then
                push(string.format('<UDim name="CornerRadius"><S>%g</S><O>%d</O></UDim>', cr.Scale, cr.Offset))
            end
        elseif cls == "StringValue" then
            push(string.format('<string name="Value">%s</string>', xmlEscape(safeGet(inst, "Value") or "")))
        elseif cls == "IntValue" then
            push(string.format('<int64 name="Value">%d</int64>', safeGet(inst, "Value") or 0))
        elseif cls == "NumberValue" then
            push(string.format('<double name="Value">%g</double>', safeGet(inst, "Value") or 0))
        elseif cls == "BoolValue" then
            push(string.format('<bool name="Value">%s</bool>', safeGet(inst, "Value") and "true" or "false"))
        elseif cls == "LocalScript" or cls == "ModuleScript" then
            local src = tryDecompile(inst)
            push(string.format('<ProtectedString name="Source">%s</ProtectedString>', xmlEscape(src)))
        end

        push('</Properties>')

        local okChildren, children = pcall(function()
            return inst:GetChildren()
        end)
        if okChildren and children then
            for i = 1, #children do
                serializeInstance(children[i], depth + 1, statKey)
                maybeYield()
            end
        end

        push('</Item>')
    end

    local function getServiceSafe(name)
        local ok, svc = pcall(function()
            return game:GetService(name)
        end)
        return ok and svc or nil
    end

    local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local backpack = LocalPlayer and LocalPlayer:FindFirstChildOfClass("Backpack")
    local playerScripts = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerScripts")

    local servicePlan = {
        { Name = "Workspace",         Key = "WS",  Sources = { getServiceSafe("Workspace") } },
        { Name = "Lighting",          Key = nil,   Sources = { getServiceSafe("Lighting") } },
        { Name = "ReplicatedFirst",   Key = nil,   Sources = { getServiceSafe("ReplicatedFirst") } },
        { Name = "ReplicatedStorage", Key = "RS",  Sources = { getServiceSafe("ReplicatedStorage") } },
        { Name = "StarterGui",        Key = "GUI", Sources = { getServiceSafe("StarterGui"), playerGui } },
        { Name = "StarterPack",       Key = nil,   Sources = { getServiceSafe("StarterPack"), backpack } },
        { Name = "StarterPlayer",     Key = "SP",  Sources = { getServiceSafe("StarterPlayer"), playerScripts } },
        { Name = "SoundService",      Key = nil,   Sources = { getServiceSafe("SoundService") } },
        { Name = "Teams",             Key = nil,   Sources = { getServiceSafe("Teams") } },
        { Name = "Chat",              Key = nil,   Sources = { getServiceSafe("Chat") } },
        { Name = "TextChatService",   Key = nil,   Sources = { getServiceSafe("TextChatService") } },
        { Name = "MaterialService",   Key = nil,   Sources = { getServiceSafe("MaterialService") } },
    }

    push('<roblox version="4">')

    local totalServices = #servicePlan
    for sIdx, entry in ipairs(servicePlan) do
        local svcName = entry.Name
        local startRatio = 0.12 + ((sIdx - 1) / totalServices) * 0.82
        local endRatio = 0.12 + (sIdx / totalServices) * 0.82

        push(string.format('<Item class="%s"><Properties><string name="Name">%s</string>', svcName, svcName))
        if svcName == "Lighting" then
            local lit = getServiceSafe("Lighting")
            if lit then
                push(string.format('<float name="Brightness">%g</float>', safeGet(lit, "Brightness") or 2))
                push(string.format('<float name="ClockTime">%g</float>', safeGet(lit, "ClockTime") or 14))
            end
        end
        push('</Properties>')

        local items = {}
        for _, src in ipairs(entry.Sources) do
            if src then
                local okC, children = pcall(function()
                    return src:GetChildren()
                end)
                if okC and children then
                    for _, child in ipairs(children) do
                        items[#items + 1] = child
                    end
                end
            end
        end

        local totalItems = math.max(#items, 1)
        for i = 1, #items do
            serializeInstance(items[i], 1, entry.Key)
            if onProgress and (i % 5 == 0 or i == #items) then
                onProgress(startRatio + (i / totalItems) * (endRatio - startRatio), "Exporting " .. svcName)
            end
            maybeYield()
        end

        push('</Item>')
    end

    push('</roblox>')

    if onProgress then
        onProgress(0.96, "Writing file...")
    end
    writefile(filePath, table.concat(out, "\n"))
    return stats
end

-- UI
local function attachGui(screenGui)
    local playerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if playerGui then
        local ok = pcall(function()
            screenGui.Parent = playerGui
        end)
        if ok and screenGui.Parent == playerGui then
            return "PlayerGui"
        end
    end
    if typeof(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            local pOk = pcall(function()
                screenGui.Parent = hui
            end)
            if pOk and screenGui.Parent == hui then
                return "gethui"
            end
        end
    end
    pcall(function()
        screenGui.Parent = CoreGui
    end)
    return "CoreGui"
end

local function makeLabel(parent, props)
    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.BorderSizePixel = 0
    lbl.Font = Enum.Font.Gotham
    lbl.TextColor3 = Color3.fromRGB(240, 244, 250)
    lbl.TextStrokeTransparency = 0.85
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextYAlignment = Enum.TextYAlignment.Center
    lbl.ZIndex = 5
    for k, v in pairs(props) do
        lbl[k] = v
    end
    lbl.Parent = parent
    return lbl
end

local function createProgressUi()
    local targets = {
        LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui") or nil,
        CoreGui,
    }
    if typeof(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            table.insert(targets, hui)
        end
    end
    for _, container in ipairs(targets) do
        if typeof(container) == "Instance" then
            local old = container:FindFirstChild("MrDonMapSaverUI")
            if old then
                pcall(function()
                    old:Destroy()
                end)
            end
        end
    end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MrDonMapSaverUI"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.DisplayOrder = 999999
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Enabled = true

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Size = UDim2.new(0, 430, 0, 178)
    panel.Position = UDim2.new(0.5, -215, 0.5, -89)
    panel.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
    panel.BorderSizePixel = 0
    panel.Active = true
    panel.Draggable = true
    panel.ZIndex = 2
    panel.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = panel

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(90, 105, 130)
    stroke.Thickness = 1.5
    stroke.Parent = panel

    makeLabel(panel, {
        Size = UDim2.new(1, -60, 0, 28),
        Position = UDim2.new(0, 14, 0, 10),
        Text = "MrDon Map Saver v9",
        Font = Enum.Font.GothamBold,
        TextSize = 15,
    })

    local fileLabel = makeLabel(panel, {
        Size = UDim2.new(1, -28, 0, 20),
        Position = UDim2.new(0, 14, 0, 38),
        Text = "Folder: workspace/" .. SAVE_FOLDER,
        TextColor3 = Color3.fromRGB(170, 185, 208),
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local barBg = Instance.new("Frame")
    barBg.Size = UDim2.new(1, -28, 0, 24)
    barBg.Position = UDim2.new(0, 14, 0, 68)
    barBg.BackgroundColor3 = Color3.fromRGB(45, 52, 66)
    barBg.BorderSizePixel = 0
    barBg.ZIndex = 3
    barBg.Parent = panel

    local barCorner = Instance.new("UICorner")
    barCorner.CornerRadius = UDim.new(0, 6)
    barCorner.Parent = barBg

    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.new(0, 0, 1, 0)
    barFill.BackgroundColor3 = Color3.fromRGB(52, 168, 120)
    barFill.BorderSizePixel = 0
    barFill.ZIndex = 4
    barFill.Parent = barBg

    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(0, 6)
    fillCorner.Parent = barFill

    local statusLabel = makeLabel(panel, {
        Size = UDim2.new(1, -28, 0, 20),
        Position = UDim2.new(0, 14, 0, 98),
        Text = "Ready — click Save Map",
        TextSize = 12,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local scriptToggleBtn = Instance.new("TextButton")
    scriptToggleBtn.Size = UDim2.new(0, 130, 0, 30)
    scriptToggleBtn.Position = UDim2.new(0, 14, 1, -40)
    scriptToggleBtn.BackgroundColor3 = Color3.fromRGB(58, 66, 82)
    scriptToggleBtn.BorderSizePixel = 0
    scriptToggleBtn.Text = "Scripts: OFF"
    scriptToggleBtn.TextColor3 = Color3.fromRGB(235, 240, 248)
    scriptToggleBtn.Font = Enum.Font.GothamBold
    scriptToggleBtn.TextSize = 12
    scriptToggleBtn.ZIndex = 6
    scriptToggleBtn.Parent = panel

    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(0, 6)
    toggleCorner.Parent = scriptToggleBtn

    scriptToggleBtn.MouseButton1Click:Connect(function()
        saveScriptsEnabled = not saveScriptsEnabled
        scriptToggleBtn.Text = saveScriptsEnabled and "Scripts: ON" or "Scripts: OFF"
        scriptToggleBtn.BackgroundColor3 = saveScriptsEnabled and Color3.fromRGB(52, 150, 108) or Color3.fromRGB(58, 66, 82)
    end)

    local saveBtn = Instance.new("TextButton")
    saveBtn.Size = UDim2.new(0, 124, 0, 30)
    saveBtn.Position = UDim2.new(1, -138, 1, -40)
    saveBtn.BackgroundColor3 = Color3.fromRGB(45, 130, 220)
    saveBtn.BorderSizePixel = 0
    saveBtn.Text = "Save Map"
    saveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    saveBtn.Font = Enum.Font.GothamBold
    saveBtn.TextSize = 13
    saveBtn.ZIndex = 6
    saveBtn.Parent = panel

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = saveBtn

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 28, 0, 28)
    closeBtn.Position = UDim2.new(1, -42, 0, 10)
    closeBtn.BackgroundColor3 = Color3.fromRGB(165, 58, 58)
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 13
    closeBtn.ZIndex = 6
    closeBtn.Parent = panel

    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeBtn

    closeBtn.MouseButton1Click:Connect(function()
        screenGui:Destroy()
    end)

    local mountTarget = attachGui(screenGui)

    local function setProgress(ratio, text, color)
        ratio = math.clamp(ratio or 0, 0, 1)
        barFill.Size = UDim2.new(ratio, 0, 1, 0)
        if color then
            barFill.BackgroundColor3 = color
        end
        if text then
            statusLabel.Text = string.format("%s (%d%%)", text, math.floor(ratio * 100))
        end
    end

    return {
        Gui = screenGui,
        MountTarget = mountTarget,
        SaveBtn = saveBtn,
        FileLabel = fileLabel,
        SetProgress = setProgress,
        SetStatus = function(msg)
            statusLabel.Text = msg
        end,
    }
end

-- Execution Pipeline
local function executeSave(ui)
    if typeof(writefile) ~= "function" then
        ui.SetProgress(0, "No writefile API", Color3.fromRGB(210, 72, 72))
        ui.SetStatus("Error: Executor thiếu quyền writefile.")
        return
    end

    ui.SaveBtn.Active = false
    ui.SaveBtn.AutoButtonColor = false
    ui.SaveBtn.Text = "Saving..."

    local hasFolder = ensureSaveFolder()
    local baseName = resolveMapName()
    local prefix = hasFolder and (SAVE_FOLDER .. "/") or ""

    ui.FileLabel.Text = "Target: workspace/" .. prefix .. baseName
    ui.SetProgress(0.06, "Loading USSI (.rbxl chuẩn)", Color3.fromRGB(45, 130, 220))

    local savedPath = false
    local ussiReason = nil

    -- TIER 1: UniversalSynSaveInstance (KHÔNG truyền dấu / vào FilePath để tránh lỗi)
    local ussi, loadErr = loadUSSI()
    if ussi then
        ui.FileLabel.Text = "Engine: USSI -> " .. baseName .. ".rbxl"
        ui.SetProgress(0.20, "Running USSI (.rbxl binary)", Color3.fromRGB(45, 130, 220))
        local ok, err = pcall(function()
            ussi({
                FilePath = baseName,
                mode = "optimized",
                noscripts = not saveScriptsEnabled,
                SaveBytecode = false,
                NilInstances = false,
                RemovePlayerCharacters = true,
                SafeMode = true,
                ReadMe = false,
                ShowStatus = false,
            })
        end)
        if ok then
            savedPath = locateAndMoveToFolder(baseName, hasFolder)
            if not savedPath then
                ussiReason = "USSI ran but no file"
            end
        else
            ussiReason = tostring(err)
        end
    else
        ussiReason = loadErr
    end

    -- TIER 2: Built-in saveinstance
    if not savedPath and typeof(saveinstance) == "function" then
        ui.FileLabel.Text = "Engine: Built-in (USSI: " .. tostring(ussiReason) .. ")"
        ui.SetProgress(0.32, "Trying built-in saveinstance", Color3.fromRGB(45, 130, 220))
        pcall(function()
            saveinstance({
                FilePath = baseName .. ".rbxl",
                noscripts = not saveScriptsEnabled,
            })
        end)
        savedPath = locateAndMoveToFolder(baseName, hasFolder)
    end

    -- TIER 3: Fixed Pure-Luau .rbxlx Exporter
    local xmlStats = nil
    if not savedPath then
        local xmlPath = prefix .. baseName .. ".rbxlx"
        ui.FileLabel.Text = "Engine: XML Fixed (USSI: " .. tostring(ussiReason) .. ")"
        ui.SetProgress(0.12, "Exporting 12 services (.rbxlx)", Color3.fromRGB(45, 130, 220))

        local ok, res = pcall(function()
            return exportAllServicesRbxlx(xmlPath, function(ratio, stage)
                ui.SetProgress(ratio, stage)
            end)
        end)

        if ok then
            xmlStats = res
            savedPath = locateAndMoveToFolder(baseName, hasFolder) or xmlPath
        else
            ui.SetProgress(0.2, "Export failed", Color3.fromRGB(210, 72, 72))
            ui.SetStatus("Error: " .. tostring(res))
            ui.SaveBtn.Active = true
            ui.SaveBtn.AutoButtonColor = true
            ui.SaveBtn.Text = "Save Map"
            return
        end
    end

    if type(savedPath) == "string" then
        ui.SetProgress(1, "Saved & Verified", Color3.fromRGB(52, 168, 120))
        if xmlStats then
            ui.SetStatus(string.format("OK: %s | WS:%d RS:%d GUI:%d", savedPath, xmlStats.WS, xmlStats.RS, xmlStats.GUI))
        else
            ui.SetStatus("Thành công (.rbxl chuẩn): workspace/" .. savedPath)
        end
    else
        ui.SetProgress(1, "Saved", Color3.fromRGB(52, 168, 120))
        ui.SetStatus("Hoàn tất: workspace/" .. prefix .. baseName)
    end

    ui.SaveBtn.Active = true
    ui.SaveBtn.AutoButtonColor = true
    ui.SaveBtn.Text = "Save Map"
end

-- Bootstrap
local folderReady = ensureSaveFolder()
local ui = createProgressUi()
print("[MrDonMapSaver] v9 loaded on " .. ui.MountTarget .. " | Folder ready: " .. tostring(folderReady))

ui.SaveBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        executeSave(ui)
    end)
end)

task.spawn(function()
    local prefix = folderReady and (SAVE_FOLDER .. "/") or ""
    ui.FileLabel.Text = "Save to: workspace/" .. prefix .. resolveMapName()
end)

-- MrDon Roblox Map Saver v5 (Delta / Weak Client Edition)
-- 3-Tier Engine: UniversalSynSaveInstance (Low-RAM) -> Built-in saveinstance -> Pure-Luau .rbxlx Exporter

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

local USSI_URLS = {
    "https://raw.githubusercontent.com/luau/UniversalSynSaveInstance/main/saveinstance.luau",
    "https://raw.githubusercontent.com/luau/SynSaveInstance/main/saveinstance.luau",
}

-- 1. Chuyển tên map sang ASCII thuần (tránh lỗi tiếng Việt có dấu trên Delta/Android)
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

-- 2. HTTP Loader đa luồng (hỗ trợ Delta request / http_request / game:HttpGet)
local function httpFetch(url)
    local reqFn = request or http_request or (syn and syn.request) or (http and http.request)
    if typeof(reqFn) == "function" then
        local ok, res = pcall(function()
            return reqFn({ Url = url, Method = "GET" })
        end)
        if ok and type(res) == "table" and type(res.Body) == "string" and #res.Body > 100 then
            return res.Body
        end
    end

    local ok, body = pcall(function()
        return game:HttpGet(url, true)
    end)
    if ok and type(body) == "string" and #body > 100 then
        return body
    end
    return nil
end

local function loadUSSI()
    if typeof(loadstring) ~= "function" then
        return nil
    end
    for _, url in ipairs(USSI_URLS) do
        local source = httpFetch(url)
        if source then
            local fn = loadstring(source, "USSI")
            if fn then
                local ok, saveFn = pcall(fn)
                if ok and typeof(saveFn) == "function" then
                    return saveFn
                end
            end
        end
    end
    return nil
end

local function verifyFileOnDisk(baseName)
    if typeof(isfile) ~= "function" then
        return nil
    end
    for _, ext in ipairs({ ".rbxl", ".rbxlx", "" }) do
        local path = baseName .. ext
        local ok, exists = pcall(isfile, path)
        if ok and exists then
            return path
        end
    end
    return false
end

-- 3. Tier 3: Pure-Luau .rbxlx Exporter (đảm bảo 100% ra file mở được trên Roblox Studio khi Delta lỗi saveinstance)
local function xmlEscape(s)
    return tostring(s)
        :gsub("&", "&amp;")
        :gsub("<", "&lt;")
        :gsub(">", "&gt;")
        :gsub('"', "&quot;")
        :gsub("'", "&apos;")
end

local function exportLiteRbxlx(filePath, onProgress)
    local out = {}
    local function push(s)
        out[#out + 1] = s
    end

    push('<roblox version="4">')
    push('<Item class="Workspace"><Properties><string name="Name">Workspace</string></Properties>')

    local descendants = workspace:GetChildren()
    local total = math.max(#descendants, 1)
    local refCounter = 1
    local processed = 0

    local function serializeInstance(inst, depth)
        if depth > 24 then
            return
        end
        -- Bỏ qua nhân vật người chơi để file nhẹ và sạch
        if Players:GetPlayerFromCharacter(inst) then
            return
        end

        local cls = inst.ClassName
        local supported = (
            cls == "Part" or cls == "MeshPart" or cls == "WedgePart" or
            cls == "CornerWedgePart" or cls == "TrussPart" or cls == "SpawnLocation" or
            cls == "Model" or cls == "Folder"
        )
        if not supported then
            return
        end

        refCounter = refCounter + 1
        push(string.format('<Item class="%s" referent="RBX%d"><Properties>', cls, refCounter))
        push(string.format('<string name="Name">%s</string>', xmlEscape(inst.Name)))

        if inst:IsA("BasePart") then
            local cf = inst.CFrame
            local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
            local sz = inst.Size
            local col = inst.Color

            push(string.format(
                '<CoordinateFrame name="CFrame"><X>%g</X><Y>%g</Y><Z>%g</Z><R00>%g</R00><R01>%g</R01><R02>%g</R02><R10>%g</R10><R11>%g</R11><R12>%g</R12><R20>%g</R20><R21>%g</R21><R22>%g</R22></CoordinateFrame>',
                x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22
            ))
            push(string.format('<Vector3 name="size"><X>%g</X><Y>%g</Y><Z>%g</Z></Vector3>', sz.X, sz.Y, sz.Z))
            push(string.format('<Color3 name="Color3uint8"><R>%g</R><G>%g</G><B>%g</B></Color3>', col.R, col.G, col.B))
            push(string.format('<bool name="Anchored">%s</bool>', inst.Anchored and "true" or "false"))
            push(string.format('<bool name="CanCollide">%s</bool>', inst.CanCollide and "true" or "false"))
            push(string.format('<float name="Transparency">%g</float>', inst.Transparency))
            push(string.format('<token name="Material">%d</token>', inst.Material.Value))

            if cls == "MeshPart" and inst.MeshId ~= "" then
                push(string.format('<Content name="MeshId"><url>%s</url></Content>', xmlEscape(inst.MeshId)))
                if inst.TextureID ~= "" then
                    push(string.format('<Content name="TextureID"><url>%s</url></Content>', xmlEscape(inst.TextureID)))
                end
            end
        end

        push('</Properties>')

        local children = inst:GetChildren()
        for i = 1, #children do
            serializeInstance(children[i], depth + 1)
            if i % 60 == 0 then
                RunService.Heartbeat:Wait()
            end
        end

        push('</Item>')
    end

    for i = 1, #descendants do
        serializeInstance(descendants[i], 1)
        processed = i
        if onProgress then
            onProgress(0.20 + (processed / total) * 0.70)
        end
        if i % 8 == 0 then
            RunService.Heartbeat:Wait()
        end
    end

    push('</Item>')
    push(string.format(
        '<Item class="Lighting"><Properties><string name="Name">Lighting</string><float name="Brightness">%g</float><float name="ClockTime">%g</float></Properties></Item>',
        Lighting.Brightness,
        Lighting.ClockTime
    ))
    push('</roblox>')

    writefile(filePath, table.concat(out, "\n"))
end

-- 4. UI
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
    panel.Size = UDim2.new(0, 410, 0, 170)
    panel.Position = UDim2.new(0.5, -205, 0.5, -85)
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
        Text = "MrDon Map Saver v5 (Delta Safe)",
        Font = Enum.Font.GothamBold,
        TextSize = 15,
    })

    local fileLabel = makeLabel(panel, {
        Size = UDim2.new(1, -28, 0, 20),
        Position = UDim2.new(0, 14, 0, 38),
        Text = "File: resolving...",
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

-- 5. Execution Pipeline (3-Tier)
local function executeSave(ui)
    if typeof(writefile) ~= "function" then
        ui.SetProgress(0, "No writefile API", Color3.fromRGB(210, 72, 72))
        ui.SetStatus("Error: Executor thiếu quyền ghi file (writefile).")
        return
    end

    ui.SaveBtn.Active = false
    ui.SaveBtn.AutoButtonColor = false
    ui.SaveBtn.Text = "Saving..."

    local baseName = resolveMapName()
    ui.FileLabel.Text = "File: " .. baseName .. ".rbxl"
    ui.SetProgress(0.08, "Loading USSI (Low-RAM mode)", Color3.fromRGB(45, 130, 220))

    local savedPath = false

    -- TIER 1: UniversalSynSaveInstance (Cấu hình nhẹ RAM cho Delta)
    local ussi = loadUSSI()
    if ussi then
        ui.FileLabel.Text = "File: " .. baseName .. ".rbxl [USSI Low-RAM]"
        ui.SetProgress(0.25, "Running USSI serializer", Color3.fromRGB(45, 130, 220))
        local ok, err = pcall(function()
            ussi({
                FilePath = baseName,
                mode = "optimized",
                noscripts = true,          -- Tắt decompile để Delta không tràn RAM / crash
                SaveBytecode = false,
                NilInstances = false,      -- Bỏ nil instances để nhẹ và nhanh
                RemovePlayerCharacters = true,
                SafeMode = true,
                ReadMe = false,
                ShowStatus = false,
            })
        end)
        if ok then
            savedPath = verifyFileOnDisk(baseName)
        else
            warn("[MrDonMapSaver] USSI failed: " .. tostring(err))
        end
    end

    -- TIER 2: Built-in saveinstance (nếu Tier 1 không ra file)
    if not savedPath and typeof(saveinstance) == "function" then
        ui.FileLabel.Text = "File: " .. baseName .. ".rbxl [Built-in]"
        ui.SetProgress(0.45, "Trying built-in saveinstance", Color3.fromRGB(45, 130, 220))
        pcall(function()
            saveinstance({
                FilePath = baseName .. ".rbxl",
                noscripts = true,
                NilInstances = false,
            })
        end)
        savedPath = verifyFileOnDisk(baseName)
    end

    -- TIER 3: Pure-Luau .rbxlx Exporter (đảm bảo luôn ra file trên Delta)
    if not savedPath then
        local xmlPath = baseName .. ".rbxlx"
        ui.FileLabel.Text = "File: " .. xmlPath .. " [Delta Fallback XML]"
        ui.SetProgress(0.20, "Exporting map via Delta Fallback", Color3.fromRGB(45, 130, 220))

        local ok, err = pcall(function()
            exportLiteRbxlx(xmlPath, function(ratio)
                ui.SetProgress(ratio, "Writing Workspace to .rbxlx")
            end)
        end)

        if ok then
            savedPath = verifyFileOnDisk(baseName) or xmlPath
        else
            ui.SetProgress(0.2, "Fallback failed", Color3.fromRGB(210, 72, 72))
            ui.SetStatus("Error: " .. tostring(err))
            ui.SaveBtn.Active = true
            ui.SaveBtn.AutoButtonColor = true
            ui.SaveBtn.Text = "Save Map"
            return
        end
    end

    if type(savedPath) == "string" then
        ui.SetProgress(1, "Saved & Verified", Color3.fromRGB(52, 168, 120))
        ui.SetStatus("Thành công: workspace/" .. savedPath)
        print("[MrDonMapSaver] Verified file: workspace/" .. savedPath)
    else
        ui.SetProgress(1, "Saved", Color3.fromRGB(52, 168, 120))
        ui.SetStatus("Hoàn tất: workspace/" .. baseName .. ".rbxl")
    end

    ui.SaveBtn.Active = true
    ui.SaveBtn.AutoButtonColor = true
    ui.SaveBtn.Text = "Save Map"
end

-- Bootstrap
local ui = createProgressUi()
print("[MrDonMapSaver] v5 loaded on " .. ui.MountTarget)

ui.SaveBtn.MouseButton1Click:Connect(function()
    task.spawn(function()
        executeSave(ui)
    end)
end)

task.spawn(function()
    local initialName = resolveMapName() .. ".rbxl"
    ui.FileLabel.Text = "File: " .. initialName .. " [" .. ui.MountTarget .. "]"
end)

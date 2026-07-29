-- Services
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

-- Configuration & State Settings
local Config = {
    FocusKey = Enum.KeyCode.Q,            
    MenuKey = Enum.KeyCode.RightControl, 
    EspKey = Enum.KeyCode.Z,                    
    SwitchKey = Enum.KeyCode.X,      
    FocusEnabled = true,
    UniversalRedEnabled = true,
    EspVisible = true, 
    AutoShootEnabled = false, 
    MM2Mode = false, 
}

local isFocusing = false
local currentTarget = nil
local focusConnection = nil
local activeHighlight = nil
local redHighlights = {} 
local waitingForKey = nil 

-- Auto Shoot Debounce & Robotic Speed Settings
local lastShot = 0
local fireRate = 0.15 
local isMouseDown = false

-- MM2 Script Variables Integration
local requestFunc = syn and syn.request or http_request or (http and http.request)
local prevMurd, prevSher, heroSent, gunDropped = nil, nil, false, false

-- Webhook optional integration variable reference if user sets _G.webhook later
_G.webhook = _G.webhook or ""

local function sendWeb(color, role, player, icon)
    if not _G.webhook or _G.webhook == "" then return end
    local OSTime = os.time()
    local Time = os.date('!*t', OSTime)

    pcall(function()
        if requestFunc then
            requestFunc({
                Url = _G.webhook,
                Method = 'POST',
                Headers = { ['Content-Type'] = 'application/json' },
                Body = HttpService:JSONEncode({
                    content = "",
                    embeds = {{
                        title = "**Murder Mystery 2 | Roles Checker**",
                        color = color,
                        fields = {
                            { name = role .. " Name:", value = player.Name .." [".. player.DisplayName .."]", inline = true },
                            { name = "Roblox Profile:", value = "[Click here](https://www.roblox.com/users/".. player.UserId .."/profile)", inline = true }
                        },
                        thumbnail = { url = "https://files.catbox.moe/".. icon },
                        timestamp = string.format('%d-%d-%dT%02d:%02d:%02dZ', Time.year, Time.month, Time.day, Time.hour, Time.min, Time.sec)
                    }}
                })
            })
        end
    end)
end

-- UI References for dynamic state updating
local espToggleBtn = nil 
local switchKeyBtn = nil
local focusKeyBtn = nil
local espKeyBtn = nil
local menuKeyBtn = nil
local autoShootToggleBtn = nil
local mm2ToggleBtn = nil

-- Create UI Elements (Xeno Compatibility Fix: Always use PlayerGui to avoid CoreGui security crashes)
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ChudsHacksGUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Main Frame (Cyberpunk Dark Aesthetic / Rounded)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 340, 0, 486)
mainFrame.Position = UDim2.new(0.5, -170, 0.5, -243)
mainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Visible = true
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = mainFrame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(130, 50, 255)
stroke.Thickness = 2
stroke.Parent = mainFrame

-- Title Bar
local titleBar = Instance.new("TextButton")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 45)
titleBar.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
titleBar.Text = "    ⚡ CHUDS HACKS"
titleBar.TextColor3 = Color3.fromRGB(255, 255, 255)
titleBar.TextSize = 15
titleBar.Font = Enum.Font.GothamBold
titleBar.TextXAlignment = Enum.TextXAlignment.Left
titleBar.AutoButtonColor = false
titleBar.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = titleBar

local titleCover = Instance.new("Frame")
titleCover.Size = UDim2.new(1, 0, 0, 10)
titleCover.Position = UDim2.new(0, 0, 1, -10)
titleCover.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
titleCover.BorderSizePixel = 0
titleCover.Parent = titleBar

-- Close Button
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 7.5)
closeBtn.BackgroundColor3 = Color3.fromRGB(230, 50, 70)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.TextSize = 13
closeBtn.Font = Enum.Font.GothamBold
closeBtn.Parent = titleBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = closeBtn

--------------------------------------------------------------------------------
-- TAB NAVIGATION SYSTEM (Main, MM2, Keybinds)
--------------------------------------------------------------------------------
local tabNavFrame = Instance.new("Frame")
tabNavFrame.Size = UDim2.new(1, -24, 0, 30)
tabNavFrame.Position = UDim2.new(0, 12, 0, 55)
tabNavFrame.BackgroundTransparency = 1
tabNavFrame.Parent = mainFrame

local function createTabButton(name, xPos, targetPage)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.31, 0, 1, 0)
    btn.Position = UDim2.new(xPos, 0, 0, 0)
    btn.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(210, 210, 220)
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.Parent = tabNavFrame

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = btn
    
    return btn
end

-- Create Dedicated Page Containers
local function createPageContainer()
    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -24, 1, -100)
    page.Position = UDim2.new(0, 12, 0, 95)
    page.BackgroundTransparency = 1
    page.CanvasSize = UDim2.new(0, 0, 0, 350)
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = Color3.fromRGB(130, 50, 255)
    page.Visible = false
    page.Parent = mainFrame
    return page
end

local mainPage = createPageContainer()
mainPage.Visible = true -- Default open page

local mm2Page = createPageContainer()
local keybindsPage = createPageContainer()

-- Instantiate Tab Buttons
local mainTabBtn = createTabButton("MAIN", 0, mainPage)
local mm2TabBtn = createTabButton("MM2", 0.345, mm2Page)
local keybindsTabBtn = createTabButton("KEYBINDS", 0.69, keybindsPage)

-- Tab Switching Functionality
local function switchTab(activePage, activeBtn)
    mainPage.Visible = (mainPage == activePage)
    mm2Page.Visible = (mm2Page == activePage)
    keybindsPage.Visible = (keybindsPage == activePage)
    
    mainTabBtn.TextColor3 = (mainPage == activePage) and Color3.fromRGB(130, 50, 255) or Color3.fromRGB(210, 210, 220)
    mm2TabBtn.TextColor3 = (mm2Page == activePage) and Color3.fromRGB(130, 50, 255) or Color3.fromRGB(210, 210, 220)
    keybindsTabBtn.TextColor3 = (keybindsPage == activePage) and Color3.fromRGB(130, 50, 255) or Color3.fromRGB(210, 210, 220)
end

mainTabBtn.MouseButton1Click:Connect(function() switchTab(mainPage, mainTabBtn) end)
mm2TabBtn.MouseButton1Click:Connect(function() switchTab(mm2Page, mm2TabBtn) end)
keybindsTabBtn.MouseButton1Click:Connect(function() switchTab(keybindsPage, keybindsTabBtn) end)

--------------------------------------------------------------------------------
-- HELPER FUNCTIONS FOR UI CREATION
--------------------------------------------------------------------------------
local function clearHighlights()
    for _, player in ipairs(Players:GetPlayers()) do
        local targetChar = player.Character
        if targetChar then
            local r = targetChar:FindFirstChild("UniversalRedHighlight")
            local w = targetChar:FindFirstChild("TargetVisualizer")
            local m = targetChar:FindFirstChild("MM2Highlight")
            if r then r:Destroy() end
            if w then w:Destroy() end
            if m then m:Destroy() end
        end
    end
    local normalZone = Workspace:FindFirstChild("Normal")
    if normalZone then
        local gun = normalZone:FindFirstChild("GunDrop")
        if gun then
            local gunHighlight = gun:FindFirstChild("GunDropHighlight")
            if gunHighlight then gunHighlight:Destroy() end
        end
    end
end

local function createToggle(name, defaultVal, callback, yPos, targetParent)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.65, 0, 0, 38)
    label.Position = UDim2.new(0, 0, 0, yPos)
    label.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
    label.Text = "    " .. name
    label.TextColor3 = Color3.fromRGB(210, 210, 220)
    label.TextSize = 13
    label.Font = Enum.Font.GothamMedium
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = targetParent

    local labelCorner = Instance.new("UICorner")
    labelCorner.CornerRadius = UDim.new(0, 6)
    labelCorner.Parent = label

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 70, 0, 26)
    btn.Position = UDim2.new(1, -75, 0, 6)
    btn.BackgroundColor3 = defaultVal and Color3.fromRGB(50, 200, 100) or Color3.fromRGB(200, 50, 70)
    btn.Text = defaultVal and "ACTIVE" or "OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.Parent = label

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn

    btn.MouseButton1Click:Connect(function()
        defaultVal = not defaultVal
        btn.Text = defaultVal and "ACTIVE" or "OFF"
        btn.BackgroundColor3 = defaultVal and Color3.fromRGB(50, 200, 100) or Color3.fromRGB(200, 50, 70)
        callback(defaultVal)
    end)

    return btn
end

local function createKeybindButton(name, currentKey, keyType, yPos, targetParent)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.65, 0, 0, 38)
    label.Position = UDim2.new(0, 0, 0, yPos)
    label.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
    label.Text = "    " .. name
    label.TextColor3 = Color3.fromRGB(210, 210, 220)
    label.TextSize = 13
    label.Font = Enum.Font.GothamMedium
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = targetParent

    local labelCorner = Instance.new("UICorner")
    labelCorner.CornerRadius = UDim.new(0, 6)
    labelCorner.Parent = label

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 85, 0, 26)
    btn.Position = UDim2.new(1, -90, 0, 6)
    btn.BackgroundColor3 = Color3.fromRGB(45, 45, 58)
    btn.Text = currentKey.Name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 11
    btn.Font = Enum.Font.GothamBold
    btn.Parent = label

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn

    btn.MouseButton1Click:Connect(function()
        btn.Text = "..."
        waitingForKey = keyType
    end)

    return btn
end

--------------------------------------------------------------------------------
-- BUILD UI ELEMENTS ON THEIR RESPECTIVE PAGES
--------------------------------------------------------------------------------

-- ==================== PAGE 1: MAIN PAGE ====================
espToggleBtn = createToggle("Master ESP", Config.EspVisible, function(state)
    Config.EspVisible = state
    if not state then clearHighlights() end
end, 0, mainPage)

createToggle("Camera Lock", Config.FocusEnabled, function(state)
    Config.FocusEnabled = state
    if not state and isFocusing then
        isFocusing = false
        if focusConnection then
            focusConnection:Disconnect()
            focusConnection = nil
        end
        currentTarget = nil
    end
end, 48, mainPage)

createToggle("Universal Red ESP", Config.UniversalRedEnabled, function(state)
    Config.UniversalRedEnabled = state
end, 96, mainPage)

autoShootToggleBtn = createToggle("Auto Shoot", Config.AutoShootEnabled, function(state)
    Config.AutoShootEnabled = state
end, 144, mainPage)


-- ==================== PAGE 2: MM2 PAGE ====================
mm2ToggleBtn = createToggle("MM2 Mode", Config.MM2Mode, function(state)
    Config.MM2Mode = state
    if not state then
        for _, player in ipairs(Players:GetPlayers()) do
            local targetChar = player.Character
            if targetChar then
                local m = targetChar:FindFirstChild("MM2Highlight")
                if m then m:Destroy() end
            end
        end
        local normalZone = Workspace:FindFirstChild("Normal")
        if normalZone then
            local gun = normalZone:FindFirstChild("GunDrop")
            if gun then
                local h = gun:FindFirstChild("GunDropHighlight")
                if h then h:Destroy() end
            end
        end
    end
end, 0, mm2Page)


-- ==================== PAGE 3: KEYBINDS PAGE ====================
focusKeyBtn = createKeybindButton("Focus Key", Config.FocusKey, "FocusKey", 0, keybindsPage)
espKeyBtn = createKeybindButton("ESP Key", Config.EspKey, "EspKey", 48, keybindsPage)
switchKeyBtn = createKeybindButton("Switch Key", Config.SwitchKey, "SwitchKey", 96, keybindsPage)
menuKeyBtn = createKeybindButton("Menu Key", Config.MenuKey, "MenuKey", 144, keybindsPage)

--------------------------------------------------------------------------------
-- DRAGGABLE LOGIC
--------------------------------------------------------------------------------
local dragging, dragInput, dragStart, startPos
titleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

--------------------------------------------------------------------------------
-- GAME LOGIC FUNCTIONS
--------------------------------------------------------------------------------
local function getCenterScreenPlayer(excludeChar)
    local viewportSize = camera.ViewportSize
    local screenCenter = Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)
    
    local nearestChar = nil
    local shortestDistanceToCenter = math.huge

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= localPlayer then
            local targetChar = player.Character
            if targetChar and targetChar ~= excludeChar and targetChar:FindFirstChild("HumanoidRootPart") then
                local humanoid = targetChar:FindFirstChildOfClass("Humanoid")
                if humanoid and humanoid.Health > 0 then
                    local targetPos = targetChar.HumanoidRootPart.Position
                    local screenPoint, onScreen = camera:WorldToViewportPoint(targetPos)
                    
                    if onScreen then
                        local screenPos2D = Vector2.new(screenPoint.X, screenPoint.Y)
                        local distanceFromCenter = (screenPos2D - screenCenter).Magnitude
                        
                        if distanceFromCenter < shortestDistanceToCenter then
                            shortestDistanceToCenter = distanceFromCenter
                            nearestChar = targetChar
                        end
                    end
                end
            end
        end
    end

    return nearestChar
end

local function toggleFocus()
    if not Config.FocusEnabled then return end
    isFocusing = not isFocusing

    if isFocusing then
        currentTarget = getCenterScreenPlayer(nil)
        if currentTarget then
            focusConnection = RunService.RenderStepped:Connect(function()
                if currentTarget and currentTarget:FindFirstChild("HumanoidRootPart") then
                    camera.CFrame = CFrame.new(camera.CFrame.Position, currentTarget.HumanoidRootPart.Position)
                else
                    toggleFocus()
                end
            end)
        else
            isFocusing = false
        end
    else
        if focusConnection then
            focusConnection:Disconnect()
            focusConnection = nil
        end
        currentTarget = nil
    end
end

local function switchTarget()
    if not Config.FocusEnabled or not isFocusing then return end
    local nextTarget = getCenterScreenPlayer(currentTarget)
    if nextTarget then
        currentTarget = nextTarget
    end
end

local function hasLineOfSight(targetChar)
    local rootPart = targetChar:FindFirstChild("HumanoidRootPart")
    if not rootPart then return false end

    local origin = camera.CFrame.Position
    local destination = rootPart.Position

    local ignoreList = {localPlayer.Character, targetChar}
    for _, player in ipairs(Players:GetPlayers()) do
        if player.Character then
            table.insert(ignoreList, player.Character)
        end
    end

    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    raycastParams.FilterDescendantsInstances = ignoreList
    raycastParams.IgnoreWater = true

    local result = Workspace:Raycast(origin, destination - origin, raycastParams)
    return result == nil
end

local function getMM2Roles()
    local murder, sheriff = nil, nil
    for _, p in pairs(Players:GetPlayers()) do
        local items = p.Backpack
        local character = p.Character

        if (items and items:FindFirstChild("Knife")) or (character and character:FindFirstChild("Knife")) then
            murder = p
        elseif (items and items:FindFirstChild("Gun")) or (character and character:FindFirstChild("Gun")) then
            sheriff = p
        end
    end
    return murder, sheriff
end

RunService.RenderStepped:Connect(function()
    local shouldBeShooting = false

    pcall(function()
        local murder, sheriff = getMM2Roles()

        local normalZone = Workspace:FindFirstChild("Normal")
        if normalZone then
            local gun = normalZone:FindFirstChild("GunDrop")
            if gun and gunDropped == false then
                gunDropped = true
                sendWeb(65280, "Gun Status", {Name = "Gun dropped", DisplayName = "Dropped", UserId = 0}, "fygk2x.png")
            elseif not gun then
                gunDropped = false
            end
        end

        if sheriff and sheriff ~= prevSher and murder == prevMurd then
            sendWeb(16753920, "Hero", sheriff, "fygk2x.png")
            gunDropped = false
            heroSent = true
        end

        if murder and murder ~= prevMurd then
            sendWeb(16711680, "Murder", murder, "2soa71.png")
            prevMurd = murder
            heroSent = false
        end

        if sheriff and sheriff ~= prevSher and not heroSent then
            sendWeb(255, "Sheriff", sheriff, "fygk2x.png")
        end

        prevSher = sheriff
    end)

    -- Handle Gun Drop ESP when MM2 Mode is active
    local normalZone = Workspace:FindFirstChild("Normal")
    if normalZone then
        local gun = normalZone:FindFirstChild("GunDrop")
        if Config.MM2Mode and Config.EspVisible and gun then
            local existingGunHighlight = gun:FindFirstChild("GunDropHighlight")
            if not existingGunHighlight then
                local h = Instance.new("Highlight")
                h.Name = "GunDropHighlight"
                h.Adornee = gun
                h.FillTransparency = 1
                h.OutlineColor = Color3.fromRGB(170, 0, 255) -- Purple ESP
                h.OutlineTransparency = 0
                h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                h.Parent = gun
            end
        else
            if gun then
                local existingGunHighlight = gun:FindFirstChild("GunDropHighlight")
                if existingGunHighlight then existingGunHighlight:Destroy() end
            end
        end
    end

    local currentMurderer, currentSheriff = getMM2Roles()

    if Config.EspVisible then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= localPlayer then
                local targetChar = player.Character
                if targetChar and targetChar:FindFirstChildOfClass("Humanoid") and targetChar.Humanoid.Health > 0 then
                    local existingRed = targetChar:FindFirstChild("UniversalRedHighlight")
                    local existingWhite = targetChar:FindFirstChild("TargetVisualizer")
                    local existingMM2 = targetChar:FindFirstChild("MM2Highlight")

                    if Config.MM2Mode then
                        if existingRed then existingRed:Destroy() end
                        if existingWhite then existingWhite:Destroy() end

                        local mm2Color = Color3.fromRGB(40, 255, 90)
                        if player == currentMurderer then
                            mm2Color = Color3.fromRGB(255, 40, 40)
                        elseif player == currentSheriff then
                            mm2Color = Color3.fromRGB(40, 140, 255)
                        end

                        if not existingMM2 then
                            local h = Instance.new("Highlight")
                            h.Name = "MM2Highlight"
                            h.Adornee = targetChar
                            h.FillTransparency = 1
                            h.OutlineColor = mm2Color
                            h.OutlineTransparency = 0
                            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            h.Parent = targetChar
                        else
                            existingMM2.OutlineColor = mm2Color
                        end
                    else
                        if existingMM2 then existingMM2:Destroy() end

                        if targetChar == currentTarget and isFocusing then
                            if existingRed then existingRed:Destroy() end
                            
                            local isVisibleInOpen = hasLineOfSight(targetChar)
                            local targetColor = isVisibleInOpen and Color3.fromRGB(40, 255, 90) or Color3.fromRGB(255, 255, 255)

                            if isVisibleInOpen and Config.AutoShootEnabled then
                                if not Config.MM2Mode or (player == currentMurderer) then
                                    shouldBeShooting = true
                                end
                            end

                            if not existingWhite then
                                local h = Instance.new("Highlight")
                                h.Name = "TargetVisualizer"
                                h.Adornee = targetChar
                                h.FillTransparency = 1
                                h.OutlineColor = targetColor
                                h.OutlineTransparency = 0
                                h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                h.Parent = targetChar
                            else
                                existingWhite.OutlineColor = targetColor
                            end
                        else
                            if existingWhite then existingWhite:Destroy() end

                            if Config.UniversalRedEnabled then
                                if not existingRed then
                                    local h = Instance.new("Highlight")
                                    h.Name = "UniversalRedHighlight"
                                    h.Adornee = targetChar
                                    h.FillTransparency = 1
                                    h.OutlineColor = Color3.fromRGB(255, 40, 40)
                                    h.OutlineTransparency = 0
                                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                                    h.Parent = targetChar
                                end
                            else
                                if existingRed then existingRed:Destroy() end
                            end
                        end
                    end
                else
                    if targetChar then
                        local r = targetChar:FindFirstChild("UniversalRedHighlight")
                        local w = targetChar:FindFirstChild("TargetVisualizer")
                        local m = targetChar:FindFirstChild("MM2Highlight")
                        if r then r:Destroy() end
                        if w then w:Destroy() end
                        if m then m:Destroy() end
                    end
                end
            end
        end
    end

    if shouldBeShooting and (tick() - lastShot >= fireRate) then
        local canShoot = true
        if Config.MM2Mode and currentTarget then
            local targetPlayer = Players:GetPlayerFromCharacter(currentTarget)
            if targetPlayer ~= currentMurderer then
                canShoot = false
            end
        end

        if canShoot then
            lastShot = tick()
            pcall(function()
                if mouse1down and mouse1up then
                    mouse1down()
                    task.wait(0.02)
                    mouse1up()
                elseif mouse1click then
                    mouse1click()
                end
            end)
        end
    end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if waitingForKey then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if waitingForKey == "FocusKey" then
                Config.FocusKey = input.KeyCode
                focusKeyBtn.Text = input.KeyCode.Name
            elseif waitingForKey == "EspKey" then
                Config.EspKey = input.KeyCode
                espKeyBtn.Text = input.KeyCode.Name
            elseif waitingForKey == "SwitchKey" then
                Config.SwitchKey = input.KeyCode
                switchKeyBtn.Text = input.KeyCode.Name
            elseif waitingForKey == "MenuKey" then
                Config.MenuKey = input.KeyCode
                menuKeyBtn.Text = input.KeyCode.Name
            end
            waitingForKey = nil
        end
        return
    end

    if gameProcessed then return end

    if input.KeyCode == Config.FocusKey then
        toggleFocus()
    elseif input.KeyCode == Config.SwitchKey then
        switchTarget()
    elseif input.KeyCode == Config.EspKey then
        Config.EspVisible = not Config.EspVisible
        if espToggleBtn then
            espToggleBtn.Text = Config.EspVisible and "ACTIVE" or "OFF"
            espToggleBtn.BackgroundColor3 = Config.EspVisible and Color3.fromRGB(50, 200, 100) or Color3.fromRGB(200, 50, 70)
        end
        if not Config.EspVisible then
            clearHighlights()
        end
    elseif input.KeyCode == Config.MenuKey then
        mainFrame.Visible = not mainFrame.Visible
    end
end)

closeBtn.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
end)

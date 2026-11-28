-- =====================================================
-- Unix | Obsidian UI Complete (Animation Enabled)
-- =====================================================

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library      = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager  = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Stats = game:GetService("Stats")
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")

-- ★ここから起動時のモーション（アニメーション有効化）
-- Obsidianの標準アニメーションをオンにする
Library.Animations = {
    ToggleWindow = true,
    TabSwitch = true,
    Groupbox = true,
    Dropdown = true,
    KeyPicker = true
}
-- ★ここまで

local Window = Library:CreateWindow({
    Title = "Unix",
    Footer = "Unix Private",
    NotifySide = "Right",
    ShowCustomCursor = true,
    EnableCompacting = true,
    SidebarCompacted = false,
})

local Tabs = {
    Home    = Window:AddTab("Home", "home"),
    Target  = Window:AddTab("Target", "target"),
    Blobman = Window:AddTab("Blobman", "user"),
    Defense = Window:AddTab("Defense", "shield"),
    Visuals = Window:AddTab("Visuals", "eye"),
    Server  = Window:AddTab("Server", "server"),
    Settings = Window:AddTab("Settings", "settings"),
}

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
ThemeManager:SetFolder("UnixConfig")
SaveManager:SetFolder("UnixConfig/Configs")

ThemeManager:SetDefaultTheme({
    AccentColor = Color3.fromRGB(255, 255, 255),
    OutlineColor = Color3.fromRGB(50, 50, 50),
    BackgroundColor = Color3.fromRGB(10, 10, 10),
    MainColor = Color3.fromRGB(20, 20, 20),
    FontColor = Color3.fromRGB(255, 255, 255),
    FontFace = "Gotham",
})

-- =====================================================
-- 通知音の設定とフック
-- =====================================================
local SOUND_ACHIEVEMENT = "rbxassetid://78959439349986"
local SOUND_DEFAULT_VOLUME = 2
local NotifySoundEnabled = true

local function playSound(soundId, volume)
    if not NotifySoundEnabled then return end
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId = soundId or SOUND_ACHIEVEMENT
        s.Volume = volume or SOUND_DEFAULT_VOLUME
        s.Parent = Workspace
        s:Play()
        game:GetService("Debris"):AddItem(s, 5)
    end)
end

local originalNotify = Library.Notify
Library.Notify = function(self, ...)
    playSound()
    return originalNotify(self, ...)
end

-- =====================================================
-- Home タブ
-- =====================================================
local HomeGroup = Tabs.Home:AddLeftGroupbox("Profile", "user")
HomeGroup:AddLabel("Hello " .. LocalPlayer.DisplayName)
HomeGroup:AddLabel("ID: " .. tostring(LocalPlayer.UserId))
HomeGroup:AddDivider()
HomeGroup:AddLabel("Players in Server: " .. #Players:GetPlayers() .. " / " .. Players.MaxPlayers)

-- =====================================================
-- Target タブ (グラブキック)
-- =====================================================
local TargetGroup = Tabs.Target:AddLeftGroupbox("Grab Kick (BETA)", "crosshair")

local GE = ReplicatedStorage:WaitForChild("GrabEvents")
local SetNetworkOwner = GE:WaitForChild("SetNetworkOwner")
local DestroyGrabLine = GE:FindFirstChild("DestroyGrabLine")
local CreateLineRemote = GE:FindFirstChild("CreateGrabLine")
local SpawnToyRemote = ReplicatedStorage:WaitForChild("MenuToys"):WaitForChild("SpawnToyRemoteFunction")

local GrabKickState = {
    Enabled = false,
    SelectedTargetName = nil,
    Distance = 25,
    PaletteBusy = false,
    PaletteItem = nil,
    PaletteConn = nil,
    RunTask = nil,
    LagRunning = false,
}

local function getPlayerNames()
    local names = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(names, player.DisplayName .. " (@" .. player.Name .. ")")
        end
    end
    return names
end

local function findPlayerByDisplay(displayStr)
    if not displayStr or displayStr == "" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if (p.DisplayName .. " (@" .. p.Name .. ")") == displayStr then
            return p
        end
    end
    return nil
end

local function TeleportAndClaim(targetPlayer, myRoot)
    if not targetPlayer.Character or not myRoot then return end
    local tRoot = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not tRoot then return end
    local savedCF = myRoot.CFrame
    myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 2)
    for _ = 1, 15 do SetNetworkOwner:FireServer(tRoot, tRoot.CFrame); task.wait() end
    myRoot.CFrame = savedCF
end

local function SpawnPallet()
    if GrabKickState.PaletteBusy then return nil end
    GrabKickState.PaletteBusy = true
    local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local hrp = char:WaitForChild("HumanoidRootPart")
    local w = 0
    while (LocalPlayer:FindFirstChild("InPlot") and LocalPlayer.InPlot.Value and LocalPlayer:FindFirstChild("InOwnedPlot") and not LocalPlayer.InOwnedPlot.Value) and w < 50 do task.wait(0.1); w = w + 1 end
    w = 0
    while LocalPlayer:FindFirstChild("CanSpawnToy") and not LocalPlayer.CanSpawnToy.Value and w < 50 do task.wait(0.1); w = w + 1 end
    local spawnCF = hrp.CFrame * CFrame.new(0, 14, 20)
    local folder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
    if not folder then folder = Workspace:FindFirstChild("PlotItems") if folder then folder = folder:FindFirstChild("Plot1") end end
    if not folder then folder = Workspace end
    local spawned = nil
    local conn = folder.ChildAdded:Connect(function(c) if c.Name == "PalletLightBrown" then spawned = c end end)
    task.spawn(function() pcall(function() SpawnToyRemote:InvokeServer("PalletLightBrown", spawnCF, Vector3.zero) end) end)
    local t0 = tick()
    repeat task.wait(0.05) until spawned or (tick() - t0) > 5
    if conn then conn:Disconnect() end
    if not spawned then GrabKickState.PaletteBusy = false return nil end
    local sp = spawned:FindFirstChild("SoundPart") or spawned:WaitForChild("SoundPart", 3)
    if not sp then pcall(function() spawned:Destroy() end) GrabKickState.PaletteBusy = false return nil end
    local gotOwner = false
    for _ = 1, 20 do pcall(function() SetNetworkOwner:FireServer(sp, sp.CFrame) end) task.wait(0.05) if sp:FindFirstChild("PartOwner") then gotOwner = true break end end
    if not gotOwner then pcall(function() spawned:Destroy() end) GrabKickState.PaletteBusy = false return nil end
    for _, v in pairs(spawned:GetDescendants()) do if v:IsA("BasePart") then v.CanCollide = false; v.Transparency = 0.8 end end
    spawned.Name = "RagdollPalete"
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(0, math.huge, 0)
    bv.Velocity = Vector3.new(0, 900, 0)
    bv.Parent = sp
    GrabKickState.PaletteBusy = false
    return spawned
end

local function StartLagSpam()
    if GrabKickState.LagRunning or not CreateLineRemote then return end
    GrabKickState.LagRunning = true
    task.spawn(function()
        while GrabKickState.LagRunning do
            local spawnLoc = Workspace:FindFirstChild("SpawnLocation") or Workspace:FindFirstChild("Spawn") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
            if spawnLoc then CreateLineRemote:FireServer(spawnLoc, CFrame.new(math.random(-2010000000, 2000000001), 0, math.random(-2008100000, 2000200000))) end
            task.wait()
        end
    end)
end
local function StopLagSpam() GrabKickState.LagRunning = false end

local function StartGrabKickLoop()
    GrabKickState.RunTask = task.spawn(function()
        while GrabKickState.Enabled do
            local target = GrabKickState.SelectedTargetName and Players:FindFirstChild(GrabKickState.SelectedTargetName)
            local myChar = LocalPlayer.Character
            local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
            if target and myRoot and target.Character then
                local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
                if tRoot then
                    if (myRoot.Position - tRoot.Position).Magnitude > GrabKickState.Distance then TeleportAndClaim(target, myRoot) end
                    for _ = 1, 5 do pcall(function() SetNetworkOwner:FireServer(tRoot, tRoot.CFrame) end) end
                    if DestroyGrabLine then DestroyGrabLine:FireServer(tRoot) end
                    tRoot.AssemblyLinearVelocity = Vector3.zero
                    tRoot.AssemblyAngularVelocity = Vector3.zero
                    local bp = tRoot:FindFirstChild("ControlBP")
                    if not bp then bp = Instance.new("BodyPosition") bp.Name = "ControlBP" bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge) bp.P = 800000 bp.Parent = tRoot end
                    bp.Position = myRoot.Position + Vector3.new(5, 10, 5)
                end
            end
            RunService.RenderStepped:Wait()
        end
        local target = GrabKickState.SelectedTargetName and Players:FindFirstChild(GrabKickState.SelectedTargetName)
        if target and target.Character then
            local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
            if tRoot and tRoot:FindFirstChild("ControlBP") then tRoot.ControlBP:Destroy() end
        end
    end)
end

local function StartPaletteLoop()
    if GrabKickState.PaletteConn then GrabKickState.PaletteConn:Disconnect() end
    GrabKickState.PaletteConn = RunService.RenderStepped:Connect(function()
        if not GrabKickState.Enabled or not GrabKickState.SelectedTargetName then return end
        local target = Players:FindFirstChild(GrabKickState.SelectedTargetName)
        if not target or not target.Character then return end
        local tRoot = target.Character:FindFirstChild("HumanoidRootPart")
        local tHum = target.Character:FindFirstChild("Humanoid")
        if not tRoot or not tHum then return end
        if GrabKickState.PaletteItem and GrabKickState.PaletteItem:IsDescendantOf(Workspace) then
            local sp = GrabKickState.PaletteItem:FindFirstChild("SoundPart")
            if sp then if not sp:FindFirstChild("PartOwner") then GrabKickState.PaletteItem:Destroy() GrabKickState.PaletteItem=nil end else GrabKickState.PaletteItem:Destroy() GrabKickState.PaletteItem=nil end
        end
        if not GrabKickState.PaletteBusy and (not GrabKickState.PaletteItem or not GrabKickState.PaletteItem:IsDescendantOf(Workspace)) then
            local folder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
            GrabKickState.PaletteItem = folder and folder:FindFirstChild("RagdollPalete") or SpawnPallet()
        end
        if GrabKickState.PaletteItem and GrabKickState.PaletteItem:FindFirstChild("SoundPart") then
            local rag = tHum:FindFirstChild("Ragdolled")
            if rag and not rag.Value then GrabKickState.PaletteItem.SoundPart.Position = tRoot.Position end
        end
    end)
end

local TargetDropdown
TargetDropdown = TargetGroup:AddDropdown("TargetPlayer", {
    Text = "ターゲットを選択",
    Values = getPlayerNames(),
    Default = "",
    Callback = function(Value) local p = findPlayerByDisplay(Value) GrabKickState.SelectedTargetName = p and p.Name or nil end,
})
local oldDropdownFunc = TargetDropdown.Open
TargetDropdown.Open = function(self, ...) TargetDropdown:Refresh(getPlayerNames()) return oldDropdownFunc(self, ...) end

TargetGroup:AddButton({
    Text = "プレイヤーリストを更新",
    Func = function() TargetDropdown:Refresh(getPlayerNames()) Library:Notify({ Title = "Unix", Description = "リストを更新しました", Time = 2 }) end,
})

Players.PlayerAdded:Connect(function() task.wait(1) if TargetDropdown then TargetDropdown:Refresh(getPlayerNames()) end end)
Players.PlayerRemoving:Connect(function() task.wait(1) if TargetDropdown then TargetDropdown:Refresh(getPlayerNames()) end end)

TargetGroup:AddToggle("GrabKickToggle", {
    Text = "Grab Kick (BETA)",
    Default = false,
    Callback = function(state)
        GrabKickState.Enabled = state
        if state then
            if not GrabKickState.SelectedTargetName then
                Library:Notify({ Title = "Error", Description = "ターゲットを選択してください", Time = 3 })
                if Library.Options.GrabKickToggle then Library.Options.GrabKickToggle:SetValue(false) end
                return
            end
            StartLagSpam()
            StartGrabKickLoop()
            StartPaletteLoop()
            Library:Notify({ Title = "Unix", Description = "Grab Kick を開始しました", Time = 2 })
        else
            StopLagSpam()
            if GrabKickState.RunTask then pcall(function() task.cancel(GrabKickState.RunTask) end) GrabKickState.RunTask = nil end
            if GrabKickState.PaletteConn then pcall(function() GrabKickState.PaletteConn:Disconnect() end) GrabKickState.PaletteConn = nil end
            if GrabKickState.PaletteItem then pcall(function() GrabKickState.PaletteItem:Destroy() end) GrabKickState.PaletteItem = nil end
        end
    end
})

-- =====================================================
-- Blobman タブ (Drift Kick + Drift Kick All)
-- =====================================================
local BlobGroup = Tabs.Blobman:AddLeftGroupbox("Drift Kick", "user")
local orbitRunning = false
local selectedActionTargetName = ""
local radius = 19
local speed = 12
local heightOffset = 0
local angle = 0
local currentLoopId = 0
local playerMap = {}

local function getPlayerNamesBlob()
    local names = {} playerMap = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local displayStr = player.DisplayName .. " (@" .. player.Name .. ")"
            table.insert(names, displayStr) playerMap[displayStr] = player.Name
        end
    end
    return names
end

local TargetDropdownBlob = BlobGroup:AddDropdown("DriftTarget", {
    Text = "ターゲットを選択",
    Values = getPlayerNamesBlob(),
    Default = "",
    Callback = function(Value) selectedActionTargetName = playerMap[Value] or "" end,
})

BlobGroup:AddButton({
    Text = "プレイヤーリストを更新",
    Func = function() TargetDropdownBlob:Refresh(getPlayerNamesBlob()) Library:Notify({ Title = "Unix", Description = "リストを更新しました", Time = 2 }) end,
})

BlobGroup:AddToggle("DriftKickToggle", {
    Text = "drift kick",
    Default = false,
    Callback = function(v)
        orbitRunning = v
        currentLoopId = currentLoopId + 1
        local myLoopId = currentLoopId
        if not v then return end
        local target = Players:FindFirstChild(selectedActionTargetName)
        if target and target ~= LocalPlayer then
            local blobman = nil
            local spawned = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
            if spawned then blobman = spawned:FindFirstChild("CreatureBlobman") end
            if not blobman then
                local mt = ReplicatedStorage:FindFirstChild("MenuToys")
                local st = mt and mt:FindFirstChild("SpawnToyRemoteFunction")
                if st then
                    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    local spawnCF = myRoot and (myRoot.CFrame + Vector3.new(0, 5, 0)) or CFrame.new(0, 50, 0)
                    st:InvokeServer("CreatureBlobman", spawnCF, Vector3.zero)
                    task.wait(0.8)
                    spawned = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
                    if spawned then blobman = spawned:FindFirstChild("CreatureBlobman") end
                end
            end
            if not blobman then
                for _, obj in ipairs(Workspace:GetChildren()) do
                    if obj.Name == "CreatureBlobman" and obj:FindFirstChild("VehicleSeat") then blobman = obj break end
                end
            end
            if blobman then
                local scriptObj = blobman:FindFirstChild("BlobmanSeatAndOwnerScript")
                local grabRemote = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
                local dropRemote = scriptObj and scriptObj:FindFirstChild("CreatureDrop")
                local lDet = blobman:FindFirstChild("LeftDetector")
                local rDet = blobman:FindFirstChild("RightDetector")
                local lWeld = lDet and (lDet:FindFirstChild("LeftWeld") or lDet:FindFirstChild("RigidConstraint"))
                local rWeld = rDet and (rDet:FindFirstChild("RightWeld") or rDet:FindFirstChild("RigidConstraint"))
                local seat = blobman:FindFirstChild("VehicleSeat")
                local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
                if seat and hum then
                    if seat.Occupant ~= hum then
                        LocalPlayer.Character.HumanoidRootPart.CFrame = seat.CFrame + Vector3.new(0, 2, 0)
                        task.wait(0.2) seat:Sit(hum) task.wait(0.5)
                    end
                end
                local GE2 = ReplicatedStorage:FindFirstChild("GrabEvents")
                if GE2 and grabRemote and dropRemote and ((lDet and lWeld) or (rDet and rWeld)) then
                    Library:Notify({ Title = "Unix", Description = "drift kick を開始します", Time = 3 })
                    task.spawn(function()
                        local blobRoot = blobman:FindFirstChild("HumanoidRootPart") or blobman.PrimaryPart
                        local Det = rDet or lDet
                        local Weld = rWeld or lWeld
                        while orbitRunning do
                            if myLoopId ~= currentLoopId then break end
                            if not target or not target.Parent then break end
                            local tChar = target.Character
                            local tHum = tChar and tChar:FindFirstChild("Humanoid")
                            local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                            if tChar and tRoot and tHum and tHum.Health > 0 then
                                local bringStart = tick()
                                while tick() - bringStart < 0.35 do
                                    if myLoopId ~= currentLoopId or not orbitRunning or not blobman or not blobman.Parent then break end
                                    if target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
                                        local currentTRoot = target.Character.HumanoidRootPart
                                        blobRoot.CFrame = currentTRoot.CFrame
                                        blobRoot.AssemblyLinearVelocity = Vector3.zero
                                        pcall(function()
                                            if Det then grabRemote:FireServer(Det, currentTRoot, Weld) end
                                            GE2.CreateGrabLine:FireServer(currentTRoot, Vector3.zero, currentTRoot.Position, false)
                                            GE2.SetNetworkOwner:FireServer(currentTRoot, blobRoot.CFrame)
                                        end)
                                    end
                                    RunService.Heartbeat:Wait()
                                end
                                if myLoopId ~= currentLoopId or not orbitRunning or not blobman or not blobman.Parent then break end
                                tChar = target.Character
                                tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                                tHum = tChar and tChar:FindFirstChild("Humanoid")
                                if tChar and tRoot and tHum and tHum.Health > 0 then
                                    local SavedPos = tRoot.CFrame
                                    local targetCenterCFrame = SavedPos + Vector3.new(0, 30, 0)
                                    local lastTime = tick() local lastDropTime = tick() local dropCount = 0
                                    while orbitRunning and blobman and blobman.Parent do
                                        if myLoopId ~= currentLoopId then break end
                                        if not target or not target.Parent then break end
                                        tChar = target.Character
                                        tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                                        tHum = tChar and tChar:FindFirstChild("Humanoid")
                                        if not tChar or not tRoot or not tHum or tHum.Health <= 0 then break end
                                        if dropCount < 2 and (tick() - lastDropTime) > 0.8 then
                                            dropCount = dropCount + 1
                                            pcall(function()
                                                local rightWeld = blobman:FindFirstChild("RightDetector") and blobman.RightDetector:FindFirstChild("RightWeld")
                                                if rightWeld then dropRemote:FireServer(rightWeld) end
                                                GE2.DestroyGrabLine:FireServer(tRoot)
                                            end)
                                            blobRoot.CFrame = SavedPos
                                            blobRoot.AssemblyLinearVelocity = Vector3.zero
                                            RunService.Heartbeat:Wait()
                                            if target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
                                                local currentTRoot = target.Character.HumanoidRootPart
                                                blobRoot.CFrame = currentTRoot.CFrame
                                                blobRoot.AssemblyLinearVelocity = Vector3.zero
                                                pcall(function()
                                                    if Det then grabRemote:FireServer(Det, currentTRoot, Weld) end
                                                    GE2.CreateGrabLine:FireServer(currentTRoot, Vector3.zero, currentTRoot.Position, false)
                                                    GE2.SetNetworkOwner:FireServer(currentTRoot, blobRoot.CFrame)
                                                end)
                                            end
                                            lastTime = tick() lastDropTime = tick() continue
                                        end
                                        if tRoot and tHum and tHum.Health > 0 and blobRoot then
                                            local currentTime = tick() local dt = currentTime - lastTime lastTime = currentTime
                                            angle = angle + (speed * dt)
                                            local offsetX = math.cos(angle) * radius local offsetZ = math.sin(angle) * radius
                                            local blobPos = targetCenterCFrame.Position + Vector3.new(offsetX, heightOffset, offsetZ)
                                            blobRoot.CFrame = CFrame.new(blobPos, targetCenterCFrame.Position)
                                            blobRoot.AssemblyLinearVelocity = Vector3.zero
                                            blobRoot.AssemblyAngularVelocity = Vector3.zero
                                            tRoot.CFrame = targetCenterCFrame
                                            tRoot.AssemblyLinearVelocity = Vector3.zero
                                            tRoot.AssemblyAngularVelocity = Vector3.zero
                                            pcall(function()
                                                tHum.PlatformStand = true tHum.Sit = true
                                                GE2.SetNetworkOwner:FireServer(tRoot, targetCenterCFrame)
                                                local rightWeld = blobman:FindFirstChild("RightDetector") and blobman.RightDetector:FindFirstChild("RightWeld")
                                                if rightWeld then dropRemote:FireServer(rightWeld) end
                                                GE2.DestroyGrabLine:FireServer(tRoot)
                                                if Det then grabRemote:FireServer(Det, tRoot, Weld) end
                                                GE2.CreateGrabLine:FireServer(tRoot, Vector3.zero, targetCenterCFrame.Position, false)
                                            end)
                                        else break end
                                        RunService.Heartbeat:Wait()
                                    end
                                    if not orbitRunning or myLoopId ~= currentLoopId then
                                        if blobRoot and SavedPos then
                                            pcall(function()
                                                local rightWeld = blobman:FindFirstChild("RightDetector") and blobman.RightDetector:FindFirstChild("RightWeld")
                                                if rightWeld then dropRemote:FireServer(rightWeld) end
                                                if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then GE2.DestroyGrabLine:FireServer(target.Character.HumanoidRootPart) end
                                            end)
                                            blobRoot.CFrame = SavedPos
                                            blobRoot.AssemblyLinearVelocity = Vector3.zero
                                        end
                                        break
                                    end
                                end
                            end
                            RunService.Heartbeat:Wait()
                        end
                    end)
                else
                    Library:Notify({ Title = "Error", Description = "必要なRemoteEventやDetectorが見つかりません", Time = 5 })
                    orbitRunning = false
                end
            else
                Library:Notify({ Title = "Error", Description = "Blobmanの取得・生成に失敗しました", Time = 3 })
                orbitRunning = false
            end
        else
            Library:Notify({ Title = "Error", Description = "ターゲットが無効です", Time = 3 })
            orbitRunning = false
        end
    end
})

-- =====================================================
-- Blobman タブ (Drift Kick All)
-- =====================================================
local DriftKickAllGroup = Tabs.Blobman:AddRightGroupbox("Drift Kick All", "users")

local tbl2 = {
    kickExcludeFriends = true,
    gkaCircleRadius = 6,
    gkaCenterY = 50,
    gkaBlobRotateRadius = 18,
    gkaBlobRotateSpeed = 4,
}

local spawnToyRemoteFunction = ReplicatedStorage:WaitForChild("MenuToys"):WaitForChild("SpawnToyRemoteFunction")

local function getChar() return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait() end
local function getCharInfo()
    local character = LocalPlayer.Character
    return character, character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid")
end

local function spawnBlobmanIfNeeded()
    local v3 = getChar()
    local v4 = Workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys")
    local creatureBlobman = v4:FindFirstChild("CreatureBlobman")
    if creatureBlobman then return creatureBlobman end
    task.spawn(function() pcall(function() spawnToyRemoteFunction:InvokeServer("CreatureBlobman", v3.Head.CFrame, Vector3.zero) end) end)
    local creatureBlobman2 = nil
    for i = 1, 50 do
        creatureBlobman2 = v4:FindFirstChild("CreatureBlobman")
        if not creatureBlobman2 then task.wait(0.05) continue end
        break
    end
    return creatureBlobman2
end

local function sitOnBlobman(arg)
    if not arg then return end
    local vehicleSeat = arg:FindFirstChildWhichIsA("VehicleSeat", true)
    local character = LocalPlayer.Character
    local humanoid_ = character and character:FindFirstChildOfClass("Humanoid")
    if vehicleSeat and humanoid_ and not vehicleSeat.Occupant then
        task.wait(0.1)
        pcall(function() vehicleSeat:Sit(humanoid_) end)
    end
end

local flag2 = false
local tbl13 = {}
local function startLineLag()
    if flag2 then return end
    flag2 = true
    local thread = coroutine.create(function()
        while flag2 do
            local grabEvents2 = ReplicatedStorage:FindFirstChild("GrabEvents")
            grabEvents2 = grabEvents2 and grabEvents2:FindFirstChild("CreateGrabLine")
            if grabEvents2 then
                local spawnLocation = Workspace:FindFirstChild("SpawnLocation") or Workspace:FindFirstChild("Spawn") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
                if spawnLocation then
                    local lineLagIntensity = 520
                    for i = 1, lineLagIntensity do
                        if flag2 then
                            local n8 = math.random(-2140500000, 2104000001)
                            local n9 = math.random(-2.11e9, 2101000000)
                            grabEvents2:FireServer(spawnLocation, CFrame.new(n8, 0, n9))
                            continue
                        end
                        break
                    end
                end
            end
            if flag2 then task.wait(1) end
        end
    end)
    table.insert(tbl13, thread)
    coroutine.resume(thread)
end

local function stopLineLag()
    flag2 = false
    task.wait(0.1)
    for _, v5 in ipairs(tbl13) do pcall(coroutine.close, v5) end
    tbl13 = {}
end

local gkaRunning = false
local gkaConnection = nil
local gkaExecute = function()
    if gkaRunning then return end
    gkaRunning = true
    task.spawn(function()
        local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        local humanoidRootPart = character:WaitForChild("HumanoidRootPart", 10)
        if not humanoidRootPart then gkaRunning = false return end

        local tbl14 = {}
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local ok, result = pcall(function() return LocalPlayer:IsFriendsWith(player.UserId) end)
                if not (tbl2.kickExcludeFriends and ok and result) then
                    local character2 = player.Character
                    character2 = character2 and character2:FindFirstChild("HumanoidRootPart")
                    if character2 then table.insert(tbl14, { player = player, hrp = character2 }) end
                end
            end
        end

        if #tbl14 == 0 then
            Library:Notify({ Title = "Drift Kick All", Description = "No targets!", Time = 3 })
            gkaRunning = false
            return
        end

        Library:Notify({ Title = "Drift Kick All", Description = "Starting...", Time = 3 })
        pcall(startLineLag)

        local v5 = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
        if v5 then
            local creatureBlobman = v5:FindFirstChild("CreatureBlobman")
            if creatureBlobman then
                pcall(function() creatureBlobman:Destroy() end)
                task.wait(0.133)
            end
        end

        local v6 = spawnBlobmanIfNeeded()
        if not v6 then
            Library:Notify({ Title = "Drift Kick All", Description = "Blobman spawn failed!", Time = 3 })
            gkaRunning = false
            return
        end

        task.wait(0.1)
        sitOnBlobman(v6)
        task.wait(0.3)

        local tbl15 = {}
        for _, descendant in ipairs(character:GetDescendants()) do
            if descendant:IsA("BasePart") then
                tbl15[descendant] = descendant.CanCollide
                descendant.CanCollide = false
            end
        end

        local function bkGrab(arg, arg2)
            if not arg or not arg.Parent then return end
            for _, v7 in ipairs({ "Left", "Right" }) do
                local v8 = arg:FindFirstChild(v7 .. "Detector")
                local v9 = v8 and v8:FindFirstChild(v7 .. "Weld")
                local scriptObj = arg:FindFirstChild("BlobmanSeatAndOwnerScript")
                local creatureGrab = scriptObj and scriptObj:FindFirstChild("CreatureGrab")
                if v8 and v9 and creatureGrab then pcall(function() creatureGrab:FireServer(v8, arg2, v9) end) end
            end
        end

        local function bkRere(arg, arg2)
            if not arg or not arg.Parent then return end
            for _, v7 in ipairs({ "Left", "Right" }) do
                local v8 = arg:FindFirstChild(v7 .. "Detector")
                local v9 = v8 and v8:FindFirstChild(v7 .. "Weld")
                local scriptObj = arg:FindFirstChild("BlobmanSeatAndOwnerScript")
                local creatureRelease = scriptObj and scriptObj:FindFirstChild("CreatureRelease")
                if v9 and creatureRelease then pcall(function() creatureRelease:FireServer(v9, arg2) end) end
            end
        end

        local function bkDrop(arg, arg2)
            if not arg or not arg.Parent then return end
            for _, v7 in ipairs({ "Left", "Right" }) do
                local v8 = arg:FindFirstChild(v7 .. "Detector")
                local v9 = v8 and v8:FindFirstChild(v7 .. "Weld")
                local scriptObj = arg:FindFirstChild("BlobmanSeatAndOwnerScript")
                local creatureDrop = scriptObj and scriptObj:FindFirstChild("CreatureDrop")
                if v9 and creatureDrop then pcall(function() creatureDrop:FireServer(v9, arg2) end) end
            end
        end

        local grabEvents2 = ReplicatedStorage:WaitForChild("GrabEvents")

        local function bkUngrab(arg)
            local destroyGrabLine = grabEvents2:FindFirstChild("DestroyGrabLine")
            if arg and destroyGrabLine then pcall(function() destroyGrabLine:FireServer(arg) end) end
        end

        Library:Notify({ Title = "Drift Kick All", Description = "Gathering...", Time = 3 })
        local setNetworkOwner2 = grabEvents2:FindFirstChild("SetNetworkOwner")

        for _, v7 in ipairs(tbl14) do
            if gkaRunning then
                pcall(function()
                    humanoidRootPart.CFrame = v7.hrp.CFrame
                    humanoidRootPart.AssemblyAngularVelocity = Vector3.zero
                end)
                task.wait(0.11)
                if setNetworkOwner2 and v7.hrp and v7.hrp.Parent then
                    for i = 1, 8 do pcall(function() setNetworkOwner2:FireServer(v7.hrp, v7.hrp.CFrame) end) end
                end
                if (humanoidRootPart.Position - v7.hrp.Position).Magnitude <= 35 then
                    for i = 1, 5 do
                        if not (not v7.hrp.Parent or not v6.Parent) then
                            bkGrab(v6, v7.hrp) task.wait() bkRere(v6, v7.hrp) continue
                        end
                        break
                    end
                end
                if setNetworkOwner2 and v7.hrp and v7.hrp.Parent then
                    for i = 1, 4 do pcall(function() setNetworkOwner2:FireServer(v7.hrp, v7.hrp.CFrame) end) end
                end
                continue
            end
            break
        end

        local gkaCenterY = tbl2.gkaCenterY or 50
        local gkaCircleRadius = tbl2.gkaCircleRadius or 6
        local n9 = #tbl14

        pcall(function()
            humanoidRootPart.CFrame = CFrame.new(0, gkaCenterY, 0)
            humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
        end)
        task.wait(0.2)
        humanoidRootPart.Anchored = true

        for i, v7 in ipairs(tbl14) do
            local n10 = 6.2831853071795862 / n9 * (i - 1)
            local vector = Vector3.new(math.cos(n10) * gkaCircleRadius, 0, math.sin(n10) * gkaCircleRadius)
            pcall(function()
                v7.hrp.CFrame = CFrame.new(humanoidRootPart.Position.X + vector.X, gkaCenterY, humanoidRootPart.Position.Z + vector.Z)
                v7.hrp.AssemblyLinearVelocity = Vector3.zero
                v7.hrp.AssemblyAngularVelocity = Vector3.zero
            end)
        end

        task.wait(0.2)
        local setNetworkOwner3 = grabEvents2:FindFirstChild("SetNetworkOwner")
        for _, v7 in ipairs(tbl14) do
            if setNetworkOwner3 and v7.hrp and v7.hrp.Parent then
                for i = 1, 10 do pcall(function() setNetworkOwner3:FireServer(v7.hrp, v7.hrp.CFrame) end) end
            end
        end

        task.wait(0.1)
        for _, v7 in ipairs(tbl14) do bkUngrab(v7.hrp) end
        for _, v7 in ipairs(tbl14) do bkDrop(v6, v7.hrp) end

        humanoidRootPart.Anchored = false
        local now = os.clock()
        while os.clock() - now < 0.05 do
            for _, v7 in ipairs(tbl14) do
                task.spawn(function()
                    if v7.hrp and v7.hrp.Parent and v6 and v6.Parent then bkGrab(v6, v7.hrp) end
                end)
            end
            task.wait()
        end

        for _, descendant in ipairs(character:GetDescendants()) do
            if descendant:IsA("BasePart") and tbl15[descendant] ~= nil then
                descendant.CanCollide = tbl15[descendant]
            end
        end

        Library:Notify({ Title = "Drift Kick All", Description = "Orbit starting!", Time = 3 })
        local gkaBlobRotateRadius = tbl2.gkaBlobRotateRadius or 18

        if not v6.Parent then
            pcall(function()
                humanoidRootPart.CFrame = CFrame.new(0, gkaCenterY + 3, gkaBlobRotateRadius)
                humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
            end)
            task.wait(0.2)
            v6 = spawnBlobmanIfNeeded()
            if not v6 then
                Library:Notify({ Title = "Drift Kick All", Description = "Blobman spawn failed!", Time = 3 })
                gkaRunning = false
                return
            end
            sitOnBlobman(v6)
            task.wait(0.35)
        else
            local humanoid_ = character:FindFirstChildOfClass("Humanoid")
            if not (humanoid_ and humanoid_.SeatPart) then
                pcall(function()
                    humanoidRootPart.CFrame = CFrame.new(0, gkaCenterY + 3, gkaBlobRotateRadius)
                    humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
                end)
                task.wait(0.2)
                sitOnBlobman(v6)
                task.wait(0.35)
            else
                pcall(function()
                    humanoidRootPart.CFrame = CFrame.new(0, gkaCenterY + 3, gkaBlobRotateRadius)
                    humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
                end)
                task.wait(0.15)
            end
        end

        local tbl16 = {}
        for i, v7 in ipairs(tbl14) do
            if v7.hrp and v7.hrp.Parent then
                local n10 = 6.2831853071795862 / n9 * (i - 1)
                local n11 = math.cos(n10) * gkaCircleRadius
                local n12 = math.sin(n10) * gkaCircleRadius
                pcall(function()
                    v7.hrp.CFrame = CFrame.new(n11, gkaCenterY, n12)
                    v7.hrp.AssemblyLinearVelocity = Vector3.zero
                end)
                local bodyPosition = Instance.new("BodyPosition")
                bodyPosition.MaxForce = Vector3.new(4e9, 5e9, 4e9)
                bodyPosition.P = 100000000
                bodyPosition.D = 10000
                bodyPosition.Position = Vector3.new(n11, gkaCenterY, n12)
                bodyPosition.Parent = v7.hrp
                table.insert(tbl16, bodyPosition)
            end
        end

        tbl13 = tbl14
        local n8 = 0

        task.delay(8, function()
            for _, v7 in ipairs(tbl16) do pcall(function() v7:Destroy() end) end
        end)

        local n10 = 0
        local n11 = 0
        local gkaBlobRotateSpeed = tbl2.gkaBlobRotateSpeed or 4

        gkaConnection = RunService.RenderStepped:Connect(function(deltaTime)
            if not gkaRunning then
                pcall(function() gkaConnection:Disconnect() end)
                gkaConnection = nil
                return
            end
            if not v6 or not v6.Parent then return end

            n10 -= deltaTime
            if n10 <= 0 then
                n10 = 0.5
                local humanoid_ = character:FindFirstChildOfClass("Humanoid")
                if not (humanoid_ and humanoid_.SeatPart) then
                    task.spawn(function() sitOnBlobman(v6) end)
                end
            end

            n11 -= deltaTime
            if n11 <= 0 then
                n11 = 3
                local flag3 = false
                for _, v7 in ipairs(tbl13) do
                    if v7.player and v7.player.Parent then flag3 = true break end
                end
                if not flag3 then
                    Library:Notify({ Title = "Drift Kick All", Description = "All targets gone, stopping.", Time = 3 })
                    task.spawn(function()
                        gkaRunning = false
                        if gkaConnection then gkaConnection:Disconnect() gkaConnection = nil end
                        pcall(stopLineLag)
                    end)
                    return
                end
                pcall(startLineLag)
            end

            n8 += gkaBlobRotateSpeed * deltaTime
            local n12 = math.cos(n8) * gkaBlobRotateRadius
            local n13 = math.sin(n8) * gkaBlobRotateRadius
            local humanoidRootPart2 = v6:FindFirstChild("HumanoidRootPart") or v6:FindFirstChildWhichIsA("BasePart", true)

            if humanoidRootPart2 then
                pcall(function()
                    local position = humanoidRootPart2.Position
                    humanoidRootPart2.AssemblyLinearVelocity = (Vector3.new(n12, gkaCenterY + 2, n13) - position) * 60
                    humanoidRootPart2.CFrame = CFrame.new(humanoidRootPart2.Position) * CFrame.Angles(0, -(n8 + 1.5707963267948966), 0)
                end)
            end

            local n14 = #tbl13
            if n14 > 0 then
                local v7 = tbl13[math.random(1, n14)]
                if v7 and v7.hrp and v7.hrp.Parent then task.spawn(function() bkGrab(v6, v7.hrp) end) end
                for i, v8 in ipairs(tbl13) do
                    local hrp = v8.hrp
                    if hrp and hrp.Parent then
                        local n15 = 6.2831853071795862 / n14 * (i - 1)
                        pcall(function()
                            hrp.CFrame = CFrame.new(math.cos(n15) * gkaCircleRadius, gkaCenterY, math.sin(n15) * gkaCircleRadius)
                            hrp.AssemblyLinearVelocity = Vector3.zero
                        end)
                    end
                end
            end
        end)
    end)
end

local function gkaStop()
    gkaRunning = false
    if gkaConnection then
        pcall(function() gkaConnection:Disconnect() end)
        gkaConnection = nil
    end
    tbl13 = {}
    pcall(stopLineLag)
    Library:Notify({ Title = "Drift Kick All", Description = "Stopped.", Time = 2 })
end

DriftKickAllGroup:AddButton({
    Text = "Gather + Blobman Orbit Kick (All)",
    Func = function() gkaExecute() end,
})

DriftKickAllGroup:AddButton({
    Text = "Stop Gather Kick All",
    Func = function() gkaStop() end,
})

DriftKickAllGroup:AddSlider("gkaCircleRadius", {
    Text = "Circle Radius",
    Default = 6,
    Min = 2,
    Max = 25,
    Rounding = 1,
    Callback = function(v) tbl2.gkaCircleRadius = v end,
})

DriftKickAllGroup:AddSlider("gkaCenterY", {
    Text = "Center Height Y",
    Default = 50,
    Min = 10,
    Max = 300,
    Rounding = 0,
    Callback = function(v) tbl2.gkaCenterY = v end,
})

DriftKickAllGroup:AddSlider("gkaBlobRotateRadius", {
    Text = "Blob Orbit Radius",
    Default = 18,
    Min = 5,
    Max = 60,
    Rounding = 1,
    Callback = function(v) tbl2.gkaBlobRotateRadius = v end,
})

DriftKickAllGroup:AddSlider("gkaBlobRotateSpeed", {
    Text = "Blob Orbit Speed x0.1",
    Default = 40,
    Min = 5,
    Max = 200,
    Rounding = 0,
    Callback = function(v) tbl2.gkaBlobRotateSpeed = v * 0.1 end,
})

-- =====================================================
-- Blobman タブ (No Blob Kick)
-- =====================================================
local NoBlobGroup = Tabs.Blobman:AddRightGroupbox("No Blob Kick", "user-x")

local function getAllPlayers()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then table.insert(list, p) end
    end
    return list
end

local function IsInPlot(player)
    local inPlot = player:FindFirstChild("InPlot")
    return inPlot and inPlot.Value
end

local function teleportToPlayer(myRoot, targetHrp)
    if myRoot and targetHrp then
        myRoot.CFrame = targetHrp.CFrame * CFrame.new(0, 0, 2)
    end
end

local function spamOwnership(part)
    if part and SetNetworkOwner then
        for _ = 1, 5 do
            pcall(function() SetNetworkOwner:FireServer(part, part.CFrame) end)
        end
    end
end

local function destroyLineOnPlayer(hrp)
    if hrp and DestroyGrabLine then
        pcall(function() DestroyGrabLine:FireServer(hrp) end)
    end
end

local noBlobLagRunning = false
local noBlobLagConnection = nil

local function startNoBlobLag()
    if noBlobLagRunning or not CreateLineRemote then return end
    noBlobLagRunning = true
    noBlobLagConnection = RunService.Heartbeat:Connect(function()
        if not noBlobLagRunning then return end
        
        task.wait(0.1)
        
        local targetPlayer = nil
        for _, p in ipairs(getAllPlayers()) do
            if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                targetPlayer = p.Character.HumanoidRootPart
                break
            end
        end
        
        if targetPlayer then
            for _ = 1, 3 do
                pcall(function()
                    CreateLineRemote:FireServer(targetPlayer, CFrame.new(
                        math.random(-2000000000, 2000000000),
                        0,
                        math.random(-2000000000, 2000000000)
                    ))
                end)
            end
        end
    end)
end

local function stopNoBlobLag()
    noBlobLagRunning = false
    if noBlobLagConnection then
        noBlobLagConnection:Disconnect()
        noBlobLagConnection = nil
    end
end

local antiLagWasOn = false
local noBlobRunning = false

local function executeNoBlobKick()
    if noBlobRunning then return end
    noBlobRunning = true
    task.spawn(function()
        local playersToKick = {}
        for _, p in ipairs(getAllPlayers()) do
            if not IsInPlot(p) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                table.insert(playersToKick, { player = p, hrp = p.Character.HumanoidRootPart })
            end
        end
        
        if #playersToKick == 0 then
            noBlobRunning = false
            Library:Notify({ Title = "No Blob Kick", Description = "対象者がいません", Time = 3 })
            return
        end
        
        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not myRoot then noBlobRunning = false return end
        
        if Library.Options.AntiLagToggle and Library.Options.AntiLagToggle.Value then
            antiLagWasOn = true
            Library.Options.AntiLagToggle:SetValue(false)
            task.wait(0.1)
        end
        
        startNoBlobLag()
        
        for _, data in ipairs(playersToKick) do
            teleportToPlayer(myRoot, data.hrp)
            task.wait(0.16)
            spamOwnership(data.hrp)
            task.wait(0.05)
            spamOwnership(data.hrp)
            task.wait(0.05)
        end
        
        local angleStep = (2 * math.pi) / #playersToKick
        for i, data in ipairs(playersToKick) do
            local angle = (i - 1) * angleStep
            local x = math.cos(angle) * 80
            local z = math.sin(angle) * 80
            local pos = Vector3.new(x, 32, z)
            
            pcall(function()
                data.hrp.CFrame = CFrame.new(pos) * CFrame.Angles(math.rad(45), 0, math.rad(45))
                data.hrp.AssemblyLinearVelocity = Vector3.zero
                data.hrp.AssemblyAngularVelocity = Vector3.zero
            end)
            
            local attachment = Instance.new("Attachment")
            attachment.Parent = data.hrp
            
            local alignPosition = Instance.new("AlignPosition")
            alignPosition.Attachment0 = attachment
            alignPosition.Mode = Enum.PositionAlignmentMode.OneAttachment
            alignPosition.Position = pos
            alignPosition.MaxForce = 1e6
            alignPosition.Responsiveness = 300
            alignPosition.ApplyAtCenterOfMass = true
            alignPosition.Parent = data.hrp
            
            task.delay(3, function()
                pcall(function() alignPosition:Destroy() end)
                pcall(function() attachment:Destroy() end)
            end)
        end
        
        task.wait(1.3)
        for _, data in ipairs(playersToKick) do
            destroyLineOnPlayer(data.hrp)
        end
        
        task.wait(12)
        stopNoBlobLag()
        
        if antiLagWasOn then
            if Library.Options.AntiLagToggle then
                Library.Options.AntiLagToggle:SetValue(true)
            end
            antiLagWasOn = false
        end
        
        noBlobRunning = false
        Library:Notify({ Title = "No Blob Kick", Description = "完了", Time = 3 })
    end)
end

NoBlobGroup:AddButton({
    Text = "Execute NoBlob Kick",
    Func = function() executeNoBlobKick() end,
})

NoBlobGroup:AddButton({
    Text = "Stop Lag",
    Func = function()
        stopNoBlobLag()
        Library:Notify({ Title = "No Blob Kick", Description = "Lagを停止しました", Time = 2 })
    end,
})

-- =====================================================
-- Visuals タブ
-- =====================================================
local VisualGroup = Tabs.Visuals:AddLeftGroupbox("Visual Options", "eye")
local ThirdPersonFlag = false
local SavedCameraMode, SavedCamMinZoom, SavedCamMaxZoom

local function ThirdPerson_Start()
    if ThirdPersonFlag then return end
    ThirdPersonFlag = true
    SavedCameraMode = LocalPlayer.CameraMode
    SavedCamMinZoom = LocalPlayer.CameraMinZoomDistance
    SavedCamMaxZoom = LocalPlayer.CameraMaxZoomDistance
    LocalPlayer.CameraMode = Enum.CameraMode.Classic
    LocalPlayer.CameraMinZoomDistance = 0
    LocalPlayer.CameraMaxZoomDistance = 100000
    task.spawn(function()
        while ThirdPersonFlag do
            task.wait(0.3)
            local char = LocalPlayer.Character
            if char then
                for _, child in pairs(char:GetChildren()) do
                    if child:IsA("BasePart") and child.Name ~= "HumanoidRootPart" and child.Name ~= "CamPart" then child.LocalTransparencyModifier = 0 end
                    if child:IsA("Accessory") then local p = child:FindFirstChildWhichIsA("BasePart") if p then p.LocalTransparencyModifier = 0 end end
                end
            end
        end
    end)
end
local function ThirdPerson_Stop()
    ThirdPersonFlag = false
    LocalPlayer.CameraMode = SavedCameraMode or Enum.CameraMode.LockFirstPerson
    if SavedCamMinZoom then LocalPlayer.CameraMinZoomDistance = SavedCamMinZoom end
    if SavedCamMaxZoom then LocalPlayer.CameraMaxZoomDistance = SavedCamMaxZoom end
end
VisualGroup:AddToggle("ThirdPerson", { Text = "Third Person", Default = false, Callback = function(state) if state then ThirdPerson_Start() else ThirdPerson_Stop() end end })

local Camera = Workspace.CurrentCamera
VisualGroup:AddSlider("FOVSlider", { Text = "FOV", Default = 70, Min = 70, Max = 120, Rounding = 0, Callback = function(Value) if Camera then Camera.FieldOfView = Value end end })

local PCLD_ESP_Active = false
local PCLD_ESP_Color = Color3.fromRGB(200, 40, 40)
local PCLD_ESP_Boxes = {}
local PCLD_ESP_Conns = {}
local function PCLD_IsTarget(obj) if not obj:IsA("BasePart") then return false end local n = string.lower(obj.Name) return n == "partesp" or n == "playercharacterlocationdetector" end
local function PCLD_AddBox(obj)
    if PCLD_ESP_Boxes[obj] then return end
    local box = Instance.new("BoxHandleAdornment") box.Adornee = obj box.AlwaysOnTop = true box.ZIndex = 5 box.Color3 = PCLD_ESP_Color box.Transparency = 0.5 box.Size = obj.Size box.Parent = CoreGui PCLD_ESP_Boxes[obj] = box
    table.insert(PCLD_ESP_Conns, obj.AncestryChanged:Connect(function(_, parent) if not parent and PCLD_ESP_Boxes[obj] then PCLD_ESP_Boxes[obj]:Destroy() PCLD_ESP_Boxes[obj] = nil end end))
end
local function PCLD_ESP_Start()
    if PCLD_ESP_Active then return end PCLD_ESP_Active = true
    for _, obj in ipairs(Workspace:GetDescendants()) do if PCLD_IsTarget(obj) then PCLD_AddBox(obj) end end
    table.insert(PCLD_ESP_Conns, Workspace.DescendantAdded:Connect(function(obj) if PCLD_ESP_Active and PCLD_IsTarget(obj) then PCLD_AddBox(obj) end end))
end
local function PCLD_ESP_Stop()
    PCLD_ESP_Active = false
    for _, box in pairs(PCLD_ESP_Boxes) do if box then box:Destroy() end end PCLD_ESP_Boxes = {}
    for _, c in ipairs(PCLD_ESP_Conns) do pcall(function() c:Disconnect() end) end PCLD_ESP_Conns = {}
end
VisualGroup:AddToggle("PCLD_ESP", { Text = "PCLD ESP", Default = false, Callback = function(state) if state then PCLD_ESP_Start() else PCLD_ESP_Stop() end end })

local WaterWalkActive = false
local function WaterWalk_Apply(state)
    local map = Workspace:FindFirstChild("Map") if not map then return end
    local always = map:FindFirstChild("AlwaysHereTweenedObjects") if not always then return end
    local ocean = always:FindFirstChild("Ocean") if not ocean then return end
    local obj = ocean:FindFirstChild("Object") if not obj then return end
    local objModel = obj:FindFirstChild("ObjectModel") if not objModel then return end
    for _, child in pairs(objModel:GetChildren()) do if child:IsA("BasePart") then child.CanCollide = state end end
end
VisualGroup:AddToggle("WaterWalk", { Text = "Water Walk", Default = false, Callback = function(state) WaterWalkActive = state WaterWalk_Apply(state) end })

-- =====================================================
-- Defense タブ
-- =====================================================
local DefenseGroup = Tabs.Defense:AddLeftGroupbox("Anti Toy", "shield")

local MenuToys = ReplicatedStorage:FindFirstChild("MenuToys") or ReplicatedStorage:WaitForChild("MenuToys", 5)
local SpawnRemoteAnti = MenuToys and MenuToys:FindFirstChild("SpawnToyRemoteFunction")
local DestroyToyAnti = MenuToys and MenuToys:FindFirstChild("DestroyToy")
local SetNetworkOwnerAnti = ReplicatedStorage:FindFirstChild("GrabEvents") and ReplicatedStorage.GrabEvents:FindFirstChild("SetNetworkOwner")
local StickyPartEvent = ReplicatedStorage:FindFirstChild("PlayerEvents") and ReplicatedStorage.PlayerEvents:FindFirstChild("StickyPartEvent")

local KatanaStyles = {
    ["背中"] = { Offset = CFrame.new(0, 0.05, 0.5) * CFrame.Angles(0, 0, math.rad(45)) * CFrame.Angles(math.rad(90), 0, 0) },
    ["腰"]   = { Offset = CFrame.new(-0.8, -0.4, 0.5) * CFrame.Angles(math.rad(90), 0, 0) },
}
local SelectedKatanaStyle = "背中"
local KatanaStyleList = { "背中", "腰" }

local AntiToyConfig = {
    ["ToolPickaxe"] = { Display = "つるはし", AttachTo = "Torso", Offset = CFrame.new(-0.02, 0.97, 0.67) * CFrame.Angles(math.rad(-88.5), math.rad(-0.4), math.rad(-0.4)) },
    ["ToolPencil"] = { Display = "鉛筆", AttachTo = "Torso", Offset = CFrame.new(0, -1, 0) * CFrame.Angles(0, math.pi, 0) },
    ["NinjaShuriken"] = { Display = "手裏剣", AttachTo = "FirePlayerPart", Offset = CFrame.new() * CFrame.Angles(math.rad(90), 0, 0), Rename = "AntiKick" },
    ["NinjaKatana"] = { Display = "忍者刀", AttachTo = "Torso", Offset = KatanaStyles["背中"].Offset },
}

local DisplayToName = {}
local ToyDisplayList = {}
for n, c in pairs(AntiToyConfig) do
    if type(c) == "table" and c.Display then
        DisplayToName[c.Display] = n
        table.insert(ToyDisplayList, c.Display)
    end
end
table.sort(ToyDisplayList)

local SelectedToy, IsActive = "NinjaShuriken", false
local CurrentToy, MaintainConn

local function GetFolder()
    return Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
end

local function Clear()
    if MaintainConn then MaintainConn:Disconnect() MaintainConn = nil end
    CurrentToy = nil
    task.spawn(function()
        for _ = 1, 5 do
            local inv = GetFolder()
            if inv then
                for _, v in pairs(inv:GetChildren()) do
                    if AntiToyConfig[v.Name] or v.Name == "AntiKick" then
                        pcall(function() DestroyToyAnti:FireServer(v) end)
                    end
                end
            end
            task.wait(0.05)
        end
    end)
end

local function AttachPart(char)
    local cfg = AntiToyConfig[SelectedToy]
    if not cfg then return end
    if cfg.AttachTo == "FirePlayerPart" then
        local hrp = char:FindFirstChild("HumanoidRootPart")
        return hrp and (hrp:FindFirstChild("FirePlayerPart") or hrp:WaitForChild("FirePlayerPart", 3))
    end
    return char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
end

local function SpawnAntiToy()
    local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local inv = GetFolder()
    if not inv then return end
    local spawned
    local conn = inv.ChildAdded:Connect(function(c) if c.Name == SelectedToy then spawned = c end end)
    task.spawn(function() pcall(function() SpawnRemoteAnti:InvokeServer(SelectedToy, hrp.CFrame * CFrame.new(0, 2, 3), Vector3.zero) end) end)
    local t = tick()
    repeat task.wait(0.05) until spawned or tick() - t > 1.5
    conn:Disconnect()
    return spawned or inv:FindFirstChild(SelectedToy)
end

local function GetMainPart(toy)
    return toy:FindFirstChild("StickyPart") or toy:FindFirstChild("Handle") or toy:FindFirstChild("Blade") or toy:FindFirstChildWhichIsA("BasePart")
end

local function IsAttached(toy)
    if not toy or not toy.Parent then return false end
    local main = GetMainPart(toy)
    if not main then return false end
    local sw = main:FindFirstChild("StickyWeld")
    if not sw then return false end
    local part = AttachPart(LocalPlayer.Character)
    if not part then return false end
    return sw.Part0 == part or sw.Part1 == part
end

local function StickAntiToy(toy)
    if not toy then return end
    local main = GetMainPart(toy)
    if not main then return end
    local cfg = AntiToyConfig[SelectedToy]
    if not cfg then return end
    local offset = SelectedToy == "NinjaKatana" and KatanaStyles[SelectedKatanaStyle].Offset or cfg.Offset
    local part = AttachPart(LocalPlayer.Character)
    if not part then return end

    if SetNetworkOwnerAnti then pcall(function() SetNetworkOwnerAnti:FireServer(main, main.CFrame) end) end
    if StickyPartEvent then pcall(function() StickyPartEvent:FireServer(main, part, offset) end) end

    local old = main:FindFirstChild("StickyWeld")
    if old then old:Destroy() end
    local weld = Instance.new("Weld")
    weld.Name = "StickyWeld"
    weld.Part0 = main
    weld.Part1 = part
    weld.C0 = offset:Inverse()
    weld.Parent = main

    for _, o in pairs(toy:GetDescendants()) do
        if o:IsA("BasePart") then o.CanTouch = false o.CanCollide = false o.CanQuery = false o.Massless = true end
    end
    if cfg.Rename then toy.Name = cfg.Rename end
    CurrentToy = toy

    if MaintainConn then MaintainConn:Disconnect() end
    MaintainConn = RunService.Heartbeat:Connect(function()
        if not IsActive or not CurrentToy or not CurrentToy.Parent then
            if MaintainConn then MaintainConn:Disconnect() MaintainConn = nil end
            return
        end
        local char = LocalPlayer.Character
        if not char then return end
        local attach = AttachPart(char)
        if not attach then return end
        local m = GetMainPart(CurrentToy)
        if m then
            local off = SelectedToy == "NinjaKatana" and KatanaStyles[SelectedKatanaStyle].Offset or AntiToyConfig[SelectedToy].Offset
            m.CFrame = attach.CFrame * off
            if SelectedToy == "NinjaKatana" then
                local po = m:FindFirstChild("PartOwner")
                if po and po.Value ~= LocalPlayer.Name and SetNetworkOwnerAnti then pcall(function() SetNetworkOwnerAnti:FireServer(m, m.CFrame) end) end
                if StickyPartEvent then pcall(function() StickyPartEvent:FireServer(m, attach, off) end) end
            end
        end
    end)
end

local function FindAntiToy()
    local inv = GetFolder()
    if not inv then return end
    local cfg = AntiToyConfig[SelectedToy]
    return inv:FindFirstChild(SelectedToy) or (cfg and cfg.Rename and inv:FindFirstChild(cfg.Rename)) or inv:FindFirstChild("AntiKick")
end

local function LoopAntiToy()
    while IsActive do
        task.wait(0.1)
        local char = LocalPlayer.Character
        if not char or not char:FindFirstChild("Humanoid") or char.Humanoid.Health <= 0 then continue end
        local toy = FindAntiToy()
        if not toy then
            toy = SpawnAntiToy()
            if toy then task.wait(0.2) StickAntiToy(toy) end
        elseif toy ~= CurrentToy then
            StickAntiToy(toy)
        elseif not IsAttached(toy) then
            StickAntiToy(toy)
        end
    end
    Clear()
end

DefenseGroup:AddDropdown("AntiToySelect", {
    Text = "トイを選択",
    Values = ToyDisplayList,
    Default = "手裏剣",
    Callback = function(v)
        local n = DisplayToName[v]
        if n then
            SelectedToy = n
            if IsActive then
                IsActive = false
                Clear()
                task.wait(0.1)
                IsActive = true
                task.spawn(LoopAntiToy)
            end
        end
    end,
})

DefenseGroup:AddDropdown("KatanaStyleSelect", {
    Text = "忍者刀の付け方",
    Values = KatanaStyleList,
    Default = "背中",
    Callback = function(v)
        SelectedKatanaStyle = v
        if IsActive and SelectedToy == "NinjaKatana" then
            local t = FindAntiToy()
            if t then pcall(function() DestroyToyAnti:FireServer(t) end) end
        end
    end,
})

DefenseGroup:AddToggle("AntiToyToggle", {
    Text = "Anti Kick Toy",
    Default = false,
    Callback = function(state)
        IsActive = state
        if state then
            task.spawn(LoopAntiToy)
            Library:Notify({ Title = "Unix", Description = "Anti Toy ON", Time = 2 })
        else
            Clear()
            Library:Notify({ Title = "Unix", Description = "Anti Toy OFF", Time = 2 })
        end
    end,
})

-- =====================================================
-- Anti Lag (独立したGroupbox)
-- =====================================================
local AntiLagGroup = Tabs.Defense:AddRightGroupbox("Anti Lag", "activity")

local createGrabLineCopy = nil
local extendGrabLineCopy = nil

task.spawn(function()
    local grabFolder = ReplicatedStorage:FindFirstChild("GrabEvents")
    if grabFolder then
        local create = grabFolder:FindFirstChild("CreateGrabLine")
        local extend = grabFolder:FindFirstChild("ExtendGrabLine")
        if create then createGrabLineCopy = create:Clone() end
        if extend then extendGrabLineCopy = extend:Clone() end
    end
end)

AntiLagGroup:AddToggle("AntiLagToggle", {
    Text = "Anti Lag",
    Default = false,
    Callback = function(Value)
        if Value then
            local grabFolder = ReplicatedStorage:FindFirstChild("GrabEvents")
            if grabFolder then
                local create = grabFolder:FindFirstChild("CreateGrabLine")
                local extend = grabFolder:FindFirstChild("ExtendGrabLine")
                if create and create:IsA("RemoteEvent") then create:Destroy() end
                if extend and extend:IsA("RemoteEvent") then extend:Destroy() end
            end
            for _, v in ipairs(workspace:GetDescendants()) do
                if v:IsA("Beam") or v.Name:lower():find("line") then v:Destroy() end
            end
            Library:Notify({ Title = "Unix", Description = "Anti Lag ON", Time = 2 })
        else
            local grabFolder = ReplicatedStorage:FindFirstChild("GrabEvents")
            if grabFolder then
                if createGrabLineCopy and not grabFolder:FindFirstChild("CreateGrabLine") then
                    local restoredCreate = createGrabLineCopy:Clone()
                    restoredCreate.Parent = grabFolder
                end
                if extendGrabLineCopy and not grabFolder:FindFirstChild("ExtendGrabLine") then
                    local restoredExtend = extendGrabLineCopy:Clone()
                    restoredExtend.Parent = grabFolder
                end
            end
            Library:Notify({ Title = "Unix", Description = "Anti Lag OFF", Time = 2 })
        end
    end,
})

-- =====================================================
-- Server タブ (ラインラグ)
-- =====================================================
local ServerGroup = Tabs.Server:AddLeftGroupbox("Server Actions", "server")

local LineLagRunning = false
local LineLagConnection = nil

ServerGroup:AddToggle("LineLagToggle", {
    Text = "Line Lag",
    Default = false,
    Callback = function(state)
        LineLagRunning = state
        if state then
            if not CreateLineRemote then
                Library:Notify({ Title = "Error", Description = "CreateGrabLineが見つかりません", Time = 3 })
                if Library.Options.LineLagToggle then Library.Options.LineLagToggle:SetValue(false) end
                return
            end
            
            Library:Notify({ Title = "Unix", Description = "Line Lagを開始しました", Time = 2 })
            
            LineLagConnection = RunService.Heartbeat:Connect(function()
                if not LineLagRunning then return end
                
                local spawnLoc = Workspace:FindFirstChild("SpawnLocation") 
                    or Workspace:FindFirstChild("Spawn") 
                    or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart"))
                
                if spawnLoc then
                    for _ = 1, 10 do
                        pcall(function()
                            CreateLineRemote:FireServer(spawnLoc, CFrame.new(
                                math.random(-2000000000, 2000000000),
                                0,
                                math.random(-2000000000, 2000000000)
                            ))
                        end)
                    end
                end
            end)
        else
            LineLagRunning = false
            if LineLagConnection then
                LineLagConnection:Disconnect()
                LineLagConnection = nil
            end
            Library:Notify({ Title = "Unix", Description = "Line Lagを停止しました", Time = 2 })
        end
    end,
})

-- =====================================================
-- Settings タブ (Config 機能)
-- =====================================================
local SettingsGroup = Tabs.Settings:AddLeftGroupbox("Menu", "wrench")
SettingsGroup:AddButton({ Text = "Unload", Func = function() Library:Unload() end })

local ConfigGroup = Tabs.Settings:AddLeftGroupbox("Config", "folder")

ConfigGroup:AddButton({
    Text = "Save Config",
    Func = function()
        SaveManager:Save()
        Library:Notify({ Title = "Unix", Description = "設定を保存しました", Time = 2 })
    end,
})

ConfigGroup:AddButton({
    Text = "Load Config",
    Func = function()
        SaveManager:Load()
        Library:Notify({ Title = "Unix", Description = "設定を読み込みました", Time = 2 })
    end,
})

ConfigGroup:AddToggle("NotifySoundToggle", {
    Text = "Notify Sound",
    Default = true,
    Callback = function(state) NotifySoundEnabled = state end,
})

ThemeManager:ApplyToTab(Tabs.Settings)

-- =====================================================
-- Draggable Watermark (FPS & Ping)
-- =====================================================
local Watermark = Library:AddDraggableLabel("Unix | 0 fps | 0 ms", "lightbulb")
Watermark:SetVisible(true)
task.spawn(function()
    while Watermark and Watermark.Label and Watermark.Label.Parent do
        local ok, ping = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
        if ok and ping then
            Watermark:SetText(("Unix | %d fps | %d ms"):format(math.floor(Stats.Workspace.Heartbeat:GetValue()), ping))
        end
        task.wait(1)
    end
end)

-- =====================================================
-- スクリプト起動時の通知
-- =====================================================
task.delay(1, function()
    Library:Notify({
        Title = "<b>Unix</b>",
        Description = "Script loaded successfully",
        Time = 3,
    })
end)

-- =====================================================
-- プレイヤー退出（キック）時の通知 (キックのみ判定)
-- =====================================================
local playerJoinTimes = {}

Players.PlayerAdded:Connect(function(player)
    playerJoinTimes[player] = tick()
end)

Players.PlayerRemoving:Connect(function(player)
    if player == LocalPlayer then return end
    
    local joinTime = playerJoinTimes[player]
    local timeInGame = joinTime and (tick() - joinTime) or 0
    
    task.delay(0.5, function()
        if not player.Parent and timeInGame > 5 then
            Library:Notify({
                Title = "<b>Player Kicked</b>",
                Description = player.DisplayName .. " (" .. player.Name .. ") was kicked.",
                Time = 4,
            })
        end
    end)
    
    playerJoinTimes[player] = nil
end)

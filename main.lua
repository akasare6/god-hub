-- ============================================
-- God Hub - premium
-- 作成者あかさ、マスカット
-- ============================================

-- ============================================
-- HWID認証システム
-- ============================================
local function getHWID()
    local success, result = pcall(function()
        return game:GetService("Players").LocalPlayer.UserId
            .. "-" .. tostring(game:GetService("Workspace").DistributedGameTime)
            .. "-" .. game:GetService("GameId")
    end)
    return success and tostring(result) or "unknown"
end

local HWID_WHITELIST = {
    -- ここに許可するHWIDを追加（有料ユーザー）
}

local function isWhitelisted()
    if #HWID_WHITELIST == 0 then return true end
    local hwid = getHWID()
    for _, allowed in ipairs(HWID_WHITELIST) do
        if hwid == allowed then return true end
    end
    return false
end

if not isWhitelisted() then
    game:GetService("Players").LocalPlayer:Kick("Invalid HWID - Access Denied")
    return
end

-- ============================================
-- ロガー完全削除 + ライブラリ読み込み
-- ============================================
local OrionLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/shlexware/Orion/main/source"))()

local function disableLoggers()
    print = function(...) end
    warn = function(...) end
end
disableLoggers()

local function Notify(title, message, duration)
    OrionLib:MakeNotification({
        Name = title,
        Content = message,
        Image = "rbxassetid://4483345998",
        Time = duration or 3
    })
end

-- ============================================
-- サービス取得
-- ============================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = Workspace.CurrentCamera

-- ============================================
-- リモートイベント参照
-- ============================================
local characterEventsFolder = ReplicatedStorage:WaitForChild("CharacterEvents")
local ragdollRemoteEvent = characterEventsFolder:WaitForChild("RagdollRemote")
local struggleEvent = characterEventsFolder:WaitForChild("Struggle")

local grabEventsFolder = ReplicatedStorage:WaitForChild("GrabEvents")
local setNetworkOwnerEvent = grabEventsFolder:WaitForChild("SetNetworkOwner")
local destroyGrabLineEvent = grabEventsFolder:WaitForChild("DestroyGrabLine")
local CreateGrabLine = grabEventsFolder:WaitForChild("CreateGrabLine")

local menuToysFolder = ReplicatedStorage:WaitForChild("MenuToys")
local SpawnToyRF = menuToysFolder:WaitForChild("SpawnToyRemoteFunction")
local DeleteToyRE = menuToysFolder:WaitForChild("DestroyToy")

local playerEventsFolder = ReplicatedStorage:WaitForChild("PlayerEvents")
local StickyPartEvent = playerEventsFolder:WaitForChild("StickyPartEvent")

local isHeldValue = LocalPlayer:WaitForChild("IsHeld")
local updateLineColorsEvent = ReplicatedStorage:WaitForChild("DataEvents"):WaitForChild("UpdateLineColorsEvent")

local playerScriptsFolder = LocalPlayer:WaitForChild("PlayerScripts")
local anticreatelinelocalscript = playerScriptsFolder:WaitForChild("CharacterAndBeamMove")
local spawnedInToysFolder = Workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys")

-- アンチバーン用
local apagarfogo = Workspace.Map.Hole.PoisonBigHole:WaitForChild("ExtinguishPart")
apagarfogo.Size = Vector3.new(0.5, 0.5, 0.5)
apagarfogo.Transparency = 1

-- トレインコントロール用
local PM = playerScriptsFolder:WaitForChild("PlayerModule")
local CM = require(PM:WaitForChild("ControlModule"))

-- ============================================
-- グローバル設定テーブル
-- ============================================
local Settings = {
    Grab = { strength = 5000, EnableThrowStrength = false, VoidGrab = false, DeathGrab = false, KickGrab = false, NoclipGrab = false },
    Anti = { AntiGrab = false, AntiBurn = false, AntiExplosion = false, AntiVoid = false, AntiLag = false, AntiKick = false, AntiKickKunai = false, AntiSticky = false, AntiPaint = false, AntiGucciBlobman = false, AntiGucciTrain = false, AntiRagdoll = false, AntiBanana = false },
    BlobmanBeta = { ignoreFriends = false, kickAuraActive = false, KickDelay = 0.18, FloatAmount = 16, ignoreHeights = {526.377685546875, 5.2832231521606445}, currentSide = "Left", isExecuting = false, auraKickedPlayers = {}, selectedTarget = nil },
    PvP = { SilentAimEnabled = false, AimStrength = 50, AutoGrabEnabled = false },
    Loop = { BringAll = false, KillAll = false, TP_Priority = 0, TeleportHeight = -3, TargetPlayers = {}, OriginalPosition = nil, LastTeleportTime = 0, TeleportCooldown = 0.3, ProcessedPlayers = {}, WhitelistFriends = false, LastTargetKillTime = 0, killAllLoop = nil, targetKillLoop = nil, killAllEnabled = false, targetKillEnabled = false, floatConnection = nil },
    Visuals = { ESPEnabled = false, ESPFillColor = Color3.fromRGB(255,0,0), ESPOutlineColor = Color3.fromRGB(255,255,255), ESPFillTransparency = 0.5, ESPOutlineTransparency = 0, ShowHitbox = false, HitboxColor = Color3.fromRGB(0,100,255), ShowPlayerInfo = false, CameraFOV = 70, SpectatePlayer = nil },
    Aura = { VoidAura = false, RagdollAura = false, DeathAura = false, FireAura = false, AuraRadius = 32, IgnoreFriendAura = false },
    Line = { ultragrabbb = false, LineColorChangeValue = Color3.fromRGB(255,0,0), CrazyLine = false, InvisibleLine = false, RainbowLine = false, FlashingLine = false, GradientLine = false, LineSpeed = 1, StrobeSpeed = 0.5, PulseEffect = false, IncreaseLineExtend = 3, Lag_Intensity = 150, LagServerActive = false },
    ToyMod = { UsePlotItems = false, XSpacing = 0.1, YOffset = 0, ZOffset = 0, AngleH = 90, AngleV = 0, FlapEnabled = false, FlapSpeed = 2, FlapRange = 30, FlapType = 1, SpeedLinkFlap = false },
    TrainControl = { Enabled = false, FlySpeed = 15, NoClip = false, ToyName = "FoodHamburger", Interval = 0.01, HeadOffset = Vector3.new(0,3,0), SpawnTimeout = 0.1, SPEED_MULT = 25, BV_P = 25000, BG_P = 6000, SeatGraceSeconds = 2.5, SitRetryInterval = 0.01, NetworkOwnershipInterval = 0.005, ParallelOwnershipThreads = 5, Running = false, TrainEnableAt = 0, LastSitAttempt = 0, HadSeatOnce = false, LoopThread = nil, VFlyEnabled = false, TargetPart = nil, BV = nil, BG = nil, LastNetworkOwnership = 0, OwnershipThreads = {}, NoClipVehicleModel = nil, NoClipCharModel = nil, NoClipVehicleState = {}, NoClipCharState = {}, prevOcclusionMode = nil },
    Misc = { ThirdPerson = false, FPSBooster = false }
}

-- ============================================
-- 内部状態管理
-- ============================================
local State = {
    IsCharacterInRagdoll = false, noclipRunning = false, noclipLoop = nil, isBarrierRunning = false,
    CameraClone = nil, CameraInitialized = false, HRPs = {}, Character = nil, Humanoid = nil, Root = nil, GrabbedPart = nil,
    LastGrabbedTarget = nil, LastGrabbedTime = 0, ReachDistance = 30, LastGrabTime = 0, GrabCooldown = 0.05,
    connections = { strength = nil, antiGrab = nil, antiExplosionChar = nil, walkspeed = nil, infiniteJump = nil, thirdPerson = nil, fpsBooster = nil },
    loops = { noclip = nil, kunaiCheck = nil, antiBanana = nil },
    struggleTasks = {}, GrabMaintainConnections = {},
    ESPObjects = {}, HitboxObjects = {}, NameLabels = {}, paintPartsBackup = {}, paintConnections = {}, originalSettings = nil, currentKunai = nil,
    timers = { AuraTimer = 0, espTimer = 0, AntiBananaTimer = 0, LastUpdate = 0, UPDATE_INTERVAL = 0.1 },
    originalJump = { UseJumpPower = nil, JumpPower = nil, JumpHeight = nil },
    antiGucci = { safePosition = nil, restoreFrames = 0, connection = nil, safePositionTrain = nil, restoreFramesTrain = 0, connectionTrain = nil },
    ToyModWings = { Parts = {}, BodyPositions = {}, AlignOrientations = {}, OriginalAnchored = {}, Connection = nil, FlapTime = 0, LastPos = nil, TargetCFrames = {} },
    cameraAnchor = nil, originalCameraSubject = nil, freezePart = nil,
}

-- ============================================
-- ユーティリティ
-- ============================================
local Utility = {}
function Utility.GetPlayerCharacter() local char = LocalPlayer.Character if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChildOfClass("Humanoid") then return char end end
function Utility.GetPlayerRootPart() local char = Utility.GetPlayerCharacter() return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso")) end
function Utility.GetPlayerCFrame() local root = Utility.GetPlayerRootPart() return root and root.CFrame end
function Utility.getHum(char) return char and char:FindFirstChildOfClass("Humanoid") end
function Utility.getRoot(char) return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso")) end

-- ============================================
-- FTAP補助関数
-- ============================================
local FTAP = {}
function FTAP.SetNetworkOwner(part, cf) if not part or not part.Parent then return end pcall(function() setNetworkOwnerEvent:FireServer(part, cf or Utility.GetPlayerCFrame()) end) end
function FTAP.Velocity(part, vel) if not part then return end local bv = Instance.new("BodyVelocity") bv.MaxForce = Vector3.new(1e9, 1e9, 1e9) bv.Velocity = vel bv.Parent = part Debris:AddItem(bv, 1.2) end
function FTAP.DestroyGrabLine(part) if not part then return end pcall(function() destroyGrabLineEvent:FireServer(part) end) end

-- ============================================
-- グラブ機能（完全版）
-- ============================================
local GrabFeature = {}

function GrabFeature.onGrabPartAdded_ThrowStrength(model)
    if model.Name ~= "GrabParts" then return end
    if not Settings.Grab.EnableThrowStrength then return end
    task.wait(0.1)
    local grabPart = model:FindFirstChild("GrabPart")
    if not grabPart then return end
    local weld = grabPart:FindFirstChildOfClass("WeldConstraint")
    if not weld or not weld.Part1 then return end
    local partToImpulse = weld.Part1
    if not partToImpulse:IsA("BasePart") then return end
    local velocityObj = Instance.new("BodyVelocity")
    velocityObj.MaxForce = Vector3.zero
    velocityObj.Velocity = Vector3.zero
    velocityObj.P = 2000
    velocityObj.Name = "ThrowForce"
    velocityObj.Parent = partToImpulse
    local conn
    conn = model:GetPropertyChangedSignal("Parent"):Connect(function()
        if not model.Parent then
            local lastInput = UserInputService:GetLastInputType()
            if lastInput == Enum.UserInputType.MouseButton2 or lastInput == Enum.UserInputType.Touch then
                if Settings.Grab.EnableThrowStrength then
                    velocityObj.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                    velocityObj.Velocity = Workspace.CurrentCamera.CFrame.LookVector * Settings.Grab.strength
                    Debris:AddItem(velocityObj, 1)
                else
                    velocityObj:Destroy()
                end
            else
                velocityObj:Destroy()
            end
            if conn then conn:Disconnect() end
        end
    end)
end

function GrabFeature.enableStrength() Settings.Grab.EnableThrowStrength = true if State.connections.strength then State.connections.strength:Disconnect() end State.connections.strength = Workspace.ChildAdded:Connect(GrabFeature.onGrabPartAdded_ThrowStrength) end
function GrabFeature.disableStrength() Settings.Grab.EnableThrowStrength = false if State.connections.strength then State.connections.strength:Disconnect() State.connections.strength = nil end end

function GrabFeature.maintainNetworkOwnership(grabModel, grabbedPart)
    if State.GrabMaintainConnections[grabModel] then State.GrabMaintainConnections[grabModel]:Disconnect() State.GrabMaintainConnections[grabModel] = nil end
    local conn = RunService.Heartbeat:Connect(function()
        if not grabModel.Parent or not grabbedPart.Parent then if State.GrabMaintainConnections[grabModel] then State.GrabMaintainConnections[grabModel]:Disconnect() State.GrabMaintainConnections[grabModel] = nil end return end
        FTAP.SetNetworkOwner(grabbedPart)
        FTAP.SetNetworkOwner(grabbedPart, Utility.GetPlayerCFrame())
        if Settings.Grab.VoidGrab then FTAP.Velocity(grabbedPart, Vector3.new(0, 12000, 0)) end
    end)
    State.GrabMaintainConnections[grabModel] = conn
end

function GrabFeature.onGrabPartsAdded_FTAP(model)
    if model.Name ~= "GrabParts" or not model:IsA("Model") then return end
    local grabPart = model:WaitForChild("GrabPart", 8)
    if not grabPart then return end
    local weld = grabPart:FindFirstChild("WeldConstraint")
    if not weld or not weld.Part1 then return end
    local grabbedPart = weld.Part1
    if grabbedPart.Anchored then return end
    local victimChar = grabbedPart.Parent
    if not victimChar then return end
    local victimPlayer = Players:GetPlayerFromCharacter(victimChar)
    if not victimPlayer then return end
    local anySpecialEnabled = Settings.Grab.VoidGrab or Settings.Grab.DeathGrab or Settings.Grab.KickGrab or Settings.Grab.NoclipGrab
    if not anySpecialEnabled then return end
    task.wait(0.07)
    for _ = 1, 6 do FTAP.SetNetworkOwner(grabbedPart) task.wait(0.04) end
    GrabFeature.maintainNetworkOwnership(model, grabbedPart)
    if Settings.Grab.VoidGrab then FTAP.Velocity(grabbedPart, Vector3.new(0, 14000, 0)) task.delay(2.0, function() if grabbedPart and grabbedPart.Parent then FTAP.DestroyGrabLine(grabbedPart) end end) end
    if Settings.Grab.DeathGrab then local hum = Utility.getHum(victimChar) if hum then hum.Health = 0 hum:ChangeState(Enum.HumanoidStateType.Dead) task.delay(0.3, function() if grabbedPart and grabbedPart.Parent then FTAP.DestroyGrabLine(grabbedPart) end end) end end
    if Settings.Grab.KickGrab then task.spawn(function() task.wait(0.55) if not grabbedPart or not grabbedPart.Parent then return end local victimRoot = Utility.getRoot(victimChar) if not victimRoot then return end local myRoot = Utility.GetPlayerRootPart() if not myRoot then return end local oldPos = myRoot.CFrame while victimRoot and victimRoot.Parent do local hum = Utility.getHum(victimChar) if hum and hum.FloorMaterial ~= Enum.Material.Air then myRoot.CFrame = victimRoot.CFrame * CFrame.new(0, 3, 0) task.wait(0.14) FTAP.SetNetworkOwner(victimRoot) task.wait(0.1) local extremePos = CFrame.new(2.5e25, 2.5e25, 2.5e25) local bp = Instance.new("BodyPosition") bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge) bp.Position = extremePos.Position bp.P = 25000 bp.D = 6000 bp.Parent = victimRoot FTAP.Velocity(victimRoot, Vector3.new(0, 1e6, 0) + victimRoot.AssemblyLinearVelocity * 1e6) task.wait(0.28) if victimRoot and victimRoot.Parent then FTAP.DestroyGrabLine(victimRoot) end myRoot.CFrame = oldPos bp:Destroy() break end task.wait(0.04) end end) end
end

function GrabFeature.noclipGrab()
    State.noclipRunning = true
    while State.noclipRunning do
        pcall(function()
            local grabModel = Workspace:FindFirstChild("GrabParts")
            if grabModel and grabModel.Name == "GrabParts" then
                local grabPart = grabModel:FindFirstChild("GrabPart")
                if not grabPart then return end
                local weld = grabPart:FindFirstChildOfClass("WeldConstraint")
                if not weld or not weld.Part1 then return end
                local grabbedPart = weld.Part1
                local character = grabbedPart.Parent
                if character and character:FindFirstChild("HumanoidRootPart") then
                    while Workspace:FindFirstChild("GrabParts") do
                        for _, part in pairs(character:GetChildren()) do if part:IsA("BasePart") then part.CanCollide = false end end
                        task.wait()
                    end
                    for _, part in pairs(character:GetChildren()) do if part:IsA("BasePart") then part.CanCollide = true end end
                end
            else task.wait() end
        end)
        task.wait()
    end
end

function GrabFeature.stopNoclip() State.noclipRunning = false if State.loops.noclip then task.cancel(State.loops.noclip) State.loops.noclip = nil end end
function GrabFeature.toggleNoclip(enabled) if enabled then if State.loops.noclip then task.cancel(State.loops.noclip) end State.loops.noclip = task.spawn(GrabFeature.noclipGrab) else GrabFeature.stopNoclip() end end

Workspace.ChildAdded:Connect(function(child) if child.Name == "GrabParts" then task.spawn(function() GrabFeature.onGrabPartAdded_ThrowStrength(child) GrabFeature.onGrabPartsAdded_FTAP(child) end) end end)

-- ============================================
-- アンチ機能（完全版）
-- ============================================
local AntiFeature = {}

function AntiFeature.setupAntiGrabV1()
    isHeldValue.Changed:Connect(function(isBeingHeld)
        if isBeingHeld and Settings.Anti.AntiGrab then
            local hrp = (LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()):WaitForChild("HumanoidRootPart")
            local conn
            conn = RunService.Heartbeat:Connect(function()
                if isHeldValue.Value then
                    hrp.Velocity = Vector3.new()
                    hrp.Anchored = true
                    struggleEvent:FireServer(LocalPlayer)
                    ragdollRemoteEvent:FireServer(hrp, 0)
                else
                    hrp.Velocity = Vector3.new()
                    hrp.Anchored = false
                    conn:Disconnect()
                end
            end)
        end
    end)
end

function AntiFeature.startStruggleLoop()
    local char = LocalPlayer.Character
    if not char or State.struggleTasks[char] then return end
    State.struggleTasks[char] = true
    task.spawn(function()
        while State.struggleTasks[char] do
            local head = char:FindFirstChild("Head")
            if head and head:FindFirstChild("PartOwner") and isHeldValue.Value then
                pcall(function() struggleEvent:FireServer() local gce = ReplicatedStorage:FindFirstChild("GameCorrectionEvents") if gce then local sav = gce:FindFirstChild("StopAllVelocity") if sav then sav:FireServer() end end end)
            else State.struggleTasks[char] = nil break end
            task.wait(0.1)
        end
    end)
end

function AntiFeature.enableAntiGrabSolaris() if State.connections.antiGrab then State.connections.antiGrab:Disconnect() end State.connections.antiGrab = RunService.Heartbeat:Connect(function() local char = LocalPlayer.Character if char and char:FindFirstChild("Head") then local head = char.Head if head:FindFirstChild("PartOwner") and isHeldValue.Value then AntiFeature.startStruggleLoop() end end end) end
function AntiFeature.disableAntiGrabSolaris() if State.connections.antiGrab then State.connections.antiGrab:Disconnect() State.connections.antiGrab = nil end for k in pairs(State.struggleTasks) do State.struggleTasks[k] = nil end end

local antiExplosionConnection = nil
function AntiFeature.setupAntiExplosion(character) local humanoid = character:WaitForChild("Humanoid", 5) if not humanoid then return end local ragdolled = humanoid:FindFirstChild("Ragdolled") if not ragdolled then return end if antiExplosionConnection then antiExplosionConnection:Disconnect() end antiExplosionConnection = ragdolled:GetPropertyChangedSignal("Value"):Connect(function() for _, part in ipairs(character:GetChildren()) do if part:IsA("BasePart") then part.Anchored = ragdolled.Value end end end) end

local kunaiMessageGui, kunaiTextLabel = nil, nil
function AntiFeature.createKunaiMessageGui() if kunaiMessageGui then return end kunaiMessageGui = Instance.new("ScreenGui") kunaiMessageGui.Name = "KunaiMessageGui" kunaiMessageGui.ResetOnSpawn = false kunaiMessageGui.Parent = PlayerGui kunaiTextLabel = Instance.new("TextLabel") kunaiTextLabel.Size = UDim2.new(0, 480, 0, 38) kunaiTextLabel.Position = UDim2.new(0, 16, 1, -60) kunaiTextLabel.AnchorPoint = Vector2.new(0, 1) kunaiTextLabel.BackgroundTransparency = 1 kunaiTextLabel.TextColor3 = Color3.fromRGB(255, 240, 120) kunaiTextLabel.Font = Enum.Font.Code kunaiTextLabel.TextSize = 18 kunaiTextLabel.TextXAlignment = Enum.TextXAlignment.Left kunaiTextLabel.TextTransparency = 1 kunaiTextLabel.RichText = true kunaiTextLabel.Parent = kunaiMessageGui end
function AntiFeature.getRightLeg(char) return char:FindFirstChild("Right Leg") or char:FindFirstChild("RightFoot") or char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("RightUpperLeg") end
function AntiFeature.cleanupMyKunaiToys() if not spawnedInToysFolder then return end for _, toy in ipairs(spawnedInToysFolder:GetChildren()) do if toy.Name == "NinjaKunai" then pcall(function() DeleteToyRE:FireServer(toy) end) end end end
function AntiFeature.attachKunai(isReattach) AntiFeature.cleanupMyKunaiToys() local char = Utility.GetPlayerCharacter() if not char then return end local hrp = char:FindFirstChild("HumanoidRootPart") if not hrp then return end local rightLeg = AntiFeature.getRightLeg(char) if not rightLeg then return end local spawnCFrame = hrp.CFrame * CFrame.new(0, 0, -3.5) task.spawn(function() pcall(function() SpawnToyRF:InvokeServer("NinjaKunai", spawnCFrame, Vector3.new(0, 0, 0)) end) end) task.wait(0.1) local kunai = nil for i = 1, 15 do kunai = spawnedInToysFolder:FindFirstChild("NinjaKunai") if kunai and kunai:FindFirstChild("StickyPart") then break end task.wait(0.05) end if not kunai or not kunai:FindFirstChild("StickyPart") then if not isReattach then task.delay(0.3, function() if Settings.Anti.AntiKickKunai then AntiFeature.attachKunai(true) end end) end return end local sticky = kunai.StickyPart for i = 1, 25 do task.spawn(function() pcall(function() local randOffset = CFrame.new(math.random(-10,10)/100, math.random(-10,10)/100, math.random(-8,8)/100) setNetworkOwnerEvent:FireServer(sticky, rightLeg.CFrame * randOffset) end) end) end local attachCFrame = CFrame.new(0.04, 0.48, 0.02) * CFrame.Angles(0, math.rad(1), math.rad(-90)) for i = 1, 20 do task.spawn(function() pcall(function() StickyPartEvent:FireServer(sticky, rightLeg, attachCFrame) end) end) end task.spawn(function() for _, v in kunai:GetDescendants() do if v:IsA("BasePart") then v.Transparency = 0.7 elseif v:IsA("Decal") or v:IsA("Texture") then v.Transparency = 0.7 end end end) State.currentKunai = kunai end
function AntiFeature.isKunaiAttached() if not Settings.Anti.AntiKickKunai then return false end if not spawnedInToysFolder then return false end local kunai = nil for _, obj in spawnedInToysFolder:GetChildren() do if obj.Name == "NinjaKunai" then kunai = obj break end end if not kunai or not kunai:FindFirstChild("StickyPart") then return false end local leg = AntiFeature.getRightLeg(Utility.GetPlayerCharacter()) if not leg then return false end local dist = (kunai.StickyPart.Position - leg.Position).Magnitude return dist < 7 end
function AntiFeature.setTouchQuery(state) local char = Workspace:FindFirstChild(LocalPlayer.Name) if not char then return end for _, v in ipairs(char:GetChildren()) do if v:IsA("Part") or v:IsA("BasePart") then v.CanTouch = state v.CanQuery = state end end end
function AntiFeature.deleteAllPaintParts() for _, obj in ipairs(Workspace:GetDescendants()) do if obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then local clone = obj:Clone() clone.Archivable = true State.paintPartsBackup[obj:GetDebugId()] = { clone = clone, parent = obj.Parent } obj:Destroy() end end end
function AntiFeature.restorePaintParts() for _, data in pairs(State.paintPartsBackup) do if data.clone and data.parent then data.clone.Parent = data.parent end end State.paintPartsBackup = {} end
function AntiFeature.watchNewPaintParts() table.insert(State.paintConnections, Workspace.DescendantAdded:Connect(function(obj) if obj:IsA("BasePart") and obj.Name == "PaintPlayerPart" then task.defer(function() if obj and obj.Parent then local clone = obj:Clone() clone.Archivable = true State.paintPartsBackup[obj:GetDebugId()] = { clone = clone, parent = obj.Parent } obj:Destroy() end end) end end)) end
function AntiFeature.disconnectWatchers() for _, conn in ipairs(State.paintConnections) do if conn.Connected then conn:Disconnect() end end State.paintConnections = {} end

function AntiFeature.spawnBlobman() local args = { [1] = "CreatureBlobman", [2] = CFrame.new(0, 5000000, 0), [3] = Vector3.new(0, 60, 0) } pcall(function() ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer(unpack(args)) end) local folder = Workspace:WaitForChild(LocalPlayer.Name .. "SpawnedInToys", 5) if folder and folder:FindFirstChild("CreatureBlobman") then local blob = folder.CreatureBlobman if blob:FindFirstChild("Head") then blob.Head.CFrame = CFrame.new(0, 50000, 0) blob.Head.Anchored = true end end end
function AntiFeature.startAntiGucci() local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait() local humanoid = character:WaitForChild("Humanoid") local rootPart = character:WaitForChild("HumanoidRootPart") State.antiGucci.safePosition = rootPart.Position local folder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") local blob = folder and folder:FindFirstChild("CreatureBlobman") local seat = blob and blob:FindFirstChild("VehicleSeat") if not blob then AntiFeature.spawnBlobman() task.wait(1) folder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") blob = folder and folder:FindFirstChild("CreatureBlobman") seat = blob and blob:FindFirstChild("VehicleSeat") end if seat and seat:IsA("VehicleSeat") then rootPart.CFrame = seat.CFrame + Vector3.new(0, 2, 0) seat:Sit(humanoid) end humanoid:GetPropertyChangedSignal("Jump"):Connect(function() if humanoid.Jump and humanoid.Sit then State.antiGucci.restoreFrames = 15 State.antiGucci.safePosition = rootPart.Position end end) if State.antiGucci.connection then State.antiGucci.connection:Disconnect() end State.antiGucci.connection = RunService.Heartbeat:Connect(function() if not rootPart or not humanoid then return end local beingHeld = LocalPlayer:FindFirstChild("IsHeld") if not beingHeld or not beingHeld.Value then ReplicatedStorage.CharacterEvents.RagdollRemote:FireServer(rootPart, 0) end local blobFolder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") local currentBlob = blobFolder and blobFolder:FindFirstChild("CreatureBlobman") if currentBlob and currentBlob:FindFirstChild("Head") then currentBlob.Head.CFrame = CFrame.new(0, 50000, 0) currentBlob.Head.Anchored = true end if State.antiGucci.restoreFrames > 0 then rootPart.CFrame = CFrame.new(State.antiGucci.safePosition) State.antiGucci.restoreFrames = State.antiGucci.restoreFrames - 1 end end) task.spawn(function() while humanoid.Sit do task.wait(1) end task.wait(0.5) rootPart.CFrame = CFrame.new(State.antiGucci.safePosition) end) end
function AntiFeature.stopAntiGucci() if State.antiGucci.connection then State.antiGucci.connection:Disconnect() State.antiGucci.connection = nil end local character = LocalPlayer.Character if character then local rootPart = character:FindFirstChild("HumanoidRootPart") local humanoid = character:FindFirstChild("Humanoid") if rootPart and State.antiGucci.safePosition then rootPart.CFrame = CFrame.new(State.antiGucci.safePosition) end if humanoid then humanoid.Sit = false end end task.wait(0.1) local blobFolder = Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys") if blobFolder and blobFolder:FindFirstChild("CreatureBlobman") then pcall(function() ReplicatedStorage.MenuToys.DestroyToy:FireServer(blobFolder.CreatureBlobman) end) end end
function AntiFeature.startAntiGucciTrain() local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait() local humanoid = character:WaitForChild("Humanoid") local rootPart = character:WaitForChild("HumanoidRootPart") State.antiGucci.safePositionTrain = rootPart.Position local folder = workspace.Map.AlwaysHereTweenedObjects local train = folder and folder:FindFirstChild("Train") local seat if train then for _, d in ipairs(train:GetDescendants()) do if d:IsA("Seat") then seat = d break end end end if seat then rootPart.CFrame = seat.CFrame + Vector3.new(0, 2, 0) seat:Sit(humanoid) end humanoid:GetPropertyChangedSignal("Jump"):Connect(function() if humanoid.Jump and humanoid.Sit then State.antiGucci.restoreFramesTrain = 15 State.antiGucci.safePositionTrain = rootPart.Position end end) if State.antiGucci.connectionTrain then State.antiGucci.connectionTrain:Disconnect() end State.antiGucci.connectionTrain = RunService.Heartbeat:Connect(function() if not rootPart or not humanoid then return end ReplicatedStorage.CharacterEvents.RagdollRemote:FireServer(rootPart, 0) if State.antiGucci.restoreFramesTrain > 0 then rootPart.CFrame = CFrame.new(State.antiGucci.safePositionTrain) State.antiGucci.restoreFramesTrain = State.antiGucci.restoreFramesTrain - 1 end end) task.spawn(function() while humanoid.Sit do task.wait(1) end task.wait(0.5) rootPart.CFrame = CFrame.new(State.antiGucci.safePositionTrain) end) end
function AntiFeature.stopAntiGucciTrain() if State. function AntiFeature.stopAntiGucciTrain() 
    if State.antiGucci.connectionTrain then
        State.antiGucci.connectionTrain:Disconnect()
        State.antiGucci.connectionTrain = nil
    end
end

function AntiFeature.ragdoll()
    local args = { [1] = LocalPlayer.Character:FindFirstChild("HumanoidRootPart"), [2] = 0 }
    if args[1] then
        ReplicatedStorage.CharacterEvents.RagdollRemote:FireServer(unpack(args))
    end
end

-- ============================================
-- ブロブマンベータ機能
-- ============================================
local BlobmanBetaFeature = {}

function BlobmanBetaFeature.getLocalChar() return LocalPlayer.Character end
function BlobmanBetaFeature.getLocalRoot()
    if not BlobmanBetaFeature.getLocalChar() then return end
    return BlobmanBetaFeature.getLocalChar():FindFirstChild("HumanoidRootPart") or BlobmanBetaFeature.getLocalChar():FindFirstChild("Torso")
end
function BlobmanBetaFeature.getLocalHum()
    if not BlobmanBetaFeature.getLocalChar() then return end
    return BlobmanBetaFeature.getLocalChar():FindFirstChildOfClass("Humanoid")
end
function BlobmanBetaFeature.getInv()
    return Workspace:FindFirstChild(LocalPlayer.Name .. "SpawnedInToys")
end

function BlobmanBetaFeature.SetNetworkOwner(part)
    ReplicatedStorage.GrabEvents.SetNetworkOwner:FireServer(part, BlobmanBetaFeature.getLocalRoot().CFrame)
end

function BlobmanBetaFeature.ungrab(part)
    ReplicatedStorage.GrabEvents.DestroyGrabLine:FireServer(part)
end

function BlobmanBetaFeature.getBlobman()
    local inv = BlobmanBetaFeature.getInv()
    if inv then
        local v = inv:FindFirstChild("CreatureBlobman")
        if v and v.ClassName == "Model" and v:FindFirstChild("VehicleSeat") then
            return v
        end
    end
    for _, p in Workspace.PlotItems:GetChildren() do
        local m = p:FindFirstChild("CreatureBlobman")
        if m and m:FindFirstChild("PlayerValue") and m.PlayerValue.Value == LocalPlayer.Name then
            return m
        end
    end
    return nil
end

function BlobmanBetaFeature.spawnBlobman()
    ReplicatedStorage.MenuToys.SpawnToyRemoteFunction:InvokeServer("CreatureBlobman", BlobmanBetaFeature.getLocalRoot().CFrame, Vector3.zero)
    task.wait(1.0)
    return BlobmanBetaFeature.getBlobman()
end

function BlobmanBetaFeature.destroyBlobman()
    local blob = BlobmanBetaFeature.getBlobman()
    if blob then
        ReplicatedStorage.MenuToys.DestroyToy:FireServer(blob)
    end
end

function BlobmanBetaFeature.resetBlobmanPhysics()
    local blob = BlobmanBetaFeature.getBlobman()
    if not blob then return end
    for _, part in blob:GetDescendants() do
        if part:IsA("BasePart") then
            part.AssemblyLinearVelocity = Vector3.zero
            part.AssemblyAngularVelocity = Vector3.zero
        end
    end
end

function BlobmanBetaFeature.stabilizeBlobman()
    local blob = BlobmanBetaFeature.getBlobman()
    if not blob or not blob:FindFirstChild("VehicleSeat") then return end
    local seat = blob.VehicleSeat
    if seat then
        seat.CFrame = seat.CFrame + (BlobmanBetaFeature.getLocalRoot().CFrame.Position - seat.Position) * 0.1
    end
end

function BlobmanBetaFeature.isSittingOnBlobman()
    local hum = BlobmanBetaFeature.getLocalHum()
    if not hum then return false end
    local blob = BlobmanBetaFeature.getBlobman()
    if not blob or not blob:FindFirstChild("VehicleSeat") then return false end
    local seat = blob.VehicleSeat
    return hum.Sit and hum.SeatPart == seat
end

function BlobmanBetaFeature.ensureSitBlobman()
    local blob = BlobmanBetaFeature.getBlobman()
    if not blob or not blob:FindFirstChild("VehicleSeat") then return false end
    local seat = blob.VehicleSeat
    local hum = BlobmanBetaFeature.getLocalHum()
    if hum and not hum.Sit then
        seat:Sit(hum)
        task.wait(0.6)
    end
    BlobmanBetaFeature.resetBlobmanPhysics()
    BlobmanBetaFeature.stabilizeBlobman()
    return BlobmanBetaFeature.isSittingOnBlobman()
end

function BlobmanBetaFeature.blobGrab(blob, target, side)
    if not blob then return end
    local detector = blob:FindFirstChild(side .. "Detector")
    if not detector then return end
    local weld = detector:FindFirstChild(side .. "Weld")
    if not weld then return end
    local script = blob:FindFirstChild("BlobmanSeatAndOwnerScript", true)
    if not script then return end
    local remote = script:FindFirstChild("CreatureGrab")
    if remote then
        pcall(function()
            remote:FireServer(detector, target, weld)
        end)
    end
end

function BlobmanBetaFeature.blobDrop(blob, target, side)
    if not blob then return end
    local detector = blob:FindFirstChild(side .. "Detector")
    if not detector then return end
    local script = blob:FindFirstChild("BlobmanSeatAndOwnerScript", true)
    if not script then return end
    local remote = script:FindFirstChild("CreatureDrop")
    if remote then
        pcall(function()
            remote:FireServer(detector, target)
        end)
    end
end

function BlobmanBetaFeature.blobKick(blob, target, side)
    BlobmanBetaFeature.blobGrab(blob, BlobmanBetaFeature.getLocalRoot(), side)
    task.wait(0.08)
    BlobmanBetaFeature.SetNetworkOwner(target)
    task.wait(0.08)
    target.CFrame = target.CFrame + Vector3.new(0, Settings.BlobmanBeta.FloatAmount, 0)
    task.wait(0.08)
    BlobmanBetaFeature.ungrab(target)
    task.wait(0.08)
    BlobmanBetaFeature.blobGrab(blob, target, side)
    task.wait(0.08)
    BlobmanBetaFeature.blobDrop(blob, target, side)
    task.wait(0.08)
    BlobmanBetaFeature.ungrab(target)
end

function BlobmanBetaFeature.ensureBlob()
    local blob = BlobmanBetaFeature.getBlobman()
    if not blob then blob = BlobmanBetaFeature.spawnBlobman() end
    local hum = BlobmanBetaFeature.getLocalHum()
    if hum and not hum.Sit then
        blob.VehicleSeat:Sit(hum)
        task.wait(0.22)
    end
    return BlobmanBetaFeature.getBlobman()
end

function BlobmanBetaFeature.GetPlayerList()
    local list = {}
    for _, plr in pairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then table.insert(list, plr.Name) end
    end
    return list
end

function BlobmanBetaFeature.checkTarget()
    if not Settings.BlobmanBeta.selectedTarget then
        Notify("Error", "Select target", 3)
        return false
    end
    local target = Players:FindFirstChild(Settings.BlobmanBeta.selectedTarget)
    if not target then
        Notify("Error", "Target not found", 3)
        return false
    end
    return target
end

-- ============================================
-- PvP機能
-- ============================================
local PvPFeature = {}

function PvPFeature.UpdateCharacter(NewCharacter)
    if not (NewCharacter and NewCharacter:IsDescendantOf(workspace)) then return end
    State.Character = NewCharacter
    State.Humanoid = State.Character:WaitForChild("Humanoid", 3)
    State.Root = State.Character:WaitForChild("HumanoidRootPart", 3)
    local CurrentReach = LocalPlayer:FindFirstChild("CurrentReach")
    if CurrentReach then
        State.ReachDistance = CurrentReach.Value
    end
    State.HRPs[State.Root] = nil
end

function PvPFeature.IsPlayerTarget(HRP)
    if not HRP or not HRP.Parent then return false end
    local Model = HRP.Parent
    for _, player in pairs(Players:GetPlayers()) do
        if player.Character == Model and player ~= LocalPlayer then
            return true
        end
    end
    return false
end

function PvPFeature.GetTarget()
    if not Settings.PvP.SilentAimEnabled then return nil end
    if not State.CameraClone or not State.Root then return nil end
    local Center = Camera.ViewportSize / 2
    local Distance = math.huge
    local Target = nil
    local MaxScreenDistance = (Camera.ViewportSize.X + Camera.ViewportSize.Y) / 2
    local AdjustedStrength = (Settings.PvP.AimStrength / 100) * MaxScreenDistance
    for HRP in pairs(State.HRPs) do
        if HRP and HRP.Parent and HRP ~= State.Root and HRP:IsDescendantOf(workspace) then
            local Model = HRP.Parent
            local TargetHumanoid = Model:FindFirstChildWhichIsA("Humanoid")
            if TargetHumanoid and TargetHumanoid.Health > 0 then
                local Screen3D, OnScreen = Camera:WorldToScreenPoint(HRP.Position)
                if OnScreen then
                    local Magnitude = (HRP.Position - State.CameraClone.CFrame.Position).Magnitude
                    if Magnitude <= State.ReachDistance then
                        local Screen2D = Vector2.new(Screen3D.X, Screen3D.Y)
                        local ScreenDistance = (Screen2D - Center).Magnitude
                        if ScreenDistance <= AdjustedStrength then
                            if ScreenDistance < Distance then
                                Distance = ScreenDistance
                                Target = HRP
                            end
                        end
                    end
                end
            end
        end
    end
    return Target
end

function PvPFeature.GetAutoGrabTarget()
    if not Settings.PvP.AutoGrabEnabled then return nil end
    if not Camera or not State.Root then return nil end
    local Center = Camera.ViewportSize / 2
    local Distance = math.huge
    local Target = nil
    local MaxScreenDistance = (Camera.ViewportSize.X + Camera.ViewportSize.Y) / 2
    local AdjustedStrength = (Settings.PvP.AimStrength / 100) * MaxScreenDistance
    for HRP in pairs(State.HRPs) do
        if HRP and HRP.Parent and HRP ~= State.Root and HRP:IsDescendantOf(workspace) then
            if PvPFeature.IsPlayerTarget(HRP) then
                local Model = HRP.Parent
                local TargetHumanoid = Model:FindFirstChildWhichIsA("Humanoid")
                if TargetHumanoid and TargetHumanoid.Health > 0 then
                    if HRP == State.LastGrabbedTarget and tick() - State.LastGrabbedTime < 0.5 then
                        goto continue
                    end
                    local Screen3D, OnScreen = Camera:WorldToScreenPoint(HRP.Position)
                    if OnScreen then
                        local Magnitude = (HRP.Position - Camera.CFrame.Position).Magnitude
                        if Magnitude <= State.ReachDistance then
                            local Screen2D = Vector2.new(Screen3D.X, Screen3D.Y)
                            local ScreenDistance = (Screen2D - Center).Magnitude
                            if ScreenDistance <= AdjustedStrength * 0.9 then
                                if ScreenDistance < Distance then
                                    Distance = ScreenDistance
                                    Target = HRP
                                end
                            end
                        end
                    end
                end
            end
        end
        ::continue::
    end
    return Target
end

-- ============================================
-- Loop機能（KillAll/BringAll/TargetKill）
-- ============================================
local LoopFeature = {}

function LoopFeature.isPlayerInPlot(player)
    local char = player.Character
    if not char then return false end
    return char.Parent ~= Workspace
end

function LoopFeature.IsPlayerInsideSafeZone(player)
    return player:FindFirstChild("InPlot") and player.InPlot.Value
end

function LoopFeature.CheckPlayer(player)
    if player == LocalPlayer then return false end
    if not player.Character then return false end
    local hum = player.Character:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    return true
end

function LoopFeature.CheckPlayerVelocity(player)
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    return root and root.Velocity.Magnitude or 0
end

function LoopFeature.CheckPlayerBring(player)
    return LoopFeature.CheckPlayer(player)
        and not LoopFeature.IsPlayerInsideSafeZone(player)
        and LoopFeature.CheckPlayerVelocity(player) < 20
end

function LoopFeature.isWhitelisted(player)
    if not Settings.Loop.WhitelistFriends then return false end
    return LocalPlayer:IsFriendsWith(player.UserId)
end

function LoopFeature.setupFreezePart()
    if not State.freezePart then
        State.freezePart = Instance.new("Part")
        State.freezePart.Anchored = true
        State.freezePart.CanCollide = false
        State.freezePart.Transparency = 1
        State.freezePart.Size = Vector3.new(1, 1, 1)
        State.freezePart.Parent = Workspace
    end
end

function LoopFeature.FreezeCam(cframe)
    LoopFeature.setupFreezePart()
    State.freezePart.CFrame = cframe
    Workspace.CurrentCamera.CameraType = Enum.CameraType.Follow
    Workspace.CurrentCamera.CameraSubject = State.freezePart
end

function LoopFeature.unFreezeCam()
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum then Workspace.CurrentCamera.CameraSubject = hum end
    Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

function LoopFeature.fixCameraAtCurrentPosition()
    if State.cameraAnchor then return end
    local root = Utility.GetPlayerRootPart()
    if not root then return end
    local camera = Workspace.CurrentCamera
    State.cameraAnchor = Instance.new("Part")
    State.cameraAnchor.Name = "CameraAnchor_KillAll"
    State.cameraAnchor.Anchored = true
    State.cameraAnchor.CanCollide = false
    State.cameraAnchor.Transparency = 1
    State.cameraAnchor.Size = Vector3.new(1, 1, 1)
    State.cameraAnchor.CFrame = CFrame.new(root.Position + Vector3.new(0, 20, 0))
    State.cameraAnchor.Parent = Workspace
    State.originalCameraSubject = camera.CameraSubject
    camera.CameraSubject = State.cameraAnchor
end

function LoopFeature.restoreCamera()
    if State.cameraAnchor then
        local camera = Workspace.CurrentCamera
        if camera and State.originalCameraSubject then
            camera.CameraSubject = State.originalCameraSubject
        end
        State.cameraAnchor:Destroy()
        State.cameraAnchor = nil
        State.originalCameraSubject = nil
    end
end

function LoopFeature.startFloating()
    if Settings.Loop.floatConnection then return end
    Settings.Loop.floatConnection = RunService.Stepped:Connect(function()
        if (getgenv().BringAll or getgenv().KillAll) and LocalPlayer.Character then
            for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end
    end)
end

function LoopFeature.stopFloating()
    if Settings.Loop.floatConnection then
        Settings.Loop.floatConnection:Disconnect()
        Settings.Loop.floatConnection = nil
    end
end

function LoopFeature.SNOWshipOnce(part)
    if not part then return false end
    if part:FindFirstChild("PartOwner") and part.PartOwner.Value == LocalPlayer.Name then
        return true
    end
    local setOwner = grabEventsFolder:FindFirstChild("SetNetworkOwner")
    local root = Utility.GetPlayerRootPart()
    if setOwner and root then
        setOwner:FireServer(part, CFrame.lookAt(root.Position, part.Position))
    end
    for _ = 1, 5 do
        task.wait()
        if part:FindFirstChild("PartOwner") and part.PartOwner.Value == LocalPlayer.Name then
            return true
        end
    end
    return false
end

function LoopFeature.CheckNetworkOwnerShipOnPlayer(player)
    local head = player.Character and player.Character:FindFirstChild("Head")
    return head and head:FindFirstChild("PartOwner") and head.PartOwner.Value == LocalPlayer.Name
end

function LoopFeature.CreateBringBody(targetPart, dest)
    local bp = targetPart:FindFirstChild("BringBody")
    if not bp then
        bp = Instance.new("BodyPosition")
        bp.Name = "BringBody"
        bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bp.D = 5000
        bp.P = 1500000
        bp.Parent = targetPart
    end
    bp.Position = typeof(dest) == "CFrame" and dest.Position or dest
end

function LoopFeature.killPlayer(player)
    local success, err = pcall(function()
        local char = player.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return end
        grabEventsFolder.SetNetworkOwner:FireServer(root, root.CFrame)
        task.wait(0.1)
        grabEventsFolder.DestroyGrabLine:FireServer(root)
        task.wait(0.1)
        char:BreakJoints()
    end)
    if not success then return false end
    return true
end

function LoopFeature.teleportToPlayer(targetPlayer)
    local now = tick()
    if now - Settings.Loop.LastTeleportTime < Settings.Loop.TeleportCooldown then return false end
    local localChar = LocalPlayer.Character
    if not localChar then return false end
    local localRoot = localChar:FindFirstChild("HumanoidRootPart")
    local targetChar = targetPlayer.Character
    if not localRoot or not targetChar then return false end
    local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
    if not targetRoot then return false end
    if not Settings.Loop.OriginalPosition then
        Settings.Loop.OriginalPosition = localRoot.Position
    end
    localRoot.CFrame = CFrame.new(targetRoot.Position + Vector3.new(0, Settings.Loop.TeleportHeight, 0))
    Settings.Loop.LastTeleportTime = now
    return true
end

function LoopFeature.returnToOriginalPosition()
    if not Settings.Loop.OriginalPosition then return end
    local localChar = LocalPlayer.Character
    if not localChar then return end
    local root = localChar:FindFirstChild("HumanoidRootPart")
    if root then root.CFrame = CFrame.new(Settings.Loop.OriginalPosition) end
end

function LoopFeature.startBringAll()
    local playerCFrame = Utility.GetPlayerCFrame()
    if not playerCFrame then return end
    local camCFrame = CFrame.lookAt(
        Workspace.CurrentCamera.CFrame.Position + Vector3.new(-15, 15, 0),
        playerCFrame.Position
    )
    Workspace.CurrentCamera.CFrame = camCFrame
    while getgenv().BringAll do
        LoopFeature.FreezeCam(camCFrame)
        for _, player in ipairs(Players:GetPlayers()) do
            if LoopFeature.CheckPlayerBring(player) then
                local root = player.Character:FindFirstChild("HumanoidRootPart")
                local hum = player.Character:FindFirstChildOfClass("Humanoid")
                local ragdolled = hum and hum:FindFirstChild("Ragdolled")
                if root and hum and ragdolled then
                    for _ = 1, 50 do
                        if not getgenv().BringAll then break end
                        LoopFeature.startFloating()
                        LoopFeature.SNOWshipOnce(root)
                        if LoopFeature.CheckNetworkOwnerShipOnPlayer(player) then
                            if not ragdolled.Value and player:DistanceFromCharacter(playerCFrame.Position) > 10 then
                                root.CFrame = playerCFrame
                            end
                            LoopFeature.CreateBringBody(root, playerCFrame)
                            break
                        end
                        task.wait()
                        if root.Position.Y <= -12 then
                            Utility.GetPlayerRootPart().CFrame = CFrame.new(root.Position + Vector3.new(0, 5, -15))
                        else
                            Utility.GetPlayerRootPart().CFrame = CFrame.new(root.Position + Vector3.new(0, -10, -10))
                        end
                    end
                end
            end
        end
        Utility.GetPlayerRootPart().CFrame = CFrame.new(527, 123, -376)
        task.wait()
    end
    LoopFeature.unFreezeCam()
    LoopFeature.stopFloating()
    Utility.GetPlayerRootPart().CFrame = playerCFrame
end

function LoopFeature.startKillAll()
    if Settings.Loop.killAllLoop then task.cancel(Settings.Loop.killAllLoop) Settings.Loop.killAllLoop = nil end
    Settings.Loop.killAllLoop = task.spawn(function()
        local root = Utility.GetPlayerRootPart()
        if root then
            Settings.Loop.OriginalPosition = root.Position
            LoopFeature.fixCameraAtCurrentPosition()
        end
        local charAddedConn
        charAddedConn = LocalPlayer.CharacterAdded:Connect(function()
            if Settings.Loop.killAllEnabled then
                task.wait(0.5)
                if Settings.Loop.killAllEnabled then LoopFeature.fixCameraAtCurrentPosition() end
            end
        end)
        while Settings.Loop.killAllEnabled do
            local lp = LocalPlayer
            local targetPlayers = {}
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= lp
                    and not Settings.Loop.ProcessedPlayers[player.UserId]
                    and not LoopFeature.isWhitelisted(player)
                    and not LoopFeature.isPlayerInPlot(player) then
                    table.insert(targetPlayers, player)
                end
            end
            if #targetPlayers == 0 then
                Settings.Loop.ProcessedPlayers = {}
                Settings.Loop.LastTeleportTime = 0
                LoopFeature.returnToOriginalPosition()
                task.wait(0.5)
                continue
            end
            local localChar = lp.Character
            if not localChar then task.wait(0.5) continue end
            local localRoot = localChar:FindFirstChild("HumanoidRootPart")
            if not localRoot then task.wait(0.5) continue end
            local withDist = {}
            for _, player in ipairs(targetPlayers) do
                local char = player.Character
                if char then
                    local r = char:FindFirstChild("HumanoidRootPart")
                    if r then
                        table.insert(withDist, {
                            player = player,
                            distance = (r.Position - localRoot.Position).Magnitude
                        })
                    end
                end
            end
            table.sort(withDist, function(a, b) return a.distance < b.distance end)
            for _, data in ipairs(withDist) do
                if not Settings.Loop.killAllEnabled then break end
                if LoopFeature.teleportToPlayer(data.player) then
                    task.wait(0.3)
                    local ok = LoopFeature.killPlayer(data.player)
                    if ok then
                        Settings.Loop.ProcessedPlayers[data.player.UserId] = true
                    end
                    task.wait(0.3)
                else
                    task.wait(0.15)
                end
            end
        end
        if charAddedConn then charAddedConn:Disconnect() end
        LoopFeature.returnToOriginalPosition()
        Settings.Loop.OriginalPosition = nil
        Settings.Loop.ProcessedPlayers = {}
        LoopFeature.restoreCamera()
    end)
end

function LoopFeature.startTargetKill()
    if Settings.Loop.targetKillLoop then task.cancel(Settings.Loop.targetKillLoop) Settings.Loop.targetKillLoop = nil end
    Settings.Loop.targetKillLoop = task.spawn(function()
        while Settings.Loop.targetKillEnabled do
            local now = tick()
            local validTargets = {}
            for userId, _ in pairs(Settings.Loop.TargetPlayers) do
                local player = Players:GetPlayerByUserId(userId)
                if player and player.Parent then
                    if LoopFeature.isPlayerInPlot(player) then
                        Settings.Loop.TargetPlayers[userId] = nil
                        continue
                    end
                    local char = player.Character
                    if char then
                        local hum = char:FindFirstChildOfClass("Humanoid")
                        if hum and hum.Health > 0 then
                            table.insert(validTargets, player)
                        end
                    end
                else
                    Settings.Loop.TargetPlayers[userId] = nil
                end
            end
            if #validTargets == 0 then task.wait(1) continue end
            local target = validTargets[1]
            if now - Settings.Loop.LastTargetKillTime < 1.5 then
                task.wait(0.1)
                continue
            end
            if not Settings.Loop.OriginalPosition then
                local char = LocalPlayer.Character
                if char then
                    local r = char:FindFirstChild("HumanoidRootPart")
                    if r then Settings.Loop.OriginalPosition = r.Position end
                end
            end
            if LoopFeature.teleportToPlayer(target) then
                task.wait(0.3)
                local ok = LoopFeature.killPlayer(target)
                if ok then
                    task.wait(0.3)
                    LoopFeature.returnToOriginalPosition()
                    Settings.Loop.OriginalPosition = nil
                    Settings.Loop.LastTeleportTime = 0
                end
            end
            Settings.Loop.LastTargetKillTime = tick()
            task.wait(0.1)
        end
        LoopFeature.returnToOriginalPosition()
        Settings.Loop.OriginalPosition = nil
    end)
end

function LoopFeature.updatePlayerDropdown()
    local list = {}
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(list, player.Name)
        end
    end
    return list
end

function LoopFeature.getSelectedTargetsDisplay()
    local names = {}
    for userId, _ in pairs(Settings.Loop.TargetPlayers) do
        local p = Players:GetPlayerByUserId(userId)
        if p then table.insert(names, p.Name) end
    end
    return #names > 0 and table.concat(names, ", ") or "None"
end

-- ============================================
-- Visuals機能
-- ============================================
local VisualsFeature = {}

function VisualsFeature.updateESP()
    for i = #State.ESPObjects, 1, -1 do
        local highlight = State.ESPObjects[i]
        if not Settings.Visuals.ESPEnabled or not highlight or not highlight.Parent then
            pcall(function() highlight:Destroy() end)
            table.remove(State.ESPObjects, i)
        else
            highlight.FillColor = Settings.Visuals.ESPFillColor
            highlight.OutlineColor = Settings.Visuals.ESPOutlineColor
            highlight.FillTransparency = Settings.Visuals.ESPFillTransparency
            highlight.OutlineTransparency = Settings.Visuals.ESPOutlineTransparency
        end
    end
    for i = #State.HitboxObjects, 1, -1 do
        local hitbox = State.HitboxObjects[i]
        if not Settings.Visuals.ShowHitbox or not hitbox or not hitbox.Parent then
            pcall(function() hitbox:Destroy() end)
            table.remove(State.HitboxObjects, i)
        else
            hitbox.Color3 = Settings.Visuals.HitboxColor
        end
    end
    for i = #State.NameLabels, 1, -1 do
        local label = State.NameLabels[i]
        if not Settings.Visuals.ShowPlayerInfo or not label or not label.Parent then
            pcall(function() label:Destroy() end)
            table.remove(State.NameLabels, i)
        end
    end
end

function VisualsFeature.createHitbox(character)
    if character:FindFirstChild("__esp_hitbox") then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    local head = character:FindFirstChild("Head")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    local leftLeg = character:FindFirstChild("Left Leg") or character:FindFirstChild("LeftFoot")
    local rightLeg = character:FindFirstChild("Right Leg") or character:FindFirstChild("RightFoot")
    if not hrp or not head then return end
    local topY = head.Position.Y + (head.Size.Y / 2)
    local bottomY = hrp.Position.Y - (hrp.Size.Y / 2)
    if leftLeg then
        local legBottom = leftLeg.Position.Y - (leftLeg.Size.Y / 2)
        bottomY = math.min(bottomY, legBottom)
    end
    if rightLeg then
        local legBottom = rightLeg.Position.Y - (rightLeg.Size.Y / 2)
        bottomY = math.min(bottomY, legBottom)
    end
    if humanoid and humanoid.HipHeight then
        bottomY = bottomY - humanoid.HipHeight
    end
    local totalHeight = topY - bottomY
    local centerY = (topY + bottomY) / 2
    local offset = Vector3.new(0, centerY - hrp.Position.Y, 0)
    local box = Instance.new("BoxHandleAdornment")
    box.Name = "__esp_hitbox"
    box.Size = Vector3.new(hrp.Size.X * 1.5, totalHeight, hrp.Size.Z * 1.5)
    box.CFrame = CFrame.new(offset)
    box.Color3 = Settings.Visuals.HitboxColor
    box.Transparency = 0.7
    box.AlwaysOnTop = true
    box.ZIndex = 1
    box.Adornee = hrp
    box.Parent = character
    table.insert(State.HitboxObjects, box)
end

function VisualsFeature.createNameLabel(character, player)
    if character:FindFirstChild("__esp_namelabel") then return end
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local billboardGui = Instance.new("BillboardGui")
    billboardGui.Name = "__esp_namelabel"
    billboardGui.Adornee = hrp
    billboardGui.Size = UDim2.new(0, 200, 0, 50)
    billboardGui.StudsOffset = Vector3.new(0, 3, 0)
    billboardGui.AlwaysOnTop = true
    billboardGui.Parent = character
    local iconFrame = Instance.new("Frame")
    iconFrame.Size = UDim2.new(0, 40, 0, 40)
    iconFrame.Position = UDim2.new(0.5, -70, 0, 0)
    iconFrame.BackgroundTransparency = 1
    iconFrame.Parent = billboardGui
    local iconImage = Instance.new("ImageLabel")
    iconImage.Size = UDim2.new(1, 0, 1, 0)
    iconImage.BackgroundTransparency = 1
    iconImage.Image = Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
    iconImage.Parent = iconFrame
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = iconImage
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(0, 150, 0, 40)
    nameLabel.Position = UDim2.new(0.5, -30, 0, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.DisplayName .. " (@" .. player.Name .. ")"
    nameLabel.TextColor3 = Color3.new(1, 1, 1)
    nameLabel.TextStrokeTransparency = 0
    nameLabel.TextScaled = true
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = billboardGui
    table.insert(State.NameLabels, billboardGui)
end

function VisualsFeature.addESP(character)
    if character:FindFirstChild("__esp_highlight") then return end
    local highlight = Instance.new("Highlight")
    highlight.Name = "__esp_highlight"
    highlight.FillColor = Settings.Visuals.ESPFillColor
    highlight.OutlineColor = Settings.Visuals.ESPOutlineColor
    highlight.FillTransparency = Settings.Visuals.ESPFillTransparency
    highlight.OutlineTransparency = Settings.Visuals.ESPOutlineTransparency
    highlight.Parent = character
    table.insert(State.ESPObjects, highlight)
end

function VisualsFeature.enableESP()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            VisualsFeature.addESP(player.Character)
            if Settings.Visuals.ShowHitbox then
                VisualsFeature.createHitbox(player.Character)
            end
            if Settings.Visuals.ShowPlayerInfo then
                VisualsFeature.createNameLabel(player.Character, player)
            end
        end
    end
end

function VisualsFeature.disableESP()
    for _, highlight in ipairs(State.ESPObjects) do
        pcall(function() highlight:Destroy() end)
    end
    State.ESPObjects = {}
    for _, hitbox in ipairs(State.HitboxObjects) do
        pcall(function() hitbox:Destroy() end)
    end
    State.HitboxObjects = {}
    for _, label in ipairs(State.NameLabels) do
        pcall(function() label:Destroy() end)
    end
    State.NameLabels = {}
end

function VisualsFeature.enableHitbox()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            VisualsFeature.createHitbox(player.Character)
        end
    end
end

function VisualsFeature.disableHitbox()
    for _, hitbox in ipairs(State.HitboxObjects) do
        pcall(function() hitbox:Destroy() end)
    end
    State.HitboxObjects = {}
end

function VisualsFeature.enableNameLabels()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            VisualsFeature.createNameLabel(player.Character, player)
        end
    end
end

function VisualsFeature.disableNameLabels()
    for _, label in ipairs(State.NameLabels) do
        pcall(function() label:Destroy() end)
    end function VisualsFeature.disableNameLabels()
    for _, label in ipairs(State.NameLabels) do
        pcall(function() label:Destroy() end)
    end
    State.NameLabels = {}
end

function VisualsFeature.getLocalHum()
    if not LocalPlayer.Character then return end
    return LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
end

function VisualsFeature.spectatePlayer(playerName)
    if playerName == "" or playerName == LocalPlayer.Name then
        Workspace.CurrentCamera.CameraSubject = VisualsFeature.getLocalHum()
        Settings.Visuals.SpectatePlayer = nil
        return
    end
    local targetPlayer = nil
    local lowerName = playerName:lower()
    for _, player in ipairs(Players:GetPlayers()) do
        if player.DisplayName:lower():sub(1, #lowerName) == lowerName or 
           player.Name:lower():sub(1, #lowerName) == lowerName then
            targetPlayer = player
            break
        end
    end
    if targetPlayer and targetPlayer.Character then
        local humanoid = targetPlayer.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            Workspace.CurrentCamera.CameraSubject = humanoid
            Settings.Visuals.SpectatePlayer = targetPlayer
        end
    end
end

function VisualsFeature.getPlayerNames()
    local names = {}
    for _, player in ipairs(Players:GetPlayers()) do
        table.insert(names, player.Name)
    end
    return names
end

-- ============================================
-- Aura機能
-- ============================================
local AuraFeature = {}

function AuraFeature.UpdateAuras(dt)
    State.timers.AuraTimer = State.timers.AuraTimer + dt
    if State.timers.AuraTimer >= 0.5 then
        local root = Utility.GetPlayerRootPart()
        if not root then 
            State.timers.AuraTimer = 0
            return 
        end
        local function isFriend(p)
            if not p or not p.UserId then return false end
            return LocalPlayer:IsFriendsWith(p.UserId)
        end
        for _, v in ipairs(Workspace:GetPartBoundsInRadius(root.Position, Settings.Aura.AuraRadius)) do
            if not v.Anchored and not v:IsDescendantOf(Utility.GetPlayerCharacter()) and (v.Name == "HumanoidRootPart" or v.Name == "Torso" or v.Name == "Head") then
                local p = Players:GetPlayerFromCharacter(v.Parent)
                if isFriend(p) and Settings.Aura.IgnoreFriendAura then 
                    continue 
                end
                if Settings.Aura.VoidAura then
                    task.spawn(function()
                        FTAP.SetNetworkOwner(v)
                        v.CanCollide = false
                        local bv = Instance.new("BodyVelocity")
                        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
                        bv.Velocity = Vector3.new(0, 1e4, 0)
                        bv.Parent = v
                        Debris:AddItem(bv, 1)
                    end)
                end
                if Settings.Aura.RagdollAura then
                    task.spawn(function()
                        local pos = v.CFrame
                        FTAP.SetNetworkOwner(v)
                        local bv = Instance.new("BodyVelocity")
                        bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
                        bv.Velocity = Vector3.new(0, -256, 0)
                        bv.Parent = v
                        Debris:AddItem(bv, 1)
                        task.wait(0.1)
                        local bp = Instance.new("BodyPosition")
                        bp.MaxForce = Vector3.new(1e9, 1e9, 1e9)
                        bp.Position = pos.Position
                        bp.P = 2e4
                        bp.D = 5e3
                        bp.Parent = v
                        task.wait(0.5)
                        bp:Destroy()
                    end)
                end
                if Settings.Aura.DeathAura then
                    task.spawn(function()
                        FTAP.SetNetworkOwner(v)
                        task.wait(0.1)
                        local humanoid = v.Parent:FindFirstChildOfClass("Humanoid")
                        if humanoid then
                            humanoid.Health = 0
                            humanoid:ChangeState(Enum.HumanoidStateType.Dead)
                        end
                        task.wait(0.5)
                        FTAP.DestroyGrabLine(v)
                    end)
                end
                if Settings.Aura.FireAura then
                    task.spawn(function()
                        local success, campfire = pcall(function()
                            return SpawnToyRF:InvokeServer("Campfire", root.CFrame, Vector3.zero)
                        end)
                        if success and campfire then
                            local soundPart = campfire:FindFirstChild("SoundPart")
                            if soundPart then
                                FTAP.SetNetworkOwner(soundPart)
                                task.wait(0.1)
                                soundPart.CFrame = v.CFrame
                                task.delay(0.5, function()
                                    pcall(function() DeleteToyRE:FireServer(campfire) end)
                                end)
                            end
                        end
                    end)
                end
            end
        end
        State.timers.AuraTimer = 0
    end
end

-- ============================================
-- メインループ開始
-- ============================================
RunService.Heartbeat:Connect(function(dt)
    AuraFeature.UpdateAuras(dt)
    
    if Workspace.CurrentCamera then
        Workspace.CurrentCamera.FieldOfView = Settings.Visuals.CameraFOV
    end
end)

-- HRP追跡
workspace.DescendantAdded:Connect(function(Descendant)
    if Descendant:IsA("BasePart") and Descendant.Name == "HumanoidRootPart" then
        if Descendant ~= State.Root then
            State.HRPs[Descendant] = true
        end
    end
end)

workspace.DescendantRemoving:Connect(function(Descendant)
    if State.HRPs[Descendant] then
        State.HRPs[Descendant] = nil
    end
end)

-- 初期HRP収集
for _, Descendant in workspace:GetDescendants() do
    if Descendant:IsA("BasePart") and Descendant.Name == "HumanoidRootPart" then
        if Descendant ~= State.Root then
            State.HRPs[Descendant] = true
        end
    end
end

-- サイレントエイム
RunService.RenderStepped:Connect(function()
    if not State.CameraInitialized then return end
    local TargetCFrame = State.CameraClone.CFrame
    if Settings.PvP.SilentAimEnabled and not workspace:FindFirstChild("GrabParts") then
        local Target = PvPFeature.GetTarget()
        if Target and Target ~= State.Root then
            local Screen3D, OnScreen = Camera:WorldToScreenPoint(Target.Position)
            if OnScreen then
                if TargetCFrame.LookVector:Dot((Target.Position - TargetCFrame.Position).Unit) > 0 then
                    TargetCFrame = CFrame.new(TargetCFrame.Position, Target.Position)
                end
            end
        end
    end
    Camera.CFrame = TargetCFrame
end)

-- 自動掴み
RunService.Heartbeat:Connect(function()
    if not Settings.PvP.AutoGrabEnabled then return end
    if State.GrabbedPart then return end
    if tick() - State.LastGrabTime < State.GrabCooldown then return end
    local Target = PvPFeature.GetAutoGrabTarget()
    if Target and Target.Parent then
        local Center = Camera.ViewportSize / 2
        VirtualUser:ClickButton1(Center, Camera.CFrame)
        State.LastGrabTime = tick()
        State.LastGrabbedTarget = Target
        State.LastGrabbedTime = tick()
    end
end)

-- キャラクター復帰時処理
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    VisualsFeature.updateESP()
end)

-- ============================================
-- UI構築
-- ============================================
local Window = OrionLib:MakeWindow({
    Name = "God Hub",
    HidePremium = false,
    SaveConfig = true,
    ConfigFolder = "GodHub",
    IntroEnabled = true,
    IntroText = "God Hub",
    FreeMouse = true
})

-- タブ作成
local GrabTab = Window:MakeTab({Name = "Grab", Icon = "rbxassetid://7733955740"})
local AntiTab = Window:MakeTab({Name = "Anti", Icon = "rbxassetid://7734056411"})
local BlobmanBetaTab = Window:MakeTab({Name = "Blobman Beta", Icon = "rbxassetid://7733916988"})
local PvPTab = Window:MakeTab({Name = "PvP", Icon = "rbxassetid://7733771628"})
local LoopTab = Window:MakeTab({Name = "Loop", Icon = ""})
local VisualsTab = Window:MakeTab({Name = "Visuals", Icon = "rbxassetid://7733774602"})
local AuraTab = Window:MakeTab({Name = "Aura", Icon = "rbxassetid://7743868000"})
local LineTab = Window:MakeTab({Name = "Line", Icon = "rbxassetid://7734022107"})
local ToyModTab = Window:MakeTab({Name = "ToyMod", Icon = "rbxassetid://7733956134"})
local TrainTab = Window:MakeTab({Name = "Train Control", Icon = ""})
local MiscTab = Window:MakeTab({Name = "Misc", Icon = "rbxassetid://7733970442"})
local KeybindTab = Window:MakeTab({Name = "Keybind", Icon = "rbxassetid://7743869317"})
local CRTab = Window:MakeTab({Name = "Credit", Icon = "rbxassetid://7733673987"})

-- GrabタブUI
GrabTab:AddSection({Name = "Grab Strength Adjustment"})
GrabTab:AddSlider({Name = "Strength", Min = 300, Max = 40000, Default = 5000, Callback = function(v) Settings.Grab.strength = v end})
GrabTab:AddToggle({Name = "Strength Adjustment", Default = false, Callback = function(v) if v then GrabFeature.enableStrength() else GrabFeature.disableStrength() end end})
GrabTab:AddSection({Name = "Grab function"})
GrabTab:AddToggle({Name = "Void Grab", Callback = function(v) Settings.Grab.VoidGrab = v end})
GrabTab:AddToggle({Name = "Death Grab", Callback = function(v) Settings.Grab.DeathGrab = v end})
GrabTab:AddToggle({Name = "Kick Grab", Callback = function(v) Settings.Grab.KickGrab = v end})
GrabTab:AddToggle({Name = "Noclip Grab", Callback = function(v) Settings.Grab.NoclipGrab = v GrabFeature.toggleNoclip(v) end})

-- AntiタブUI
AntiTab:AddSection({Name = "Protection Features"})
AntiTab:AddToggle({Name = "Anti Grab v1", Callback = function(v) Settings.Anti.AntiGrab = v end})
AntiTab:AddToggle({Name = "Anti Grab v2", Callback = function(v) if v then AntiFeature.enableAntiGrabSolaris() else AntiFeature.disableAntiGrabSolaris() end end})
AntiTab:AddSection({Name = "Disruption Countermeasures"})
AntiTab:AddToggle({Name = "Anti Burn", Callback = function(v) Settings.Anti.AntiBurn = v AntiFeature.setupAntiBurn() end})
AntiTab:AddToggle({Name = "Anti Explosion", Callback = function(v) Settings.Anti.AntiExplosion = v if v and LocalPlayer.Character then AntiFeature.setupAntiExplosion(LocalPlayer.Character) end end})
AntiTab:AddToggle({Name = "Anti Void", Callback = function(v) Settings.Anti.AntiVoid = v AntiFeature.setupAntiVoid() end})
AntiTab:AddToggle({Name = "Anti Lag", Callback = function(v) anticreatelinelocalscript.Disabled = v end})
AntiTab:AddToggle({Name = "Anti Kick", Callback = function(v) Settings.Anti.AntiKick = v end})
AntiTab:AddToggle({Name = "Anti Kick Kunai (BETA)", Callback = function(v) Settings.Anti.AntiKickKunai = v if v then AntiFeature.createKunaiMessageGui() AntiFeature.attachKunai(false) end end})
AntiTab:AddToggle({Name = "Anti Sticky", Callback = function(v) Settings.Anti.AntiSticky = v AntiFeature.setTouchQuery(not v) end})
AntiTab:AddToggle({Name = "Anti Paint", Callback = function(v) Settings.Anti.AntiPaint = v if v then AntiFeature.deleteAllPaintParts() AntiFeature.watchNewPaintParts() else AntiFeature.disconnectWatchers() AntiFeature.restorePaintParts() end end})
AntiTab:AddToggle({Name = "Anti Gucci (Blobman)", Callback = function(v) Settings.Anti.AntiGucciBlobman = v if v then AntiFeature.startAntiGucci() else AntiFeature.stopAntiGucci() end end})
AntiTab:AddToggle({Name = "Anti Gucci (Train)", Callback = function(v) Settings.Anti.AntiGucciTrain = v if v then AntiFeature.startAntiGucciTrain() else AntiFeature.stopAntiGucciTrain() end end})
AntiTab:AddToggle({Name = "Anti-Ragdoll", Callback = function(v) Settings.Anti.AntiRagdoll = v end})
AntiTab:AddToggle({Name = "Anti-Banana", Callback = function(v) Settings.Anti.AntiBanana = v end})

-- Blobman BetaタブUI
BlobmanBetaTab:AddToggle({Name = "Ignore Friends", Callback = function(v) Settings.BlobmanBeta.ignoreFriends = v end})
BlobmanBetaTab:AddSection({Name = "Blobman"})
local TargetDropdown_blob = BlobmanBetaTab:AddDropdown({Name = "Select Target", Options = BlobmanBetaFeature.GetPlayerList(), Callback = function(v) Settings.BlobmanBeta.selectedTarget = v end})
BlobmanBetaTab:AddButton({Name = "Kick", Callback = function() local t = BlobmanBetaFeature.checkTarget() if t then local b = BlobmanBetaFeature.ensureBlob() if b and t.Character then local r = t.Character:FindFirstChild("HumanoidRootPart") if r then local side = math.random() >= 0.5 and "Left" or "Right" local pos = BlobmanBetaFeature.getLocalRoot().CFrame task.wait(0.1) BlobmanBetaFeature.getLocalRoot().CFrame = r.CFrame task.wait(0.08) BlobmanBetaFeature.blobKick(b, r, side) task.wait(0.1) BlobmanBetaFeature.getLocalRoot().CFrame = pos end end end end})
BlobmanBetaTab:AddButton({Name = "Bring", Callback = function() local t = BlobmanBetaFeature.checkTarget() if t then local b = BlobmanBetaFeature.ensureBlob() if b and t.Character then local r = t.Character:FindFirstChild("HumanoidRootPart") if r then local side = math.random() >= 0.5 and "Left" or "Right" local myPos = BlobmanBetaFeature.getLocalRoot().CFrame BlobmanBetaFeature.SetNetworkOwner(r) task.wait(0.15) BlobmanBetaFeature.getLocalRoot().CFrame = r.CFrame task.wait(0.15) BlobmanBetaFeature.blobGrab(b, r, side) task.wait(0.2) BlobmanBetaFeature.getLocalRoot().CFrame = myPos end end end end})
BlobmanBetaTab:AddSection({Name = "Kick all"})
BlobmanBetaTab:AddButton({Name = "Kick All Execute", Callback = function() if Settings.BlobmanBeta.isExecuting then return end Settings.BlobmanBeta.isExecuting = true local blob = BlobmanBetaFeature.getBlobman() if not blob then blob = BlobmanBetaFeature.spawnBlobman() end if blob then BlobmanBetaFeature.ensureSitBlobman() local targets = {} for _, plr in Players:GetPlayers() do if plr ~= LocalPlayer then local char = plr.Character if char then local root = char:FindFirstChild("HumanoidRootPart") if root and root.Position.Y > -25 then table.insert(targets, {plr = plr, root = root}) end end end end for _, t in ipairs(targets) do local myRoot = BlobmanBetaFeature.getLocalRoot() if myRoot and t.root then local pos = myRoot.CFrame myRoot.CFrame = t.root.CFrame task.wait(0.07) BlobmanBetaFeature.blobKick(blob, t.root, Settings.BlobmanBeta.currentSide) task.wait(Settings.BlobmanBeta.KickDelay) myRoot.CFrame = pos task.wait(0.02) end end BlobmanBetaFeature.destroyBlobman() end Settings.BlobmanBeta.isExecuting = false end})
BlobmanBetaTab:AddSection({Name = "Kick aura"})
BlobmanBetaTab:AddToggle({Name = "Kick Aura", Callback = function(v) Settings.BlobmanBeta.kickAuraActive = v end})

-- PvPタブUI
local silentAimToggle = PvPTab:AddToggle({Name = "Silent Aim", Callback = function(v) Settings.PvP.SilentAimEnabled = v if v and not State.CameraInitialized then State.CameraClone = Camera:Clone() State.CameraClone.Parent = workspace State.CameraClone.Name = "SilentCamera" workspace.CurrentCamera = State.CameraClone State.CameraInitialized = true end end})
PvPTab:AddSlider({Name = "Silent Aim Strength", Min = 1, Max = 100, Default = 50, Callback = function(v) Settings.PvP.AimStrength = v end})
PvPTab:AddToggle({Name = "Enable Auto Grab", Callback = function(v) Settings.PvP.AutoGrabEnabled = v end})

-- LoopタブUI
LoopTab:AddSection({Name = "Settings"})
LoopTab:AddToggle({Name = "Whitelist Friends", Callback = function(v) Settings.Loop.WhitelistFriends = v end})
LoopTab:AddSection({Name = "Bring All"})
LoopTab:AddToggle({Name = "Bring All", Flag = "BringAllToggle", Callback = function(v) getgenv().BringAll = v Settings.Loop.BringAll = v if v then getgenv().KillAll = false Settings.Loop.killAllEnabled = false task.spawn(LoopFeature.startBringAll) else LoopFeature.unFreezeCam() LoopFeature.stopFloating() end end})
LoopTab:AddSection({Name = "Kill All"})
LoopTab:AddToggle({Name = "Kill All Players", Flag = "KillAllToggle", Callback = function(v) Settings.Loop.killAllEnabled = v getgenv().KillAll = v if v then getgenv().BringAll = false Settings.Loop.OriginalPosition = nil Settings.Loop.LastTeleportTime = 0 Settings.Loop.ProcessedPlayers = {} LoopFeature.startKillAll() else if Settings.Loop.killAllLoop then task.cancel(Settings.Loop.killAllLoop) end LoopFeature.returnToOriginalPosition() LoopFeature.restoreCamera() end end})
LoopTab:AddSection({Name = "Target Kill"})
local TargetLabel = LoopTab:AddLabel("Selected: None")
local PlayerDropdown = LoopTab:AddDropdown({Name = "Select / Deselect Target", Options = LoopFeature.updatePlayerDropdown(), Callback = function(v) local player = Players:FindFirstChild(v) if player then if Settings.Loop.TargetPlayers[player.UserId] then Settings.Loop.TargetPlayers[player.UserId] = nil Notify("Target Removed", player.Name, 2) else Settings.Loop.TargetPlayers[player.UserId] = true Notify("Target Added", player.Name, 2) end TargetLabel:Set("Selected: " .. LoopFeature.getSelectedTargetsDisplay()) end end})
LoopTab:AddButton({Name = "Refresh Player List", Callback = function() PlayerDropdown:Refresh(LoopFeature.updatePlayerDropdown(), true) end})
LoopTab:AddButton({Name = "Clear All Targets", Callback = function() Settings.Loop.TargetPlayers = {} TargetLabel:Set("Selected: None") end})
LoopTab:AddToggle({Name = "Kill Selected Targets", Callback = function(v) Settings.Loop.targetKillEnabled = v if v then if next(Settings.Loop.TargetPlayers) == nil then Notify("Error", "No targets selected", 3) return end Settings.Loop.OriginalPosition = nil Settings.Loop.LastTeleportTime = 0 LoopFeature.startTargetKill() else if Settings.Loop.targetKillLoop then task.cancel(Settings.Loop.targetKillLoop) end LoopFeature.returnToOriginalPosition() end end})

-- VisualsタブUI
VisualsTab:AddSection({Name = "ESP Settings"})
VisualsTab:AddToggle({Name = "ESP", Callback = function(v) Settings.Visuals.ESPEnabled = v if v then VisualsFeature.enableESP() else VisualsFeature.disableESP() end end})
VisualsTab:AddColorpicker({Name = "ESP Fill Color", Default = Color3.fromRGB(255,0,0), Callback = function(v) Settings.Visuals.ESPFillColor = v end})
VisualsTab:AddColorpicker({Name = "ESP Outline Color", Default = Color3.fromRGB(255,255,255), Callback = function(v) Settings.Visuals.ESPOutlineColor = v end})
VisualsTab:AddToggle({Name = "Show Hitbox", Callback = function(v) Settings.Visuals.ShowHitbox = v if v then VisualsFeature.enableHitbox() else VisualsFeature.disableHitbox() end end})
VisualsTab:AddColorpicker({Name = "Hitbox Color", Default = Color3.fromRGB(0,100,255), Callback = function(v) Settings.Visuals.HitboxColor = v end})
VisualsTab:AddToggle({Name = "Show Player Info", Callback = function(v) Settings.Visuals.ShowPlayerInfo = v if v then VisualsFeature.enableNameLabels() else VisualsFeature.disableNameLabels() end end})
VisualsTab:AddSection({Name = "Camera Settings"})
VisualsTab:AddSlider({Name = "FOV", Min = 1, Max = 120, Default = 70, Callback = function(v) Settings.Visuals.CameraFOV = v Workspace.CurrentCamera.FieldOfView = v end})
VisualsTab:AddSection({Name = "Spectate Settings"})
VisualsTab:AddDropdown({Name = "Spectate Player", Default = LocalPlayer.Name, Options = VisualsFeature.getPlayerNames(), Callback = function(v) VisualsFeature.spectatePlayer(v) end})
VisualsTab:AddButton({Name = "Reset Camera", Callback = function() VisualsFeature.spectatePlayer(LocalPlayer.Name) end})

-- AuraタブUI
AuraTab:AddSection({Name = "Settings"})
AuraTab:AddSlider({Name = "Aura Range", Min = 0, Max = 50, Default = 32, Callback = function(v) Settings.Aura.AuraRadius = v end})
AuraTab:AddToggle({Name = "Ignore Friends", Callback = function(v) Settings.Aura.IgnoreFriendAura = v end})
AuraTab:AddSection({Name = "Aura Features"})
AuraTab:AddToggle({Name = "Void Aura", Callback = function(v) Settings.Aura.VoidAura = v end})
AuraTab:AddToggle({Name = "Ragdoll Aura", Callback = function(v) Settings.Aura.RagdollAura = v end})
AuraTab:AddToggle({Name = "Death Aura", Callback = function(v) Settings.Aura.DeathAura = v end})
AuraTab:AddToggle({Name = "Fire Aura", Callback = function(v) Settings.Aura.FireAura = v end})

-- MiscタブUI
MiscTab:AddSection({Name = "Camera"})
MiscTab:AddToggle({Name = "3rd Person", Callback = function(v) Settings.Misc.ThirdPerson = v if v then LocalPlayer.CameraMode = Enum.CameraMode.Classic LocalPlayer.CameraMinZoomDistance = 0.5 LocalPlayer.CameraMaxZoomDistance = 400 else LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson end end})
MiscTab:AddSection({Name = "Performance"})
MiscTab:AddToggle({Name = "FPS Booster", Callback = function(v) Settings.Misc.FPSBooster = v if v then if not State.originalSettings then State.originalSettings = {GlobalShadows = Lighting.GlobalShadows, Brightness = Lighting.Brightness} end Lighting.GlobalShadows = false Lighting.Brightness = 0 else if State.originalSettings then Lighting.GlobalShadows = State.originalSettings.GlobalShadows Lighting.Brightness = State.originalSettings.Brightness end end end})

-- KeybindタブUI
KeybindTab:AddBind({Name = "Silent Aim Toggle", Default = Enum.KeyCode.Q, Hold = false, Callback = function() Settings.PvP.SilentAimEnabled = not Settings.PvP.SilentAimEnabled silentAimToggle:Set(Settings.PvP.SilentAimEnabled) Notify("Silent Aim", Settings.PvP.SilentAimEnabled and "Enabled" or "Disabled", 1) end})

-- CreditタブUI
CRTab:AddParagraph("God Hub", "Ultimate Edition\nCreated by Muscat & akasa")

-- プレイヤーリスト更新
Players.PlayerAdded:Connect(function() task.wait(1) if TargetDropdown_blob then TargetDropdown_blob:Refresh(BlobmanBetaFeature.GetPlayerList(), true) end PlayerDropdown:Refresh(LoopFeature.updatePlayerDropdown(), true) end)
Players.PlayerRemoving:Connect(function(player) Settings.Loop.TargetPlayers[player.UserId] = nil TargetLabel:Set("Selected: " .. LoopFeature.getSelectedTargetsDisplay()) task.wait(0.5) if TargetDropdown_blob then TargetDropdown_blob:Refresh(BlobmanBetaFeature.GetPlayerList(), true) end PlayerDropdown:Refresh(LoopFeature.updatePlayerDropdown(), true) end)

-- ============================================
-- 初期化完了
-- ============================================
OrionLib:Init()
Notify("God Hub", "Loaded Successfully - All Features Ready", 3)

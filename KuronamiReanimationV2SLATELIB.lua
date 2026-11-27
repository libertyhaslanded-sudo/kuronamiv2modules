

local __KuronamiReanimBridge = _G.KuronamiReanimBridge
if type(__KuronamiReanimBridge) ~= "table"
    or __KuronamiReanimBridge.Ready ~= true
    or type(__KuronamiReanimBridge.IsActive) ~= "function"
    or not __KuronamiReanimBridge.IsActive() then
    error("Kuronami must be fully loaded before !reanim can start.", 0)
end
if _G.KuronamiReanimOriginalLoaded then
    return _G.KuronamiReanimOriginalModule
end
_G.KuronamiReanimOriginalLoading = true

SERVICES = __KuronamiReanimBridge.Services
CONFIG = __KuronamiReanimBridge.Config
COLORS = __KuronamiReanimBridge.Colors
CONSTANTS = __KuronamiReanimBridge.Constants or {}
LocalPlayer = __KuronamiReanimBridge.LocalPlayer
CoreGui = __KuronamiReanimBridge.CoreGui or (type(gethui) == "function" and gethui()) or game:GetService("CoreGui")
if type(SERVICES) ~= "table" or not LocalPlayer then
    _G.KuronamiReanimOriginalLoading = nil
    error("Kuronami ReanimBridge is missing the shared runtime.", 0)
end
ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "KuronamiReanimLegacyHost"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 199
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Enabled = false
ScreenGui.Parent = CoreGui

function safeDisconnect(connection)
    if connection then pcall(function() connection:Disconnect() end) end
end
function tween(object, properties, duration)
    if not object or not object.Parent then return end
    if not CONFIG.UIAnimations or (duration or 0) <= 0 then
        for property,value in pairs(properties) do pcall(function() object[property]=value end) end
        return
    end
    local ok = pcall(function()
        SERVICES.TweenService:Create(object,TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quint,Enum.EasingDirection.Out),properties):Play()
    end)
    if not ok then for property,value in pairs(properties) do pcall(function() object[property]=value end) end end
end
function corner(object,radius)
    local c=Instance.new("UICorner")
    c.CornerRadius=UDim.new(0,radius or 8)
    c.Parent=object
    return c
end
function stroke(object,color,transparency,thickness)
    local s=Instance.new("UIStroke")
    s.Color=color or COLORS.Border
    s.Transparency=transparency or 0
    s.Thickness=thickness or 1
    s.Parent=object
    return s
end
function padding(object,amount)
    local p=Instance.new("UIPadding")
    p.PaddingTop=UDim.new(0,amount)
    p.PaddingBottom=UDim.new(0,amount)
    p.PaddingLeft=UDim.new(0,amount)
    p.PaddingRight=UDim.new(0,amount)
    p.Parent=object
    return p
end
local _reanimCreated = 0
function create(className,properties,parent)
    _reanimCreated = _reanimCreated + 1
    if _reanimCreated % 28 == 0 then task.wait() end
    local object=Instance.new(className)
    for property,value in pairs(properties or {}) do object[property]=value end
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        object.TextStrokeColor3=COLORS.Background
        object.TextStrokeTransparency=0.92
    end
    object.Parent=parent
    return object
end

function makeWindowDraggable(window, handle)
    if not window or not handle then return end
    local UIS = SERVICES.UserInputService
    local RunService = SERVICES.RunService
    local dragging = false
    local dragStart = nil
    local startCenter = nil
    local activeInput = nil
    local function clampCenter(x, y)
        local camera = workspace.CurrentCamera
        local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
        local size = window.AbsoluteSize
        local anchor = window.AnchorPoint
        local minX, maxX = size.X * anchor.X, viewport.X - size.X * (1 - anchor.X)
        local minY, maxY = size.Y * anchor.Y, viewport.Y - size.Y * (1 - anchor.Y)
        if maxX < minX then minX, maxX = viewport.X / 2, viewport.X / 2 end
        if maxY < minY then minY, maxY = viewport.Y / 2, viewport.Y / 2 end
        return math.clamp(x, minX, maxX), math.clamp(y, minY, maxY)
    end
    handle.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        dragging = true
        activeInput = input
        dragStart = input.Position
        local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
        startCenter = Vector2.new(window.Position.X.Scale * viewport.X + window.Position.X.Offset,
            window.Position.Y.Scale * viewport.Y + window.Position.Y.Offset)
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            activeInput = input
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if not dragging or not dragStart or not startCenter then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = input.Position - dragStart
        local x, y = clampCenter(startCenter.X + delta.X, startCenter.Y + delta.Y)
        window.Position = UDim2.fromOffset(x, y)
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
            dragStart = nil
            startCenter = nil
            activeInput = nil
        end
    end)
end

function showPillNotification(message,success)
    local bridge = __KuronamiReanimBridge
    if bridge and type(bridge.Notify) == "function" then
        pcall(bridge.Notify, tostring(message), "Reanimation", 4)
    end
end

Reanim = {}

function initReanim()

    KURONAMI_PATHS = type(KURONAMI_PATHS) == "table" and KURONAMI_PATHS or {}
    KURONAMI_PATHS.Root = "kuronami"
    KURONAMI_PATHS.Reanim = KURONAMI_PATHS.Root .. "/reanim"
    KURONAMI_PATHS.Animrecord = KURONAMI_PATHS.Root .. "/Animrecord"
    REANIM_DATA_FOLDER = KURONAMI_PATHS.Reanim
    REANIM_CACHE_FOLDER = REANIM_DATA_FOLDER .. "/kuronamianimcache"
    KURONAMI_PATHS.ReanimCache = REANIM_CACHE_FOLDER

    local function reanimFolderExists(path)
        if type(isfolder) ~= "function" then return false end
        local ok, value = pcall(isfolder, path)
        return ok and value == true
    end
    local function reanimEnsureFolder(path)
        if reanimFolderExists(path) then return true end
        if type(makefolder) ~= "function" then return false end
        pcall(makefolder, path)
        return reanimFolderExists(path) or type(isfolder) ~= "function"
    end
    local function reanimFileExists(path)
        if type(isfile) ~= "function" then return false end
        local ok, value = pcall(isfile, path)
        return ok and value == true
    end
    local function reanimMoveFile(source, destination)
        if not reanimFileExists(source) then return false end
        local parent = destination:match("^(.*)/[^/]+$")
        if parent and not reanimEnsureFolder(parent) then return false end
        if reanimFileExists(destination) then
            local a, b
            if type(readfile) == "function" then
                pcall(function() a = readfile(source) end)
                pcall(function() b = readfile(destination) end)
            end
            if type(a) == "string" and a == b then
                if type(delfile) == "function" then pcall(delfile, source) end
                return true
            end
            local stem, ext = destination:match("^(.*)(%.[^%.]+)$")
            if not stem then stem, ext = destination, "" end
            local index = 1
            repeat
                destination = stem .. "_legacy_" .. tostring(index) .. ext
                index = index + 1
            until not reanimFileExists(destination) and not reanimFolderExists(destination)
        end
        if type(renamefile) == "function" then
            local ok = pcall(renamefile, source, destination)
            if ok and reanimFileExists(destination) then return true end
        end
        if type(readfile) ~= "function" or type(writefile) ~= "function" then return false end
        local okRead, raw = pcall(readfile, source)
        if not okRead or type(raw) ~= "string" then return false end
        local okWrite = pcall(writefile, destination, raw)
        if not okWrite then return false end
        local okVerify, verify = pcall(readfile, destination)
        if not okVerify or verify ~= raw then return false end
        if type(delfile) == "function" then pcall(delfile, source) end
        return true
    end
    local function reanimMoveFolder(source, destination)
        if not reanimFolderExists(source) then return false end
        if not reanimEnsureFolder(destination) then return false end
        if type(listfiles) ~= "function" then return false end
        local ok, items = pcall(listfiles, source)
        if not ok or type(items) ~= "table" then return false end
        for _, itemValue in ipairs(items) do
            local item = tostring(itemValue)
            if not item:find("[/\\]") then item = source .. "/" .. item end
            local normalized = item:gsub("\\", "/")
            local parent = normalized:match("^(.*)/[^/]+$") or ""
            local expected = source:gsub("\\", "/")
            local direct = parent:lower() == expected:lower()
                or parent:lower():sub(-(#expected + 1)) == "/" .. expected:lower()
            if direct then
                local name = normalized:match("([^/]+)$") or normalized
                local target = destination .. "/" .. name
                if reanimFolderExists(item) then
                    reanimMoveFolder(item, target)
                elseif reanimFileExists(item) then
                    reanimMoveFile(item, target)
                end
            end
        end
        local okRemain, remaining = pcall(listfiles, source)
        if okRemain and type(remaining) == "table" and #remaining == 0 and type(delfolder) == "function" then
            pcall(delfolder, source)
        end
        return true
    end

    reanimEnsureFolder(KURONAMI_PATHS.Root)
    reanimEnsureFolder(REANIM_DATA_FOLDER)
    if type(KURONAMI_MigrateLegacyStorage) == "function"
        and KURONAMI_PATHS.LayoutVersion >= 1
        and KURONAMI_PATHS.Reanim == "kuronami/reanim" then
        pcall(KURONAMI_MigrateLegacyStorage)
    else
        reanimMoveFolder("KuronamiReanimData", REANIM_DATA_FOLDER)
        reanimMoveFolder("Kuronami_Reanim_Data", REANIM_DATA_FOLDER)
        reanimMoveFolder("ZenAnimCache", REANIM_CACHE_FOLDER)
        reanimMoveFolder(REANIM_DATA_FOLDER .. "/ZenAnimCache", REANIM_CACHE_FOLDER)
        local legacyNames = {
            "Kuronami_Reanim_Settings.json", "Kuronami_Reanim_Animations.json",
            "Kuronami_Reanim_Keybinds.json", "Kuronami_Reanim_Favorites.lua",
            "Kuronami_Reanim_Animation_Binds.json", "Kuronami_Reanim_Recents.json",
            "Kuronami_Reanim_Limb_Binds.json", "Kuronami_Reanim_Speed_Keybinds.json",
            "Kuronami_Reanim_Duration_Cache.json",
        }
        for _, name in ipairs(legacyNames) do
            reanimMoveFile(name, REANIM_DATA_FOLDER .. "/" .. name)
        end
    end

    REANIM_SETTINGS_FILE = REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Settings.json"
    REANIM_ANIMATIONS_FILE = REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Animations.json"
    REANIM_KEYBINDS_FILE = REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Keybinds.json"
    REANIM_FAVORITES_FILE = REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Favorites.lua"
    REANIM_ANIMATION_BINDS_FILE = REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Animation_Binds.json"
    REANIM_RECENTS_FILE = REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Recents.json"
    REANIM_LIMB_BINDS_FILE = REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Limb_Binds.json"

    api = nil
    apiLoaded = false
    state = "off"
    reanimExpectedCharacter = nil
    reanimCameraGuard = nil
    menuOpen = false
    menuMinimized = false
    speed = 1
    reanimLinearInterpolation = true
    reanimCatmullInterpolation = false
    reanimTransitionBlend = true
    reanimShowDurationHover = true
    library = {}
    customAnimations = {}
    speedKeybinds = {}
    listeningSpeedKeybind = nil
    favorites = {}
    animationKeybinds = {}
    animationBindListening = nil
    recentAnimations = {}
    recentSavePending = false
    selectedTab = "Overview"
    playingName = nil
    statusLabel = nil
    toggleLabel = nil
    toggleButton = nil
    menu = nil
    body = nil
    tabHolder = nil
    tabPages = {}
    libraryScroll = nil
    librarySearch = nil
    favoritesScroll = nil
    customUrl = nil
    customName = nil
    customStatus = nil
    customScroll = nil
    customLayout = nil
    customRefreshButton = nil
    customEditorMinimized = false
    customRefreshGeneration = 0
    customRefreshBusy = false
    customRenderGeneration = 0
    refreshCustomAnimations = nil
    buildFavorites = nil
    saveFavs = nil
    saveReanimAnimationBinds = nil
    customInputMode = "custom"
    networkPriorityEnabled = true
    networkPriorityButton = nil
    limbPage = nil
    limbSelectedPart = "LeftLowerArm"
    limbManipulationEnabled = false
    limbExtended = false
    limbKeybinds = {Toggle = "L", Extend = "E", Retract = "Q"}
    limbFeatureEnabled = {LeftArm = false, RightArm = false, LeftLeg = false, RightLeg = false, Head = false, Torso = false}
    limbTorsoTrackingMode = "360" 
    limbHeadTrackingFullRotation = true
    limbMouseBinds = {LeftArm = "MouseButton1", RightArm = "MouseButton1", LeftLeg = "MouseButton1", RightLeg = "MouseButton1"}
    limbMouseHeld = {}
    limbFeatureButtons = {}
    limbMouseBindButtons = {}
    limbBindListeningFeature = nil
    limbRetractKey = "Q"
    limbRetractBindButton = nil
    limbSmoothOffsets = {}
    limbTrackingBases = {}
    limbBindListening = nil
    limbConnection = nil
    limbPartButtons = {}
    limbBindButtons = {}

    REANIM_DEBUG = false

function reanimDebug(tag, message)
        if not REANIM_DEBUG then return end
        warn("[Kuronami Reanim][" .. tostring(tag) .. "] " .. tostring(message))
    end
    speedValue = nil
    speedFill = nil
    speedTrack = nil
    statusPill = nil
    statusText = nil
    statusDot = nil
    statusToggle = nil
    stateBoxes = {}
    stateSelections = {Idle = nil, Run = nil, Jump = nil}
    stateSelectionEntries = {Idle = nil, Run = nil, Jump = nil}
    stateDropdowns = {}
    stateEngineConnection = nil
    stateEngineActiveAnimation = nil
    stateEngineLastMovementState = nil
    stateManualOverride = false
    stateManualToken = 0
    stateManualLastPlayAt = 0
    stateResumeToken = 0
    stateEngineInvoking = false
    stateResumeDelay = 0.22
    scheduleStateResume = nil
    characterConnection = nil
    speedDrag = false
    startStateEngine = nil
    suppressLibraryRefresh = false
    librarySearchGeneration = 0
    librarySearchBusy = false
    stateSearchGenerations = {}
    menuFadeProperties = {}
    statusPillFadeProperties = {}
    statusPillNotificationHidden = false
    statusPillExpanded = false
    statusPillBaseSize = UDim2.fromOffset(190, 34)
    statusPillExpandedSize = UDim2.fromOffset(250, 34)

    function isOn()
        return state == "on"
    end

    function setStatus(text, role)
        if not statusLabel then return end
        statusLabel.Text = text or ""
        statusLabel.TextColor3 = role == "error" and COLORS.OceanBright or COLORS.Muted
    end

    function updateStatusPill()
        if not statusPill then return end
        if isOn() then
            statusText.Text = "REANIM ON"
            statusText.TextColor3 = COLORS.OceanBright
            if updateStatusPillMessageWidth and not resetConfirmationActive then updateStatusPillMessageWidth(false) end
            statusDot.BackgroundColor3 = COLORS.OceanBright
            statusToggle.Text = "ON"
            statusToggle.TextColor3 = COLORS.White
            statusToggle.BackgroundColor3 = COLORS.OceanDark
        else
            statusText.Text = "REANIM OFF"
            statusText.TextColor3 = COLORS.Muted
            if updateStatusPillMessageWidth and not resetConfirmationActive then updateStatusPillMessageWidth(false) end
            statusDot.BackgroundColor3 = COLORS.Border
            statusToggle.Text = "OFF"
            statusToggle.TextColor3 = COLORS.Muted
            statusToggle.BackgroundColor3 = COLORS.Panel2
        end
    end

    local reanimSwitchKnob, reanimSwitchGlow, reanimSwitchOutline
    function updateToggle()
        if not toggleButton or not toggleLabel then return end
        local on = isOn()
        toggleLabel.Text = on and "ON" or "OFF"
        tween(toggleLabel, {TextColor3 = on and COLORS.OceanBright or COLORS.Muted}, 0.20)
        tween(toggleButton, {BackgroundColor3 = on and COLORS.OceanDark or COLORS.Border}, 0.22)
        if reanimSwitchKnob and reanimSwitchKnob.Parent then
            tween(reanimSwitchKnob, {
                Position = UDim2.fromOffset(on and 33 or 3, 3),
                BackgroundColor3 = on and COLORS.OceanBright or COLORS.White,
            }, 0.24)
        end
        if reanimSwitchGlow and reanimSwitchGlow.Parent then
            tween(reanimSwitchGlow, {Transparency = on and 0.38 or 1, Thickness = on and 5 or 1}, 0.25)
        end
        if reanimSwitchOutline and reanimSwitchOutline.Parent then
            tween(reanimSwitchOutline, {Transparency = on and 0.05 or 0.55, Color = on and COLORS.OceanBright or COLORS.Border}, 0.25)
        end
        updateStatusPill()
    end

    function stopStateEngine()
        if stateEngineConnection then
            safeDisconnect(stateEngineConnection)
            stateEngineConnection = nil
        end
        stateEngineActiveAnimation = nil
        stateEngineLastMovementState = nil
    end

    function applyNetworkPriority(model)

        return
    end

    function buildEmbeddedReanim()

        local ReanimateAPI
        local UserInputService = game:GetService("UserInputService")

        local onyx = {
            services = {
                players    = game:GetService("Players"),
                workspace  = game:GetService("Workspace"),
                replicated = game:GetService("ReplicatedStorage"),
                run_service  = game:GetService("RunService"),
                http_service = game:GetService("HttpService"),
            },
            flags = {
                reanimated = false,
                switching  = false,
                is_processing = false,
            },
            clones      = {},
            connections = {
                hb                       = nil,
                died                     = nil,
                real_char_child_removed  = nil,
                character_removing       = nil,
                clone_died               = nil,
                clone_char_child_removed = nil,
                animation_hb             = nil,
            },
            real_chars = {},
            saved_movement = {},
            callbacks = {
                on_play = nil,
                on_stop = nil,
            },
            real_part_anchored = {},
            real_part_massless = {},
            real_constraint_states = {},
            physics_animation_states = {},
            physics_animation_mode = false,
            proxy_animation = {
                animator = nil,
                tracks = {},
                assets = {},
                current = nil,
            },
            proxy_last_position = nil,
            proxy_last_time = nil,
            animation = {
                cache  = {},
                state  = {
                    is_playing     = false,
                    current_url    = nil,
                    speed          = 1.0,
                    keyframes      = nil,
                    total_duration = 0,
                    elapsed_time   = 0,
                blend_from = nil,
                blend_elapsed = 0,
                },
                original_transforms = {},
                constraints         = {},
                joints              = {},
                original_motor_c0s  = {},
            },
        }

        local API = {}

        local function get_game_ragdoll_info(enable)
            local id = game.PlaceId
            if id == 15546218972 or id == 6884319169 then
                local remote = onyx.services.replicated:WaitForChild("event_rag")
                return remote, {"Ball"}, false
            elseif id == 5991163185 then
                local remote = onyx.services.replicated.Remotes.Physics.Ragdoll
                return remote, {}, false
            elseif id == 5683833663 then
                local local_event = onyx.services.replicated:WaitForChild("LocalRagdollEvent")
                return local_event, {enable}, true
            end
            return nil, nil, false
        end

        local function set_model_transparency(model, transparency)
            if not model then return end
            for _, part in model:GetDescendants() do
                if part:IsA("BasePart") then
                    part.Transparency = transparency
                end
            end
        end

        local function disable_model_collision(model)
            if not model then return end
            for _, part in model:GetDescendants() do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                    part.CanTouch   = false
                    part.CanQuery   = false
                end
            end
        end

        local function freeze_real_character(model)
            if not model then return end
            table.clear(onyx.real_part_anchored)
            table.clear(onyx.real_part_massless)
            table.clear(onyx.real_constraint_states)
            for _, descendant in ipairs(model:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    onyx.real_part_anchored[descendant] = descendant.Anchored
                    onyx.real_part_massless[descendant] = descendant.Massless

                    descendant.Anchored = false
                    descendant.CanCollide = false
                    descendant.CanTouch = false
                    descendant.CanQuery = false
                elseif descendant:IsA("AnimationConstraint") then
                    local ok, enabled = pcall(function() return descendant.Enabled end)
                    if ok then
                        onyx.real_constraint_states[descendant] = enabled
                    end

                    pcall(function() descendant.IsKinematic = true end)
                    pcall(function() descendant.Enabled = true end)
                elseif descendant:IsA("Constraint") then
                    local ok, enabled = pcall(function() return descendant.Enabled end)
                    if ok then
                        onyx.real_constraint_states[descendant] = enabled
                        pcall(function() descendant.Enabled = false end)
                    end
                end
            end

            local humanoid = model:FindFirstChildOfClass("Humanoid")
            if humanoid then
                local animator = humanoid:FindFirstChildOfClass("Animator")
                if animator then
                    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                        pcall(function() track:Stop(0) end)
                    end
                end

                pcall(function() humanoid.AutoRotate = false end)
                pcall(function() humanoid.PlatformStand = true end)
                pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Physics) end)
            end
            local animate = model:FindFirstChild("Animate")
            if animate then
                pcall(function() animate.Disabled = true end)
            end
        end

        local function restore_real_character(model)
            if not model then return end
            for _, descendant in ipairs(model:GetDescendants()) do
                if descendant:IsA("Constraint") then
                    local old = onyx.real_constraint_states[descendant]
                    if old ~= nil then pcall(function() descendant.Enabled = old end) end
                elseif descendant:IsA("BasePart") then
                    local old = onyx.real_part_anchored[descendant]
                    if old ~= nil then descendant.Anchored = old else descendant.Anchored = false end
                    local oldMassless = onyx.real_part_massless[descendant]
                    if oldMassless ~= nil then descendant.Massless = oldMassless end
                end
            end
            table.clear(onyx.real_part_anchored)
            table.clear(onyx.real_part_massless)
            table.clear(onyx.real_constraint_states)
        end

        local function reset_character_animation(character, restart_animate)
            if not character then return end

            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                local animator = humanoid:FindFirstChildOfClass("Animator")
                if animator then
                    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                        pcall(function() track:Stop(0) end)
                    end
                end
                pcall(function() humanoid.AutoRotate = true end)
                pcall(function() humanoid.PlatformStand = false end)
                pcall(function() humanoid.Sit = false end)
            end

            for _, descendant in ipairs(character:GetDescendants()) do
                if descendant:IsA("Motor6D") then
                    pcall(function() descendant.Transform = CFrame.identity end)
                elseif descendant:IsA("AnimationConstraint") then
                    pcall(function() descendant.Transform = CFrame.identity end)
                end
            end

            if restart_animate then
                local animate = character:FindFirstChild("Animate")
                if animate then
                    pcall(function() animate.Disabled = true end)
                    task.defer(function()
                        if animate and animate.Parent then
                            pcall(function() animate.Disabled = false end)
                        end
                    end)
                end
            end
        end

        local function makeUprightRootCFrame(root, lookVector)
            if not root then return nil end
            local look = lookVector or root.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude < 0.001 then
                flat = Vector3.new(0, 0, -1)
            else
                flat = flat.Unit
            end
            return CFrame.lookAt(root.Position, root.Position + flat)
        end

        local function sync_accessories(real_char, cloned_char)
            if not real_char or not cloned_char then return end

            local function findBodyAttachment(name)
                if not name then return nil end
                for _, candidate in ipairs(real_char:GetDescendants()) do
                    if candidate:IsA("Attachment") and candidate.Name == name
                        and not candidate:FindFirstAncestorOfClass("Accessory") then
                        return candidate
                    end
                end
                return nil
            end

            for _, real_accessory in ipairs(real_char:GetChildren()) do
                if real_accessory:IsA("Accessory") then
                    local clone_accessory = cloned_char:FindFirstChild(real_accessory.Name)
                    if clone_accessory and clone_accessory:IsA("Accessory") then
                        for _, real_part in ipairs(real_accessory:GetDescendants()) do
                            if real_part:IsA("BasePart") then
                                local clone_part = clone_accessory:FindFirstChild(real_part.Name, true)

                                local aligned = false
                                if real_part.Name == "Handle" then
                                    for _, handleAttachment in ipairs(real_part:GetDescendants()) do
                                        if handleAttachment:IsA("Attachment") then
                                            local bodyAttachment = findBodyAttachment(handleAttachment.Name)
                                            if bodyAttachment then
                                                real_part.CFrame =
                                                    bodyAttachment.WorldCFrame
                                                    * handleAttachment.CFrame:Inverse()
                                                aligned = true
                                                break
                                            end
                                        end
                                    end
                                end

                                if not aligned and clone_part and clone_part:IsA("BasePart") then
                                    real_part.CFrame = clone_part.CFrame
                                end

                            end
                        end
                    end
                end
            end
        end

        local function sync_character_pose(real_char, cloned_char)
            if not real_char or not cloned_char then return end

            local realByName = {}
            local realByPart = {}
            for _, joint in ipairs(real_char:GetDescendants()) do
                if joint:IsA("Motor6D") then
                    realByName[joint.Name] = joint
                    if joint.Part1 and joint.Part1:IsA("BasePart") then
                        realByPart[joint.Part1.Name] = joint
                    end
                elseif joint:IsA("AnimationConstraint") then
                    realByName[joint.Name] = joint
                    local a1 = joint.Attachment1
                    if a1 and a1.Parent and a1.Parent:IsA("BasePart") then
                        realByPart[a1.Parent.Name] = joint
                    end
                end
            end

            local standardByPart = {
                LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck",
                LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", LeftHand = "LeftWrist",
                RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow", RightHand = "RightWrist",
                LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee", LeftFoot = "LeftAnkle",
                RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee", RightFoot = "RightAnkle",
            }

            for _, cloneJoint in ipairs(cloned_char:GetDescendants()) do
                local pose
                local part1Name

                if cloneJoint:IsA("Motor6D") then
                    pose = cloneJoint.Transform
                    if cloneJoint.Part1 and cloneJoint.Part1:IsA("BasePart") then
                        part1Name = cloneJoint.Part1.Name
                    end
                elseif cloneJoint:IsA("AnimationConstraint") then
                    pose = cloneJoint.Transform
                    local a1 = cloneJoint.Attachment1
                    if a1 and a1.Parent and a1.Parent:IsA("BasePart") then
                        part1Name = a1.Parent.Name
                    end
                end

                if pose and part1Name then
                    local realJoint = realByName[cloneJoint.Name]
                        or realByPart[part1Name]
                        or (standardByPart[part1Name] and realByName[standardByPart[part1Name]])

                    if realJoint then
                        if realJoint:IsA("Motor6D") then
                            pcall(function() realJoint.Transform = pose end)
                        elseif realJoint:IsA("AnimationConstraint") then
                            pcall(function()
                                realJoint.IsKinematic = true
                                realJoint.Enabled = true
                                realJoint.Transform = pose
                            end)
                        end
                    end
                end
            end
        end

        local function get_local_player()
            local player = onyx.services.players.LocalPlayer
            if not player then
                return "bad argument to 'get_local_player' (LocalPlayer not found; must run in a LocalScript)"
            end
            return player
        end

        local function get_char(player)
            if typeof(player) ~= "Instance" or not player:IsA("Player") then
                return ("bad argument #1 to 'get_char' (Player expected, got %s)"):format(typeof(player))
            end
            local character = player.Character
            if not character or not character.Parent then
                return ("Player %s has no active character."):format(player.Name)
            end
            return character
        end

        local function convert_aju_joints_to_motors(model)
            if not model then return end

            local hasAnimationConstraints = false
            for _, descendant in ipairs(model:GetDescendants()) do
                if descendant:IsA("AnimationConstraint") then
                    hasAnimationConstraints = true
                    break
                end
            end
            if not hasAnimationConstraints then return end

            for _, joint in ipairs(model:GetDescendants()) do
                if joint:IsA("AnimationConstraint") then
                    local a0 = joint.Attachment0
                    local a1 = joint.Attachment1
                    local p0 = a0 and a0.Parent
                    local p1 = a1 and a1.Parent

                    if p0 and p0:IsA("BasePart") and p1 and p1:IsA("BasePart") then
                        local existing = p0:FindFirstChild(joint.Name)
                        if not (existing and existing:IsA("Motor6D")) then
                            existing = Instance.new("Motor6D")
                            existing.Name = joint.Name
                            existing.Part0 = p0
                            existing.Part1 = p1
                            existing.C0 = a0.CFrame
                            existing.C1 = a1.CFrame
                            existing.Transform = joint.Transform
                            existing.Parent = p0
                        end
                        pcall(function() joint.Enabled = false end)
                        pcall(function() joint:Destroy() end)
                    end
                end
            end

            for _, descendant in ipairs(model:GetDescendants()) do
                if descendant:IsA("Constraint") and not descendant:IsA("Motor6D") then
                    if descendant:IsA("NoCollisionConstraint") then
                        
                    else
                        pcall(function() descendant.Enabled = false end)
                    end
                end
            end
        end

                local function clone_char(model)
        	if typeof(model) ~= "Instance" then
        		return ("bad argument #1 to 'clone_char' (Instance expected, got %s)"):format(typeof(model));
        	end;
    
            local old_archivables = {}
            old_archivables[model] = model.Archivable
        	model.Archivable = true;
            local originalDescendantsForClone = model:GetDescendants()
            for i, desc in ipairs(originalDescendantsForClone) do
                old_archivables[desc] = desc.Archivable
                desc.Archivable = true
                if i % 100 == 0 then task.wait() end
            end

        	local new_clone = model:Clone();
            local cloneDescendants = new_clone:GetDescendants()
            local cloneFirstByName = {}
            for i, desc in ipairs(cloneDescendants) do
                if not cloneFirstByName[desc.Name] then cloneFirstByName[desc.Name] = desc end
        		if desc:IsA("BillboardGui") or desc:IsA("SurfaceGui") or desc:IsA("Highlight") or desc:IsA("ParticleEmitter") then
        			desc:Destroy()
        		end
                if i % 100 == 0 then task.wait() end
        	end

            local originalDescendants = originalDescendantsForClone
            for i, desc in ipairs(originalDescendants) do
                if desc:IsA("Motor6D") and desc.Part0 and desc.Part1 then
                    local clone_p1 = cloneFirstByName[desc.Part1.Name]
                    if clone_p1 and clone_p1:IsA("BasePart") then
                        local existing_joint = clone_p1:FindFirstChild(desc.Name)
                        if not existing_joint then
                            local clone_p0 = cloneFirstByName[desc.Part0.Name]
                            if clone_p0 and clone_p0:IsA("BasePart") then
                                local new_motor = Instance.new("Motor6D")
                                new_motor.Name = desc.Name
                                new_motor.Part0 = clone_p0
                                new_motor.Part1 = clone_p1
                                new_motor.C0 = desc.C0
                                new_motor.C1 = desc.C1
                                new_motor.Parent = clone_p1
                            end
                        end
                    end
                end
                if i % 100 == 0 then task.wait() end
            end

            for obj, arch in pairs(old_archivables) do
                if obj and obj.Parent then
                    obj.Archivable = arch
                end
            end
        	new_clone.Name = "Reanimation";
        	new_clone.Parent = onyx.services.workspace;
        	local animate_script = new_clone:FindFirstChild("Animate");
        	if animate_script then
        		animate_script.Disabled = true;
        	end;
            new_clone.Humanoid.RequiresNeck = false;
            new_clone.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None;
        	if new_clone:FindFirstChildWhichIsA("ForceField") then
        		new_clone:FindFirstChildWhichIsA("ForceField"):Destroy();
        	end;
        	return new_clone;
        end;
        local function fire_remote(remote, is_local, ...)
            if typeof(remote) ~= "Instance" then
                return ("bad argument to 'fire_remote' (Instance expected, got %s)"):format(typeof(remote))
            end
            if is_local then
                if not remote:IsA("BindableEvent") then
                    return ("bad argument to 'fire_remote' (BindableEvent expected for local event, got %s)"):format(remote.ClassName)
                end
                remote:Fire(...)
            else
                if not (remote:IsA("RemoteEvent") or remote:IsA("RemoteFunction")) then
                    return ("bad argument to 'fire_remote' (RemoteEvent or RemoteFunction expected, got %s)"):format(remote.ClassName)
                end
                if remote:IsA("RemoteEvent") then
                    remote:FireServer(...)
                else
                    remote:InvokeServer(...)
                end
            end
        end

        local function get_animator(character)
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if not humanoid then return nil end
            return humanoid:FindFirstChildOfClass("Animator")
        end

        local function get_animation_id(root, path)
            local node = root
            for _, name in ipairs(path) do
                node = node and node:FindFirstChild(name)
            end
            if node and node:IsA("Animation") and node.AnimationId ~= "" then
                return node.AnimationId
            end
            return nil
        end

        local function stop_proxy_animation()
            local proxy = onyx.proxy_animation
            for _, track in pairs(proxy.tracks) do
                pcall(function() track:Stop(0.12) end)
            end
            for _, asset in pairs(proxy.assets) do
                pcall(function() asset:Destroy() end)
            end
            table.clear(proxy.tracks)
            table.clear(proxy.assets)
            proxy.animator = nil
            proxy.current = nil
        end

        local function setup_proxy_animation(real_char, source_char)
            stop_proxy_animation()
            local animator = get_animator(real_char)
            if not animator then return end
            local source = source_char or real_char
            local proxy = onyx.proxy_animation
            proxy.animator = animator

            local definitions = {
                Idle = {{"idle", "Animation1"}, {"idle", "Animation2"}},
                Walk = {{"walk", "WalkAnim"}},
                Run = {{"run", "RunAnim"}},
                Jump = {{"jump", "JumpAnim"}},
                Fall = {{"fall", "FallAnim"}},
                Climb = {{"climb", "ClimbAnim"}},
                Swim = {{"swim", "Swim"}},
            }

            for stateName, paths in pairs(definitions) do
                for i, path in ipairs(paths) do
                    local id = get_animation_id(source:FindFirstChild("Animate"), path)
                    if id then
                        local asset = Instance.new("Animation")
                        asset.Name = "KuronamiProxy_" .. stateName .. tostring(i)
                        asset.AnimationId = id
                        asset.Parent = real_char
                        local ok, track = pcall(function() return animator:LoadAnimation(asset) end)
                        if ok and track then
                            track.Looped = stateName ~= "Jump" and stateName ~= "Fall"
                            track.Priority = (stateName == "Jump" or stateName == "Fall") and Enum.AnimationPriority.Action or Enum.AnimationPriority.Movement
                            proxy.tracks[stateName .. tostring(i)] = track
                            proxy.assets[stateName .. tostring(i)] = asset
                        else
                            asset:Destroy()
                        end
                    end
                end
            end
        end

        local function play_proxy_state(stateName)
            local proxy = onyx.proxy_animation
            if proxy.current == stateName then return end
            for key, track in pairs(proxy.tracks) do
                if not key:match("^" .. stateName) then
                    pcall(function() track:Stop(0.12) end)
                end
            end
            local chosen
            if stateName == "Idle" then
                chosen = proxy.tracks.Idle1 or proxy.tracks.Idle2
            else
                chosen = proxy.tracks[stateName .. "1"]
            end
            if chosen then
                pcall(function() chosen:Play(0.12, 1, 1) end)
            end
            proxy.current = stateName
        end

        local function update_proxy_animation(real_char, cloned_char)
            if not real_char or not cloned_char then return end
            if onyx.animation.state.is_playing then
                stop_proxy_animation()
                return
            end
            if not onyx.proxy_animation.animator then
                setup_proxy_animation(real_char, cloned_char)
            end
            local hum = cloned_char:FindFirstChildOfClass("Humanoid")
            if not hum then return end
            local state = hum:GetState()
            if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
                play_proxy_state(state == Enum.HumanoidStateType.Jumping and "Jump" or "Fall")
                return
            end
            if state == Enum.HumanoidStateType.Climbing then
                play_proxy_state("Climb")
                return
            end
            if state == Enum.HumanoidStateType.Swimming then
                play_proxy_state("Swim")
                return
            end
            local velocity = hum.RootPart and hum.RootPart.AssemblyLinearVelocity or Vector3.zero
            local speedValue = Vector2.new(velocity.X, velocity.Z).Magnitude
            if speedValue < 0.1 then
                speedValue = (hum.MoveDirection and hum.MoveDirection.Magnitude or 0) * (hum.WalkSpeed or 16)
            end
            if speedValue > 1.5 then
                play_proxy_state(speedValue > 8 and "Run" or "Walk")
            else
                play_proxy_state("Idle")
            end
        end

        local function enable_physics_animation_constraint(constraint)
            if not constraint or not constraint:IsA("AnimationConstraint") then return end
            if onyx.physics_animation_states[constraint] then return end

            local state = {
                IsKinematic = true,
                MaxForce = nil,
                MaxTorque = nil,
                LinearStrength = nil,
                AngularStrength = nil,
                LinearDamping = nil,
                AngularDamping = nil,
                Enabled = true,
            }

            pcall(function() state.IsKinematic = constraint.IsKinematic end)
            pcall(function() state.MaxForce = constraint.MaxForce end)
            pcall(function() state.MaxTorque = constraint.MaxTorque end)
            pcall(function() state.LinearStrength = constraint.LinearStrength end)
            pcall(function() state.AngularStrength = constraint.AngularStrength end)
            pcall(function() state.LinearDamping = constraint.LinearDamping end)
            pcall(function() state.AngularDamping = constraint.AngularDamping end)
            pcall(function() state.Enabled = constraint.Enabled end)
            onyx.physics_animation_states[constraint] = state

            pcall(function() constraint.Enabled = true end)
            pcall(function() constraint.IsKinematic = false end)
            pcall(function() constraint.MaxForce = math.max(tonumber(constraint.MaxForce) or 0, 100000) end)
            pcall(function() constraint.MaxTorque = math.max(tonumber(constraint.MaxTorque) or 0, 100000) end)
            pcall(function() constraint.LinearStrength = math.max(tonumber(constraint.LinearStrength) or 0, 100000) end)
            pcall(function() constraint.AngularStrength = math.max(tonumber(constraint.AngularStrength) or 0, 100000) end)
            pcall(function() constraint.LinearDamping = math.max(tonumber(constraint.LinearDamping) or 0, 1000) end)
            pcall(function() constraint.AngularDamping = math.max(tonumber(constraint.AngularDamping) or 0, 1000) end)
        end

        local function restore_physics_animation_constraints()
            for constraint, state in pairs(onyx.physics_animation_states) do
                if constraint and constraint.Parent and state then
                    pcall(function() constraint.IsKinematic = state.IsKinematic end)
                    if state.MaxForce ~= nil then pcall(function() constraint.MaxForce = state.MaxForce end) end
                    if state.MaxTorque ~= nil then pcall(function() constraint.MaxTorque = state.MaxTorque end) end
                    if state.LinearStrength ~= nil then pcall(function() constraint.LinearStrength = state.LinearStrength end) end
                    if state.AngularStrength ~= nil then pcall(function() constraint.AngularStrength = state.AngularStrength end) end
                    if state.LinearDamping ~= nil then pcall(function() constraint.LinearDamping = state.LinearDamping end) end
                    if state.AngularDamping ~= nil then pcall(function() constraint.AngularDamping = state.AngularDamping end) end
                    pcall(function() constraint.Enabled = state.Enabled end)
                end
            end
            table.clear(onyx.physics_animation_states)
        end

        local function captureTransitionPose(character)
            local poses = {}
            if not character then return poses end
            for _, joint in ipairs(character:GetDescendants()) do
                if joint:IsA("Motor6D") or joint:IsA("AnimationConstraint") then
                    poses[joint] = joint.Transform
                end
            end
            return poses
        end

        local function start_animation_loop(clone, keyframes, identifier, speed)
            local anim = onyx.animation
            local localPlayer = get_local_player()

            local target = clone

            anim.state.speed          = tonumber(speed) or 1.0
            anim.state.keyframes      = keyframes
            anim.state.is_playing     = true
            anim.state.current_url    = identifier
            anim.state.total_duration = tonumber(keyframes[#keyframes].Time) or 0
            anim.state.elapsed_time   = 0

            if anim.state.total_duration <= 0 then
                reanimDebug("PLAY", "Rejected animation " .. tostring(identifier) .. ": duration <= 0")
                API.stop_animation()
                return
            end

            restore_physics_animation_constraints()
            table.clear(anim.constraints)
            table.clear(anim.original_transforms)

            for _, descendant in ipairs(target:GetDescendants()) do
                if descendant:IsA("AnimationConstraint") then
                    local enabled = true
                    pcall(function() enabled = descendant.Enabled end)
                    if enabled then
                        local a0 = descendant.Attachment0
                        local a1 = descendant.Attachment1
                        local p0 = a0 and a0.Parent
                        local p1 = a1 and a1.Parent
                        if p1 and p1:IsA("BasePart") then
                            if onyx.physics_animation_mode then
                                enable_physics_animation_constraint(descendant)
                                reanimDebug("PHYSICS", "Physical AnimationConstraint enabled: " .. tostring(descendant.Name))
                            else
                                pcall(function() descendant.IsKinematic = true end)
                            end
                            anim.constraints[descendant.Name] = descendant
                            anim.constraints[p1.Name] = descendant
                            if p0 and p0:IsA("BasePart") then
                                anim.constraints[p0.Name] = anim.constraints[p0.Name] or descendant
                            end
                            if a1 then anim.constraints[a1.Name] = descendant end
                            if a0 then anim.constraints[a0.Name] = anim.constraints[a0.Name] or descendant end
                            anim.original_transforms[descendant] = descendant.Transform
                        end
                    end
                elseif descendant:IsA("Motor6D") then
                    local part1 = descendant.Part1
                    if part1 and part1:IsA("BasePart") then
                        anim.constraints[descendant.Name] = descendant
                        anim.constraints[part1.Name] = descendant
                        local standardByPart = {
                            LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck",
                            LeftUpperArm = "LeftShoulder", LeftLowerArm = "LeftElbow", LeftHand = "LeftWrist",
                            RightUpperArm = "RightShoulder", RightLowerArm = "RightElbow", RightHand = "RightWrist",
                            LeftUpperLeg = "LeftHip", LeftLowerLeg = "LeftKnee", LeftFoot = "LeftAnkle",
                            RightUpperLeg = "RightHip", RightLowerLeg = "RightKnee", RightFoot = "RightAnkle",
                        }
                        local standardName = standardByPart[part1.Name]
                        if standardName then anim.constraints[standardName] = descendant end
                        local part0 = descendant.Part0
                        if part0 and part0:IsA("BasePart") then
                            anim.constraints[part0.Name] = anim.constraints[part0.Name] or descendant
                        end
                        anim.original_transforms[descendant] = descendant.Transform
                    end
                end
            end

            local dataJointCount = 0
            local matchedJointCount = 0
            local missing = {}
            for _, frame in ipairs(keyframes) do
                if type(frame.Data) == "table" then
                    for jointName in pairs(frame.Data) do
                        dataJointCount = dataJointCount + 1
                        if anim.constraints[jointName] then
                            matchedJointCount = matchedJointCount + 1
                        elseif #missing < 8 then
                            missing[#missing + 1] = tostring(jointName)
                        end
                    end
                end
            end

            reanimDebug("PLAY", string.format(
                "Starting '%s' | frames=%d duration=%.3f speed=%.2f target=%s joints=%d/%d physics=%s",
                tostring(identifier), #keyframes, anim.state.total_duration,
                anim.state.speed, target and target.Name or "nil",
                matchedJointCount, dataJointCount, tostring(onyx.physics_animation_mode)
            ))

            if target then
                local root = target:FindFirstChild("HumanoidRootPart")
                if root and root:IsA("BasePart") then
                    local owner = nil
                    pcall(function() owner = root:GetNetworkOwner() end)
                    reanimDebug("NETWORK", "HumanoidRootPart network owner = " .. tostring(owner))
                end
            end
            if #missing > 0 then
                reanimDebug("JOINTS", "Unmatched animation joint names: " .. table.concat(missing, ", "))
            end
            if matchedJointCount == 0 then
                reanimDebug("ERROR", "No animation joints matched the active character rig")
                anim.state.is_playing = false
                anim.state.current_url = nil
                return "Animation Error: No keyframe joint names matched the active character rig."
            end

            if onyx.callbacks.on_play then
                pcall(onyx.callbacks.on_play, anim.state.current_url)
            end

            anim.state.blend_elapsed = 0
            anim.state.blend_from = nil
            if reanimTransitionBlend then
                local captured = anim.pending_transition_pose
                anim.state.blend_from = {}
                for _, joint in pairs(anim.constraints) do
                    if typeof(joint) == "Instance" and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
                        local pose = captured and captured[joint] or joint.Transform
                        anim.state.blend_from[joint] = pose
                        
                        joint.Transform = pose
                    end
                end
            end
            anim.pending_transition_pose = nil
            
            anim.state.last_keyframe_index = 1
            onyx.connections.animation_hb = onyx.services.run_service.Stepped:Connect(function(_time, deltaTime)
                if not anim.state.is_playing then return end
                if not target or not target.Parent then
                    API.stop_animation()
                    return
                end
                local frames = anim.state.keyframes
                local count = #frames
                if count == 0 or anim.state.total_duration <= 0 then return end
                anim.state.elapsed_time = (anim.state.elapsed_time + deltaTime * anim.state.speed) % anim.state.total_duration
                local curTime = anim.state.elapsed_time
                local index = anim.state.last_keyframe_index or 1
                local current_frame, next_frame
                if count == 1 then
                    index = 1
                    current_frame, next_frame = frames[1], frames[1]
                else
                    if index >= count then index = 1 end
                    local successor = index + 1
                    if successor < count and curTime >= frames[successor].Time and curTime < frames[successor + 1].Time then
                        index = successor
                    elseif not (curTime >= frames[index].Time and curTime < frames[index + 1].Time) then
                        local low, high, found = 1, count - 1, nil
                        while low <= high do
                            local mid = math.floor((low + high) / 2)
                            if curTime >= frames[mid].Time and curTime < frames[mid + 1].Time then
                                found = mid
                                break
                            elseif curTime < frames[mid].Time then
                                high = mid - 1
                            else
                                low = mid + 1
                            end
                        end
                        index = found or (curTime >= frames[count].Time and count or 1)
                    end
                    current_frame = frames[index]
                    next_frame = frames[index + 1] or frames[1]
                end
                anim.state.last_keyframe_index = index
                local frame_duration = next_frame.Time - current_frame.Time
                if frame_duration <= 0 then frame_duration = anim.state.total_duration end
                local alpha = math.clamp(frame_duration > 0 and (curTime - current_frame.Time) / frame_duration or 0, 0, 1)
                local transitionWeight = 1
                if anim.state.blend_from then
                    local duration = math.max(0.001, tonumber(_G._KuronamiReanimTransitionDuration) or 0.25)
                    anim.state.blend_elapsed = (anim.state.blend_elapsed or 0) + deltaTime
                    local t = math.clamp(anim.state.blend_elapsed / duration, 0, 1)
                    transitionWeight = t * t * (3 - 2 * t)
                    if t >= 1 then anim.state.blend_from = nil end
                end
                local useCatmull = reanimLinearInterpolation and reanimCatmullInterpolation and count >= 2
                local b0,b1,b2,b3
                if useCatmull then
                    local t2, t3 = alpha * alpha, alpha * alpha * alpha
                    b0 = -0.5 * t3 + t2 - 0.5 * alpha
                    b1 = 1.5 * t3 - 2.5 * t2 + 1
                    b2 = -1.5 * t3 + 2 * t2 + 0.5 * alpha
                    b3 = 0.5 * t3 - 0.5 * t2
                end
                local previous = frames[index - 1] or current_frame
                local following = frames[index + 2] or next_frame
                for jointName, initialPose in pairs(current_frame.Data or {}) do
                    local joint = anim.constraints[jointName]
                    if joint and joint.Parent and typeof(initialPose) == "CFrame" then
                        local nextPose = next_frame.Data and next_frame.Data[jointName]
                        local pose = initialPose
                        if typeof(nextPose) == "CFrame" and reanimLinearInterpolation then
                            if useCatmull then
                                local prevPose = previous.Data and previous.Data[jointName]
                                local afterPose = following.Data and following.Data[jointName]
                                prevPose = typeof(prevPose) == "CFrame" and prevPose or initialPose
                                afterPose = typeof(afterPose) == "CFrame" and afterPose or nextPose
                                local position = prevPose.Position * b0 + initialPose.Position * b1 + nextPose.Position * b2 + afterPose.Position * b3
                                pose = initialPose.Rotation:Lerp(nextPose.Rotation, alpha) + position
                            else
                                pose = initialPose:Lerp(nextPose, alpha)
                            end
                        end
                        local previousPose = anim.state.blend_from and anim.state.blend_from[joint]
                        if previousPose then pose = previousPose:Lerp(pose, transitionWeight) end
                        joint.Transform = pose
                    end
                end
            end)
        end

        local function prepare_clone_for_animation(clone)
            local hum = clone:FindFirstChildOfClass("Humanoid")
            if hum then
                local animator = hum:FindFirstChildOfClass("Animator")
                if animator then
                    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                        pcall(function() track:Stop(0) end)
                    end
                end
            end
            local animate_script = clone:FindFirstChild("Animate")
            if animate_script then
                pcall(function() animate_script.Disabled = true end)
            end
        end

        local function resolve_keyframes(data)
            if type(data) ~= "table" then return nil end
            
            if data[1] and type(data[1]) == "table" and data[1].Time then
                return data
            end
            
            local first = data[next(data)]
            if type(first) == "table" then
                if first[1] and type(first[1]) == "table" and first[1].Time then
                    return first
                end
            end
            
            for _, key in ipairs({"Keyframes", "keyframes", "data", "frames", "Data"}) do
                local v = data[key]
                if type(v) == "table" and v[1] and v[1].Time then
                    return v
                end
            end
            return nil
        end

        API.play_animation = function(url, speed)
            if not onyx.flags.reanimated then
                return "Cannot play animation — not reanimated."
            end

            local player = get_local_player()
            if typeof(player) == "string" then return player end

            local clone = API.get_clone(player)
            if not clone then return "Cannot play animation — clone not found." end

            if onyx.animation.state.is_playing and onyx.animation.state.current_url == url then
                API.stop_animation()
                return
            end

            local anim = onyx.animation
            local keyframe_data = anim.cache[url]

            if not keyframe_data then
                local success, response = pcall(game.HttpGet, game, url)
                if not success then return "Animation Error: Failed to fetch URL." end

                local loaded_fn, err = loadstring(response)
                if not loaded_fn then return "Animation Error: Invalid script from URL. " .. tostring(err) end

                local ok, data = pcall(loaded_fn)
                if not ok then return "Animation Error: Script from URL failed to execute. " .. tostring(data) end

                if typeof(data) ~= "table" then
                    return "Animation Error: Script from URL did not return a table."
                end

                anim.cache[url] = data
                keyframe_data   = data
            end

            local keyframes = resolve_keyframes(keyframe_data)
            if not keyframes then
                reanimDebug("ERROR", "URL animation returned no valid keyframes: " .. tostring(url))
                return "Animation Error: No valid keyframes found in data returned from URL: " .. url
            end

            reanimDebug("LOAD", "URL animation parsed successfully: " .. tostring(url) .. " | frames=" .. tostring(#keyframes))
            onyx.animation.pending_transition_pose = reanimTransitionBlend and captureTransitionPose(clone) or nil
            API.stop_animation(true)
            stop_proxy_animation()
            prepare_clone_for_animation(clone)
            return start_animation_loop(clone, keyframes, url, speed)
        end

        API.play_raw_animation = function(name, script_content, speed)
            if not onyx.flags.reanimated then
                return "Cannot play animation — not reanimated."
            end

            local player = get_local_player()
            if typeof(player) == "string" then return player end

            local clone = API.get_clone(player)
            if not clone then return "Cannot play animation — clone not found." end

            if onyx.animation.state.is_playing and onyx.animation.state.current_url == name then
                API.stop_animation()
                return
            end

            local anim = onyx.animation
            local keyframe_data = anim.cache[name]

            if not keyframe_data then
                local loaded_fn, err = loadstring(script_content)
                if not loaded_fn then
                    return "Animation Error: Invalid script content. " .. tostring(err)
                end

                local ok, data = pcall(loaded_fn)
                if not ok then
                    return "Animation Error: Script failed to execute. " .. tostring(data)
                end

                if typeof(data) ~= "table" then
                    return "Animation Error: Script did not return a table."
                end

                anim.cache[name] = data
                keyframe_data    = data
            end

            local keyframes = resolve_keyframes(keyframe_data)
            if not keyframes then
                reanimDebug("ERROR", "Raw animation returned no valid keyframes: " .. tostring(name))
                return "Animation Error: No valid keyframes found in data for: " .. name
            end

            reanimDebug("LOAD", "Raw animation parsed successfully: " .. tostring(name) .. " | frames=" .. tostring(#keyframes))
            onyx.animation.pending_transition_pose = reanimTransitionBlend and captureTransitionPose(clone) or nil
            API.stop_animation(true)
            stop_proxy_animation()
            prepare_clone_for_animation(clone)
            return start_animation_loop(clone, keyframes, name, speed)
        end

        API.play_keyframes = function(name, keyframes, speed)
            if not onyx.flags.reanimated then
                return "Cannot play animation — not reanimated."
            end

            local player = get_local_player()
            if typeof(player) == "string" then return player end

            local clone = API.get_clone(player)
            if not clone then return "Cannot play animation — clone not found." end

            if type(keyframes) ~= "table" then
                return "Animation Error: keyframes must be a table."
            end

            local resolved = resolve_keyframes(keyframes)
            if not resolved then
                return "Animation Error: keyframes table has no valid keyframe entries."
            end

            if onyx.animation.state.is_playing and onyx.animation.state.current_url == name then
                API.stop_animation()
                return
            end

            onyx.animation.cache[name] = keyframes
            reanimDebug("LOAD", "Direct keyframe table accepted: " .. tostring(name) .. " | frames=" .. tostring(#resolved))
            onyx.animation.pending_transition_pose = reanimTransitionBlend and captureTransitionPose(clone) or nil
            API.stop_animation(true)
            stop_proxy_animation()
            prepare_clone_for_animation(clone)
            return start_animation_loop(clone, resolved, name, speed)
        end

        API.stop_animation = function(handoff)
            if not onyx.animation.state.is_playing then
                if onyx.animation.stop_blend_connection and handoff then
                    onyx.animation.stop_blend_connection:Disconnect()
                    onyx.animation.stop_blend_connection = nil
                end
                return
            end

            if not handoff then onyx.animation.pending_transition_pose = nil end
            local stopped_url = onyx.animation.state.current_url

            if onyx.connections.animation_hb then
                onyx.connections.animation_hb:Disconnect()
                onyx.connections.animation_hb = nil
            end

            if onyx.animation.stop_blend_connection then
                onyx.animation.stop_blend_connection:Disconnect()
                onyx.animation.stop_blend_connection = nil
            end
            onyx.animation.stop_blend_generation = (onyx.animation.stop_blend_generation or 0) + 1
            if not handoff then
                local player = get_local_player()
                local clone = typeof(player) ~= "string" and API.get_clone(player) or nil
                if clone and clone.Parent then
                    local joints, seen = {}, {}
                    for _, joint in pairs(onyx.animation.constraints) do
                        if typeof(joint) == "Instance" and joint.Parent and not seen[joint]
                            and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then
                            seen[joint] = true
                            joints[#joints + 1] = {joint=joint, from=joint.Transform}
                        end
                    end
                    local function resumeDefaultAnimate()
                        if not clone.Parent then return end
                        for _, item in ipairs(joints) do
                            if item.joint.Parent then pcall(function() item.joint.Transform = CFrame.identity end) end
                        end
                        local humanoid = clone:FindFirstChildOfClass("Humanoid")
                        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
                        if animator then
                            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                                pcall(function() track:Stop(0.12) end)
                            end
                        end
                        local animate = clone:FindFirstChild("Animate")
                        if animate then
                            pcall(function() animate.Disabled = true end)
                            task.defer(function()
                                if animate.Parent then pcall(function() animate.Disabled = false end) end
                            end)
                        end
                    end
                    if reanimTransitionBlend and #joints > 0 then
                        local generation = onyx.animation.stop_blend_generation
                        local elapsed = 0
                        local duration = math.max(0.001, tonumber(_G._KuronamiReanimTransitionDuration) or 0.25)
                        onyx.animation.stop_blend_connection = onyx.services.run_service.Stepped:Connect(function(_, dt)
                            if onyx.animation.stop_blend_generation ~= generation or not clone.Parent then
                                if onyx.animation.stop_blend_connection then
                                    onyx.animation.stop_blend_connection:Disconnect()
                                    onyx.animation.stop_blend_connection = nil
                                end
                                return
                            end
                            elapsed = elapsed + dt
                            local t = math.clamp(elapsed / duration, 0, 1)
                            local weight = t*t*(3-2*t)
                            for _, item in ipairs(joints) do
                                if item.joint.Parent then
                                    item.joint.Transform = item.from:Lerp(CFrame.identity, weight)
                                end
                            end
                            if t >= 1 then
                                if onyx.animation.stop_blend_connection then
                                    onyx.animation.stop_blend_connection:Disconnect()
                                    onyx.animation.stop_blend_connection = nil
                                end
                                resumeDefaultAnimate()
                            end
                        end)
                    else
                        resumeDefaultAnimate()
                    end
                end
            end

            restore_physics_animation_constraints()
            table.clear(onyx.animation.original_transforms)
            table.clear(onyx.animation.constraints)
            stop_proxy_animation()

            if not handoff then
            local localPlayer = get_local_player()
            if typeof(localPlayer) ~= "string" then
                local realChar = onyx.real_chars[localPlayer]
                if realChar and realChar.Parent then
                    local realAnimate = realChar:FindFirstChild("Animate")
                    if realAnimate then
                        pcall(function() realAnimate.Disabled = true end)
                        task.defer(function()
                            if realAnimate and realAnimate.Parent then
                                pcall(function() realAnimate.Disabled = false end)
                            end
                        end)
                    end
                end
            end

            end

            onyx.animation.state = {
                is_playing     = false,
                current_url    = nil,
                speed          = 1.0,
                keyframes      = nil,
                total_duration = 0,
                elapsed_time   = 0,
            }

            reanimDebug("STOP", "Stopped animation: " .. tostring(stopped_url))
            if onyx.callbacks.on_stop then
                pcall(onyx.callbacks.on_stop, stopped_url)
            end
        end

                API.reanimate = function(bool, remote, args)
        	if bool ~= true and bool ~= false then
        		return ("bad argument #1 to 'reanimate' (boolean expected, got %s)"):format(typeof(bool));
        	end;
        	if onyx.flags.is_processing then
        		return "Busy processing reanimation request, please wait.";
        	end;
        	onyx.flags.is_processing = true;
        	local success, result = pcall(function()
        		return API._reanimate_internal(bool, remote, args)
        	end)
        	onyx.flags.is_processing = false;
        	if not success then
        		return "Reanimation error: " .. tostring(result);
        	end
        	return result;
        end;

        local function preserveCameraAfterCharacterSwap(humanoid, savedCFrame, savedCameraType, duration)
            if reanimCameraGuard then
                safeDisconnect(reanimCameraGuard)
                reanimCameraGuard = nil
            end
            local camera = workspace.CurrentCamera
            if not camera or not humanoid or not humanoid.Parent then return end
            local holdUntil = os.clock() + (duration or 0.65)
            reanimCameraGuard = onyx.services.run_service.RenderStepped:Connect(function()
                local currentCamera = workspace.CurrentCamera
                if not currentCamera or not humanoid or not humanoid.Parent then
                    safeDisconnect(reanimCameraGuard)
                    reanimCameraGuard = nil
                    return
                end
                pcall(function() currentCamera.CameraSubject = humanoid end)

                if os.clock() >= holdUntil then
                    safeDisconnect(reanimCameraGuard)
                    reanimCameraGuard = nil
                    if savedCameraType then pcall(function() currentCamera.CameraType = savedCameraType end) end
                end
            end)
        end

        API._reanimate_internal = function(bool, remote, args)
        	local player = get_local_player();
        	if typeof(player) == "string" then return player end;

        	local is_local_event = false;
        	if not remote then
        		local game_remote, game_args, is_local = get_game_ragdoll_info(bool);
        		if game_remote then
        			remote = game_remote;
        			args = game_args;
        			is_local_event = is_local;
        		end;
        	end;

        	if bool then
        		if onyx.flags.reanimated then
        			return "Already reanimated.";
        		end;
        		local real_char = get_char(player);
                if typeof(real_char) == "string" then return real_char end;
        		if not real_char:FindFirstChild("Humanoid") then
        			return "Real character is missing a Humanoid.";
        		end;
        		real_char.Humanoid.RequiresNeck = false;
        		real_char.Humanoid.BreakJointsOnDeath = false;
        		local real_hrp = real_char:FindFirstChild("HumanoidRootPart")
        		if not real_hrp then
        			return "Real character is missing a HumanoidRootPart, cannot reanimate.";
        		end
        		onyx.real_chars[player] = real_char;
        		local cloned_char = clone_char(real_char);
                if typeof(cloned_char) == "string" then return cloned_char end;
        		if not cloned_char:FindFirstChild("Humanoid") then
        			return "Cloned character failed to create or is missing a Humanoid.";
        		end;
        		onyx.clones[player] = cloned_char;
        		set_model_transparency(cloned_char, 1);

        		for _, desc in ipairs(real_char:GetDescendants()) do
        			if desc:IsA("BillboardGui") or desc:IsA("SurfaceGui") then
        				desc:Destroy();
        			end
        		end
		
        		local saved_gui_states = {};
        		local player_gui = player:FindFirstChildWhichIsA("PlayerGui");
        		if player_gui then
        			for _, gui in player_gui:GetChildren() do
        				if gui:IsA("ScreenGui") then
        					saved_gui_states[gui] = gui.ResetOnSpawn;
        					gui.ResetOnSpawn = false;
        				end;
        			end;
        		end;
        		local cameraBeforeSwap = workspace.CurrentCamera

        		local savedCameraCFrame = cameraBeforeSwap and cameraBeforeSwap.CFrame or nil

        		local savedCameraType = cameraBeforeSwap and cameraBeforeSwap.CameraType or nil

        		local clonedHumanoid = cloned_char:FindFirstChildOfClass("Humanoid")

                reanimExpectedCharacter = cloned_char
                if clonedHumanoid and workspace.CurrentCamera then
                    pcall(function() workspace.CurrentCamera.CameraSubject = clonedHumanoid end)
                end
                player.Character = cloned_char;

        		if clonedHumanoid then

        			preserveCameraAfterCharacterSwap(clonedHumanoid, savedCameraCFrame, savedCameraType, 0.75)

        		end
				local animate_script = cloned_char:FindFirstChild("Animate");

                if animate_script then
                    pcall(function() animate_script.Disabled = true end)
                    task.defer(function()
                        if animate_script and animate_script.Parent then
                            pcall(function() animate_script.Disabled = false end)
                        end
                    end)
                end;
        		task.spawn(function()
        			task.wait();
        			if player_gui then
        				for gui, state in pairs(saved_gui_states) do
        					if gui and gui.Parent then
        						gui.ResetOnSpawn = state;
        					end;
        				end;
        			end;
        		end);
                
                local syncReal, syncClone, syncDirty = {}, {}, true
                local syncRealJoints, syncCloneJoints = {}, {}
                local function markSyncDirty() syncDirty = true end
                onyx.connections.sync_real_added = real_char.DescendantAdded:Connect(markSyncDirty)
                onyx.connections.sync_real_removed = real_char.DescendantRemoving:Connect(markSyncDirty)
                onyx.connections.sync_clone_added = cloned_char.DescendantAdded:Connect(markSyncDirty)
                onyx.connections.sync_clone_removed = cloned_char.DescendantRemoving:Connect(markSyncDirty)
                onyx.connections.hb = onyx.services.run_service.Heartbeat:Connect(function()
                    if not real_char or not real_char.Parent or not cloned_char or not cloned_char.Parent then
                        API.reanimate(false, remote, args)
                        return
                    end
                    if syncDirty then
                        syncDirty = false
                        table.clear(syncReal)
                        table.clear(syncClone)
                        table.clear(syncRealJoints)
                        table.clear(syncCloneJoints)
                        
                        local realJoints = {}
                        for _, object in ipairs(real_char:GetDescendants()) do
                            if object:IsA("Motor6D") or object:IsA("AnimationConstraint") then
                                realJoints[object.Name] = object
                            end
                        end
                        for _, cloneJoint in ipairs(cloned_char:GetDescendants()) do
                            if cloneJoint:IsA("Motor6D") or cloneJoint:IsA("AnimationConstraint") then
                                local realJoint = realJoints[cloneJoint.Name]
                                if realJoint and realJoint.ClassName == cloneJoint.ClassName then
                                    syncRealJoints[#syncRealJoints + 1] = realJoint
                                    syncCloneJoints[#syncCloneJoints + 1] = cloneJoint
                                end
                            end
                        end
                        for _, part in ipairs(real_char:GetChildren()) do
                            if part:IsA("BasePart") then
                                local counterpart = cloned_char:FindFirstChild(part.Name)
                                if counterpart and counterpart:IsA("BasePart") then
                                    syncReal[#syncReal + 1] = part
                                    syncClone[#syncClone + 1] = counterpart
                                end
                            end
                        end
                    end

                    if onyx.animation.state.is_playing then
                        for i = 1, #syncRealJoints do
                            local joint, counterpart = syncRealJoints[i], syncCloneJoints[i]
                            if joint.Parent and counterpart.Parent then
                                joint.Transform = counterpart.Transform
                            else
                                syncDirty = true
                            end
                        end
                    end
                    for i = 1, #syncReal do
                        local part, counterpart = syncReal[i], syncClone[i]
                        if part.Parent and counterpart.Parent then
                            part.CFrame = counterpart.CFrame
                            part.AssemblyLinearVelocity = Vector3.zero
                        else
                            syncDirty = true
                        end
                    end
                end)
        		local real_humanoid = real_char.Humanoid;
        		local cloned_humanoid = clonedHumanoid or cloned_char:FindFirstChildOfClass("Humanoid");
        		onyx.connections.died = real_humanoid.Died:Connect(function()
        			API.reanimate(false, remote, args);
        		end);
        		onyx.connections.real_char_child_removed = real_char.ChildRemoved:Connect(function(child)
        			if child == real_humanoid or child == real_hrp then
        				API.reanimate(false, remote, args);
        			end;
        		end);
        		onyx.connections.clone_char_child_removed = cloned_char.ChildRemoved:Connect(function(child)
        			if child == cloned_humanoid then
        				API.reanimate(false, remote, args);
        			end;
        		end);
        		onyx.connections.clone_died = cloned_humanoid.Died:Connect(function()
        			local current_real_humanoid = real_char and real_char:FindFirstChild("Humanoid");
        			if current_real_humanoid and current_real_humanoid.Health > 0 then
        				current_real_humanoid.Health = 0;
        			else
        				API.reanimate(false, remote, args);
        			end;
        		end);
        		onyx.connections.character_removing = player.CharacterRemoving:Connect(function(character_being_removed)
        			if character_being_removed == cloned_char or character_being_removed == real_char then
        				API.reanimate(false, remote, args);
        			end;
        		end);
        		if remote then
        			local err = fire_remote(remote, is_local_event, unpack(args or {}));
                    if err then return err end;
        		end;
        		onyx.flags.reanimated = true;
        	else
        		if not onyx.flags.reanimated then
        			return;
        		end;
                API.stop_animation();
        		if remote then
        			local err = fire_remote(remote, is_local_event, unpack(args or {}));
                    if err then return err end;
        		end;
        		for key, connection in pairs(onyx.connections) do
        			if connection then
        				connection:Disconnect();
        				onyx.connections[key] = nil;
        			end;
        		end;
                
                local cloned_char = onyx.clones[player]
                local real_char = onyx.real_chars[player];
        		if real_char and real_char.Parent then
        			local cameraBeforeSwap = workspace.CurrentCamera
        			local savedCameraCFrame = cameraBeforeSwap and cameraBeforeSwap.CFrame or nil
        			local savedCameraType = cameraBeforeSwap and cameraBeforeSwap.CameraType or nil
        			set_model_transparency(real_char, 0);
        			local hrp = real_char:FindFirstChild("HumanoidRootPart");
        			if hrp then
        				hrp.Transparency = 1;
        			end;
        			local saved_gui_states = {};
        			local player_gui = player:FindFirstChildWhichIsA("PlayerGui");
        			if player_gui then
        				for _, gui in player_gui:GetChildren() do
        					if gui:IsA("ScreenGui") then
        						saved_gui_states[gui] = gui.ResetOnSpawn;
        						gui.ResetOnSpawn = false;
        					end;
        				end;
        			end;
        			local realHumanoid = real_char:FindFirstChildOfClass("Humanoid")

        			reanimExpectedCharacter = real_char

            if realHumanoid and workspace.CurrentCamera then
                pcall(function() workspace.CurrentCamera.CameraSubject = realHumanoid end)
            end
        			player.Character = real_char;

        			if realHumanoid then

        				preserveCameraAfterCharacterSwap(realHumanoid, savedCameraCFrame, savedCameraType, 0.45)

        			end

                    local animator = real_char:FindFirstChild("Humanoid") and real_char.Humanoid:FindFirstChild("Animator");
                    if animator then
                        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                            track:Stop();
                        end
                    end

                    local animate_script = real_char:FindFirstChild("Animate");
        			if animate_script and animate_script:IsA("LocalScript") then
        				animate_script.Disabled = true;
        				task.wait();
        				animate_script.Disabled = false;
        			end;
        			task.spawn(function()
        				task.wait();
        				if player_gui then
        					for gui, state in pairs(saved_gui_states) do
        						if gui and gui.Parent then
        							gui.ResetOnSpawn = state;
        						end;
        					end;
        				end;
        			end);
        		end;
                if cloned_char and cloned_char.Parent then
                    cloned_char:Destroy()
                end
                onyx.clones[player] = nil
                onyx.flags.reanimated = false;
        	end;
        end;

        API.play_animation = function(url, speed)
            if not onyx.flags.reanimated then
                return "Cannot play animation, not reanimated.";
            end
    
            local player = get_local_player();
            if typeof(player) == "string" then return player end;
    
            local clone_char = API.get_clone(player);
            if not clone_char then 
                return "Cannot play animation, clone character not found.";
            end
    
            if onyx.animation.state.is_playing and onyx.animation.state.current_url == url then
                API.stop_animation();
                return;
            end
    
            API.stop_animation();
    
            local clone_anim_controller = clone_char:FindFirstChildOfClass("Humanoid") or clone_char:FindFirstChildOfClass("AnimationController")
            if clone_anim_controller then
                for _, track in ipairs(clone_anim_controller:GetPlayingAnimationTracks()) do
                    track:Stop()
                end
            end
            local clone_animate_script = clone_char:FindFirstChild("Animate")
            if clone_animate_script then
                clone_animate_script.Disabled = true
            end
    
            local anim = onyx.animation;
            anim.state.speed = tonumber(speed) or 1.0;

            local keyframe_data = anim.cache[url];
            if not keyframe_data then
                local response
                if url:sub(1, 4) == "http" then
                    local cache_path
                    if isfolder and makefolder and isfile and readfile and writefile then
                        if not isfolder(REANIM_CACHE_FOLDER) then
                            reanimEnsureFolder(REANIM_CACHE_FOLDER)
                        end
                        local safe_name = url:match("([^/]+)$") or "unknown.lua"
                        safe_name = safe_name:gsub("%%20", "_"):gsub("%%27", "")
                        cache_path = REANIM_CACHE_FOLDER .. "/" .. safe_name
                    end
            
                    if cache_path and isfile(cache_path) then
                        local success, file_res = pcall(readfile, cache_path)
                        if success then
                            response = file_res
                        end
                    end
            
                    if not response then
                        local success, http_res = pcall(game.HttpGet, game, url);
                        if not success then return "Animation Error: Failed to fetch URL." end
                        response = http_res
                
                        if cache_path then
                            pcall(writefile, cache_path, response)
                        end
                    end
                else
                    if type(readfile) == "function" then
                        local success, file_res = pcall(readfile, url)
                        if not success then return "Animation Error: Failed to read local file." end
                        response = file_res
                    else
                        return "Animation Error: Cannot load local file (readfile not supported)."
                    end
                end

            local is_custom_format = false
            if response:match("{Time%s*=") then
                local frames = {}
                for t_str, data_block in response:gmatch("{Time%s*=%s*([%d%.]+),%s*Data%s*=%s*{(.-)}}") do
                    local t_val = tonumber(t_str)
                    local frame_data = {}
                    for part, args in data_block:gmatch('%["([^"]+)"%]%s*=%s*CFrame%.new%(([^%)]+)%)') do
                        local n = {}
                        for num in args:gmatch("([^,%s]+)") do
                            table.insert(n, tonumber(num))
                        end
                        if #n == 12 then
                            frame_data[part] = CFrame.new(n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11], n[12])
                        end
                    end
                    table.insert(frames, {Time = t_val, Data = frame_data})
                end
                if #frames > 0 then
                    is_custom_format = true
                    local anim_name = url:match("([^/\\]+)%.lua$") or "CustomAnim"
                    keyframe_data = {[anim_name] = frames}
                end
            end

            if not is_custom_format then
                local loaded_fn, err = loadstring(response);
                if not loaded_fn then return "Animation Error: Invalid script from URL. " .. tostring(err) end;
                local success, data = pcall(loaded_fn)
                if not success then return "Animation Error: Script from URL failed to execute. " .. tostring(data) end
                keyframe_data = data;
            end

            if typeof(keyframe_data) ~= "table" then return "Animation Error: Script from URL did not return a table." end;
    
            anim.cache[url] = keyframe_data;
            end

            local keyframes = keyframe_data[next(keyframe_data)];
        	if not keyframes or #keyframes == 0 then
        		return "No keyframes array found for animation URL: " .. url;
        	end

            anim.state.keyframes = keyframes;

            table.clear(anim.joints);
            table.clear(anim.original_motor_c0s);
            local real_char = get_char(player)
    
            local constraints = ""

            for _, descendant in ipairs(clone_char:GetDescendants()) do
                if descendant:IsA("JointInstance") then
                    if descendant.Part1 then
                        anim.joints[descendant.Part1.Name] = descendant;
                    else
                        anim.joints[descendant.Name] = descendant;
                    end
                    if descendant:IsA("Motor6D") or descendant:IsA("Motor") or descendant:IsA("Weld") then
                        anim.original_motor_c0s[descendant] = descendant.C0;
                    end
                elseif descendant:IsA("Bone") then
                    anim.joints[descendant.Name] = descendant;
                    anim.original_motor_c0s[descendant] = descendant.Transform;
                elseif descendant:IsA("AnimationConstraint") then
                    if descendant.Part1 then
                        anim.joints[descendant.Part1.Name] = descendant;
                    else
                        anim.joints[descendant.Name] = descendant;
                    end
                    anim.original_motor_c0s[descendant] = descendant.Transform;
                end
            end

            local found_joints = 0
            local required_joints = 0

            for partName, _ in pairs(keyframes[1].Data) do
                required_joints = required_joints + 1
                if anim.joints[partName] then found_joints = found_joints + 1 end
            end
    
            if found_joints == 0 then
                return "Animation Error: NO JOINTS MATCH! Are you using an R6 avatar for an R15 animation? Or did another script break your joints?"
            end

            anim.state.is_playing = true;
            anim.state.current_url = url;
            anim.state.total_duration = keyframes[#keyframes].Time;
        	if anim.state.total_duration <= 0 then API.stop_animation(); return end;
	
        	anim.state.elapsed_time = 0;

        	if onyx.callbacks.on_play then
        		pcall(onyx.callbacks.on_play, anim.state.current_url)
        	end
	
        	onyx.connections.animation_hb = onyx.services.run_service.Stepped:Connect(function(time, deltaTime)
        		if not anim.state.is_playing then return end;
		
        		anim.state.elapsed_time = (anim.state.elapsed_time + (deltaTime * anim.state.speed)) % anim.state.total_duration;
		
        		local current_frame, next_frame;
        		for i = 1, #anim.state.keyframes - 1 do
        			if anim.state.elapsed_time >= anim.state.keyframes[i].Time and anim.state.elapsed_time < anim.state.keyframes[i+1].Time then
        				current_frame = anim.state.keyframes[i];
        				next_frame = anim.state.keyframes[i+1];
        				break;
        			end
        		end
        		if not current_frame then
        			current_frame = anim.state.keyframes[#anim.state.keyframes];
        			next_frame = anim.state.keyframes[1];
        		end
		
        		local frame_duration = next_frame.Time - current_frame.Time;
        		if frame_duration <= 0 then frame_duration = anim.state.total_duration end;

        		local alpha = (frame_duration > 0) and (anim.state.elapsed_time - current_frame.Time) / frame_duration or 0;
        		alpha = math.clamp(alpha, 0, 1)

        		for partName, pose_cframe in pairs(current_frame.Data) do
                    local motor = anim.joints[partName];
                    if motor then
                        local next_pose_cframe = next_frame.Data and next_frame.Data[partName];

                        if next_pose_cframe then
                            motor.Transform = pose_cframe:Lerp(next_pose_cframe, alpha);
                        else
                            motor.Transform = pose_cframe;
                        end
                    end
        		end
        	end);
        end;

        API.set_animation_speed = function(speed)
            onyx.animation.state.speed = tonumber(speed) or 1.0
        end

        API.on_animation_play = function(callback)
            if type(callback) == "function" then
                onyx.callbacks.on_play = callback
            end
        end

        API.on_animation_stop = function(callback)
            if type(callback) == "function" then
                onyx.callbacks.on_stop = callback
            end
        end

        API.is_animation_playing = function()
            return onyx.animation.state.is_playing, onyx.animation.state.current_url
        end

        API.is_reanimated = function()
            return onyx.flags.reanimated
        end

        API.get_clone = function(player)
            player = player or get_local_player()
            if typeof(player) == "string" then return nil end
            return onyx.clones[player]
        end

        API.get_real_character = function(player)
            player = player or get_local_player()
            if typeof(player) == "string" then return nil end
            return onyx.real_chars[player]
        end

        ReanimateAPI = API
        return API
    end

    function ensureLoaded()
        if apiLoaded then return api end

        local ok, result = pcall(buildEmbeddedReanim)
        if ok and result then
            apiLoaded = true
            api = result
            pcall(function()
                api.on_animation_play(function()
                    
                end)
                api.on_animation_stop(function()
                    playingName = nil
                    task.defer(function()
                        if refreshPlaying then refreshPlaying() end
                    end)
                end)
            end)
            return api
        end

        api = nil
        apiLoaded = false
        warn("[Kuronami] Embedded reanimation source failed: " .. tostring(result))
        return nil
    end

    function disable()
        if state ~= "on" then return end
        state = "turning_off"
        stopStateEngine()
        task.spawn(function()
            if api then
                pcall(function() api.stop_animation() end)
                task.wait()
                pcall(function() api.reanimate(false) end)
            end
            state = "off"
            playingName = nil
            updateToggle()
            setStatus("Reanimation disabled", "normal")
        end)
    end

    function enable()
        if state ~= "off" then return end
        state = "turning_on"
        setStatus("Loading reanimation...", "normal")
        task.spawn(function()
            local loaded = ensureLoaded()
            if not loaded then
                state = "off"
                updateToggle()
                setStatus("Could not load reanimation", "error")
                return
            end
            local ok, result = pcall(function()
                return loaded.reanimate(true)
            end)
            if not ok or result ~= nil then
                state = "off"
                updateToggle()
                setStatus("Reanimation failed", "error")
                warn("[Kuronami] reanimate(true): " .. tostring(result))
                pcall(function() loaded.reanimate(false) end)
                return
            end
            task.wait()
            local ready = false
            for _ = 1, 20 do
                local clone = loaded.get_clone and loaded.get_clone(LocalPlayer) or nil
                if clone and clone.Parent then
                    ready = true
                    break
                end
                task.wait(0.05)
            end
            if not ready then
                state = "off"
                updateToggle()
                setStatus("Reanimation clone did not initialize", "error")
                pcall(function() loaded.reanimate(false) end)
                return
            end
            local apiStateOk, apiState = pcall(function()
                return loaded.is_reanimated and loaded.is_reanimated()
            end)
            if apiStateOk and apiState == false then
                state = "off"
                updateToggle()
                setStatus("Reanimation failed to stay enabled", "error")
                warn("[Kuronami] reanimation backend reported OFF after initialization")
                pcall(function() loaded.reanimate(false) end)
                return
            end
            state = "on"
            updateToggle()
            setStatus("Reanimation enabled", "normal")
            if startStateEngine then startStateEngine() end
        end)
    end

    function toggle()
        if state == "turning_on" or state == "turning_off" then return end
        if isOn() then disable() else enable() end
    end

    function playEntry(entry)
        if not isOn() then
            setStatus("Turn reanimation on first", "error")
            return false
        end
        local loaded = api or ensureLoaded()
        if not loaded then
            setStatus("Kuronami reanimation is unavailable", "error")
            return false
        end
        if type(entry) ~= "table" then
            setStatus("Invalid animation entry", "error")
            return false
        end

        if entry.mode == "lazyfile" then
            setStatus("Reading animation: " .. tostring(entry._name or "file"), "normal")
            task.wait()
            local raw = readTextFile(entry.sourceFile)
            if not raw then
                setStatus("Cannot read animation file: " .. tostring(entry.sourceFile), "error")
                return false
            end
            task.wait()
            local ext = tostring(entry.sourceFile):match("%.[^%.]+$") or ".lua"
            local okParse, frames, parseErr = pcall(parseAnimationSource, raw, ext)
            if not okParse or type(frames) ~= "table" then
                local reason = okParse and parseErr or frames
                setStatus("Animation parse failed: " .. tostring(reason):sub(1, 110), "error")
                warn("[Kuronami Reanim] Failed to parse " .. tostring(entry.sourceFile) .. ": " .. tostring(reason))
                return false
            end
            entry.kfData = frames
            entry.duration = animationDuration(frames)
            entry.mode = "table"
            entry.rawSrc = nil
            task.wait()
        end

        local identifier = entry._animId or entry.url or entry._name or "Custom"
        local now = os.clock()
        reanimDebug("REQUEST", "Play requested: " .. tostring(entry._name or identifier) .. " | mode=" .. tostring(entry.mode))

        if not stateEngineInvoking then
            stateManualToken = (stateManualToken or 0) + 1
            stateResumeToken = (stateResumeToken or 0) + 1
            stateManualOverride = true
            stateManualLastPlayAt = now
            if stateEngineActiveAnimation then
                pcall(function() loaded.stop_animation() end)
                stateEngineActiveAnimation = nil
            end
        end

        local okPlaying, isPlaying, playingId = pcall(function()
            return loaded.is_animation_playing()
        end)

        if okPlaying and isPlaying and playingId == identifier then
            lastPlayRequestId = identifier
            lastPlayRequestAt = now
            pcall(function() loaded.stop_animation() end)
            playingName = nil
            stateManualLastPlayAt = now
            stateManualOverride = true
            stateEngineActiveAnimation = nil
            stateEngineLastMovementState = nil
            stateResumeToken = (stateResumeToken or 0) + 1
            setStatus("Animation stopped", "normal")
            scheduleStateResume(stateResumeDelay)
            return true
        end

        local ok, result
        if entry.mode == "table" and type(entry.kfData) == "table" and loaded.play_keyframes then
            ok, result = pcall(function()
                return loaded.play_keyframes(identifier, entry.kfData)
            end)
        elseif entry.mode == "raw" and type(entry.rawSrc) == "string" and loaded.play_raw_animation then
            ok, result = pcall(function()
                return loaded.play_raw_animation(identifier, entry.rawSrc)
            end)
        elseif entry.mode == "url" and type(entry.url) == "string" and entry.url:match("^https?://") then
            ok, result = pcall(function()
                return loaded.play_animation(entry.url)
            end)
        else
            setStatus("Unsupported animation format", "error")
            return false
        end

        lastPlayRequestId = identifier
        lastPlayRequestAt = now

        if not ok then
            setStatus("Animation failed to play", "error")
            warn("[Kuronami] animation playback: " .. tostring(result))
            return false
        end
        if result ~= nil then
            setStatus("Animation failed: " .. tostring(result), "error")
            warn("[Kuronami] animation playback: " .. tostring(result))
            return false
        end

        if loaded.set_animation_speed then
            pcall(function() loaded.set_animation_speed(speed) end)
        end
        playingName = entry._name or entry.url or identifier
        if refreshPlaying then refreshPlaying() end
        recordRecentAnimation(entry)
        setStatus("Playing " .. tostring(playingName), "normal")
        return true
    end

    function playUrl(url, name)
        if type(url) ~= "string" or not url:match("^https?://") then
            setStatus("Enter a valid animation URL", "error")
            return false
        end
        return playEntry({
            mode = "url",
            url = url,
            _animId = url,
            _name = name or url,
        })
    end

    function stopAnimation()
        if api then pcall(function() api.stop_animation() end) end
        playingName = nil
        stateManualLastPlayAt = os.clock()
        stateManualOverride = false
        stateEngineActiveAnimation = nil
        stateEngineLastMovementState = nil
        stateResumeToken = (stateResumeToken or 0) + 1
        setStatus("Animation stopped", "normal")
        if refreshPlaying then refreshPlaying() end
        scheduleStateResume(stateResumeDelay)
    end

    function animationEntryId(entry, fallbackName)
        if type(entry) ~= "table" then return tostring(fallbackName or "") end
        return tostring(entry._animId or entry.url or entry.sourceFile or entry._name or fallbackName or "")
    end

    function isAnimationFavorite(name, entry)
        local id = animationEntryId(entry, name)
        return favorites[id] == true or favorites[name] == true
    end

    function toggleAnimationFavorite(name, entry)
        local id = animationEntryId(entry, name)
        if favorites[id] then
            favorites[id] = nil
        elseif favorites[name] then
            favorites[name] = nil
            favorites[id] = true
        else
            favorites[id] = true
        end
        saveFavs()
    end

    function getAnimationBind(entry, name)
        return animationKeybinds[animationEntryId(entry, name)]
    end

    function getKeybindOwner(keyName, excludeAnimationId)
        if not keyName or keyName == "" or keyName == "Unknown" then return nil end

        if type(CONFIG) == "table" then
            if CONFIG.MinimizeKey == keyName then
                return "Minimize UI"
            end
            if CONFIG.CommandBarKey == keyName then
                return "Control Bar"
            end
        end

        for animId, boundKey in pairs(animationKeybinds) do
            if boundKey == keyName and animId ~= excludeAnimationId then
                local displayName = tostring(animId)
                if type(library) == "table" then
                    for name, url in pairs(library) do
                        if tostring(url) == tostring(animId) then
                            displayName = tostring(name)
                            break
                        end
                    end
                end
                if type(customAnimations) == "table" then
                    for name, entry in pairs(customAnimations) do
                        if type(entry) == "table" and tostring(animationEntryId(entry, name)) == tostring(animId) then
                            displayName = tostring(name)
                            break
                        end
                    end
                end
                return displayName
            end
        end

        for key, boundSpeed in pairs(speedKeybinds) do
            if key == keyName then
                return "Speed " .. tostring(boundSpeed) .. "x"
            end
        end

        local limbNames = {
            Toggle = "Limb Toggle",
            Extend = "Limb Extend",
            Retract = "Limb Retract",
        }
        for action, boundKey in pairs(limbKeybinds) do
            if boundKey == keyName then
                return limbNames[action] or ("Limb " .. tostring(action))
            end
        end

        return nil
    end

    Reanim.GetKeybindOwner = getKeybindOwner

    function setAnimationBind(entry, name, keyName)
        local id = animationEntryId(entry, name)
        if id == "" then return end
        if keyName and keyName ~= "" then
            local owner = getKeybindOwner(keyName, id)
            if owner then
                showPillNotification(tostring(keyName) .. " is already binded to " .. tostring(owner) .. ". Nothing changed.", false)
                return false
            end
            animationKeybinds[id] = keyName
        else
            animationKeybinds[id] = nil
        end
        saveReanimAnimationBinds()
        if buildAnimationBinds then buildAnimationBinds() end
        return true
    end

    function beginAnimationBind(entry, name, button)
        local existingKey = getAnimationBind(entry, name)

        if existingKey then
            if animationBindListening and animationBindListening.button == button then
                animationBindListening = nil
            end
            setAnimationBind(entry, name, nil)
            button.Text = "Bind"
            button.TextColor3 = COLORS.Muted
            showPillNotification("Unbinded " .. tostring(name) .. " from " .. tostring(existingKey) .. ".", true)
            saveReanimAnimationBinds()
            if buildFavorites then buildFavorites() end
            return
        end

        if animationBindListening and animationBindListening.button == button then
            animationBindListening = nil
            button.Text = "Bind"
            button.TextColor3 = COLORS.Muted
            return
        end

        animationBindListening = {entry = entry, name = name, button = button}
        button.Text = "Press key"
        button.TextColor3 = COLORS.OceanBright
    end

    function jsonEncode(data)
        local ok, raw = pcall(function() return SERVICES.HttpService:JSONEncode(data) end)
        return ok and raw or nil
    end

    function jsonDecode(raw)
        local ok, data = pcall(function() return SERVICES.HttpService:JSONDecode(raw) end)
        return ok and data or nil
    end

    function writeJsonFile(path, data)
        if type(writefile) ~= "function" then return false end
        local raw = jsonEncode(data)
        if not raw then return false end
        return pcall(writefile, path, raw)
    end

    function readJsonFile(path)
        if type(readfile) ~= "function" or type(isfile) ~= "function" then return nil end
        local exists = false
        pcall(function() exists = isfile(path) end)
        if not exists then return nil end
        local ok, raw = pcall(readfile, path)
        if not ok or type(raw) ~= "string" or raw == "" then return nil end
        return jsonDecode(raw)
    end

    function ensureReanimDataFolder()
        if type(makefolder) ~= "function" then return false end
        local rootOk = reanimEnsureFolder(KURONAMI_PATHS.Root)
        local dataOk = reanimEnsureFolder(REANIM_DATA_FOLDER)
        return rootOk and dataOk
    end

    function readTextFile(path)
        if type(readfile) ~= "function" or type(isfile) ~= "function" then return nil end
        local exists = false
        pcall(function() exists = isfile(path) end)
        if not exists then return nil end
        local ok, raw = pcall(readfile, path)
        if ok and type(raw) == "string" and raw ~= "" then return raw end
        return nil
    end

    function writeTextFile(path, raw)
        if type(writefile) ~= "function" or type(raw) ~= "string" then return false end
        local ok = pcall(writefile, path, raw)
        return ok
    end

    function resolveReanimFilePath(fileName)
        local normalized = tostring(fileName or ""):gsub("\\", "/")
        normalized = normalized:gsub("^%./", "")
        local lower = normalized:lower()
        local newCachePrefix = "kuronamianimcache/"
        local newCacheAt = lower:find(newCachePrefix, 1, true)
        if newCacheAt then
            local remainder = normalized:sub(newCacheAt + #newCachePrefix)
            return REANIM_CACHE_FOLDER .. "/" .. remainder
        end
        local oldCachePrefix = "zenanimcache/"
        local oldCacheAt = lower:find(oldCachePrefix, 1, true)
        if oldCacheAt then
            local remainder = normalized:sub(oldCacheAt + #oldCachePrefix)
            return REANIM_CACHE_FOLDER .. "/" .. remainder
        end
        local newPrefix = REANIM_DATA_FOLDER:lower() .. "/"
        if lower:sub(1, #newPrefix) == newPrefix then return normalized end
        local oldPrefix = "kuronamireanimdata/"
        local oldAt = lower:find(oldPrefix, 1, true)
        if oldAt then
            local remainder = normalized:sub(oldAt + #oldPrefix)
            return REANIM_DATA_FOLDER .. "/" .. remainder
        end
        if normalized:sub(1, 1) == "/" or normalized:match("^%a:[/\\]") then

            return normalized
        end
        return REANIM_DATA_FOLDER .. "/" .. normalized
    end

    function decodeAnimationCFrame(value)
        if typeof(value) == "CFrame" then return value end
        if type(value) ~= "table" then return nil end

        if value.CFrame ~= nil then
            local nested = decodeAnimationCFrame(value.CFrame)
            if nested then return nested end
        end

        local pos = value.Position or value.position
        local ori = value.Orientation or value.orientation
        if type(pos) == "table" and type(ori) == "table" then
            local px, py, pz = tonumber(pos[1]), tonumber(pos[2]), tonumber(pos[3])
            local ox, oy, oz = tonumber(ori[1]), tonumber(ori[2]), tonumber(ori[3])
            if px and py and pz and ox and oy and oz then

                local maxAngle = math.max(math.abs(ox), math.abs(oy), math.abs(oz))
                if maxAngle > (math.pi * 2.25) then
                    ox, oy, oz = math.rad(ox), math.rad(oy), math.rad(oz)
                end
                return CFrame.new(px, py, pz) * CFrame.Angles(ox, oy, oz)
            end
        end

        if #value >= 12 then
            local n = {}
            for i = 1, 12 do
                n[i] = tonumber(value[i])
                if n[i] == nil then break end
            end
            if #n == 12 then
                return CFrame.new(
                    n[1], n[2], n[3], n[4], n[5], n[6],
                    n[7], n[8], n[9], n[10], n[11], n[12]
                )
            end
        elseif #value == 3 then
            local x, y, z = tonumber(value[1]), tonumber(value[2]), tonumber(value[3])
            if x and y and z then return CFrame.new(x, y, z) end
        end

        return nil
    end

    function findAnimationKeyframeArray(root)
        if type(root) ~= "table" then return nil end

        local function looksLikeFrame(v)
            if type(v) ~= "table" or tonumber(v.Time or v.time) == nil then return false end
            return type(v.Data or v.data) == "table"
                or type(v.Poses or v.poses) == "table"
                or type(v.Pose or v.pose) == "table"
                or type(v.Joints or v.joints) == "table"
        end

        if looksLikeFrame(root[1]) then return root end

        for _, value in pairs(root) do
            if type(value) == "table" then
                if looksLikeFrame(value[1]) then
                    return value
                end
                local nested = findAnimationKeyframeArray(value)
                if nested then return nested end
            end
        end
        return nil
    end

    function normalizeAnimationKeyframes(root)
        local rawFrames = findAnimationKeyframeArray(root)
        if not rawFrames then
            return nil, "No keyframe array found."
        end

        local out = {}
        for frameIndex, frame in ipairs(rawFrames) do
            if frameIndex > 1 and frameIndex % 40 == 0 then task.wait() end
            local time = tonumber(frame.Time or frame.time)
            if time then
                local sourceData = frame.Data or frame.data
                    or frame.Poses or frame.poses
                    or frame.Pose or frame.pose
                    or frame.Joints or frame.joints
                if type(sourceData) == "table" then
                    local data = {}
                    local jointIndex = 0
                    for jointName, pose in pairs(sourceData) do
                        jointIndex = jointIndex + 1
                        if jointIndex % 120 == 0 then task.wait() end
                        if type(jointName) == "string" then
                            local cf = decodeAnimationCFrame(pose)
                            if cf then data[jointName] = cf end
                        end
                    end
                    table.insert(out, {Time = time, Data = data})
                end
            end
        end

        if #out == 0 then return nil, "No usable keyframes found." end
        table.sort(out, function(a, b) return a.Time < b.Time end)

        local deduped = {}
        for _, frame in ipairs(out) do
            local last = deduped[#deduped]
            if last and math.abs(last.Time - frame.Time) < 0.000001 then
                deduped[#deduped] = frame
            else
                table.insert(deduped, frame)
            end
        end
        if #deduped == 1 then

            deduped[2] = {Time = deduped[1].Time + 0.05, Data = deduped[1].Data}
        end
        return deduped
    end

    function parseLuaAnimationSource(raw)
        if type(raw) ~= "string" or raw == "" then
            return nil, "Animation file is empty."
        end

        local fn, err = loadstring("return " .. raw)
        if not fn then fn, err = loadstring(raw) end
        if not fn then return nil, "Lua parse error: " .. tostring(err) end

        pcall(function()
            if setfenv then
                setfenv(fn, {
                    CFrame = CFrame,
                    Vector3 = Vector3,
                    math = math,
                    table = table,
                    string = string,
                    tonumber = tonumber,
                    tostring = tostring,
                    pairs = pairs,
                    ipairs = ipairs,
                    type = type,
                })
            end
        end)

        local ok, result = pcall(fn)
        if not ok then return nil, "Lua animation error: " .. tostring(result) end
        if type(result) ~= "table" then return nil, "Animation did not return a table." end
        return normalizeAnimationKeyframes(result)
    end

    function parseJsonAnimationSource(raw)
        local data = jsonDecode(raw)
        if type(data) ~= "table" then return nil, "Invalid JSON animation." end
        return normalizeAnimationKeyframes(data)
    end

    function parseAnimationSource(raw, extension)
        extension = string.lower(extension or "")
        if extension == ".json" then
            return parseJsonAnimationSource(raw)
        end

        local frames, err = parseLuaAnimationSource(raw)
        if frames then return frames, nil end
        local jsonFrames, jsonErr = parseJsonAnimationSource(raw)
        if jsonFrames then return jsonFrames, nil end
        return nil, tostring(err or jsonErr or "Unsupported animation format.")
    end

    function animationDuration(frames)
        if type(frames) ~= "table" or #frames == 0 then return nil end
        local last = frames[#frames]
        local lastTime = type(last) == "table" and tonumber(last.Time) or nil
        if lastTime and lastTime > 0 then return lastTime end
        local maxTime = 0
        for i = 1, #frames do
            local frame = frames[i]
            local t = type(frame) == "table" and tonumber(frame.Time) or nil
            if t and t > maxTime then maxTime = t end
        end
        return maxTime > 0 and maxTime or 0.05
    end

    function sanitizeAnimationFileName(name, extension)
        name = tostring(name or ""):gsub("[\\/:*?\"<>|]", "_"):gsub("^%s+", ""):gsub("%s+$", "")
        name = name:gsub("%s+", " ")
        if name == "" then name = "Custom Animation" end
        extension = extension or ".lua"
        if not name:lower():match("%.[%a%d]+$") then name = name .. extension end
        return name
    end

    function animationDisplayNameFromFile(path)
        local name = tostring(path):match("([^\\/]+)$") or tostring(path)
        name = name:gsub("%.[^%.]+$", "")
        name = name:gsub("^%s+", ""):gsub("%s+$", "")
        if name == "" then name = "Custom Animation" end
        return name
    end

    function listAnimationFiles()
        ensureReanimDataFolder()
        if type(listfiles) ~= "function" then return {} end
        local ok, result = pcall(listfiles, REANIM_DATA_FOLDER)
        if not ok or type(result) ~= "table" then return {} end
        local out = {}

        local excludedNames = {}
        for _, configPath in ipairs({
            REANIM_SETTINGS_FILE, REANIM_ANIMATIONS_FILE, REANIM_KEYBINDS_FILE,
            REANIM_FAVORITES_FILE, REANIM_ANIMATION_BINDS_FILE,
            REANIM_RECENTS_FILE, REANIM_LIMB_BINDS_FILE,
        }) do
            local basename = tostring(configPath):match("([^/\\]+)$")
            if basename then excludedNames[basename:lower()] = true end
        end
        local metadataNames = {
            kuronami_reanim_settings = true,
            kuronami_reanim_animations = true,
            kuronami_reanim_keybinds = true,
            kuronami_reanim_favorites = true,
            kuronami_reanim_animation_binds = true,
            kuronami_reanim_limb_binds = true,
            kuronami_reanim_recents = true,
            kuronami_reanim_speed_keybinds = true,
            kuronami_reanim_duration_cache = true,
        }
        for _, path in ipairs(result) do
            local full = tostring(path):gsub("\\", "/")
            if not full:find("/", 1, true) then full = REANIM_DATA_FOLDER .. "/" .. full end
            local lower = full:lower()
            local basename = lower:match("([^/]+)$") or lower
            local stem = basename:gsub("%.[^%.]+$", "")
            local supported = basename:match("%.lua$") or basename:match("%.txt$")
                or basename:match("%.json$") or basename:match("%.dat$")
            
            local parent = lower:match("^(.*)/[^/]+$") or ""
            local expectedParent = REANIM_DATA_FOLDER:lower():gsub("\\", "/"):gsub("/+$", "")
            local rootOnly = parent == expectedParent
                or parent:sub(-(#expectedParent + 1)) == "/" .. expectedParent
            local validFile = true
            if type(isfile) == "function" then
                local okFile, fileExists = pcall(isfile, full)
                validFile = okFile and fileExists == true
            end
            if supported and rootOnly and validFile and not excludedNames[basename]
                and not metadataNames[stem] then
                table.insert(out, full)
            end
        end
        table.sort(out)
        return out
    end

    function saveAnimationSourceFile(displayName, raw, extension)
        ensureReanimDataFolder()
        extension = extension or ".lua"
        local filename = sanitizeAnimationFileName(displayName, extension)
        local path = REANIM_DATA_FOLDER .. "/" .. filename
        if writeTextFile(path, raw) then return path end
        return nil
    end

    function saveReanimSettings()
        ensureReanimDataFolder()
        writeJsonFile(REANIM_SETTINGS_FILE, {
            Speed = speed,
            SelectedTab = selectedTab,
            NetworkPriority = networkPriorityEnabled,
            TorsoTrackingMode = limbTorsoTrackingMode,
            HeadFullRotation = limbHeadTrackingFullRotation,
            ShowCustomDurationHover = reanimShowDurationHover,
        })
    end

    function loadReanimSettings()
        ensureReanimDataFolder()

        local candidates, seen = {}, {}
        local function addCandidate(path)
            if type(path) ~= "string" or path == "" or seen[path] then return end
            seen[path] = true
            local data = readJsonFile(path)
            if type(data) == "table" then
                candidates[#candidates + 1] = {path = path, data = data}
            end
        end

        addCandidate(REANIM_SETTINGS_FILE)
        addCandidate("KuronamiReanimData/Kuronami_Reanim_Settings.json")
        addCandidate("Kuronami_Reanim_Data/Kuronami_Reanim_Settings.json")
        addCandidate("Kuronami_Reanim_Settings.json")
        addCandidate(KURONAMI_PATHS.Root .. "/Kuronami_Reanim_Settings.json")

        if type(listfiles) == "function" then
            for _, folder in ipairs({REANIM_DATA_FOLDER, "KuronamiReanimData", "Kuronami_Reanim_Data", KURONAMI_PATHS.Root}) do
                local ok, items = pcall(listfiles, folder)
                if ok and type(items) == "table" then
                    for _, itemValue in ipairs(items) do
                        local item = tostring(itemValue):gsub("\\\\", "/")
                        if not item:find("/", 1, true) then item = folder .. "/" .. item end
                        local base = item:match("([^/]+)$") or item
                        if base:lower():match("^kuronami_reanim_settings.*%.json$") then
                            addCandidate(item)
                        end
                    end
                end
            end
        end

        local best, bestScore = nil, -1
        for _, candidate in ipairs(candidates) do
            local data = candidate.data
            local score = 0
            if tonumber(data.Speed) then score = score + 2 end
            if type(data.SelectedTab) == "string" then score = score + 1 end
            if type(data.NetworkPriority) == "boolean" then score = score + 2 end
            if type(data.TorsoTrackingMode) == "string" then score = score + 2 end
            if type(data.HeadFullRotation) == "boolean" then score = score + 1 end
            if type(data.ShowCustomDurationHover) == "boolean" then score = score + 1 end
            if score > bestScore or (score == bestScore and candidate.path == REANIM_SETTINGS_FILE) then
                best, bestScore = candidate, score
            end
        end

        if not best then return false end
        
        REANIM_SETTINGS_FILE = best.path
        local data = best.data
        if tonumber(data.Speed) then
            speed = math.clamp(tonumber(data.Speed), 0.0, 8.0)
        end
        if type(data.SelectedTab) == "string" then
            selectedTab = data.SelectedTab
        end
        if type(data.NetworkPriority) == "boolean" then
            networkPriorityEnabled = data.NetworkPriority
        end
        if data.TorsoTrackingMode == "360" or data.TorsoTrackingMode == "180" or data.TorsoTrackingMode == "Free" or data.TorsoTrackingMode == "Locked" then
            limbTorsoTrackingMode = data.TorsoTrackingMode == "Locked" and "180" or data.TorsoTrackingMode
        end
        if type(data.HeadFullRotation) == "boolean" then
            limbHeadTrackingFullRotation = data.HeadFullRotation
        end
        if type(data.ShowCustomDurationHover) == "boolean" then
            reanimShowDurationHover = data.ShowCustomDurationHover
        end
        return true
    end

    function saveReanimRecents()
        ensureReanimDataFolder()
        local payload = {}
        for i = 1, math.min(50, #recentAnimations) do
            payload[i] = recentAnimations[i]
        end
        writeJsonFile(REANIM_RECENTS_FILE, payload)
        recentSavePending = false
    end

    function queueSaveReanimRecents()
        if recentSavePending then return end
        recentSavePending = true
        task.delay(0.35, function()
            if recentSavePending then saveReanimRecents() end
        end)
    end

    function loadReanimRecents()
        ensureReanimDataFolder()
        local data = readJsonFile(REANIM_RECENTS_FILE)
        if type(data) ~= "table" then return end
        table.clear(recentAnimations)
        for i = 1, math.min(50, #data) do
            local item = data[i]
            if type(item) == "table" and type(item.Name) == "string" then
                recentAnimations[#recentAnimations + 1] = {
                    Name = item.Name,
                    Source = item.Source == "C" and "C" or "L",
                    Key = type(item.Key) == "string" and item.Key or "None",
                    Time = tonumber(item.Time) or os.time(),
                }
            end
        end
    end

    function getRecentBindForEntry(entry, name)
        return getAnimationBind(entry, name) or "None"
    end

    function recordRecentAnimation(entry)
        if type(entry) ~= "table" then return end
        local name = tostring(entry._name or entry.url or "Custom")
        local source = entry.source == "C" and "C" or (entry.source == "L" and "L" or nil)
        if not source then
            source = (customAnimations[name] == entry or entry.sourceFile ~= nil) and "C" or "L"
        end
        local key = getRecentBindForEntry(entry, name)
        for i = #recentAnimations, 1, -1 do
            local item = recentAnimations[i]
            if item.Name == name and item.Source == source then
                table.remove(recentAnimations, i)
            end
        end
        table.insert(recentAnimations, 1, {Name = name, Source = source, Key = key, Time = os.time()})
        while #recentAnimations > 50 do table.remove(recentAnimations) end
        queueSaveReanimRecents()
        if buildRecents then task.defer(buildRecents) end
    end

    function saveReanimAnimations()
        ensureReanimDataFolder()
        local saved = {
            Custom = {},
            States = {},
        }
        for name, entry in pairs(customAnimations) do
            if type(name) == "string" and type(entry) == "table" then
                saved.Custom[name] = {
                    Url = type(entry.url) == "string" and entry.url or nil,
                    File = type(entry.sourceFile) == "string" and entry.sourceFile or nil,
                    Duration = tonumber(entry.duration),
                }
            end
        end
        for stateName, animationName in pairs(stateSelections) do
            if type(animationName) == "string" and animationName ~= "" then
                local chosen = stateSelectionEntries[stateName]
                saved.States[stateName] = {
                    Name = animationName,
                    Source = chosen and chosen.source or (customAnimations[animationName] and "C" or "L"),
                }
            end
        end
        writeJsonFile(REANIM_ANIMATIONS_FILE, saved)
    end

    function loadReanimAnimations()
    loadReanimRecents()
        ensureReanimDataFolder()
        local data = readJsonFile(REANIM_ANIMATIONS_FILE)
        if type(data) ~= "table" then
            data = readJsonFile("KuronamiReanimData/Kuronami_Reanim_Animations.json")
                or readJsonFile("Kuronami_Reanim_Animations.json")
        end
        if type(data) ~= "table" then return end
        if type(data.Custom) == "table" then
            for name, rec in pairs(data.Custom) do
                if type(name) == "string" and type(rec) == "table" then
                    local fileName = type(rec.File) == "string" and rec.File or nil
                    local loadedFromFile = nil
                    if fileName and type(readfile) == "function" then
                        local readPath = resolveReanimFilePath(fileName)
                        local raw = readTextFile(readPath)
                        if raw then
                            local frames = parseAnimationSource(raw, fileName:match("%.[^%.]+$") or ".lua")
                            if frames then
                                loadedFromFile = {
                                    mode = "table",
                                    kfData = frames,
                                    rawSrc = raw,
                                    sourceFile = readPath,
                                    duration = animationDuration(frames),
                                    _animId = "file:" .. readPath,
                                    _name = name,
                                }
                            end
                        end
                    end
                    if loadedFromFile then
                        customAnimations[name] = loadedFromFile
                    elseif type(rec.Url) == "string" and rec.Url:match("^https?://") then
                        customAnimations[name] = {
                            mode = "url",
                            url = rec.Url,
                            duration = tonumber(rec.Duration),
                            _animId = rec.Url,
                            _name = name,
                        }
                    end
                end
            end
        end
        if type(data.States) == "table" then
            for stateName, record in pairs(data.States) do
                local animationName
                local source
                if type(record) == "table" then
                    animationName = record.Name
                    source = record.Source
                elseif type(record) == "string" then
                    
                    animationName = record
                end
                if (stateName == "Idle" or stateName == "Run" or stateName == "Jump") and type(animationName) == "string" and animationName ~= "" then
                    local entry = nil
                    if source == "C" then
                        entry = customAnimations[animationName]
                    elseif source == "L" then
                        local url = library[animationName]
                        if url then entry = {mode = "url", url = url, _animId = url, _name = animationName} end
                    else
                        if library[animationName] then
                            local url = library[animationName]
                            entry = {mode = "url", url = url, _animId = url, _name = animationName}
                            source = "L"
                        elseif customAnimations[animationName] then
                            entry = customAnimations[animationName]
                            source = "C"
                        end
                    end
                    if entry then
                        stateSelections[stateName] = animationName
                        stateSelectionEntries[stateName] = {name = animationName, source = source, entry = entry}
                    end
                end
            end
        end
    end

    function saveReanimKeybinds()
        ensureReanimDataFolder()
        local saved = {}
        for keyName, value in pairs(speedKeybinds) do
            if type(keyName) == "string" and tonumber(value) then
                saved[keyName] = tonumber(value)
            end
        end
        writeJsonFile(REANIM_KEYBINDS_FILE, saved)
    end

    function loadReanimKeybinds()
        ensureReanimDataFolder()
        local data = readJsonFile(REANIM_KEYBINDS_FILE)
        if type(data) ~= "table" then
            data = readJsonFile("KuronamiReanimData/Kuronami_Reanim_Keybinds.json")
                or readJsonFile("Kuronami_Reanim_Keybinds.json")
        end
        if type(data) ~= "table" then return end
        for keyName, value in pairs(data) do
            if type(keyName) == "string" and tonumber(value) then
                speedKeybinds[keyName] = math.clamp(tonumber(value), 0.0, 8.0)
            end
        end
    end

    saveReanimAnimationBinds = function()
        ensureReanimDataFolder()
        local saved = {}
        for animId, keyName in pairs(animationKeybinds) do
            if type(animId) == "string" and type(keyName) == "string" and keyName ~= "" then
                saved[animId] = keyName
            end
        end
        writeJsonFile(REANIM_ANIMATION_BINDS_FILE, saved)
    end

    function loadReanimAnimationBinds()
        ensureReanimDataFolder()
        local data = readJsonFile(REANIM_ANIMATION_BINDS_FILE)
        if type(data) ~= "table" then return end
        for animId, keyName in pairs(data) do
            if type(animId) == "string" and type(keyName) == "string" and keyName ~= "" then
                animationKeybinds[animId] = keyName
            end
        end
    end

    function saveLimbKeybinds()
        ensureReanimDataFolder()
        writeJsonFile(REANIM_LIMB_BINDS_FILE, {
            Toggle = limbKeybinds.Toggle,
            Extend = limbKeybinds.Extend,
            Retract = limbKeybinds.Retract,
            Selected = limbSelectedPart,
        })
    end

    function loadLimbKeybinds()
        ensureReanimDataFolder()
        local data = readJsonFile(REANIM_LIMB_BINDS_FILE)
        if type(data) ~= "table" then return end
        for _, action in ipairs({"Toggle", "Extend", "Retract"}) do
            if type(data[action]) == "string" and data[action] ~= "" then
                limbKeybinds[action] = data[action]
            end
        end
        if type(data.Selected) == "string" and data.Selected ~= "" then
            limbSelectedPart = data.Selected
        end
    end

    function saveAllReanimData()
        saveReanimSettings()
        saveReanimAnimations()
        saveReanimKeybinds()
        saveReanimAnimationBinds()
        saveLimbKeybinds()
    end

    saveFavs = function()
        if not (type(writefile) == "function" and type(readfile) == "function") then return end
        ensureReanimDataFolder()
        local out = {"return {"}
        for name in pairs(favorites) do
            local safe = tostring(name):gsub("\\", "\\\\"):gsub('"', '\\"')
            table.insert(out, '["' .. safe .. '"] = true,')
        end
        table.insert(out, "}")
        pcall(writefile, REANIM_FAVORITES_FILE, table.concat(out, "\n"))
    end

    function loadFavs()
        if not (type(readfile) == "function" and type(isfile) == "function") then return end
        ensureReanimDataFolder()
        local favPath = REANIM_FAVORITES_FILE
        local exists = false
        pcall(function() exists = isfile(favPath) end)
        if not exists then
            favPath = "KuronamiReanimData/Kuronami_Reanim_Favorites.lua"
            pcall(function() exists = isfile(favPath) end)
        end
        if not exists then
            favPath = "Kuronami_Reanim_Favorites.lua"
            pcall(function() exists = isfile(favPath) end)
        end
        if not exists then return end
        local ok, raw = pcall(readfile, favPath)
        if not ok or not raw then return end
        local fn = loadstring(raw)
        if not fn then return end
        local ok2, data = pcall(fn)
        if ok2 and type(data) == "table" then
            for name, value in pairs(data) do
                if value then favorites[name] = true end
            end
        end
    end

    function clearChildren(parent, keep)
        for _, child in ipairs(parent:GetChildren()) do
            if child:IsA("GuiObject") and not (keep and keep[child]) then
                child:Destroy()
            end
        end
    end

    LIMB_PARTS = {
        "Head", "UpperTorso", "LowerTorso",
        "LeftUpperArm", "LeftLowerArm", "LeftHand",
        "RightUpperArm", "RightLowerArm", "RightHand",
        "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
        "RightUpperLeg", "RightLowerLeg", "RightFoot",
        "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
    }

    function getLimbJoint(clone, partName)
        if not clone then return nil end
        limbJointCache = limbJointCache or {}
        local cloneCache = limbJointCache[clone]
        if not cloneCache then
            cloneCache = {}
            limbJointCache[clone] = cloneCache
        end
        local cached = cloneCache[partName]
        if cached and cached.joint and cached.joint.Parent and cached.part and cached.part.Parent then
            return cached.joint, cached.part
        end

        for _, d in ipairs(clone:GetDescendants()) do
            if d:IsA("Motor6D") then
                local p1 = d.Part1
                if p1 and p1:IsA("BasePart") and p1.Name == partName then
                    cloneCache[partName] = {joint = d, part = p1}
                    return d, p1
                end
            elseif d:IsA("AnimationConstraint") then
                local a1 = d.Attachment1
                local p1 = a1 and a1.Parent
                if p1 and p1:IsA("BasePart") and p1.Name == partName then
                    cloneCache[partName] = {joint = d, part = p1}
                    return d, p1
                end
            end
        end
        return nil
    end

    function setLimbEnabled(enabled)
        limbManipulationEnabled = enabled and true or false
        if not limbManipulationEnabled then
            limbExtended = false
        end
    end

    function setLimbExtended(enabled)
        limbExtended = enabled and limbManipulationEnabled or false
    end

    function refreshLimbStateLabel() end

    function updateLimbSelectionVisuals()
        for name, button in pairs(limbPartButtons) do
            if button and button.Parent then
                local active = name == limbSelectedPart
                local bg = active and COLORS.OceanDark or COLORS.Panel
                local fg = active and COLORS.OceanBright or COLORS.Muted
                button:SetAttribute("ReanimBaseColor", bg)
                button:SetAttribute("ReanimBaseTextColor", fg)
                tween(button, {BackgroundColor3 = bg, TextColor3 = fg}, 0.18)
            end
        end
    end

    function updateLimbBindVisuals()
        for action, button in pairs(limbBindButtons) do
            if button and button.Parent then
                local key = limbKeybinds[action]
                button.Text = key or "Bind"
                local fg = key and COLORS.OceanBright or COLORS.Muted
                button:SetAttribute("ReanimBaseTextColor", fg)
                tween(button, {TextColor3 = fg}, 0.16)
            end
        end
    end

    function makeButton(parent, text, pos, size, bg, fg)
        local b = create("TextButton", {
            BackgroundColor3 = bg,
            BorderSizePixel = 0,
            Position = pos,
            Size = size,
            Font = Enum.Font.GothamSemibold,
            Text = text,
            TextColor3 = fg,
            TextSize = 10,
            AutoButtonColor = false,
            Selectable = false,
        }, parent)
        b:SetAttribute("ReanimBaseColor", bg)
        b:SetAttribute("ReanimBaseTextColor", fg)
        corner(b, 7)
        stroke(b, COLORS.Border, 0.25, 1)

        local function getBaseColor()
            local c = b:GetAttribute("ReanimBaseColor")
            return typeof(c) == "Color3" and c or bg
        end
        local function getBaseTextColor()
            local c = b:GetAttribute("ReanimBaseTextColor")
            return typeof(c) == "Color3" and c or fg
        end
        b.MouseEnter:Connect(function()
            local base = getBaseColor()
            local hover = base:Lerp(Color3.new(0, 0, 0), 0.16)
            local baseText = getBaseTextColor()
            local hoverText = baseText:Lerp(COLORS.White, 0.10)
            tween(b, {BackgroundColor3 = hover, TextColor3 = hoverText}, 0.14)
        end)
        b.MouseLeave:Connect(function()
            tween(b, {
                BackgroundColor3 = getBaseColor(),
                TextColor3 = getBaseTextColor(),
            }, 0.16)
        end)
        return b
    end

    function makeCard(parent, y, height)
        local c = create("Frame", {
            BackgroundColor3 = COLORS.Panel2,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(0, y),
            Size = UDim2.new(1, -4, 0, height),
        }, parent)
        corner(c, 9)
        stroke(c, COLORS.Border, 0.2, 1)
        return c
    end

    menu = create("Frame", {
        Name = "KuronamiReanim",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(400, 420),
        BackgroundColor3 = COLORS.Background,
        BorderSizePixel = 0,
        Visible = false,
        ClipsDescendants = true,
        ZIndex = 70,
    }, ScreenGui)
    menu.BackgroundColor3 = COLORS.Background
    menu.BackgroundTransparency = 0
    menu.BorderSizePixel = 0
    corner(menu, 14)
    stroke(menu, COLORS.Border, 0.1, 1)

    reanimDragHandle = create("TextButton", {
        Name = "DragHandle",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, -190, 0, 60),
        Active = true,
        Selectable = false,
        AutoButtonColor = false,
        Text = "",
        ZIndex = 70,
    }, menu)
    makeWindowDraggable(menu, reanimDragHandle)
    
    local sizeGrip = create("TextButton", {
        Name="ResizeGrip", Text="◢", TextSize=16, Font=Enum.Font.GothamBold,
        TextColor3=COLORS.Muted, BackgroundTransparency=1,
        Size=UDim2.fromOffset(24,24), Position=UDim2.new(1,-24,1,-24),
        ZIndex=110, AutoButtonColor=false,
    }, menu)
    local resizeHeld, resizeFrom, sizeFrom = false, nil, nil
    sizeGrip.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            resizeHeld=true; resizeFrom=input.Position; sizeFrom=menu.AbsoluteSize
        end
    end)
    SERVICES.UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then resizeHeld=false end
    end)
    SERVICES.UserInputService.InputChanged:Connect(function(input)
        if not resizeHeld or input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
        local d=input.Position-resizeFrom
        local vp=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920,1080)
        menu.Size=UDim2.fromOffset(math.clamp(sizeFrom.X+d.X, 360, math.max(360,vp.X-30)), math.clamp(sizeFrom.Y+d.Y, 380, math.max(380,vp.Y-30)))
    end)

    titleBar = create("Frame", {
        BackgroundColor3 = COLORS.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 60),
        ZIndex = 71,
    }, menu)
    corner(titleBar, 14)
    create("Frame", {
        BackgroundColor3 = COLORS.Panel,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 1, -14),
        Size = UDim2.new(1, 0, 0, 14),
        ZIndex = 71,
    }, titleBar)

    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(54, 5),
        Size = UDim2.new(1, -240, 0, 22),
        Font = Enum.Font.GothamBold,
        Text = "Kuronami Reanimation",
        TextColor3 = COLORS.Text,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 73,
    }, titleBar)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(54, 34),
        Size = UDim2.new(1, -240, 0, 15),
        Font = Enum.Font.Gotham,
        Text = "Kuronami character & animation controller",
        TextColor3 = COLORS.Muted,
        TextSize = 8,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 73,
    }, titleBar)

    titleAccent = create("Frame", {
        BackgroundColor3 = COLORS.Ocean,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 23),
        Size = UDim2.fromOffset(24, 14),
        ZIndex = 73,
    }, titleBar)
    corner(titleAccent, 5)

    function captureFadeProperties(root, targetTable)
        table.clear(targetTable)
        if not root or not root.Parent then return end

        local function capture(object, property)
            local ok, value = pcall(function() return object[property] end)
            if ok and type(value) == "number" then
                table.insert(targetTable, {Object = object, Property = property, Value = value})
            end
        end

        local function captureObject(object)

            if object:IsA("GuiObject") then
                capture(object, "BackgroundTransparency")
            end
            if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
                capture(object, "TextTransparency")
            end
            if object:IsA("ImageLabel") or object:IsA("ImageButton") then
                capture(object, "ImageTransparency")
            end
            if object:IsA("ScrollingFrame") then
                capture(object, "ScrollBarImageTransparency")
            end
            if object:IsA("UIStroke") then
                capture(object, "Transparency")
            end
        end

        captureObject(root)
        for _, object in ipairs(root:GetDescendants()) do
            captureObject(object)
        end
    end

    function setFadeProperties(targetTable, value)
        for _, entry in ipairs(targetTable) do
            if entry.Object and entry.Object.Parent then
                pcall(function() entry.Object[entry.Property] = value end)
            end
        end
    end

    function restoreFadeProperties(targetTable)
        for _, entry in ipairs(targetTable) do
            if entry.Object and entry.Object.Parent then
                pcall(function() entry.Object[entry.Property] = entry.Value end)
            end
        end
    end

    function fadeProperties(targetTable, value, duration, onComplete)
        for _, entry in ipairs(targetTable) do
            if entry.Object and entry.Object.Parent then
                pcall(function()

                    local targetValue = (value == 0) and entry.Value or value
                    SERVICES.TweenService:Create(
                        entry.Object,
                        TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
                        {[entry.Property] = targetValue}
                    ):Play()
                end)
            end
        end
        task.delay(duration, function()
            if onComplete then onComplete() end
        end)
    end

    menuFadeToken = 0
    statusPillFadeToken = 0

    menu.BackgroundTransparency = 0
    menu.BackgroundColor3 = COLORS.Background
    titleBar.BackgroundTransparency = 0
    titleBar.BackgroundColor3 = COLORS.Panel

    function fadeMenuIn()
        menuFadeToken = menuFadeToken + 1
        local token = menuFadeToken

        menu.Visible = true
        pcall(function() SERVICES.GuiService.SelectedObject = nil end)
        setFadeProperties(menuFadeProperties, 1)

        fadeProperties(menuFadeProperties, 0, 0.22, function()
            if token == menuFadeToken and menu.Visible then
                restoreFadeProperties(menuFadeProperties)
            end
        end)
    end

    function fadeMenuOut(onComplete)
        menuFadeToken = menuFadeToken + 1
        local token = menuFadeToken

        if not menu.Visible then
            restoreFadeProperties(menuFadeProperties)
            if onComplete then onComplete() end
            return
        end

        fadeProperties(menuFadeProperties, 1, 0.22, function()
            if token ~= menuFadeToken then return end
            menu.Visible = false
            restoreFadeProperties(menuFadeProperties)
            if onComplete then onComplete() end
        end)
    end

    function fadeStatusPillIn()
        if statusPillNotificationHidden or not menuMinimized then return end

        statusPillFadeToken = statusPillFadeToken + 1
        local token = statusPillFadeToken
        statusPill.Visible = true
        setFadeProperties(statusPillFadeProperties, 1)

        fadeProperties(statusPillFadeProperties, 0, 0.20, function()
            if token == statusPillFadeToken and not statusPillNotificationHidden and menuMinimized then
                restoreFadeProperties(statusPillFadeProperties)
            end
        end)
    end

    function fadeStatusPillOut(onComplete)
        statusPillFadeToken = statusPillFadeToken + 1
        local token = statusPillFadeToken

        if not statusPill.Visible then
            restoreFadeProperties(statusPillFadeProperties)
            if onComplete then onComplete() end
            return
        end

        fadeProperties(statusPillFadeProperties, 1, 0.18, function()
            if token ~= statusPillFadeToken then return end
            statusPill.Visible = false
            restoreFadeProperties(statusPillFadeProperties)
            if onComplete then onComplete() end
        end)
    end

    closeButton = makeButton(titleBar, "×", UDim2.new(1, -42, 0.5, -12), UDim2.fromOffset(28, 24), COLORS.Panel2, COLORS.Muted)
    closeButton.ZIndex = 74
    closeButton.MouseButton1Click:Connect(function()
        menuOpen = false
        menuMinimized = true
        fadeMenuOut(function()
            if not statusPillNotificationHidden then
                fadeStatusPillIn()
            end
        end)
    end)

    miniButton = makeButton(titleBar, "–", UDim2.new(1, -78, 0.5, -12), UDim2.fromOffset(28, 24), COLORS.Panel2, COLORS.Muted)
    miniButton.ZIndex = 74
    miniButton.MouseButton1Click:Connect(function()
        if menuMinimized then
            menuMinimized = false
            statusPillExpanded = false
            tween(statusPill, {Size = statusPillBaseSize}, 0.12)
            
            fadeStatusPillOut(function()
                if not menuMinimized then
                    fadeMenuIn()
                end
            end)
        else
            menuMinimized = true
            fadeMenuOut(function()
                if not statusPillNotificationHidden then
                    fadeStatusPillIn()
                end
            end)
        end
    end)

    toggleHolder = create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -190, 0, 10),
        Size = UDim2.fromOffset(105, 30),
        ZIndex = 74,
        Active = false,
        Selectable = false,
    }, titleBar)
    toggleLabel = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.fromOffset(36, 30),
        Font = Enum.Font.GothamBold,
        Text = "OFF",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 75,
        Active = false,
    }, toggleHolder)
    toggleButton = makeButton(toggleHolder, "", UDim2.fromOffset(43, 4), UDim2.fromOffset(52, 22), COLORS.Border, COLORS.White)
    toggleButton.ZIndex = 75
    toggleButton.BackgroundTransparency = 0
    toggleButton.BorderSizePixel = 0
    toggleButton.AutoButtonColor = false
    toggleButton.Selectable = false
    corner(toggleButton, 11)
    local toggleKnob = create("Frame", {
        Name = "SmoothToggleKnob", Size = UDim2.fromOffset(16,16),
        Position = UDim2.fromOffset(3,3), BackgroundColor3 = COLORS.White,
        BorderSizePixel = 0, ZIndex = 76,
    }, toggleButton)
    corner(toggleKnob, 8)
    
    reanimSwitchKnob = toggleKnob
    reanimSwitchGlow = stroke(toggleButton, COLORS.OceanBright, 1, 1)
    reanimSwitchGlow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    reanimSwitchOutline = stroke(toggleButton, COLORS.Border, 0.55, 1)
    reanimSwitchOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    toggleButton.MouseButton1Click:Connect(toggle)
    updateToggle()

    body = create("Frame", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 70),
        Size = UDim2.new(1, -24, 1, -82),
        ZIndex = 72,
    }, menu)

    local TAB_WIDTH, TAB_GAP = 82, 3
    tabHolder = create("ScrollingFrame", {
        BackgroundColor3 = COLORS.Panel,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, 34),
        ScrollingDirection = Enum.ScrollingDirection.X,
        CanvasSize = UDim2.fromOffset(9 * (TAB_WIDTH + TAB_GAP) + TAB_GAP, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = COLORS.OceanBright,
        ScrollingEnabled = true,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        ClipsDescendants = true,
        ZIndex = 73,
    }, body)
    corner(tabHolder, 8)
    tabHolder.BackgroundTransparency = 0
    tabHolder.BackgroundColor3 = COLORS.Panel
    tabHolder.BorderSizePixel = 0

    tabs = {"Overview", "Library", "Custom", "Favs", "States", "Speed", "Binds", "Recents", "Limb"}
    for i, tabName in ipairs(tabs) do
        local b = makeButton(tabHolder, tabName, UDim2.fromOffset((i - 1)*(TAB_WIDTH+TAB_GAP)+TAB_GAP, 2), UDim2.fromOffset(TAB_WIDTH, 28), COLORS.Panel, COLORS.Muted)
        b.Position = UDim2.fromOffset((i - 1)*(TAB_WIDTH+TAB_GAP)+TAB_GAP, 2)
        b.Size = UDim2.fromOffset(TAB_WIDTH, 28)
        b.ZIndex = 74
        b:SetAttribute("ReanimTabName", tabName)
        b.MouseButton1Click:Connect(function()
            selectedTab = tabName
            saveReanimSettings()
            for name, page in pairs(tabPages) do
                page.Visible = name == selectedTab
            end
            for _, child in ipairs(tabHolder:GetChildren()) do
                if child:IsA("TextButton") then
                    local active = child:GetAttribute("ReanimTabName") == selectedTab
                    local targetBg = active and COLORS.OceanDark or COLORS.Panel
                    local targetText = active and COLORS.OceanBright or COLORS.Muted
                    child:SetAttribute("ReanimBaseColor", targetBg)
                    child:SetAttribute("ReanimBaseTextColor", targetText)
                    tween(child, {
                        BackgroundColor3 = targetBg,
                        TextColor3 = targetText,
                    }, 0.20)
                end
            end
        end)
    end

    function makePage(name)
        local page = create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, 40),
            Size = UDim2.new(1, 0, 1, -40),
            Visible = false,
            ZIndex = 73,
        }, body)
        tabPages[name] = page
        return page
    end

    overview = makePage("Overview")
    overviewScroll = create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 1, 0),
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Ocean,
        ScrollBarImageTransparency = 0.15,
        ZIndex = 73,
    }, overview)
    overviewLayout = nil
    overviewCard = makeCard(overviewScroll, 0, 110)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 12),
        Size = UDim2.new(1, -28, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = "Reanimation status",
        TextColor3 = COLORS.Text,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, overviewCard)
    statusLabel = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 38),
        Size = UDim2.new(1, -28, 0, 18),
        Font = Enum.Font.Gotham,
        Text = "Reanimation is currently off.",
        TextColor3 = COLORS.Muted,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, overviewCard)
    bigToggle = makeButton(overviewCard, "Toggle Reanimation", UDim2.fromOffset(14, 66), UDim2.fromOffset(150, 30), COLORS.OceanDark, COLORS.Text)
    bigToggle.MouseButton1Click:Connect(toggle)

    customMinimizeButton = makeButton(
        overviewCard, "Minimize",
        UDim2.fromOffset(172, 66), UDim2.fromOffset(92, 30),
        COLORS.Panel, COLORS.Muted
    )
    customMinimizeButton:SetAttribute("ReanimBaseColor", COLORS.Panel)
    customMinimizeButton:SetAttribute("ReanimBaseTextColor", COLORS.Muted)
    customMinimizeButton.MouseButton1Click:Connect(function()
        customEditorMinimized = not customEditorMinimized
        if updateCustomEditorMinimized then
            updateCustomEditorMinimized(true)
        end
    end)

    playingCard = makeCard(overviewScroll, 120, 76)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -28, 0, 16),
        Font = Enum.Font.GothamSemibold,
        Text = "Playback",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, playingCard)
    playingValue = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 31),
        Size = UDim2.new(1, -120, 0, 24),
        Font = Enum.Font.GothamBold,
        Text = "Stopped",
        TextColor3 = COLORS.Text,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, playingCard)
    stopButton = makeButton(playingCard, "Stop", UDim2.new(1, -90, 0.5, -15), UDim2.fromOffset(76, 30), COLORS.Panel, COLORS.Muted)
    stopButton.MouseButton1Click:Connect(stopAnimation)

    networkCard = makeCard(overviewScroll, 204, 62)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 9),
        Size = UDim2.new(1, -140, 0, 18),
        Font = Enum.Font.GothamSemibold,
        Text = "Network priority",
        TextColor3 = COLORS.Text,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, networkCard)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 29),
        Size = UDim2.new(1, -150, 0, 18),
        Font = Enum.Font.Gotham,
        Text = "Streams the real avatar for best-effort network visibility.",
        TextColor3 = COLORS.Muted,
        TextSize = 8,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, networkCard)
    networkPriorityButton = makeButton(
        networkCard, networkPriorityEnabled and "HIGH" or "AUTO",
        UDim2.new(1, -94, 0.5, -14), UDim2.fromOffset(80, 28),
        networkPriorityEnabled and COLORS.OceanDark or COLORS.Panel,
        networkPriorityEnabled and COLORS.Text or COLORS.Muted
    )
    networkPriorityButton.MouseButton1Click:Connect(function()
        networkPriorityEnabled = not networkPriorityEnabled
        networkPriorityButton.Text = networkPriorityEnabled and "HIGH" or "AUTO"
        networkPriorityButton.BackgroundColor3 = networkPriorityEnabled and COLORS.OceanDark or COLORS.Panel
        networkPriorityButton.TextColor3 = networkPriorityEnabled and COLORS.Text or COLORS.Muted
        if networkPriorityEnabled and api and isOn() then
            local clone = api.get_clone(LocalPlayer)
            if clone then applyNetworkPriority(clone) end
            applyNetworkPriority(LocalPlayer.Character)
        end
        saveReanimSettings()
        setStatus(networkPriorityEnabled and "Network priority set to HIGH" or "Network priority set to AUTO", "normal")
    end)

    local interpolationCard = makeCard(overviewScroll, 276, 142)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,8), Size=UDim2.new(1,-28,0,18), Font=Enum.Font.GothamBold, Text="Animation smoothing", TextColor3=COLORS.Text, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left}, interpolationCard)
    local smoothingRows = {
        {name="Linear interpolation", key="linear", y=34, desc="Interpolate joint poses between keyframes"},
        {name="Smoother curves", key="catmull", y=68, desc="Smooth positional paths (requires Linear)"},
        {name="Smooth transitions", key="blend", y=102, desc="Blend into a new animation over 0.25s"},
    }
    for _, entry in ipairs(smoothingRows) do
        create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,entry.y), Size=UDim2.new(1,-108,0,15), Font=Enum.Font.GothamSemibold, Text=entry.name, TextColor3=COLORS.Text, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, interpolationCard)
        create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,entry.y+14), Size=UDim2.new(1,-108,0,13), Font=Enum.Font.Gotham, Text=entry.desc, TextColor3=COLORS.Muted, TextSize=7, TextXAlignment=Enum.TextXAlignment.Left}, interpolationCard)
        local function active()
            if entry.key == "linear" then return reanimLinearInterpolation end
            if entry.key == "catmull" then return reanimCatmullInterpolation end
            return reanimTransitionBlend
        end
        local btn = makeButton(interpolationCard, active() and "ON" or "OFF", UDim2.new(1,-75,0,entry.y+1), UDim2.fromOffset(60,26), active() and COLORS.OceanDark or COLORS.Panel, active() and COLORS.OceanBright or COLORS.Muted)
        btn.MouseButton1Click:Connect(function()
            if entry.key == "linear" then
                reanimLinearInterpolation = not reanimLinearInterpolation
                if not reanimLinearInterpolation then reanimCatmullInterpolation = false end
            elseif entry.key == "catmull" then
                reanimCatmullInterpolation = not reanimCatmullInterpolation
                if reanimCatmullInterpolation then reanimLinearInterpolation = true end
            else
                reanimTransitionBlend = not reanimTransitionBlend
            end
            for _, row in ipairs(smoothingRows) do
                if row.button then
                    local on = row.key == "linear" and reanimLinearInterpolation or row.key == "catmull" and reanimCatmullInterpolation or reanimTransitionBlend
                    row.button.Text = on and "ON" or "OFF"
                    local baseBg = on and COLORS.OceanDark or COLORS.Panel
                    local baseFg = on and COLORS.OceanBright or COLORS.Muted
                    row.button:SetAttribute("ReanimBaseColor", baseBg)
                    row.button:SetAttribute("ReanimBaseTextColor", baseFg)
                    tween(row.button, {BackgroundColor3=baseBg,TextColor3=baseFg}, 0.18)
                end
            end
        end)
        entry.button = btn
    end
    local durationCard = makeCard(overviewScroll, 430, 58)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,8), Size=UDim2.new(1,-105,0,18), Font=Enum.Font.GothamSemibold, Text="Custom animation durations", TextColor3=COLORS.Text, TextSize=10, TextXAlignment=Enum.TextXAlignment.Left}, durationCard)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(14,28), Size=UDim2.new(1,-105,0,15), Font=Enum.Font.Gotham, Text="Keep discovered Custom durations visible", TextColor3=COLORS.Muted, TextSize=8, TextXAlignment=Enum.TextXAlignment.Left}, durationCard)
    durationHoverToggle = makeButton(durationCard, reanimShowDurationHover and "ON" or "OFF", UDim2.new(1,-75,0,15), UDim2.fromOffset(60,26), reanimShowDurationHover and COLORS.OceanDark or COLORS.Panel, reanimShowDurationHover and COLORS.OceanBright or COLORS.Muted)
    durationHoverToggle.MouseButton1Click:Connect(function()
        reanimShowDurationHover = not reanimShowDurationHover
        for label, entry in pairs(customDurationLabels or {}) do
            if label and label.Parent then
                label.Visible = reanimShowDurationHover and (entry._durationRevealed == true or tonumber(entry.duration) ~= nil)
            end
        end
        local bg = reanimShowDurationHover and COLORS.OceanDark or COLORS.Panel
        local fg = reanimShowDurationHover and COLORS.OceanBright or COLORS.Muted
        durationHoverToggle.Text = reanimShowDurationHover and "ON" or "OFF"
        durationHoverToggle:SetAttribute("ReanimBaseColor", bg)
        durationHoverToggle:SetAttribute("ReanimBaseTextColor", fg)
        tween(durationHoverToggle, {BackgroundColor3=bg,TextColor3=fg}, 0.16)
        saveReanimSettings()
    end)
    overviewScroll.CanvasSize = UDim2.fromOffset(0, 515)

    speedPage = makePage("Speed")

    speedScroll = create("ScrollingFrame", {
        Name = "SpeedContentScroll",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 1, 0),
        CanvasSize = UDim2.fromOffset(0, 604),
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Ocean,
        ScrollBarImageTransparency = 0.15,
        ZIndex = 73,
        Active = true,
    }, speedPage)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(2, 0),
        Size = UDim2.new(1, -4, 0, 24),
        Font = Enum.Font.GothamBold,
        Text = "Animation Speed",
        TextColor3 = COLORS.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, speedScroll)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(2, 23),
        Size = UDim2.new(1, -4, 0, 24),
        Font = Enum.Font.Gotham,
        Text = "Drag the slider or use a speed keybind. Speed can be set to 0x.",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, speedScroll)

    speedCard = makeCard(speedScroll, 58, 112)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -28, 0, 18),
        Font = Enum.Font.GothamSemibold,
        Text = "Current animation speed",
        TextColor3 = COLORS.Text,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, speedCard)
    speedTrack = create("Frame", {
        BackgroundColor3 = COLORS.Border,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(14, 58),
        Size = UDim2.new(1, -108, 0, 6),
        Active = true,
    }, speedCard)
    corner(speedTrack, 3)
    speedFill = create("Frame", {
        BackgroundColor3 = COLORS.Ocean,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
    }, speedTrack)
    corner(speedFill, 3)
    speedThumb = create("TextButton", {
        BackgroundColor3 = COLORS.OceanBright,
        BorderSizePixel = 0,
        Position = UDim2.new(0, -6, 0.5, -7),
        Size = UDim2.fromOffset(14, 14),
        Text = "",
        AutoButtonColor = false,
        Active = true,
        ZIndex = 75,
    }, speedTrack)
    corner(speedThumb, 7)
    speedValue = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -82, 0, 38),
        Size = UDim2.fromOffset(68, 26),
        Font = Enum.Font.GothamBold,
        Text = "1.0x",
        TextColor3 = COLORS.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, speedCard)

    speedMinimum = 0
    speedMaximum = 8
    speedTweenToken = 0
    function updateSpeedUI(value, animated)
        value = math.clamp(tonumber(value) or 0, speedMinimum, speedMaximum)
        speed = value
        local frac = speedMaximum > speedMinimum and ((value - speedMinimum) / (speedMaximum - speedMinimum)) or 0
        local function apply()
            if speedFill and speedFill.Parent then speedFill.Size = UDim2.new(frac, 0, 1, 0) end
            if speedThumb and speedThumb.Parent then speedThumb.Position = UDim2.new(frac, -7, 0.5, -7) end
            if speedValue and speedValue.Parent then speedValue.Text = string.format("%.1fx", value) end
        end
        if animated then
            speedTweenToken = speedTweenToken + 1
            local token = speedTweenToken
            if speedValue then
                speedValue.Text = string.format("%.1fx", value)
                tween(speedValue, {TextTransparency = 0}, 0.08)
            end
            if speedFill then tween(speedFill, {Size = UDim2.new(frac, 0, 1, 0)}, 0.12) end
            if speedThumb then tween(speedThumb, {Position = UDim2.new(frac, -7, 0.5, -7)}, 0.12) end
            task.delay(0.13, function()
                if token == speedTweenToken then apply() end
            end)
        else
            apply()
        end
        if api and isOn() and api.set_animation_speed then
            pcall(function() api.set_animation_speed(value) end)
        end
        saveReanimSettings()
    end

    function setSpeedFromX(x)
        if not speedTrack or speedTrack.AbsoluteSize.X <= 0 then return end
        local frac = math.clamp((x - speedTrack.AbsolutePosition.X) / math.max(1, speedTrack.AbsoluteSize.X), 0, 1)
        local value = math.floor(((speedMinimum + (speedMaximum - speedMinimum) * frac) * 10) + 0.5) / 10
        updateSpeedUI(value, true)
    end

    speedTrack.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            speedDrag = true
            setSpeedFromX(input.Position.X)
        end
    end)
    speedThumb.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            speedDrag = true
            setSpeedFromX(input.Position.X)
        end
    end)
    SERVICES.UserInputService.InputChanged:Connect(function(input)
        if speedDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setSpeedFromX(input.Position.X)
        end
    end)
    SERVICES.UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            speedDrag = false
        end
    end)

    speedKeybindCard = makeCard(speedScroll, 180, 382)
    speedPageCanvasSize = UDim2.fromOffset(0, 604)
    create("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 10),
        Size = UDim2.new(1, -24, 0, 20), Font = Enum.Font.GothamBold,
        Text = "Speed keybinds", TextColor3 = COLORS.Text, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, speedKeybindCard)
    create("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 30),
        Size = UDim2.new(1, -24, 0, 18), Font = Enum.Font.Gotham,
        Text = "Bind any key to a speed from 0.0x to 8.0x.", TextColor3 = COLORS.Muted, TextSize = 8,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, speedKeybindCard)

    bindsPage = makePage("Binds")
    bindsResetButton = makeButton(bindsPage, "Reset", UDim2.new(1, -82, 0, 0), UDim2.fromOffset(82, 30), COLORS.Panel, COLORS.Muted)
    bindsResetButton.ZIndex = 76
    create("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 0),
        Size = UDim2.new(1, -94, 0, 30), Font = Enum.Font.GothamBold,
        Text = "Animation Binds", TextColor3 = COLORS.Text, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, bindsPage)
    create("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 25),
        Size = UDim2.new(1, -4, 0, 20), Font = Enum.Font.Gotham,
        Text = "All bound animations across Library and Custom.", TextColor3 = COLORS.Muted, TextSize = 8,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, bindsPage)
    bindsScroll = create("ScrollingFrame", {
        BackgroundColor3 = COLORS.Panel2, BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52),
        CanvasSize = UDim2.fromOffset(0, 0), ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Ocean, ScrollBarImageTransparency = 0.15,
        ZIndex = 74,
    }, bindsPage)
    corner(bindsScroll, 9)
    stroke(bindsScroll, COLORS.Border, 0.25, 1)
    bindsLayout = create("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, bindsScroll)
    bindsPad = create("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, bindsScroll)
    bindsLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        bindsScroll.CanvasSize = UDim2.fromOffset(0, bindsLayout.AbsoluteContentSize.Y + 18)
    end)

    function getAnimationBindInfo(animId)
        animId = tostring(animId or "")
        for name, url in pairs(library) do
            if tostring(url) == animId then
                return tostring(name), "Library", {mode = "url", url = url, _animId = url, _name = name}
            end
        end
        for name, entry in pairs(customAnimations) do
            if type(entry) == "table" and animationEntryId(entry, name) == animId then
                return tostring(name), "Custom", entry
            end
        end
        return animId ~= "" and animId or "Unknown animation", "Unknown", nil
    end

    function buildAnimationBinds()
        if not bindsScroll then return end
        clearChildren(bindsScroll, {[bindsLayout] = true, [bindsPad] = true})
        bindRows = {}
        local ids = {}
        for animId, keyName in pairs(animationKeybinds) do
            if type(animId) == "string" and type(keyName) == "string" and keyName ~= "" then
                ids[#ids + 1] = animId
            end
        end
        local bindNames = {}
        local libraryByUrl = {}
        for name, url in pairs(library) do libraryByUrl[tostring(url)] = name end
        for _, id in ipairs(ids) do
            bindNames[id] = tostring(libraryByUrl[id] or getAnimationBindInfo(id)):lower()
        end
        table.sort(ids, function(a, b) return bindNames[a] < bindNames[b] end)
        if #ids == 0 then
            create("TextLabel", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54),
                Font = Enum.Font.Gotham, Text = "No animation keybinds set.",
                TextColor3 = COLORS.Muted, TextSize = 9, TextWrapped = true,
                ZIndex = 75,
            }, bindsScroll)
            return
        end
        for i, animId in ipairs(ids) do
            if i % 4 == 0 then task.wait() end
            local name, source, entry = getAnimationBindInfo(animId)
            local row = create("Frame", {
                BackgroundColor3 = COLORS.Background, BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 62), LayoutOrder = i, ZIndex = 75,
            }, bindsScroll)
            corner(row, 8)
            local title = create("TextLabel", {
                BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 6),
                Size = UDim2.new(1, -200, 0, 20), Font = Enum.Font.GothamSemibold,
                Text = name, TextColor3 = COLORS.Text, TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 76,
            }, row)
            local badge = create("TextLabel", {
                BackgroundColor3 = source == "Library" and COLORS.OceanDark or COLORS.Panel,
                BorderSizePixel = 0, Position = UDim2.fromOffset(10, 34),
                Size = UDim2.fromOffset(54, 18), Font = Enum.Font.GothamBold,
                Text = source, TextColor3 = source == "Library" and COLORS.OceanBright or COLORS.Muted,
                TextSize = 7, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 76,
            }, row)
            corner(badge, 5)
            create("TextLabel", {
                BackgroundTransparency = 1, Position = UDim2.fromOffset(70, 34),
                Size = UDim2.new(1, -260, 0, 18), Font = Enum.Font.Gotham,
                Text = "Key: " .. tostring(animationKeybinds[animId]), TextColor3 = COLORS.Muted, TextSize = 8,
                TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 76,
            }, row)
            local unbind = makeButton(row, "Unbind", UDim2.new(1, -92, 0.5, -14), UDim2.fromOffset(82, 28), COLORS.Panel, COLORS.Muted)
            unbind.ZIndex = 77
            unbind.MouseButton1Click:Connect(function()
                local oldKey = animationKeybinds[animId]
                animationKeybinds[animId] = nil
                saveReanimAnimationBinds()
                buildAnimationBinds()
                if buildLibrary then task.defer(buildLibrary) end
                if oldKey then
                    showPillNotification("Unbinded " .. tostring(name) .. " from " .. tostring(oldKey) .. ".", true)
                end
                setStatus("Unbound " .. tostring(name), "normal")
            end)
            bindRows[#bindRows + 1] = {id = animId, row = row, entry = entry}
        end
    end

    bindsResetButton.MouseButton1Click:Connect(function()
        showResetAnimationBindsConfirmation()
    end)

    libraryPage = makePage("Library")
    librarySearch = create("TextBox", {
        BackgroundColor3 = COLORS.Panel2,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, -90, 0, 30),
        Font = Enum.Font.Gotham,
        Text = "",
        PlaceholderText = "Search animations...",
        PlaceholderColor3 = COLORS.Muted,
        TextColor3 = COLORS.Text,
        TextSize = 10,
        ClearTextOnFocus = false,
    }, libraryPage)
    corner(librarySearch, 7)
    stroke(librarySearch, COLORS.Border, 0.25, 1)
    loadButton = makeButton(libraryPage, "Refresh", UDim2.new(1, -82, 0, 0), UDim2.fromOffset(82, 30), COLORS.OceanDark, COLORS.Text)
    libraryScroll = create("ScrollingFrame", {
        BackgroundColor3 = COLORS.Panel2,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 38),
        Size = UDim2.new(1, 0, 1, -38),
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Ocean,
    }, libraryPage)
    corner(libraryScroll, 9)
    stroke(libraryScroll, COLORS.Border, 0.25, 1)
    libLayout = create("UIListLayout", {Padding = UDim.new(0, 5)}, libraryScroll)
    libPad = create("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 42),
        PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    }, libraryScroll)
    libLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        libraryScroll.CanvasSize = UDim2.fromOffset(0, libLayout.AbsoluteContentSize.Y + 48)
    end)

    function buildLibrary()
        librarySearchGeneration = librarySearchGeneration + 1
        local generation = librarySearchGeneration
        local query = string.lower(librarySearch.Text or "")

        clearChildren(libraryScroll, {[libLayout] = true, [libPad] = true})
        libraryScroll.CanvasPosition = Vector2.new(0, 0)

        local names = {}
        for name in pairs(library) do
            if query == "" or string.find(string.lower(name), query, 1, true) then
                table.insert(names, name)
            end
        end
        table.sort(names)

        if #names == 0 then
            create("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 50),
                Font = Enum.Font.Gotham,
                Text = query ~= "" and "No matching animations." or "No animations loaded.\nPress Refresh to load the Onyx library.",
                TextColor3 = COLORS.Muted,
                TextSize = 10,
                TextWrapped = true,
            }, libraryScroll)
            return
        end

        local function addLibraryRow(i, name)
            if generation ~= librarySearchGeneration then return false end
            local entry = {mode = "url", url = library[name], _animId = library[name], _name = name}
            local row = create("Frame", {
                BackgroundColor3 = COLORS.Background,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 52),
                LayoutOrder = i,
            }, libraryScroll)
            corner(row, 7)

            create("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(10, 5),
                Size = UDim2.new(1, -250, 0, 18),
                Font = Enum.Font.GothamSemibold,
                Text = name,
                TextColor3 = COLORS.Text,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, row)

            local favState = isAnimationFavorite(name, entry)
            local fav = makeButton(row, favState and "★" or "☆", UDim2.new(1, -180, 0.5, -13), UDim2.fromOffset(30, 26), favState and COLORS.OceanDark or COLORS.Panel2, favState and COLORS.OceanBright or COLORS.Muted)
            fav.MouseButton1Click:Connect(function()
                toggleAnimationFavorite(name, entry)
                buildLibrary()
                if buildFavorites then buildFavorites() end
            end)

            local play = makeButton(row, playingName == name and "Stop" or "Play", UDim2.new(1, -142, 0.5, -13), UDim2.fromOffset(58, 26), COLORS.OceanDark, COLORS.Text)
            play:SetAttribute("AnimationName", name)
            play.MouseButton1Click:Connect(function()
                if playingName == name then
                    stopAnimation()
                else
                    playEntry(entry)
                end
            end)

            local bind = makeButton(row, getAnimationBind(entry, name) or "Bind", UDim2.new(1, -82, 0.5, -13), UDim2.fromOffset(56, 26), COLORS.Panel, COLORS.Muted)
            bind.MouseButton1Click:Connect(function() beginAnimationBind(entry, name, bind) end)
            return true
        end

        task.spawn(function()
            local batch = 4
            for i, name in ipairs(names) do
                if generation ~= librarySearchGeneration then return end
                addLibraryRow(i, name)
                if i % batch == 0 then
                    task.wait()
                end
            end
        end)
    end

    local librarySearchDebounce = 0
    librarySearch:GetPropertyChangedSignal("Text"):Connect(function()
        librarySearchDebounce = librarySearchDebounce + 1
        local token = librarySearchDebounce
        task.delay(0.075, function()
            if token == librarySearchDebounce then
                buildLibrary()
            end
        end)
    end)

    function fetchLibrary()
        local ok, raw = pcall(function() return game:HttpGet("https://onyxv2.lol/Animations.lua") end)
        if not ok or type(raw) ~= "string" or raw == "" then
            setStatus("Could not load Onyx animation library", "error")
            return
        end
        local parsed
        local fn = loadstring("return " .. raw) or loadstring(raw)
        if fn then
            local pok, result = pcall(fn)
            if pok and type(result) == "table" then parsed = result end
        end
        table.clear(library)
        if parsed then
            for name, value in pairs(parsed) do
                if type(name) == "string" and type(value) == "string" and value:match("^https?://") then
                    library[name] = value
                elseif type(value) == "table" then
                    local n = value.name or value.Name or value.animName or value.AnimName
                    local u = value.url or value.Url or value.link or value.Link
                    if type(n) == "string" and type(u) == "string" and u:match("^https?://") then
                        library[n] = u
                    end
                end
            end
        end
        if next(library) == nil then
            for name, url in raw:gmatch('%[?"([^"%-][^"]*)%]?%s*=%s*"(https?://[^"]+)"') do
                library[name] = url
            end
        end
        buildLibrary()
        if buildFavorites then buildFavorites() end
        if buildAnimationBinds then buildAnimationBinds() end
        setStatus("Loaded " .. tostring(#(function() local t={} for _ in pairs(library) do table.insert(t, 1) end return t end)()) .. " animations", "normal")
    end
    loadButton.MouseButton1Click:Connect(fetchLibrary)

    customPage = makePage("Custom")
    customCard = makeCard(customPage, 0, 206)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 12),
        Size = UDim2.new(1, -140, 0, 18),
        Font = Enum.Font.GothamBold,
        Text = "Custom animation",
        TextColor3 = COLORS.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, customCard)

    customName = create("TextBox", {
        BackgroundColor3 = COLORS.Background,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(14, 38),
        Size = UDim2.new(1, -28, 0, 28),
        Font = Enum.Font.Gotham,
        Text = "",
        PlaceholderText = "Animation name",
        PlaceholderColor3 = COLORS.Muted,
        TextColor3 = COLORS.Text,
        TextSize = 10,
        ClearTextOnFocus = false,
        TextWrapped = false,
        ClipsDescendants = true,
        ZIndex = 76,
    }, customCard)
    corner(customName, 7)

    customUrl = create("TextBox", {
        BackgroundColor3 = COLORS.Background,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(14, 72),
        Size = UDim2.new(1, -28, 0, 52),
        Font = Enum.Font.Code,
        Text = "",
        PlaceholderText = "https://onyxv2.lol/anims/...lua",
        PlaceholderColor3 = COLORS.Muted,
        TextColor3 = COLORS.Text,
        TextSize = 9,
        ClearTextOnFocus = false,
        TextWrapped = true,
        ClipsDescendants = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 76,
    }, customCard)
    corner(customUrl, 7)
    customCard.ClipsDescendants = true

    customListCard = nil
    customSaveUrl = nil
    customModeButton = nil
    customStop = nil

    function updateCustomInputMode(animated)
        if not customListCard then
            return
        end

        animated = animated ~= false

        local isCustom = customInputMode == "custom"

        local urlHeight = isCustom and 52 or 28
        local cardHeight = isCustom and 162 or 128
        local buttonY = isCustom and 128 or 94
        local listY = cardHeight + 8

        customUrl.PlaceholderText = isCustom
            and "Input Lua table/JSON animation data"
            or "https://onyxv2.lol/anims/...lua"
        customUrl.MultiLine = isCustom
        customUrl.TextWrapped = isCustom
        customUrl.TextYAlignment = isCustom and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center

        local cardSize = UDim2.new(1, -4, 0, cardHeight)
        local urlSize = UDim2.new(1, -28, 0, urlHeight)
        local savePos = UDim2.fromOffset(14, buttonY)
        local modePos = UDim2.fromOffset(92, buttonY)
        local stopPos = UDim2.fromOffset(176, buttonY)
        local statusPos = UDim2.fromOffset(248, buttonY)
        local statusSize = UDim2.new(1, -262, 0, 30)
        local listPos = UDim2.fromOffset(0, listY)

        local pageHeight = customPage.AbsoluteSize.Y
        local listHeight = math.max(100, pageHeight - listY - 8)
        local listSize = UDim2.new(1, -4, 0, listHeight)

        if animated then
            tween(customCard, {Size = cardSize}, 0.24)
            tween(customUrl, {Size = urlSize}, 0.24)
            tween(customSaveUrl, {Position = savePos}, 0.24)
            tween(customModeButton, {Position = modePos}, 0.24)
            tween(customStop, {Position = stopPos}, 0.24)
            tween(customStatus, {Position = statusPos, Size = statusSize}, 0.24)
            tween(customListCard, {Position = listPos, Size = listSize}, 0.24)
        else
            customCard.Size = cardSize
            customUrl.Size = urlSize
            customSaveUrl.Position = savePos
            customModeButton.Position = modePos
            customStop.Position = stopPos
            customStatus.Position = statusPos
            customStatus.Size = statusSize
            customListCard.Position = listPos
            customListCard.Size = listSize
        end
        if customEditorMinimized then
            task.defer(function()
                if customEditorMinimized then updateCustomEditorMinimized(false) end
            end)
        end
    end

    function updateCustomEditorMinimized(animated)
        if not customCard or not customListCard then return end
        local expandedHeight = customInputMode == "custom" and 162 or 128
        local listY = customEditorMinimized and 0 or (expandedHeight + 8)
        local listHeight = math.max(100, customPage.AbsoluteSize.Y - listY - 8)
        local cardTarget = customEditorMinimized and UDim2.new(1, -4, 0, 0) or UDim2.new(1, -4, 0, expandedHeight)
        local listTarget = UDim2.new(1, -4, 0, listHeight)
        if animated then
            tween(customCard, {Size = cardTarget}, 0.24)
            tween(customListCard, {Position = UDim2.fromOffset(0, listY), Size = listTarget}, 0.24)
        else
            customCard.Size = cardTarget
            customListCard.Position = UDim2.fromOffset(0, listY)
            customListCard.Size = listTarget
        end
        local visible = not customEditorMinimized
        if customName then customName.Visible = visible end
        if customUrl then customUrl.Visible = visible end
        if customSaveUrl then customSaveUrl.Visible = visible end
        if customModeButton then customModeButton.Visible = visible end
        if customStop then customStop.Visible = visible end
        if customStatus then customStatus.Visible = visible end
        if customMinimizeButton then
            customMinimizeButton.Text = customEditorMinimized and "Expand" or "Minimize"
            customMinimizeButton.BackgroundColor3 = customEditorMinimized and COLORS.OceanDark or COLORS.Panel
            customMinimizeButton.TextColor3 = customEditorMinimized and COLORS.Text or COLORS.Muted
            customMinimizeButton:SetAttribute("ReanimBaseColor", customMinimizeButton.BackgroundColor3)
            customMinimizeButton:SetAttribute("ReanimBaseTextColor", customMinimizeButton.TextColor3)
        end
        updateCustomCanvas()
    end

    customSaveUrl = makeButton(
        customCard, "Save",
        UDim2.fromOffset(14, 128), UDim2.fromOffset(72, 30),
        COLORS.Ocean, COLORS.White
    )

    customModeButton = makeButton(
        customCard, "Custom",
        UDim2.fromOffset(92, 128), UDim2.fromOffset(78, 30),
        COLORS.Panel, COLORS.Muted
    )

    customStop = makeButton(
        customCard, "Stop",
        UDim2.fromOffset(176, 128), UDim2.fromOffset(64, 30),
        COLORS.Panel, COLORS.Muted
    )

    customStatus = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(248, 128),
        Size = UDim2.new(1, -262, 0, 30),
        Font = Enum.Font.Gotham,
        Text = "",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, customCard)

    customListCard = makeCard(customPage, 170, 218)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -112, 0, 20),
        Font = Enum.Font.GothamBold,
        Text = "Saved animations",
        TextColor3 = COLORS.Text,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, customListCard)

    customRefreshButton = makeButton(
        customListCard, "Refresh",
        UDim2.new(1, -170, 0, 5), UDim2.fromOffset(76, 24),
        COLORS.Panel, COLORS.Muted
    )
    local customImportButton = makeButton(
        customListCard, "Import",
        UDim2.new(1, -88, 0, 5), UDim2.fromOffset(76, 24),
        COLORS.OceanDark, COLORS.Text
    )

    customScroll = create("ScrollingFrame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(6, 34),
        Size = UDim2.new(1, -12, 1, -40),
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Ocean,
        ScrollBarImageTransparency = 0.15,
        ZIndex = 74,
    }, customListCard)
    corner(customScroll, 7)

    customLayout = create("UIListLayout", {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, customScroll)

    function updateCustomCanvas()
        if customScroll and customLayout then
            customScroll.CanvasSize = UDim2.fromOffset(0, customLayout.AbsoluteContentSize.Y + 12)
        end
    end
    customLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCustomCanvas)
    customScroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCustomCanvas)
    customPage:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        updateCustomInputMode(false)
        updateCustomCanvas()
    end)

    customModeButton.Text = "Custom"
    customModeButton.BackgroundColor3 = COLORS.OceanDark
    customModeButton.TextColor3 = COLORS.Text
    customModeButton:SetAttribute("ReanimBaseColor", COLORS.OceanDark)
    customModeButton:SetAttribute("ReanimBaseTextColor", COLORS.Text)
    updateCustomInputMode(false)
    updateCustomEditorMinimized(false)

    customDurationLabels = customDurationLabels or setmetatable({}, {__mode = "k"})
    if not customDurationCache then
        customDurationCache = readJsonFile(REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Duration_Cache.json") or {}
        if type(customDurationCache) ~= "table" then customDurationCache = {} end
    end
    local durationCacheSaveToken = 0
    local function queueDurationCacheSave()
        durationCacheSaveToken = durationCacheSaveToken + 1
        local token = durationCacheSaveToken
        task.delay(2, function()
            if token ~= durationCacheSaveToken then return end
            writeJsonFile(REANIM_DATA_FOLDER .. "/Kuronami_Reanim_Duration_Cache.json", customDurationCache)
        end)
    end

    function buildCustomAnimationRow(name, entry, order)
        local row = create("Frame", {
            BackgroundColor3 = COLORS.Background,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 52),
            LayoutOrder = order,
            ZIndex = 75,
        }, customScroll)
        corner(row, 7)

        create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(10, 5),
            Size = UDim2.new(1, -260, 0, 18),
            Font = Enum.Font.GothamSemibold,
            Text = name,
            TextColor3 = COLORS.Text,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 76,
        }, row)

        local cacheKey = entry.sourceFile or entry.url or entry._animId or name
        local knownDuration = tonumber(entry.duration) or tonumber(customDurationCache[cacheKey]) or animationDuration(entry.kfData)
        if knownDuration and knownDuration > 0 then
            entry.duration = knownDuration
            entry._durationRevealed = true
        end
        local durationLabel = create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(10, 35),
            Size = UDim2.fromOffset(130, 15),
            Font = Enum.Font.Gotham,
            Text = entry.duration and string.format("Duration: %.2fs", entry.duration) or "Duration: unknown",
            Visible = reanimShowDurationHover and entry._durationRevealed == true,
            TextColor3 = COLORS.Muted,
            TextSize = 8,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 76,
        }, row)
        customDurationLabels[durationLabel] = entry

        row.MouseEnter:Connect(function()
            entry._durationRevealed = true
            durationLabel.Visible = reanimShowDurationHover
            if not reanimShowDurationHover or tonumber(entry.duration) or entry._durationLoading or entry._durationChecked then return end
            
            entry._durationLoading = true
            task.spawn(function()
                local raw
                if entry.sourceFile and readfile then
                    local ok, result = pcall(readfile, entry.sourceFile)
                    if ok and type(result) == "string" then raw = result end
                elseif entry.mode == "url" and type(entry.url) == "string" then
                    local ok, result = pcall(function() return game:HttpGet(entry.url) end)
                    if ok and type(result) == "string" then raw = result end
                end
                local found = 0
                if raw then
                    local checked = 0
                    for timeString in raw:gmatch("[Tt]ime%s*=%s*([%d%.]+[eE]?[%+%-]?%d*)") do
                        local time = tonumber(timeString)
                        if time and time > found then found = time end
                        checked = checked + 1
                        if checked % 400 == 0 then task.wait() end
                    end
                    for timeString in raw:gmatch('"[Tt]ime"%s*:%s*([%d%.]+[eE]?[%+%-]?%d*)') do
                        local time = tonumber(timeString)
                        if time and time > found then found = time end
                        checked = checked + 1
                        if checked % 400 == 0 then task.wait() end
                    end
                end
                entry._durationLoading = false
                entry._durationChecked = true
                if found > 0 then
                    entry.duration = found
                    customDurationCache[cacheKey] = found
                    queueDurationCacheSave()
                end
                if durationLabel and durationLabel.Parent then
                    durationLabel.Text = entry.duration and string.format("Duration: %.2fs", entry.duration) or "Duration: unknown"
                    durationLabel.Visible = reanimShowDurationHover and entry._durationRevealed == true
                end
            end)
        end)

        local modeText = entry.mode == "url" and "URL" or "FILE"
        local badge = create("TextLabel", {
            BackgroundColor3 = entry.mode == "url" and COLORS.OceanDark or COLORS.Panel,
            BorderSizePixel = 0,
            Position = UDim2.new(1, -266, 0, 6),
            Size = UDim2.fromOffset(42, 16),
            Font = Enum.Font.GothamBold,
            Text = modeText,
            TextColor3 = entry.mode == "url" and COLORS.OceanBright or COLORS.Muted,
            TextSize = 7,
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = 76,
        }, row)
        corner(badge, 4)

        local favState = isAnimationFavorite(name, entry)
        local fav = makeButton(
            row, favState and "★" or "☆",
            UDim2.new(1, -218, 0.5, -13), UDim2.fromOffset(30, 26),
            favState and COLORS.OceanDark or COLORS.Panel2, favState and COLORS.OceanBright or COLORS.Muted
        )
        fav.ZIndex = 77
        fav.MouseButton1Click:Connect(function()
            toggleAnimationFavorite(name, entry)
            refreshCustomAnimations()
            if buildFavorites then buildFavorites() end
        end)

        local play = makeButton(
            row, playingName == name and "Stop" or "Play",
            UDim2.new(1, -180, 0.5, -13), UDim2.fromOffset(58, 26),
            COLORS.OceanDark, COLORS.Text
        )
        play.ZIndex = 77
        play:SetAttribute("AnimationName", name)
        play.MouseButton1Click:Connect(function()
            if playingName == name then
                stopAnimation()
            else
                playEntry(entry)
            end
        end)

        local bind = makeButton(
            row, getAnimationBind(entry, name) or "Bind",
            UDim2.new(1, -120, 0.5, -13), UDim2.fromOffset(56, 26),
            COLORS.Panel, COLORS.Muted
        )
        bind.ZIndex = 77
        bind.MouseButton1Click:Connect(function()
            beginAnimationBind(entry, name, bind)
        end)

        local delete = makeButton(
            row, "×",
            UDim2.new(1, -62, 0.5, -13), UDim2.fromOffset(48, 26),
            COLORS.Panel, COLORS.Muted
        )
        delete.ZIndex = 77
        delete.MouseButton1Click:Connect(function()
            if entry.sourceFile and type(delfile) == "function" then
                pcall(delfile, entry.sourceFile)
            end
            customAnimations[name] = nil
            if playingName == name then
                stopAnimation()
            end
            saveReanimAnimations()
            if customRefreshButton then
                customRefreshButton.Text = "Refresh"
            end
            refreshCustomAnimations()
        end)
    end

    customFileCache = customFileCache or {}

    local function renderCustomAnimations(names, generation)
        if not customScroll then return end
        clearChildren(customScroll, {[customLayout] = true})
        customScroll.CanvasPosition = Vector2.new(0, 0)
        if #names == 0 then
            create("TextLabel", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42), Font = Enum.Font.Gotham, Text = "No saved animations yet.\nDrop .lua, .txt, or .json files into kuronami/reanim.", TextColor3 = COLORS.Muted, TextSize = 9, TextWrapped = true, ZIndex = 75}, customScroll)
            updateCustomCanvas()
            return
        end
        customRenderGeneration = generation
        task.spawn(function()
            local batch = 2
            for i, name in ipairs(names) do
                if generation ~= customRefreshGeneration then return end
                local entry = customAnimations[name]
                if entry then buildCustomAnimationRow(name, entry, i) end
                if i % batch == 0 then
                    updateCustomCanvas()
                    task.wait(0.04)
                end
            end
            if generation == customRefreshGeneration then updateCustomCanvas() end
            if generation == customRefreshGeneration then customRefreshBusy = false end
        end)
    end

    refreshCustomAnimations = function()
        if customRefreshBusy then return end
        customRefreshBusy = true
        customRefreshGeneration = customRefreshGeneration + 1
        local generation = customRefreshGeneration
        task.spawn(function()
            local okScan, scanErr = pcall(function()
                ensureReanimDataFolder()
                local files = listAnimationFiles()
                
                for name, entry in pairs(customAnimations) do
                    if type(entry) == "table" and entry.sourceFile then
                        local file = tostring(entry.sourceFile):lower():gsub("\\", "/")
                        local stem = (file:match("([^/]+)$") or file):gsub("%.[^%.]+$", "")
                        if stem:match("^kuronami_reanim_") and (
                            stem:match("settings$") or stem:match("animations$")
                            or stem:match("favorites$") or stem:match("keybinds$")
                            or stem:match("binds$") or stem:match("recents$")
                        ) then
                            customAnimations[name] = nil
                            customFileCache[entry.sourceFile] = nil
                        end
                    end
                end
                local seen = {}
                local changed = false
                local parsedCount, indexedCount, failedCount = 0, 0, 0
                local errorExamples = {}
                local eagerBudget = 256 * 1024
                for i, path in ipairs(files) do
                    if generation ~= customRefreshGeneration then return end
                    seen[path] = true
                    if customRefreshButton then
                        customRefreshButton.Text = string.format("%d/%d", i, #files)
                    end
                    local cached = customFileCache[path]
                    if not cached or not customAnimations[cached.name] then
                        local name = animationDisplayNameFromFile(path)

                        local entry = {
                            mode = "lazyfile", sourceFile = path,
                            _animId = "file:" .. path, _name = name,
                        }
                        customAnimations[name] = entry
                        customFileCache[path] = {name = name}
                        changed = true
                        indexedCount = indexedCount + 1
                        
                        local size = nil
                        if type(getfilesize) == "function" then
                            local sizeOk, result = pcall(getfilesize, path)
                            if sizeOk then size = tonumber(result) end
                        end
                        
                        if size and size <= eagerBudget then
                            task.wait()
                            local raw = readTextFile(path)
                            if raw then
                                local ext = path:match("%.[^%.]+$") or ".lua"
                                local parseOk, frames, parseErr = pcall(parseAnimationSource, raw, ext)
                                if parseOk and type(frames) == "table" then
                                    entry.mode = "table"
                                    entry.kfData = frames
                                    entry.duration = animationDuration(frames)
                                    parsedCount = parsedCount + 1
                                else

                                    failedCount = failedCount + 1
                                    if #errorExamples < 8 then
                                        errorExamples[#errorExamples + 1] = tostring(name) .. ": " .. tostring(parseOk and parseErr or frames)
                                    end
                                end
                            end
                        end
                    end
                    if i % 3 == 0 then task.wait(0.035) end
                end
                for path, cached in pairs(customFileCache) do
                    if generation ~= customRefreshGeneration then return end
                    if not seen[path] then
                        if cached and cached.name then customAnimations[cached.name] = nil end
                        customFileCache[path] = nil
                        changed = true
                    end
                end
                local names = {}
                for name in pairs(customAnimations) do names[#names + 1] = name end
                table.sort(names, function(x, y) return tostring(x):lower() < tostring(y):lower() end)
                if customRefreshButton then customRefreshButton.Text = "Refresh" end
                renderCustomAnimations(names, generation)
                local message = string.format("Indexed %d new animation files (%d parsed, %d deferred)", indexedCount, parsedCount, indexedCount - parsedCount)
                if failedCount > 0 then message = message .. string.format("; %d need format checks", failedCount) end
                setStatus(message, "normal")
                if #errorExamples > 0 then
                    for _, detail in ipairs(errorExamples) do warn("[Kuronami Reanim] " .. detail) end
                end
                if changed then
                    task.defer(function()
                        if generation ~= customRefreshGeneration then return end
                        if buildFavorites then buildFavorites() end
                        if buildAnimationBinds then buildAnimationBinds() end
                    end)
                end
                if #names == 0 then customRefreshBusy = false end
            end)
            if not okScan then
                customRefreshBusy = false
                if customRefreshButton then customRefreshButton.Text = "Refresh" end
                warn("[Kuronami Reanim] File index error: " .. tostring(scanErr))
                setStatus("File scan error: " .. tostring(scanErr):sub(1, 110), "error")
            end
        end)
    end

    local importPopup = create("Frame", {
        Name = "KuronamiReanimImportPopup",
        BackgroundColor3 = COLORS.Panel,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(250, 112),
        Visible = false,
        ZIndex = 120,
    }, customPage)
    corner(importPopup, 10)
    stroke(importPopup, COLORS.OceanBright, 0.18, 1.5)
    create("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 10),
        Size = UDim2.new(1, -20, 0, 26), Font = Enum.Font.GothamBold,
        Text = "Where would you like to import from?",
        TextColor3 = COLORS.Text, TextSize = 10, TextWrapped = true,
        ZIndex = 121,
    }, importPopup)
    local sl8ImportButton = makeButton(importPopup, "sl8", UDim2.fromOffset(14, 53), UDim2.fromOffset(100, 30), COLORS.OceanDark, COLORS.Text)
    sl8ImportButton.ZIndex = 122
    local cancelImportButton = makeButton(importPopup, "Cancel", UDim2.new(1, -114, 0, 53), UDim2.fromOffset(100, 30), COLORS.Panel2, COLORS.Muted)
    cancelImportButton.ZIndex = 122
    local importBusy = false

    customImportButton.MouseButton1Click:Connect(function()
        if importBusy then
            showPillNotification("An animation import is already running.", false)
            return
        end
        importPopup.Visible = true
        importPopup.BackgroundTransparency = 1
        importPopup.Size = UDim2.fromOffset(230, 100)
        tween(importPopup, {BackgroundTransparency = 0, Size = UDim2.fromOffset(250, 112)}, 0.18)
    end)
    cancelImportButton.MouseButton1Click:Connect(function()
        tween(importPopup, {BackgroundTransparency = 1, Size = UDim2.fromOffset(230, 100)}, 0.14)
        task.delay(0.15, function()
            if importPopup and importPopup.Parent then importPopup.Visible = false end
        end)
    end)
    sl8ImportButton.MouseButton1Click:Connect(function()
        if importBusy then return end
        importBusy = true
        importPopup.Visible = false
        showPillNotification("Importing animations from sl8...", true)
        task.spawn(function()
            local imported, failed, scanned = 0, 0, 0

            local sourceFolders = {
                "slate/reanimation",
                "Slate/reanimation",
                "slate/Reanimation",
                "Slate/Reanimation",
                "./slate/reanimation",
                "./Slate/reanimation",
                "workspace/slate/reanimation",
                "Workspace/slate/reanimation",
                "workspace/Slate/reanimation",
                "Workspace/Slate/reanimation",
                "slate\\reanimation",
                "Slate\\reanimation",
            }
            local sourceFiles, sourceFolder, lastListError
            if type(listfiles) ~= "function" then
                importBusy = false
                showPillNotification("Import failed: listfiles is unavailable.", false)
                return
            end
            local function tryFolder(candidateFolder)
                local ok, result = pcall(listfiles, candidateFolder)
                if not ok then
                    lastListError = tostring(result)
                    return false
                end
                if type(result) == "table" then

                    if #result > 0 then
                        sourceFolder, sourceFiles = candidateFolder, result
                        return true
                    end
                    if not sourceFiles then sourceFolder, sourceFiles = candidateFolder, result end
                end
                return false
            end
            for _, candidateFolder in ipairs(sourceFolders) do
                if tryFolder(candidateFolder) then break end
            end

            if not sourceFiles or #sourceFiles == 0 then
                local rootOk, rootEntries = pcall(listfiles, ".")
                if rootOk and type(rootEntries) == "table" then
                    for _, entryValue in ipairs(rootEntries) do
                        local entry = tostring(entryValue)
                        local normalized = entry:gsub("\\", "/"):gsub("/+$", "")
                        local lowerEntry = normalized:lower()
                        local candidate
                        if lowerEntry:match("/workspace$") or lowerEntry == "workspace" then
                            candidate = normalized .. "/slate/reanimation"
                        elseif lowerEntry:match("/slate$") or lowerEntry == "slate" then
                            candidate = normalized .. "/reanimation"
                        end
                        if candidate and tryFolder(candidate) then break end
                    end
                elseif not rootOk then
                    lastListError = tostring(rootEntries)
                end
            end
            if type(sourceFiles) ~= "table" then
                importBusy = false
                local detail = lastListError and (" (" .. lastListError:gsub("[\r\n]", " "):sub(1, 90) .. ")") or ""
                showPillNotification("Import failed: cannot find slate/reanimation" .. detail, false)
                return
            end
            if #sourceFiles == 0 then
                importBusy = false
                showPillNotification("Import failed: slate/reanimation was found but contains no listed files.", false)
                return
            end
            ensureReanimDataFolder()
            for i, sourcePath in ipairs(sourceFiles) do
                if i > 1 and i % 2 == 0 then task.wait() end
                local path = tostring(sourcePath)
                local lower = path:lower()
                local ext = lower:match("(%.[%w]+)$")
                if ext == ".lua" or ext == ".txt" or ext == ".json" or ext == ".dat" then
                    scanned = scanned + 1
                    local raw
                    local readOk = pcall(function()
                        if type(readfile) ~= "function" then error("readfile unavailable") end
                        raw = readfile(path)
                    end)
                    local frames
                    if readOk and type(raw) == "string" and raw ~= "" then
                        local parseOk, result = pcall(parseAnimationSource, raw, ext)
                        if parseOk then frames = result end
                    end
                    if frames then
                        local normalizedPath = path:gsub("\\", "/")
                        local baseName = normalizedPath:match("[^/]+$") or ("sl8_animation_" .. tostring(i))
                        baseName = baseName:gsub("%.[^%.]+$", "")
                        local displayName = animationDisplayNameFromFile(baseName .. ext)
                        local savedPath = saveAnimationSourceFile("sl8_" .. displayName, raw, ext)
                        if savedPath then
                            local savedName = animationDisplayNameFromFile(savedPath)
                            customAnimations[savedName] = {
                                mode = "table", kfData = frames, rawSrc = raw,
                                sourceFile = savedPath, duration = animationDuration(frames),
                                _animId = "file:" .. savedPath, _name = savedName,
                            }
                            customFileCache[savedPath] = {name = savedName}
                            imported = imported + 1
                        else
                            failed = failed + 1
                        end
                    else
                        failed = failed + 1
                    end
                end
                if i % 2 == 0 then
                    if i % 20 == 0 then
                        showPillNotification("Importing sl8 animations... " .. tostring(i) .. "/" .. tostring(#sourceFiles), true)
                    end
                    task.wait()
                end
            end
            saveReanimAnimations()
            
            customRefreshBusy = false
            refreshCustomAnimations()
            importBusy = false
            local function plural(n) return n == 1 and "animation" or "animations" end
            local message = "Successfully added " .. imported .. " " .. plural(imported)
                .. " | Failed to add " .. failed .. " " .. plural(failed)
            showPillNotification(message, failed == 0)
            setStatus(message, failed > 0 and "error" or "normal")
        end)
    end)

    customRefreshButton.MouseButton1Click:Connect(function()
        if customRefreshBusy then
            setStatus("Custom animations are still refreshing...", "normal")
            return
        end
        refreshCustomAnimations()
        setStatus("Refreshing custom animations...", "normal")
    end)

    customModeButton.MouseButton1Click:Connect(function()
        customInputMode = customInputMode == "url" and "custom" or "url"
        customModeButton.Text = customInputMode == "custom" and "Custom" or "URL"
        customModeButton.BackgroundColor3 = customInputMode == "custom" and COLORS.OceanDark or COLORS.Panel
        customModeButton.TextColor3 = customInputMode == "custom" and COLORS.Text or COLORS.Muted
        updateCustomInputMode(true)
        if customInputMode == "custom" then
            setStatus("Custom mode: paste Lua table or JSON data", "normal")
        else
            setStatus("URL mode: paste an animation URL", "normal")
        end
    end)

    customSaveUrl.MouseButton1Click:Connect(function()
        local name = customName.Text:gsub("^%s*(.-)%s*$", "%1")
        local input = customUrl.Text:gsub("^%s*(.-)%s*$", "%1")
        if input == "" then
            setStatus(customInputMode == "custom" and "Paste Lua table or JSON animation data" or "Enter an animation URL", "error")
            return
        end
        name = name ~= "" and name or "Custom Animation"

        task.spawn(function()
            if customInputMode == "custom" then
                local extension = ".lua"
                local decoded = jsonDecode(input)
                if type(decoded) == "table" then
                    extension = ".json"
                end

                local frames, err = parseAnimationSource(input, extension)
                if not frames then
                    setStatus("Invalid Lua table/JSON animation data", "error")
                    return
                end

                local savedPath = saveAnimationSourceFile(name, input, extension)
                if not savedPath then
                    setStatus("Could not save animation file", "error")
                    return
                end

                local savedName = animationDisplayNameFromFile(savedPath)
                customAnimations[savedName] = {
                    mode = "table",
                    kfData = frames,
                    rawSrc = input,
                    sourceFile = savedPath,
                    duration = animationDuration(frames),
                    _animId = "file:" .. savedPath,
                    _name = savedName,
                }
                saveReanimAnimations()
                refreshCustomAnimations()
                customName.Text = ""
                customUrl.Text = ""
                setStatus("Successfully saved animation.", "normal")
                showPillNotification("Successfully saved animation.", true)
                return
            end

            if not input:match("^https?://") then
                setStatus("Enter a valid animation URL", "error")
                return
            end

            setStatus("Downloading animation...", "normal")
            local ok, raw = pcall(function() return game:HttpGet(input) end)
            if not ok or type(raw) ~= "string" or raw == "" then
                setStatus("Could not download animation", "error")
                return
            end

            local extension = ".lua"
            local decoded = jsonDecode(raw)
            if type(decoded) == "table" then extension = ".json" end

            local savedPath = saveAnimationSourceFile(name, raw, extension)
            if not savedPath then
                setStatus("Could not save animation file", "error")
                return
            end

            local frames = parseAnimationSource(raw, extension)
            if frames then
                local savedName = animationDisplayNameFromFile(savedPath)
                customAnimations[savedName] = {
                    mode = "table",
                    kfData = frames,
                    rawSrc = raw,
                    sourceFile = savedPath,
                    duration = animationDuration(frames),
                    _animId = "file:" .. savedPath,
                    _name = savedName,
                }
            end
            saveReanimAnimations()
            refreshCustomAnimations()
            customName.Text = ""
            customUrl.Text = ""
            setStatus("Successfully saved animation.", "normal")
            showPillNotification("Successfully saved animation.", true)
        end)
    end)

    customStop.MouseButton1Click:Connect(stopAnimation)

    favoritesPage = makePage("Favs")
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(2, 0),
        Size = UDim2.new(1, -4, 0, 24),
        Font = Enum.Font.GothamBold,
        Text = "Favorites",
        TextColor3 = COLORS.Text,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, favoritesPage)
    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(2, 22),
        Size = UDim2.new(1, -4, 0, 20),
        Font = Enum.Font.Gotham,
        Text = "Animations you have favorited from Library or Custom.",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, favoritesPage)
    favoritesScroll = create("ScrollingFrame", {
        BackgroundColor3 = COLORS.Panel2,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 48),
        Size = UDim2.new(1, 0, 1, -48),
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Ocean,
    }, favoritesPage)
    corner(favoritesScroll, 9)
    stroke(favoritesScroll, COLORS.Border, 0.25, 1)
    favLayout = create("UIListLayout", {Padding = UDim.new(0, 5)}, favoritesScroll)
    favPad = create("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 24),
        PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    }, favoritesScroll)
    favLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        favoritesScroll.CanvasSize = UDim2.fromOffset(0, favLayout.AbsoluteContentSize.Y + 30)
    end)

    buildFavorites = function()
        if not favoritesScroll then return end
        clearChildren(favoritesScroll, {[favLayout] = true, [favPad] = true})
        local entries = {}
        local seen = {}
        for name, url in pairs(library) do
            local entry = {mode = "url", url = url, _animId = url, _name = name}
            if isAnimationFavorite(name, entry) then
                local id = animationEntryId(entry, name)
                if not seen[id] then
                    seen[id] = true
                    table.insert(entries, {name = name, entry = entry, source = "Library"})
                end
            end
        end
        for name, entry in pairs(customAnimations) do
            if type(entry) == "table" and isAnimationFavorite(name, entry) then
                local id = animationEntryId(entry, name)
                if not seen[id] then
                    seen[id] = true
                    table.insert(entries, {name = name, entry = entry, source = "Custom"})
                end
            end
        end
        table.sort(entries, function(a, b) return tostring(a.name):lower() < tostring(b.name):lower() end)
        if #entries == 0 then
            create("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 52),
                Font = Enum.Font.Gotham,
                Text = "No favorite animations yet.\nFavorite an animation from Library or Custom.",
                TextColor3 = COLORS.Muted,
                TextSize = 10,
                TextWrapped = true,
            }, favoritesScroll)
            return
        end
        for i, record in ipairs(entries) do
            local row = create("Frame", {
                BackgroundColor3 = COLORS.Background,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 40),
                LayoutOrder = i,
            }, favoritesScroll)
            corner(row, 7)
            local entry, name = record.entry, record.name
            local fav = makeButton(row, "★", UDim2.new(1, -216, 0.5, -13), UDim2.fromOffset(30, 26), COLORS.OceanDark, COLORS.OceanBright)
            fav.MouseButton1Click:Connect(function()
                toggleAnimationFavorite(name, entry)
                buildFavorites()
                buildLibrary()
                refreshCustomAnimations()
            end)
            local play = makeButton(row, playingName == name and "Stop" or "Play", UDim2.new(1, -182, 0.5, -13), UDim2.fromOffset(58, 26), COLORS.OceanDark, COLORS.Text)
            play:SetAttribute("AnimationName", name)
            play.MouseButton1Click:Connect(function()
                if playingName == name then
                    stopAnimation()
                else
                    playEntry(entry)
                end
            end)
            local bind = makeButton(row, getAnimationBind(entry, name) or "Bind", UDim2.new(1, -120, 0.5, -13), UDim2.fromOffset(56, 26), COLORS.Panel, COLORS.Muted)
            bind.MouseButton1Click:Connect(function() beginAnimationBind(entry, name, bind) end)
            
            local removeFavorite = makeButton(row, "×", UDim2.new(1, -62, 0.5, -13), UDim2.fromOffset(48, 26), COLORS.Panel, COLORS.Muted)
            removeFavorite.MouseButton1Click:Connect(function()
                toggleAnimationFavorite(name, entry)
                buildFavorites()
                if buildLibrary then buildLibrary() end
            end)
            create("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(10, 0),
                Size = UDim2.new(1, -230, 1, 0),
                Font = Enum.Font.GothamSemibold,
                Text = name .. "  ·  " .. record.source,
                TextColor3 = COLORS.Text,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, row)
        end
    end

    recentsPage = makePage("Recents")
    recentsScroll = create("ScrollingFrame", {
        BackgroundColor3 = COLORS.Panel2,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 1, 0),
        CanvasSize = UDim2.fromOffset(0, 0),
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Ocean,
        ScrollBarImageTransparency = 0.15,
    }, recentsPage)
    corner(recentsScroll, 9)
    stroke(recentsScroll, COLORS.Border, 0.25, 1)
    recentsLayout = create("UIListLayout", {Padding = UDim.new(0, 5)}, recentsScroll)
    recentsPad = create("UIPadding", {
        PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12),
        PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    }, recentsScroll)

    function updateRecentsCanvas()
        if recentsScroll and recentsLayout then
            recentsScroll.CanvasSize = UDim2.fromOffset(0, recentsLayout.AbsoluteContentSize.Y + 18)
        end
    end
    recentsLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateRecentsCanvas)

    function buildRecents()
        if not recentsScroll then return end
        clearChildren(recentsScroll, {[recentsLayout] = true, [recentsPad] = true})
        local count = math.min(50, #recentAnimations)
        if count == 0 then
            create("TextLabel", {
                BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 42),
                Font = Enum.Font.Gotham, Text = "No animations played yet.",
                TextColor3 = COLORS.Muted, TextSize = 9, ZIndex = 75,
            }, recentsScroll)
        else
            for i = 1, count do
                local item = recentAnimations[i]
                local source = item.Source == "C" and "C" or "L"
                local row = create("Frame", {
                    BackgroundColor3 = COLORS.Background, BorderSizePixel = 0,
                    Size = UDim2.new(1, 0, 0, 48), LayoutOrder = i, ZIndex = 75,
                }, recentsScroll)
                corner(row, 7)
                local badge = create("TextLabel", {
                    BackgroundColor3 = source == "C" and COLORS.OceanDark or COLORS.Panel,
                    BorderSizePixel = 0, Position = UDim2.fromOffset(8, 8),
                    Size = UDim2.fromOffset(26, 16), Font = Enum.Font.GothamBold,
                    Text = "[" .. source .. "]",
                    TextColor3 = source == "C" and COLORS.OceanBright or COLORS.Muted,
                    TextSize = 7, ZIndex = 76,
                }, row)
                corner(badge, 5)
                create("TextLabel", {
                    BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 5),
                    Size = UDim2.new(1, -145, 0, 20), Font = Enum.Font.GothamSemibold,
                    Text = tostring(item.Name), TextColor3 = COLORS.Text, TextSize = 10,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 76,
                }, row)
                create("TextLabel", {
                    BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 25),
                    Size = UDim2.new(1, -145, 0, 15), Font = Enum.Font.Gotham,
                    Text = source == "C" and "Custom" or "Library",
                    TextColor3 = COLORS.Muted, TextSize = 8,
                    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 76,
                }, row)
                local key = create("TextLabel", {
                    BackgroundColor3 = COLORS.Panel, BorderSizePixel = 0,
                    AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
                    Size = UDim2.fromOffset(82, 24), Font = Enum.Font.GothamSemibold,
                    Text = "Bind: " .. tostring(item.Key or "None"),
                    TextColor3 = COLORS.Muted, TextSize = 8, ZIndex = 76,
                }, row)
                corner(key, 6)
            end
        end
        updateRecentsCanvas()
    end

    buildRecents()

    limbPage = makePage("Limb")
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(2,0), Size=UDim2.new(1,-4,0,28), Font=Enum.Font.GothamBold, Text="Limb Controls", TextColor3=COLORS.Text, TextSize=13, TextXAlignment=Enum.TextXAlignment.Left}, limbPage)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(2,23), Size=UDim2.new(1,-4,0,26), Font=Enum.Font.Gotham, Text="R15 limb tracking · smooth extension · camera tracking", TextColor3=COLORS.Muted, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, limbPage)
    local limbInfo = makeCard(limbPage, 52, 34)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(10,3), Size=UDim2.new(1,-20,0,25), Font=Enum.Font.Gotham, Text="Stretching requires an active R15 reanimation rig.", TextColor3=COLORS.Muted, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, limbInfo)
    local limbRows = {
      {id="Head", title="Head Tracker", desc="Head follows camera look direction"},
      {id="LeftArm", title="Left Arm Pointer", desc="Lower arm + hand extend; upper arm stays anchored"},
      {id="RightArm", title="Right Arm Pointer", desc="Lower arm + hand extend; upper arm stays anchored"},
      {id="LeftLeg", title="Left Leg Pointer", desc="Lower leg + foot extend; upper leg stays anchored"},
      {id="RightLeg", title="Right Leg Pointer", desc="Lower leg + foot extend; upper leg stays anchored"},
      {id="Torso", title="Torso Camera Control", desc="Torso follows camera look direction"},
    }
    local limbScroll = create("ScrollingFrame", {
      BackgroundColor3=COLORS.Panel2, BorderSizePixel=0,
      Position=UDim2.fromOffset(0,90), Size=UDim2.new(1,0,1,-100),
      CanvasSize=UDim2.fromOffset(0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y,
      ScrollBarThickness=3, ScrollBarImageColor3=COLORS.Ocean,
      ScrollBarImageTransparency=0.15, ScrollingDirection=Enum.ScrollingDirection.Y,
      ClipsDescendants=true,
    }, limbPage)
    corner(limbScroll, 9)
    stroke(limbScroll, COLORS.Border, 0.25, 1)
    create("UIPadding", {PaddingTop=UDim.new(0,7), PaddingBottom=UDim.new(0,14), PaddingLeft=UDim.new(0,7), PaddingRight=UDim.new(0,7)}, limbScroll)
    local limbListLayout = create("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, limbScroll)
    for index, item in ipairs(limbRows) do
      local row = create("Frame", {BackgroundColor3=COLORS.Background, BorderSizePixel=0, Size=UDim2.new(1,-2,0,43), LayoutOrder=index}, limbScroll)
      corner(row, 7)
      create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,3), Size=UDim2.new(1,-116,0,17), Font=Enum.Font.GothamSemibold, Text=item.title, TextColor3=COLORS.Text, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, row)
      create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,20), Size=UDim2.new(1,-116,0,17), Font=Enum.Font.Gotham, Text=item.desc, TextColor3=COLORS.Muted, TextSize=7, TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true}, row)
      local toggle = makeButton(row, "OFF", UDim2.new(1,-52,0,9), UDim2.fromOffset(44,25), COLORS.Panel, COLORS.Muted)
      toggle.TextSize = 8
      limbFeatureButtons[item.id] = toggle
      toggle.MouseButton1Click:Connect(function()
        if item.id ~= "Head" and item.id ~= "Torso" then
          local loaded = api or ensureLoaded()
          local clone = loaded and loaded.get_clone and loaded.get_clone(LocalPlayer)
          local hum = clone and clone:FindFirstChildOfClass("Humanoid")
          if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then
            if showPillNotification then showPillNotification("Limb stretching requires an R15 reanimation rig.", false) end
            return
          end
        end
        limbFeatureEnabled[item.id] = not limbFeatureEnabled[item.id]
        toggle.Text = limbFeatureEnabled[item.id] and "ON" or "OFF"
        local active = limbFeatureEnabled[item.id]
        tween(toggle, {BackgroundColor3=active and COLORS.OceanDark or COLORS.Panel, TextColor3=active and COLORS.OceanBright or COLORS.Muted}, 0.18)
        if item.id == "LeftArm" or item.id == "RightArm" or item.id == "LeftLeg" or item.id == "RightLeg" then
          local bind = limbMouseBindButtons[item.id]
          if bind then bind.Visible = active end
          if not active then limbMouseHeld[item.id] = false end
        end
      end)
      if item.id == "LeftArm" or item.id == "RightArm" or item.id == "LeftLeg" or item.id == "RightLeg" then
        local bind = makeButton(row, "M1", UDim2.new(1,-112,0,9), UDim2.fromOffset(54,25), COLORS.Panel, COLORS.Muted)
        bind.TextSize = 7
        bind.Visible = false
        limbMouseBindButtons[item.id] = bind
        bind.MouseButton1Click:Connect(function()
          limbBindListeningFeature = item.id
          bind.Text = "Press mouse"
          bind.Visible = true
          if showPillNotification then showPillNotification("Press a mouse button to bind this limb, or Escape to cancel.", true) end
        end)
      end
    end
    
    local torsoModeRow = create("Frame", {BackgroundColor3=COLORS.Background, BorderSizePixel=0, Size=UDim2.new(1,-2,0,42), LayoutOrder=#limbRows+1}, limbScroll)
    corner(torsoModeRow, 7)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,2), Size=UDim2.new(1,-120,0,20), Font=Enum.Font.GothamSemibold, Text="Torso tracking range", TextColor3=COLORS.Text, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, torsoModeRow)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,20), Size=UDim2.new(1,-120,0,18), Font=Enum.Font.Gotham, Text="360 / 180 / Free", TextColor3=COLORS.Muted, TextSize=8, TextXAlignment=Enum.TextXAlignment.Left}, torsoModeRow)
    local torsoModes = {"360", "180", "Free"}
    local torsoModeButton = makeButton(torsoModeRow, "Mode: " .. limbTorsoTrackingMode, UDim2.new(1,-112,0,8), UDim2.fromOffset(103,26), COLORS.Panel, COLORS.OceanBright)
    torsoModeButton.TextSize = 9
    torsoModeButton.MouseButton1Click:Connect(function()
        local at = table.find(torsoModes, limbTorsoTrackingMode) or 1
        limbTorsoTrackingMode = torsoModes[at % #torsoModes + 1]
        torsoModeButton.Text = "Mode: " .. limbTorsoTrackingMode
        if saveReanimSettings then task.defer(saveReanimSettings) end
    end)
    local headInfoRow = create("Frame", {BackgroundColor3=COLORS.Background, BorderSizePixel=0, Size=UDim2.new(1,-2,0,34), LayoutOrder=#limbRows+2}, limbScroll)
    corner(headInfoRow, 7)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,0), Size=UDim2.new(1,-16,1,0), Font=Enum.Font.Gotham, Text="Head: smooth, unrestricted 360° camera rotation", TextColor3=COLORS.Muted, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true}, headInfoRow)
    local retractRow = create("Frame", {BackgroundColor3=COLORS.Background, BorderSizePixel=0, Size=UDim2.new(1,-2,0,36), LayoutOrder=#limbRows+3}, limbScroll)
    corner(retractRow, 7)
    create("TextLabel", {BackgroundTransparency=1, Position=UDim2.fromOffset(8,0), Size=UDim2.new(1,-90,1,0), Font=Enum.Font.GothamSemibold, Text="Retract / Unstretch key", TextColor3=COLORS.Text, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left}, retractRow)
    limbRetractBindButton = makeButton(retractRow, limbRetractKey, UDim2.new(1,-70,0,5), UDim2.fromOffset(60,26), COLORS.Panel, COLORS.OceanBright)
    limbRetractBindButton.TextSize=8
    limbRetractBindButton.MouseButton1Click:Connect(function() limbBindListeningFeature = "RetractKey"; limbRetractBindButton.Text = "Press key" end)
    local function limbHover(button, base, activeBase)
      button.MouseEnter:Connect(function() if not (button.Text == "ON") then tween(button,{BackgroundColor3=COLORS.Panel,TextColor3=COLORS.OceanBright},0.12) end end)
      button.MouseLeave:Connect(function() local on=button.Text=="ON"; tween(button,{BackgroundColor3=on and COLORS.OceanDark or base,TextColor3=on and COLORS.OceanBright or COLORS.Muted},0.12) end)
    end
    for _, b in pairs(limbFeatureButtons) do limbHover(b, COLORS.Panel, COLORS.OceanDark) end

    keybindsPage = speedPage
    keybindRows = {}
    keybindListening = nil
    speedDefaults = {1.5, 2.0, 0.5, 0.25, 0.75, 3.0}
    for i = 1, 6 do

        local cardY = 54 + (i - 1) * 52
        local card = makeCard(speedKeybindCard, cardY, 44)
        card.Position = UDim2.fromOffset(8, cardY)
        card.Size = UDim2.new(1, -16, 0, 44)

        local speedBox = create("TextBox", {
            BackgroundColor3 = COLORS.Background,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(10, 8),
            Size = UDim2.fromOffset(64, 28),
            Font = Enum.Font.GothamBold,
            Text = tostring(speedDefaults[i]),
            PlaceholderText = "Speed",
            TextColor3 = COLORS.Text,
            PlaceholderColor3 = COLORS.Muted,
            TextSize = 10,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = 74,
        }, card)
        corner(speedBox, 6)
        stroke(speedBox, COLORS.Border, 0.25, 1)

        create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(78, 0),
            Size = UDim2.fromOffset(12, 44),
            Font = Enum.Font.GothamBold,
            Text = "x",
            TextColor3 = COLORS.Muted,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = 74,
        }, card)

        local bind = makeButton(
            card,
            "Bind",
            UDim2.fromOffset(94, 8),
            UDim2.new(1, -104, 0, 28),
            COLORS.Panel,
            COLORS.Muted
        )
        bind.ZIndex = 75

        local slot = {speedBox = speedBox, bind = bind, keyName = nil}
        keybindRows[i] = slot
        bind.MouseButton1Click:Connect(function()

            if slot.keyName then
                local oldKey = slot.keyName
                speedKeybinds[oldKey] = nil
                slot.keyName = nil
                slot._boundSpeed = nil
                keybindListening = nil
                bind.Text = "Bind"
                bind.TextColor3 = COLORS.Muted
                showPillNotification("Unbinded Speed from " .. tostring(oldKey) .. ".", true)
                saveReanimKeybinds()
                return
            end

            if keybindListening == slot then
                keybindListening = nil
                bind.Text = "Bind"
                bind.TextColor3 = COLORS.Muted
                return
            end

            keybindListening = slot
            bind.Text = "Press key"
            bind.TextColor3 = COLORS.OceanBright
        end)
        speedBox.FocusLost:Connect(function()
            local n = tonumber(speedBox.Text)
            if n then speedBox.Text = string.format("%.2g", math.clamp(n, 0.0, 8.0)) end
        end)
    end

    local function cancelReanimBindCapture()
        local limbFeature = limbBindListeningFeature
        limbBindListeningFeature = nil
        if limbFeature == "RetractKey" then
            if limbRetractBindButton and limbRetractBindButton.Parent then
                limbRetractBindButton.Text = limbRetractKey or "Q"
            end
        elseif limbFeature and limbMouseBindButtons[limbFeature] then
            local btn = limbMouseBindButtons[limbFeature]
            if btn.Parent then btn.Text = (limbMouseBinds[limbFeature] or "MouseButton1"):gsub("MouseButton", "M") end
        end
        local limbAction = limbBindListening
        limbBindListening = nil
        if limbAction and limbBindButtons[limbAction] then
            local btn = limbBindButtons[limbAction]
            if btn.Parent then
                btn.Text = limbKeybinds[limbAction] or "Bind"
                btn.TextColor3 = limbKeybinds[limbAction] and COLORS.OceanBright or COLORS.Muted
            end
        end
        local animationTarget = animationBindListening
        animationBindListening = nil
        if animationTarget and animationTarget.button and animationTarget.button.Parent then
            local entryId = animationEntryId(animationTarget.entry, animationTarget.name)
            local existing = animationKeybinds[entryId]
            animationTarget.button.Text = existing or "Bind"
            animationTarget.button.TextColor3 = existing and COLORS.OceanBright or COLORS.Muted
        end
        local speedSlot = keybindListening
        keybindListening = nil
        if speedSlot and speedSlot.bind and speedSlot.bind.Parent then
            speedSlot.bind.Text = speedSlot.keyName or "Bind"
            speedSlot.bind.TextColor3 = speedSlot.keyName and COLORS.OceanBright or COLORS.Muted
        end
        
        for feature in pairs(limbMouseHeld) do limbMouseHeld[feature] = false end
    end

    SERVICES.UserInputService.InputBegan:Connect(function(input, processed)
        if input.KeyCode == Enum.KeyCode.Escape then
            cancelReanimBindCapture()
            return
        end
        if processed then return end
        if limbBindListeningFeature then
            local feature = limbBindListeningFeature
            limbBindListeningFeature = nil
            if feature == "RetractKey" then
                if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode.Name ~= "Escape" then
                    limbRetractKey = input.KeyCode.Name
                    if limbRetractBindButton then limbRetractBindButton.Text = limbRetractKey end
                end
            elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
                limbMouseBinds[feature] = input.UserInputType.Name
                if limbMouseBindButtons[feature] then limbMouseBindButtons[feature].Text = input.UserInputType.Name:gsub("MouseButton", "M") end
            elseif input.KeyCode == Enum.KeyCode.Escape then
                if limbMouseBindButtons[feature] then limbMouseBindButtons[feature].Text = limbMouseBinds[feature]:gsub("MouseButton", "M") end
            end
            return
        end
        if not processed and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3) then
            for feature, bindName in pairs(limbMouseBinds) do
                if limbFeatureEnabled[feature] and input.UserInputType.Name == bindName then limbMouseHeld[feature] = true end
            end
        end
        if processed then return end

        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            if limbBindListening or animationBindListening or keybindListening then
                showPillNotification("Mouse buttons cannot be used for Reanim keybinds. Nothing changed.", false)
                if limbBindListening then
                    local action = limbBindListening
                    limbBindListening = nil
                    if limbBindButtons[action] then
                        limbBindButtons[action].Text = limbKeybinds[action] or "Bind"
                        limbBindButtons[action].TextColor3 = limbKeybinds[action] and COLORS.OceanBright or COLORS.Muted
                    end
                elseif animationBindListening then
                    local target = animationBindListening
                    animationBindListening = nil
                    if target.button and target.button.Parent then
                        target.button.Text = "Bind"
                        target.button.TextColor3 = COLORS.Muted
                    end
                elseif keybindListening then
                    local slot = keybindListening
                    keybindListening = nil
                    if slot.bind and slot.bind.Parent then
                        slot.bind.Text = slot.keyName or "Bind"
                        slot.bind.TextColor3 = slot.keyName and COLORS.OceanBright or COLORS.Muted
                    end
                end
            end
            return
        end
        local keyName = input.KeyCode and input.KeyCode.Name
        if not keyName or keyName == "Unknown" then return end
        if keyName == limbRetractKey then
            for feature in pairs(limbMouseHeld) do limbMouseHeld[feature] = false end
        end
        if limbBindListening then
            local action = limbBindListening
            limbBindListening = nil
            if keyName == "Escape" or keyName == "Backspace" or keyName == "Delete" then
                local oldKey = limbKeybinds[action]
                limbKeybinds[action] = nil
                if oldKey then
                    showPillNotification("Unbinded " .. tostring(action) .. " from " .. tostring(oldKey) .. ".", true)
                end
            else
                local owner = getKeybindOwner(keyName, nil)
                if owner and limbKeybinds[action] ~= keyName then
                    showPillNotification(tostring(keyName) .. " is already binded to " .. tostring(owner) .. ". Nothing changed.", false)
                else
                    for oldAction, oldKey in pairs(limbKeybinds) do
                        if oldKey == keyName and oldAction ~= action then limbKeybinds[oldAction] = nil end
                    end
                    limbKeybinds[action] = keyName
                    showPillNotification("Binded " .. tostring(action) .. " to " .. tostring(keyName) .. ".", true)
                end
            end
            saveLimbKeybinds()
            updateLimbBindVisuals()
            return
        end
        if animationBindListening then
            local target = animationBindListening
            animationBindListening = nil
            local key = keyName
            if key == "Escape" or key == "Backspace" or key == "Delete" then
                setAnimationBind(target.entry, target.name, nil)
                target.button.Text = "Bind"
                target.button.TextColor3 = COLORS.Muted
                showPillNotification("Unbinded " .. tostring(target.name) .. " from its keybind.", true)
            else
                local targetId = animationEntryId(target.entry, target.name)
                local owner = getKeybindOwner(key, targetId)
                if owner then
                    target.button.Text = "Bind"
                    target.button.TextColor3 = COLORS.Muted
                    showPillNotification(tostring(key) .. " is already binded to " .. tostring(owner) .. ". Nothing changed.", false)
                    if buildFavorites then buildFavorites() end
                    if buildAnimationBinds then buildAnimationBinds() end
                    return
                end

                local bound = setAnimationBind(target.entry, target.name, key)
                if bound then
                    target.button.Text = key
                    target.button.TextColor3 = COLORS.OceanBright
                    showPillNotification("Binded " .. tostring(target.name) .. " to " .. tostring(key) .. ".", true)
                else
                    target.button.Text = "Bind"
                    target.button.TextColor3 = COLORS.Muted
                end
            end
            saveReanimAnimationBinds()
            if buildFavorites then buildFavorites() end
            if buildAnimationBinds then buildAnimationBinds() end
            return
        end
        if keybindListening then
            local slot = keybindListening
            local n = math.clamp(tonumber(slot.speedBox.Text) or 0, 0.0, 8.0)
            slot.speedBox.Text = string.format("%.2g", n)
            local owner = getKeybindOwner(keyName, nil)
            if owner and slot.keyName ~= keyName then
                showPillNotification(tostring(keyName) .. " is already binded to " .. tostring(owner) .. ". Nothing changed.", false)
                keybindListening = nil
                slot.bind.Text = "Bind"
                slot.bind.TextColor3 = COLORS.Muted
                return
            end
            for oldKey, oldSpeed in pairs(speedKeybinds) do
                if oldSpeed == slot._boundSpeed and oldKey ~= keyName then speedKeybinds[oldKey] = nil end
            end
            slot.keyName = keyName
            slot._boundSpeed = n
            speedKeybinds[keyName] = n
            slot.bind.Text = keyName
            slot.bind.TextColor3 = COLORS.OceanBright
            keybindListening = nil
            showPillNotification("Binded Speed " .. tostring(n) .. "x to " .. tostring(keyName) .. ".", true)
            saveReanimKeybinds()
            return
        end
        if limbKeybinds.Toggle == keyName then
            setLimbEnabled(not limbManipulationEnabled)
            refreshLimbStateLabel()
            return
        elseif limbKeybinds.Extend == keyName then
            setLimbExtended(true)
            refreshLimbStateLabel()
            return
        elseif limbKeybinds.Retract == keyName then
            setLimbExtended(false)
            refreshLimbStateLabel()
            return
        end
        local boundSpeed = speedKeybinds[keyName]
        local playedAnimation = false
        for name, url in pairs(library) do
            local entry = {mode = "url", url = url, _animId = url, _name = name}
            if animationKeybinds[animationEntryId(entry, name)] == keyName then
                if isOn() then
                    playEntry(entry)
                    playedAnimation = true
                end
                break
            end
        end
        if not playedAnimation then
            for name, entry in pairs(customAnimations) do
                if type(entry) == "table" and animationKeybinds[animationEntryId(entry, name)] == keyName then
                    if isOn() then
                        playEntry(entry)
                        playedAnimation = true
                    end
                    break
                end
            end
        end
        if playedAnimation then return end
        local boundSpeed = speedKeybinds[keyName]
        if boundSpeed ~= nil then
            updateSpeedUI(math.clamp(tonumber(boundSpeed) or 0, 0.0, 8.0), true)
        end
    end)

    statesPage = makePage("States")
    stateNames = {"Idle", "Run", "Jump"}

    function closeStateDropdown(dropdown, instant)
        if not dropdown then return end
        dropdown.open = false
        dropdown.searchGeneration = (dropdown.searchGeneration or 0) + 1
        if dropdown.fadeTween then pcall(function() dropdown.fadeTween:Cancel() end) end
        if instant then
            dropdown.frame.Visible = false
            dropdown.frame.BackgroundTransparency = 0
            dropdown.stroke.Transparency = 0.25
            for _, child in ipairs(dropdown.rows or {}) do
                child.BackgroundTransparency = 0
                child.TextTransparency = 0
            end
            return
        end
        dropdown.fadeTween = tween(dropdown.frame, {BackgroundTransparency = 1}, 0.13)
        tween(dropdown.stroke, {Transparency = 1}, 0.13)
        for _, child in ipairs(dropdown.rows or {}) do
            tween(child, {BackgroundTransparency = 1, TextTransparency = 1}, 0.10)
        end
        task.delay(0.14, function()
            if not dropdown.open and dropdown.frame and dropdown.frame.Parent then
                dropdown.frame.Visible = false
            end
        end)
    end

    function setStatePickerMode(dropdown, searching, instant)
        if not dropdown then return end
        dropdown.searching = searching
        local box = dropdown.box
        local picker = dropdown.pickerButton
        if not box or not picker then return end
        if instant then
            box.Visible = searching
            picker.Visible = not searching
            box.BackgroundTransparency = searching and 0 or 1
            box.TextTransparency = searching and 0 or 1
            picker.BackgroundTransparency = searching and 1 or 0
            picker.TextTransparency = searching and 1 or 0
            return
        end
        if searching then
            picker.Active = false
            tween(picker, {BackgroundTransparency = 1, TextTransparency = 1}, 0.12)
            task.delay(0.10, function()
                if dropdown.searching and picker.Parent then picker.Visible = false end
            end)
            box.Visible = true
            box.BackgroundTransparency = 1
            box.TextTransparency = 1
            tween(box, {BackgroundTransparency = 0, TextTransparency = 0}, 0.16)
        else
            box.Active = false
            tween(box, {BackgroundTransparency = 1, TextTransparency = 1}, 0.12)
            task.delay(0.10, function()
                if not dropdown.searching and box.Parent then box.Visible = false end
            end)
            picker.Visible = true
            picker.BackgroundTransparency = 1
            picker.TextTransparency = 1
            picker.Active = true
            tween(picker, {BackgroundTransparency = 0, TextTransparency = 0}, 0.16)
        end
    end

    function refreshStatePicker(dropdown)
        local selected = dropdown.selected
        if selected then
            dropdown.pickerButton.Text = "[" .. tostring(selected.source or "L") .. "]  " .. tostring(selected.name)
        else
            dropdown.pickerButton.Text = "Search animations..."
        end
    end

    function buildStateDropdown(dropdown)
        if not dropdown or not dropdown.open then return end
        local generation = (dropdown.searchGeneration or 0) + 1
        dropdown.searchGeneration = generation

        clearChildren(dropdown.scroll, {[dropdown.layout] = true, [dropdown.pad] = true})
        dropdown.rows = {}
        local query = string.lower((dropdown.box.Text or ""):gsub("^%s*(.-)%s*$", "%1"))
        local items = {}

        for name, url in pairs(library) do
            if type(name) == "string" and (query == "" or string.find(string.lower(name), query, 1, true)) then
                table.insert(items, {name = name, source = "L", entry = {mode = "url", url = url, _animId = url, _name = name}})
            end
        end
        for name, entry in pairs(customAnimations) do
            if type(name) == "string" and type(entry) == "table" and (query == "" or string.find(string.lower(name), query, 1, true)) then
                table.insert(items, {name = name, source = "C", entry = entry})
            end
        end
        table.sort(items, function(a, b)
            local al, bl = string.lower(a.name), string.lower(b.name)
            if al == bl then return a.source < b.source end
            return al < bl
        end)
        dropdown.items = items
        dropdown.scroll.CanvasSize = UDim2.fromOffset(0, math.max(0, #items * 30 + 8))

        if #items == 0 then
            local empty = create("TextLabel", {
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 32),
                Font = Enum.Font.Gotham,
                Text = query == "" and "No animations loaded" or "No matching animations",
                TextColor3 = COLORS.Muted,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextTransparency = 0,
                LayoutOrder = 1,
            }, dropdown.scroll)
            table.insert(dropdown.rows, empty)
            return
        end

        local function chooseStateAnimation(item)
            if generation ~= dropdown.searchGeneration then return end
            dropdown.selected = item
            stateSelections[dropdown.stateName] = item.name
            stateSelectionEntries[dropdown.stateName] = item
            dropdown.box.Text = item.name
            saveReanimAnimations()
            refreshStatePicker(dropdown)
            setStatus("Successfully set " .. tostring(item.name) .. " for " .. dropdown.stateName .. ".", "normal")
            showPillNotification("Successfully set " .. tostring(item.name) .. " for " .. dropdown.stateName .. ".", true)
            closeStateDropdown(dropdown, false)
            setStatePickerMode(dropdown, false, false)
        end

        local function addStateRow(i, item)
            if generation ~= dropdown.searchGeneration then return false end
            local row = create("TextButton", {
                BackgroundColor3 = COLORS.Background,
                BackgroundTransparency = 0,
                BorderSizePixel = 0,
                Size = UDim2.new(1, 0, 0, 27),
                Font = Enum.Font.GothamSemibold,
                Text = "[" .. item.source .. "]  " .. item.name,
                TextColor3 = COLORS.Text,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Left,
                AutoButtonColor = false,
                Selectable = false,
                LayoutOrder = i,
                TextTransparency = 0,
            }, dropdown.scroll)
            corner(row, 6)
            local base = COLORS.Background
            local hover = base:Lerp(Color3.new(0, 0, 0), 0.18)
            row.MouseEnter:Connect(function() tween(row, {BackgroundColor3 = hover}, 0.13) end)
            row.MouseLeave:Connect(function() tween(row, {BackgroundColor3 = base}, 0.16) end)
            row.MouseButton1Click:Connect(function() chooseStateAnimation(item) end)
            table.insert(dropdown.rows, row)
            return true
        end

        task.spawn(function()
            local batch = 12
            for i, item in ipairs(items) do
                if generation ~= dropdown.searchGeneration or not dropdown.open then return end
                addStateRow(i, item)
                if i % batch == 0 then task.wait() end
            end
            if generation == dropdown.searchGeneration and dropdown.open then
                for _, child in ipairs(dropdown.rows) do
                    if child:IsA("GuiObject") then
                        child.BackgroundTransparency = 1
                        child.TextTransparency = 1
                        tween(child, {BackgroundTransparency = 0, TextTransparency = 0}, 0.12)
                    end
                end
            end
        end)
    end

    function openStateDropdown(dropdown)
        if not dropdown then return end
        for _, other in pairs(stateDropdowns) do
            if other ~= dropdown then
                closeStateDropdown(other, false)
                if other.searching then setStatePickerMode(other, false, false) end
            end
        end
        dropdown.open = true
        dropdown.searching = true
        dropdown.frame.Visible = true
        dropdown.frame.BackgroundTransparency = 1
        dropdown.stroke.Transparency = 1
        for _, child in ipairs(dropdown.rows or {}) do
            child.BackgroundTransparency = 1
            child.TextTransparency = 1
        end
        setStatePickerMode(dropdown, true, false)
        buildStateDropdown(dropdown)
        tween(dropdown.frame, {BackgroundTransparency = 0}, 0.16)
        tween(dropdown.stroke, {Transparency = 0.25}, 0.16)
        pcall(function() dropdown.box:CaptureFocus() end)
    end

    for i, stateName in ipairs(stateNames) do
        local card = makeCard(statesPage, (i - 1) * 82, 74)
        card.ZIndex = 74
        create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(12, 9),
            Size = UDim2.fromOffset(70, 18),
            Font = Enum.Font.GothamBold,
            Text = stateName,
            TextColor3 = COLORS.Text,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 75,
        }, card)
        local box = create("TextBox", {
            BackgroundColor3 = COLORS.Background,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(86, 7),
            Size = UDim2.new(1, -98, 0, 26),
            Font = Enum.Font.Gotham,
            Text = "",
            PlaceholderText = "Search animations...",
            PlaceholderColor3 = COLORS.Muted,
            TextColor3 = COLORS.Text,
            TextSize = 9,
            ClearTextOnFocus = false,
            Visible = false,
            ZIndex = 77,
        }, card)
        corner(box, 6)
        stroke(box, COLORS.Border, 0.25, 1)

        local pickerButton = makeButton(card, "Search animations...", UDim2.fromOffset(86, 7), UDim2.new(1, -98, 0, 26), COLORS.Background, COLORS.Muted)
        pickerButton.ZIndex = 77
        pickerButton.AutoButtonColor = false
        pickerButton.TextXAlignment = Enum.TextXAlignment.Left
        pickerButton.TextTruncate = Enum.TextTruncate.AtEnd
        pickerButton.TextSize = 9
        pickerButton.Active = true
        stroke(pickerButton, COLORS.Border, 0.25, 1)

        local dropdownFrame = create("Frame", {
            BackgroundColor3 = COLORS.Background,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(86, (i - 1) * 82 + 37),
            Size = UDim2.new(1, -98, 0, 100),
            Visible = false,
            ZIndex = 90,
        }, statesPage)
        corner(dropdownFrame, 8)
        local dropdownStroke = stroke(dropdownFrame, COLORS.Border, 0.25, 1)
        dropdownFrame.Active = true
        local scroll = create("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.fromOffset(5, 5),
            Size = UDim2.new(1, -10, 1, -10),
            CanvasSize = UDim2.fromOffset(0, 0),
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = COLORS.Ocean,
            ZIndex = 91,
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, dropdownFrame)
        local layout = create("UIListLayout", {Padding = UDim.new(0, 3)}, scroll)
        local pad = create("UIPadding", {PaddingTop = UDim.new(0, 1), PaddingBottom = UDim.new(0, 1)}, scroll)
        local dropdown = {
            stateName = stateName, box = box, pickerButton = pickerButton,
            frame = dropdownFrame, stroke = dropdownStroke, scroll = scroll,
            layout = layout, pad = pad, rows = {}, items = {}, pending = nil,
            selected = nil, open = false, searching = false,
        }
        stateDropdowns[stateName] = dropdown

        pickerButton.MouseButton1Click:Connect(function()
            if stateSelections[stateName] ~= nil then
                stateSelections[stateName] = nil
                stateSelectionEntries[stateName] = nil
                dropdown.selected = nil
                dropdown.pending = nil
                box.Text = ""
                saveReanimAnimations()
                closeStateDropdown(dropdown, false)
                setStatePickerMode(dropdown, false, false)
                refreshStatePicker(dropdown)
                setStatus("Successfully removed animation for " .. stateName .. ".", "normal")
                showPillNotification("Successfully removed animation for " .. stateName .. ".", true)
                return
            end
            openStateDropdown(dropdown)
        end)

        box.Focused:Connect(function()
            if not dropdown.open then openStateDropdown(dropdown) end
        end)
        local stateSearchDebounce = 0
        box:GetPropertyChangedSignal("Text"):Connect(function()
            stateSearchDebounce = stateSearchDebounce + 1
            local token = stateSearchDebounce
            if dropdown.open then
                task.delay(0.075, function()
                    if token == stateSearchDebounce and dropdown.open then buildStateDropdown(dropdown) end
                end)
            end
        end)
        box.FocusLost:Connect(function()
            task.delay(0.04, function()
                if dropdown.open then

                end
            end)
        end)

        stateBoxes[stateName] = box
    end

    SERVICES.UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
            for feature, bindName in pairs(limbMouseBinds) do
                if input.UserInputType.Name == bindName then limbMouseHeld[feature] = false end
            end
        end
    end)

    pcall(function()
        SERVICES.GuiService.MenuOpened:Connect(function()
            cancelReanimBindCapture()
        end)
    end)

    SERVICES.UserInputService.InputBegan:Connect(function(input, processed)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
        task.defer(function()
            for _, dropdown in pairs(stateDropdowns) do
                if dropdown.open then
                    local pos = input.Position
                    local function inside(gui)
                        if not gui or not gui.Visible then return false end
                        local ap, as = gui.AbsolutePosition, gui.AbsoluteSize
                        return pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
                    end
                    if not inside(dropdown.frame) and not inside(dropdown.box) and not inside(dropdown.pickerButton) then
                        closeStateDropdown(dropdown, false)
                        setStatePickerMode(dropdown, false, false)
                    end
                end
            end
        end)
    end)
    stateHint = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 250),
        Size = UDim2.new(1, 0, 0, 36),
        Font = Enum.Font.Gotham,
        Text = "State playback follows your movement while reanimation is on.\nLeave a state blank to keep the current animation.",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, statesPage)

    function getMovementState()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not hum or not root then return "Idle" end
        if hum.FloorMaterial == Enum.Material.Air then return "Jump" end
        local v = root.AssemblyLinearVelocity
        if Vector2.new(v.X, v.Z).Magnitude > 2 then return "Run" end
        return "Idle"
    end

    scheduleStateResume = function(delayTime)
        stateResumeToken = (stateResumeToken or 0) + 1
        local token = stateResumeToken
        task.delay(delayTime or stateResumeDelay, function()
            if token ~= stateResumeToken or not isOn() then return end
            if not stateManualOverride then return end
            stateManualOverride = false
            stateManualLastPlayAt = 0
            stateEngineLastMovementState = nil
            if startStateEngine and not stateEngineConnection then startStateEngine() end
        end)
    end

    startStateEngine = function()
        if stateEngineConnection then return end
        stateEngineLastMovementState = nil
        stateEngineActiveAnimation = nil

        stateEngineConnection = SERVICES.RunService.Heartbeat:Connect(function()
            if not isOn() then return end
            local loaded = api or ensureLoaded()
            if not loaded then return end
            local clone = loaded.get_clone and loaded.get_clone(LocalPlayer) or nil
            if not clone or not clone.Parent then return end

            if stateManualOverride then
                local okPlaying, active = pcall(function() return loaded.is_animation_playing() end)
                if okPlaying and not active then
                    if os.clock() - stateManualLastPlayAt >= stateResumeDelay then
                        stateManualOverride = false
                        stateManualLastPlayAt = 0
                        stateEngineLastMovementState = nil
                        scheduleStateResume(0)
                    end
                end
                return
            end

            local moveState = getMovementState()
            local name = stateSelections[moveState]
            local selected = stateSelectionEntries[moveState]
            local selectedEntry = selected and selected.entry or nil
            if not selectedEntry and name then
                if selected and selected.source == "C" then
                    selectedEntry = customAnimations[name]
                elseif library[name] then
                    local url = library[name]
                    selectedEntry = {mode = "url", url = url, _animId = url, _name = name}
                else
                    selectedEntry = customAnimations[name]
                end
            end

            if name and selectedEntry then
                if playingName ~= name then
                    stateEngineInvoking = true
                    local okPlay = playEntry(selectedEntry)
                    stateEngineInvoking = false
                    if okPlay then stateEngineActiveAnimation = name end
                end
            elseif stateEngineLastMovementState ~= moveState then
                if stateEngineActiveAnimation and playingName == stateEngineActiveAnimation then
                    if loaded.stop_animation then pcall(function() loaded.stop_animation() end) end
                    playingName = nil
                    setStatus("Reanimation enabled", "normal")
                end
                stateEngineActiveAnimation = nil
            end

            stateEngineLastMovementState = moveState
        end)
    end

    function refreshPlaying()
        if playingValue then
            playingValue.Text = playingName and tostring(playingName) or "Stopped"
        end
        if customStatus then
            customStatus.Text = playingName and ("Playing: " .. tostring(playingName)) or "Stopped"
        end

        if ScreenGui and ScreenGui.Parent then
            for _, obj in ipairs(ScreenGui:GetDescendants()) do
                if obj:IsA("TextButton") then
                    local animationName = obj:GetAttribute("AnimationName")
                    if animationName then
                        obj.Text = (playingName == animationName) and "Stop" or "Play"
                    end
                end
            end
        end
    end

    task.spawn(function()
        local lastName = nil
        while ScreenGui.Parent do
            local liveName = nil
            if api and api.is_animation_playing then
                local ok, active, identifier = pcall(api.is_animation_playing)
                if ok and active then
                    if playingName then
                        local named = customAnimations[playingName]
                        local libraryId = library[playingName]
                        local matches = (named and (named._animId or named.url or named._name or playingName) == identifier)
                            or libraryId == identifier or playingName == identifier
                        if not matches then playingName = nil end
                    end
                    if not playingName then
                        for name, entry in pairs(customAnimations) do
                            if (entry._animId or entry.url or entry._name or name) == identifier then liveName = name; break end
                        end
                        if not liveName then
                            for name, url in pairs(library) do
                                if url == identifier then liveName = name; break end
                            end
                        end
                        playingName = liveName or identifier
                    end
                else
                    playingName = nil
                end
            else
                playingName = nil
            end
            if playingName ~= lastName then
                lastName = playingName
                if refreshPlaying then refreshPlaying() end
            end
            task.wait(0.35)
        end
    end)

    characterConnection = LocalPlayer.CharacterAdded:Connect(function(character)

        if character == reanimExpectedCharacter then
            reanimDebug("CHARACTER", "Ignored internal reanimation CharacterAdded swap")
            return
        end
        if api and api.is_reanimated and api.get_clone then
            local okReanimated, reanimated = pcall(api.is_reanimated)
            local okClone, activeClone = pcall(api.get_clone, LocalPlayer)
            if okReanimated and reanimated and okClone and activeClone == character then
                return
            end
        end
        if state == "turning_off" then
            return
        end

        task.wait(0.5)
        if ScreenGui and ScreenGui.Parent ~= CoreGui then
            pcall(function() ScreenGui.Parent = CoreGui end)
        end

        stopStateEngine()
        if api then pcall(function() api.stop_animation() end) end
        state = "off"
        playingName = nil
        updateToggle()
        setStatus("Character respawned. Reanimation is off.", "normal")
    end)

    task.spawn(function()
        while ScreenGui and ScreenGui.Parent do
            if not ScreenGui.Parent then
                pcall(function() ScreenGui.Parent = CoreGui end)
            end
            task.wait(1)
        end
    end)

    statusPill = create("Frame", {
        Name = "KuronamiReanimStatus",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 58),
        Size = statusPillBaseSize,
        BackgroundColor3 = COLORS.Black,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 60,
    }, ScreenGui)
    statusPill.BackgroundColor3 = COLORS.Black
    statusPill.BackgroundTransparency = 0
    statusPill.BorderSizePixel = 0
    corner(statusPill, 17)
    stroke(statusPill, COLORS.Border, 0.15, 1)
    statusDot = create("Frame", {
        BackgroundColor3 = COLORS.Border,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(10, 13),
        Size = UDim2.fromOffset(8, 8),
        ZIndex = 61,
    }, statusPill)
    corner(statusDot, 4)
    statusText = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(25, 0),
        Size = UDim2.new(1, -78, 1, 0),
        Font = Enum.Font.GothamSemibold,
        Text = "REANIM OFF",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 61,
    }, statusPill)
    statusToggle = makeButton(statusPill, "OFF", UDim2.new(1, -48, 0.5, -12), UDim2.fromOffset(40, 24), COLORS.Panel2, COLORS.Muted)
    statusToggle.ZIndex = 62
    statusToggle.BackgroundTransparency = 0
    statusToggle.BorderSizePixel = 0
    statusToggle.AutoButtonColor = false
    statusToggle.Selectable = false
    statusToggle.MouseButton1Click:Connect(toggle)

    resetConfirmationFrame = create("Frame", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 38),
        Size = UDim2.new(1, -24, 0, 58), Visible = false, ZIndex = 64,
        ClipsDescendants = false,
    }, statusPill)
    resetConfirmationTitle = create("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, 24), Font = Enum.Font.GothamSemibold,
        Text = "Are you sure you want to reset all animation keybinds?",
        TextColor3 = COLORS.Text, TextSize = 9, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 65,
    }, resetConfirmationFrame)
    resetYesButton = makeButton(resetConfirmationFrame, "Yes", UDim2.new(0.5, -74, 0, 30), UDim2.fromOffset(66, 24), COLORS.OceanDark, COLORS.Text)
    resetNoButton = makeButton(resetConfirmationFrame, "No", UDim2.new(0.5, 8, 0, 30), UDim2.fromOffset(66, 24), COLORS.Panel2, COLORS.Muted)
    resetYesButton.ZIndex = 65
    resetNoButton.ZIndex = 65
    resetConfirmationSize = UDim2.fromOffset(360, 104)
    resetConfirmationActive = false
    resetConfirmationToken = 0

    function hideResetAnimationBindsConfirmation(message)
        resetConfirmationToken = resetConfirmationToken + 1
        local token = resetConfirmationToken
        resetConfirmationActive = false
        local finishMessage = message or ""
        if resetConfirmationFrame then
            tween(resetConfirmationFrame, {Position = UDim2.fromOffset(12, 38)}, 0.18)
            for _, child in ipairs(resetConfirmationFrame:GetDescendants()) do
                if child:IsA("TextLabel") or child:IsA("TextButton") then
                    tween(child, {TextTransparency = 1}, 0.16)
                elseif child:IsA("UIStroke") then
                    tween(child, {Transparency = 1}, 0.16)
                end
            end
        end
        tween(statusPill, {Size = statusPillBaseSize}, 0.22)
        task.delay(0.20, function()
            if token ~= resetConfirmationToken then return end
            if resetConfirmationFrame then resetConfirmationFrame.Visible = false end
            statusText.Visible = true
            statusToggle.Visible = true
            statusPill.ZIndex = 60
            statusText.Text = finishMessage
            statusText.TextColor3 = COLORS.Text
            updateStatusPillMessageWidth(true)
            if menuMinimized then
                fadeStatusPillIn()
                task.delay(1.65, function()
                    if token == resetConfirmationToken and statusText then updateStatusPill() end
                end)
            else
                task.delay(1.35, function()
                    if token ~= resetConfirmationToken then return end
                    fadeStatusPillOut()
                end)
            end
        end)
    end

    function showResetAnimationBindsConfirmation()
        if resetConfirmationActive then return end
        resetConfirmationToken = resetConfirmationToken + 1
        resetConfirmationActive = true
        statusPill.Visible = true
        statusPill.ZIndex = 90
        statusText.Visible = false
        statusToggle.Visible = false
        resetConfirmationFrame.Visible = true
        statusPill.Size = statusPillBaseSize
        
        resetConfirmationFrame.Position = UDim2.fromOffset(12, 44)
        for _, child in ipairs(resetConfirmationFrame:GetDescendants()) do
            if child:IsA("TextLabel") or child:IsA("TextButton") then
                child.TextTransparency = 1
            elseif child:IsA("UIStroke") then
                child.Transparency = 1
            end
        end
        tween(statusPill, {Size = resetConfirmationSize}, 0.24)
        tween(resetConfirmationFrame, {Position = UDim2.fromOffset(12, 38)}, 0.24)
        for _, child in ipairs(resetConfirmationFrame:GetDescendants()) do
            if child:IsA("TextLabel") or child:IsA("TextButton") then
                tween(child, {TextTransparency = 0}, 0.20)
            elseif child:IsA("UIStroke") then
                tween(child, {Transparency = 0.25}, 0.20)
            end
        end
    end

    resetYesButton.MouseButton1Click:Connect(function()
        if not resetConfirmationActive then return end
        table.clear(animationKeybinds)
        saveReanimAnimationBinds()
        if buildAnimationBinds then buildAnimationBinds() end
        if buildLibrary then buildLibrary() end
        if refreshCustomAnimations then refreshCustomAnimations() end
        hideResetAnimationBindsConfirmation("Successfully reset keybinds of all animations.")
    end)
    resetNoButton.MouseButton1Click:Connect(function()
        if not resetConfirmationActive then return end
        hideResetAnimationBindsConfirmation("Canceled reset.")
    end)

    function normalizeReanimGui(root)
        if not root then return end
        local function normalize(object)
            if object:IsA("GuiObject") then
                pcall(function() object.Selectable = false end)
                pcall(function() object.SelectionImageObject = nil end)
            end
        end
        normalize(root)
        for _, object in ipairs(root:GetDescendants()) do
            normalize(object)
        end
    end
    normalizeReanimGui(menu)
    normalizeReanimGui(statusPill)

    if COLORS.Background.R < 0.2 and COLORS.Background.G < 0.2 and COLORS.Background.B < 0.2 then
        local function normalizeDarkBackgrounds(root)
            if not root then return end
            local function fix(object)
                if not object:IsA("GuiObject") then return end
                if object.BackgroundTransparency >= 1 then return end
                local c = object.BackgroundColor3
                if c.R > 0.88 and c.G > 0.88 and c.B > 0.88 then
                    object.BackgroundColor3 = COLORS.Panel2
                    object.BackgroundTransparency = 0
                    object.BorderSizePixel = 0
                end
            end
            fix(root)
            for _, object in ipairs(root:GetDescendants()) do
                fix(object)
            end
        end
        normalizeDarkBackgrounds(menu)
        normalizeDarkBackgrounds(statusPill)
    end

    pcall(function() SERVICES.GuiService.SelectedObject = nil end)

    captureFadeProperties(menu, menuFadeProperties)
    captureFadeProperties(statusPill, statusPillFadeProperties)

    Reanim.SetNotificationHidden = function(hidden)
        statusPillNotificationHidden = hidden == true
        if statusPillNotificationHidden then
            statusPillExpanded = false
            tween(statusPill, {Size = statusPillBaseSize}, 0.12)
            fadeStatusPillOut()
        elseif menuMinimized then
            statusPillExpanded = false
            tween(statusPill, {Size = statusPillBaseSize}, 0.12)
            fadeStatusPillIn()
        end
    end

    function getStatusPillMessageWidth(text)
        text = tostring(text or "")
        local width = 190
        pcall(function()
            local bounds = SERVICES.TextService:GetTextSize(
                text,
                9,
                Enum.Font.GothamSemibold,
                Vector2.new(10000, 34)
            )
            
            width = math.max(190, bounds.X + 25 + 48 + 24)
        end)

        local camera = workspace.CurrentCamera
        local viewportWidth = camera and camera.ViewportSize.X or 1920
        
        width = math.min(width, math.max(190, viewportWidth - 36))
        return math.floor(width + 0.5)
    end

    function updateStatusPillMessageWidth(animated)
        if not statusPill or not statusText or resetConfirmationActive then return end
        local targetWidth = getStatusPillMessageWidth(statusText.Text)
        local target = UDim2.fromOffset(targetWidth, 34)
        tween(statusPill, {Size = target}, animated == false and 0 or 0.20)
        if statusToggle then
            tween(statusToggle, {Position = UDim2.new(1, -48, 0.5, -12)}, animated == false and 0 or 0.20)
        end
    end

    function setStatusPillExpanded(expanded)
        if not statusPill or not statusPill.Parent then return end
        if statusPillNotificationHidden or not statusPill.Visible then return end

        if resetConfirmationActive then return end

        statusPillExpanded = expanded == true

        tween(statusPill, {
            Size = statusPillExpanded and statusPillExpandedSize or statusPillBaseSize,
        }, 0.18)

        if statusToggle then
            tween(statusToggle, {
                Position = UDim2.new(1, -48, 0.5, -12),
            }, 0.18)
        end
    end

    Reanim.UpdatePillPosition = function()
        if not statusPill then return end

        local mainPillSize = (type(getPillSize) == "function" and getPillSize(pillExpanded)) or UDim2.fromOffset(0, 0)
        local mainPillBottomOffset = 12 + mainPillSize.Y.Offset
        local gap = 6

        if CONFIG.PillPosition == "BottomCenter" then
            statusPill.AnchorPoint = Vector2.new(0.5, 1)
            tween(statusPill, {Position = UDim2.new(0.5, 0, 1, -66)}, 0.25)
        elseif CONFIG.PillPosition == "TopRight" then
            statusPill.AnchorPoint = Vector2.new(1, 0)
            tween(statusPill, {Position = UDim2.new(1, -18, 0, mainPillBottomOffset + gap)}, 0.25)
        else
            statusPill.AnchorPoint = Vector2.new(0.5, 0)
            tween(statusPill, {Position = UDim2.new(0.5, 0, 0, mainPillBottomOffset + gap)}, 0.25)
        end

        if resetConfirmationActive and resetConfirmationSize then
            tween(statusPill, {Size = resetConfirmationSize}, 0.25)
        elseif statusPillExpanded then
            tween(statusPill, {Size = statusPillExpandedSize}, 0.25)
        else
            updateStatusPillMessageWidth(true)
        end
    end

    updateStatusPillMessageWidth(false)
    Reanim.UpdatePillPosition()

    statusPill.MouseEnter:Connect(function()
        setStatusPillExpanded(true)
    end)

    statusPill.MouseLeave:Connect(function()
        setStatusPillExpanded(false)
    end)

    statusPill.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            menuOpen = true
            menuMinimized = false
            statusPillExpanded = false
            tween(statusPill, {Size = statusPillBaseSize}, 0.12)
            
            fadeStatusPillOut(function()
                if not menuMinimized then
                    fadeMenuIn()
                end
            end)
        end
    end)

    function openMenu()
        menuOpen = true
        menuMinimized = false

        if not ScreenGui.Parent then
            pcall(function() ScreenGui.Parent = CoreGui end)
        end
        if menu and menu.Parent ~= ScreenGui then
            menu.Parent = ScreenGui
        end

        statusPillExpanded = false
        if resetConfirmationActive then resetConfirmationActive = false end
        if resetConfirmationFrame then resetConfirmationFrame.Visible = false end
        statusText.Visible = true
        statusToggle.Visible = true
        statusPill.ZIndex = 60
        tween(statusPill, {Size = statusPillBaseSize}, 0.12)
        fadeStatusPillOut(function()
            if not menuMinimized then
                fadeMenuIn()
            end
        end)
    end

    Reanim.Open = openMenu
    Reanim.Toggle = toggle
    Reanim.IsOn = isOn
    Reanim.RecoverUI = function()
        menuOpen = true
        menuMinimized = false
        statusPillFadeToken = statusPillFadeToken + 1
        menuFadeToken = menuFadeToken + 1
        statusPill.Visible = false
        restoreFadeProperties(statusPillFadeProperties)
        if not ScreenGui.Parent then
            pcall(function() ScreenGui.Parent = CoreGui end)
        end
        if menu and menu.Parent ~= ScreenGui then
            menu.Parent = ScreenGui
        end
        restoreFadeProperties(menuFadeProperties)
        menu.Visible = true
        updateToggle()
    end
    Reanim.Minimize = function()
        menuMinimized = true
        fadeMenuOut(function()
            if not statusPillNotificationHidden then
                fadeStatusPillIn()
            end
        end)
    end
    Reanim.RefreshTheme = function()

        if statusPill then
            statusPill.BackgroundColor3 = COLORS.Black
        end
        updateToggle()
        if menu and menu.Visible then
            for _, child in ipairs(tabHolder:GetChildren()) do
                if child:IsA("TextButton") then
                    local active = child:GetAttribute("ReanimTabName") == selectedTab
                    local targetBg = active and COLORS.OceanDark or COLORS.Panel
                    local targetText = active and COLORS.OceanBright or COLORS.Muted
                    child:SetAttribute("ReanimBaseColor", targetBg)
                    child:SetAttribute("ReanimBaseTextColor", targetText)
                    child.BackgroundColor3 = targetBg
                    child.TextColor3 = targetText
                end
            end
        end
    end

    loadReanimSettings()
    if durationHoverToggle then
        local bg = reanimShowDurationHover and COLORS.OceanDark or COLORS.Panel
        local fg = reanimShowDurationHover and COLORS.OceanBright or COLORS.Muted
        durationHoverToggle.Text = reanimShowDurationHover and "ON" or "OFF"
        durationHoverToggle.BackgroundColor3 = bg
        durationHoverToggle.TextColor3 = fg
        durationHoverToggle:SetAttribute("ReanimBaseColor", bg)
        durationHoverToggle:SetAttribute("ReanimBaseTextColor", fg)
    end
    updateCustomInputMode(false)
    if networkPriorityButton then
        networkPriorityButton.Text = networkPriorityEnabled and "HIGH" or "AUTO"
        networkPriorityButton.BackgroundColor3 = networkPriorityEnabled and COLORS.OceanDark or COLORS.Panel
        networkPriorityButton.TextColor3 = networkPriorityEnabled and COLORS.Text or COLORS.Muted
    end

    loadReanimKeybinds()
    loadReanimAnimationBinds()
    loadLimbKeybinds()
    loadFavs()
    updateSpeedUI(speed, false)
    for _, slot in ipairs(keybindRows) do
        for keyName, value in pairs(speedKeybinds) do
            if tonumber(value) and tonumber(slot.speedBox.Text) and math.abs(tonumber(slot.speedBox.Text) - tonumber(value)) < 0.001 then
                slot.keyName = keyName
                slot._boundSpeed = tonumber(value)
                slot.bind.Text = keyName
                slot.bind.TextColor3 = COLORS.OceanBright
                break
            end
        end
    end
    for stateName, box in pairs(stateBoxes) do
        local dropdown = stateDropdowns[stateName]
        box.Text = stateSelections[stateName] or ""
        local chosen = stateSelectionEntries[stateName]
        if chosen then
            local item = chosen
            if item.entry == nil then
                item = {name = stateSelections[stateName], source = item.source, entry = item.entry}
            end
            dropdown.selected = item
            dropdown.pending = item
            refreshStatePicker(dropdown)
            setStatePickerMode(dropdown, false, true)
        else
            dropdown.selected = nil
            dropdown.pending = nil
            refreshStatePicker(dropdown)
            setStatePickerMode(dropdown, false, true)
        end
    end
    tabPages.Overview.Visible = true
    for _, child in ipairs(tabHolder:GetChildren()) do
        if child:IsA("TextButton") and child:GetAttribute("ReanimTabName") == "Overview" then
            child:SetAttribute("ReanimBaseColor", COLORS.OceanDark)
            child:SetAttribute("ReanimBaseTextColor", COLORS.OceanBright)
            child.BackgroundColor3 = COLORS.OceanDark
            child.TextColor3 = COLORS.OceanBright
        end
    end
    validTabs = {Overview = true, Library = true, Custom = true, Favs = true, States = true, Speed = true, Binds = true, Recents = true, Limb = true}
    if selectedTab == "Keybinds" then selectedTab = "Speed" end

    selectedTab = "Overview"
    for name, page in pairs(tabPages) do page.Visible = name == selectedTab end
    for _, child in ipairs(tabHolder:GetChildren()) do
        if child:IsA("TextButton") then
            local active = child:GetAttribute("ReanimTabName") == selectedTab
            local targetBg = active and COLORS.OceanDark or COLORS.Panel
            local targetText = active and COLORS.OceanBright or COLORS.Muted
            child:SetAttribute("ReanimBaseColor", targetBg)
            child:SetAttribute("ReanimBaseTextColor", targetText)
            child.BackgroundColor3 = targetBg
            child.TextColor3 = targetText
        end
    end
    updateLimbSelectionVisuals()
    updateLimbBindVisuals()
    updateToggle()
    buildLibrary()

    function startLimbManipulator()
        if limbConnection then safeDisconnect(limbConnection); limbConnection = nil end
        limbJointCache, limbSmoothOffsets, limbTrackingBases = {}, {}, {}
        local lastStep = os.clock()
        local restStates = {}
        local limbs = {
            LeftArm = {"LeftUpperArm", "LeftLowerArm", "LeftHand"},
            RightArm = {"RightUpperArm", "RightLowerArm", "RightHand"},
            LeftLeg = {"LeftUpperLeg", "LeftLowerLeg", "LeftFoot"},
            RightLeg = {"RightUpperLeg", "RightLowerLeg", "RightFoot"},
        }
        local function getPivot(joint)
            if joint:IsA("Motor6D") and joint.Part0 then
                return joint.Part0.CFrame * joint.C0
            elseif joint:IsA("AnimationConstraint") and joint.Attachment0 then
                return joint.Attachment0.WorldCFrame
            end
        end
        local function restDirection(joint)
            local c1 = (joint:IsA("Motor6D") and joint.C1)
                or (joint:IsA("AnimationConstraint") and joint.Attachment1 and joint.Attachment1.CFrame)
                or CFrame.identity
            local v = c1.Rotation:Inverse() * Vector3.new(0, -1, 0)
            return v.Magnitude > 0.001 and v.Unit or Vector3.new(0, -1, 0)
        end
        local function aimRotation(fromDir, toDir)
            local dot = math.clamp(fromDir:Dot(toDir), -1, 1)
            local cross = fromDir:Cross(toDir)
            if cross.Magnitude > 0.0001 then
                return CFrame.fromAxisAngle(cross.Unit, math.acos(dot))
            elseif dot < -0.9999 then
                local axis = fromDir:Cross(Vector3.new(0, 0, 1))
                if axis.Magnitude < 0.01 then axis = fromDir:Cross(Vector3.new(1, 0, 0)) end
                return CFrame.fromAxisAngle(axis.Unit, math.pi)
            end
            return CFrame.identity
        end
        local function captureBase(joint, state)
            local current = joint.Transform

            if state.lastFinal and state.lastBase then
                local diff = state.lastFinal:ToObjectSpace(current)
                local delta = diff.Position.Magnitude
                local rot = math.acos(math.clamp((diff.XVector:Dot(Vector3.xAxis) + diff.YVector:Dot(Vector3.yAxis) + diff.ZVector:Dot(Vector3.zAxis) - 1) / 2, -1, 1))
                if delta < 0.02 and rot < 0.02 then return state.lastBase end
            end
            return current
        end
        local function writeJoint(joint, state, base, modifier)
            local pose = modifier * base
            pcall(function() joint.Transform = pose end)
            state.lastBase, state.lastFinal = base, pose
        end

        local function isNeutralPose(pose, posTolerance, angleTolerance)
            if not pose then return true end
            if pose.Position.Magnitude > (posTolerance or 0.003) then return false end
            local _, angle = pose:ToAxisAngle()
            return math.abs(angle) < (angleTolerance or 0.006)
        end
        local function restoreReleasedJoint(joint, jointState, alpha)
            if not joint or not joint.Parent or not jointState.lastFinal then return true end
            local base = captureBase(joint, jointState)
            local current = jointState.lastFinal
            local blended = current:Lerp(base, alpha)
            if (blended.Position - base.Position).Magnitude < 0.003
                and isNeutralPose(base:ToObjectSpace(blended), 0.003, 0.006) then
                
                pcall(function() joint.Transform = base end)
                jointState.lastFinal, jointState.lastBase = nil, nil
                return true
            end
            pcall(function() joint.Transform = blended end)
            jointState.lastBase, jointState.lastFinal = base, blended
            return false
        end

        local function updateLimb(feature, names, targetPos, dt, allowInput)
            local upperJoint, upperPart = getLimbJoint(limbActiveClone, names[1])
            local lowerJoint, lowerPart = getLimbJoint(limbActiveClone, names[2])
            local endJoint, endPart = getLimbJoint(limbActiveClone, names[3])
            if not upperJoint or not lowerJoint or not upperPart or not lowerPart then return end
            local state = restStates[feature]
            local held = allowInput and limbFeatureEnabled[feature] and limbMouseHeld[feature] == true
            
            if not held and not state then return end
            if not state or state.upperJoint ~= upperJoint or state.lowerJoint ~= lowerJoint then
                state = {upperJoint=upperJoint, lowerJoint=lowerJoint, rotation=CFrame.identity, stretch=0,
                    upper={},lower={}, terminal={}, terminalJoint=endJoint}
                restStates[feature] = state
            end
            local desiredRot, desiredExtra = CFrame.identity, 0
            if held then
                local shoulderPivotCF = getPivot(upperJoint)
                if shoulderPivotCF and targetPos then

                    local toTarget = targetPos - shoulderPivotCF.Position
                    local distToTarget = toTarget.Magnitude
                    if distToTarget > 0.001 then
                        local aimWorldDir = toTarget / distToTarget
                        local c1RotInv
                        if upperJoint:IsA("Motor6D") then
                            c1RotInv = upperJoint.C1.Rotation:Inverse()
                        elseif upperJoint:IsA("AnimationConstraint")
                            and upperJoint.Attachment1 then
                            c1RotInv = upperJoint.Attachment1.CFrame.Rotation:Inverse()
                        else
                            c1RotInv = CFrame.identity
                        end
                        local armRestDirInJoint = (c1RotInv * Vector3.new(0, -1, 0)).Unit
                        local desiredAimInJoint =
                            (shoulderPivotCF.Rotation:Inverse() * aimWorldDir).Unit
                        local dot = math.clamp(armRestDirInJoint:Dot(desiredAimInJoint), -1, 1)
                        local cross = armRestDirInJoint:Cross(desiredAimInJoint)
                        local targetShoulderRot = CFrame.identity
                        if cross.Magnitude > 0.0001 then
                            targetShoulderRot = CFrame.fromAxisAngle(cross.Unit, math.acos(dot))
                        elseif dot < -0.9999 then
                            local perp = armRestDirInJoint:Cross(Vector3.new(0, 0, 1))
                            if perp.Magnitude < 0.01 then
                                perp = armRestDirInJoint:Cross(Vector3.new(1, 0, 0))
                            end
                            if perp.Magnitude > 0.0001 then
                                targetShoulderRot = CFrame.fromAxisAngle(perp.Unit, math.pi)
                            end
                        end
                        desiredRot = targetShoulderRot

                        local upperLen = upperPart.Size.Y
                        local lowerLen = lowerPart.Size.Y
                        local terminalLen = endPart and endPart.Size.Y or 0
                        local naturalReach = upperLen + lowerLen + terminalLen
                        desiredExtra = math.max(0, distToTarget - naturalReach)
                    end
                end
            end
            local rotSmooth = 1 - math.exp(-(held and 45 or 24) * dt)
            local reachSmooth = 1 - math.exp(-(held and 40 or 24) * dt)
            if held and not state.wasHeld then

                state.rotation = desiredRot
            end
            state.wasHeld = held
            state.rotation = state.rotation:Lerp(desiredRot, rotSmooth)
            state.stretch = state.stretch + (desiredExtra - state.stretch) * reachSmooth

            if not held then

                local releaseAlpha = 1 - math.exp(-24 * dt)
                local upperDone = restoreReleasedJoint(upperJoint, state.upper, releaseAlpha)
                local lowerDone = restoreReleasedJoint(lowerJoint, state.lower, releaseAlpha)
                local terminalDone = true
                if endJoint then
                    terminalDone = restoreReleasedJoint(endJoint, state.terminal, releaseAlpha)
                end
                if upperDone and lowerDone and terminalDone and state.stretch < 0.005
                    and isNeutralPose(state.rotation, 0.004, 0.008) then
                    restStates[feature] = nil
                end
                return
            end

            local upperBase = captureBase(upperJoint, state.upper)
            writeJoint(upperJoint, state.upper, upperBase, state.rotation)
            local lowerBase = captureBase(lowerJoint, state.lower)
            local lowerTarget = state.stretch > 0.002 and CFrame.new(0, -state.stretch, 0)
                or CFrame.identity
            pcall(function() lowerJoint.Transform = lowerTarget end)
            state.lower.lastBase, state.lower.lastFinal = lowerBase, lowerTarget

            if endJoint and endJoint.Parent then
                if state.terminalJoint ~= endJoint then
                    state.terminalJoint, state.terminal = endJoint, {}
                end
                local base = captureBase(endJoint, state.terminal)
                pcall(function() endJoint.Transform = CFrame.identity end)
                state.terminal.lastBase, state.terminal.lastFinal = base, CFrame.identity
            end
        end

        local targetRayParams = RaycastParams.new()
        targetRayParams.FilterType = Enum.RaycastFilterType.Exclude
        targetRayParams.CollisionGroup = "Default"
        local lastRayExcludedClone, lastRayExcludedReal
        local rayIgnore = {}
        local function getPointerTarget(camera, clone)
            local real = (api and api.get_real_character and api.get_real_character(LocalPlayer))
                or (LocalPlayer.Character ~= clone and LocalPlayer.Character)
            if typeof(real) ~= "Instance" then real = nil end
            if clone ~= lastRayExcludedClone or real ~= lastRayExcludedReal then
                lastRayExcludedClone, lastRayExcludedReal = clone, real
                table.clear(rayIgnore)
                if clone then table.insert(rayIgnore, clone) end
                if real and real ~= clone then table.insert(rayIgnore, real) end
                if LocalPlayer.Character and LocalPlayer.Character ~= clone and LocalPlayer.Character ~= real then
                    table.insert(rayIgnore, LocalPlayer.Character)
                end
                targetRayParams.FilterDescendantsInstances = rayIgnore
            end
            local cursor = SERVICES.UserInputService:GetMouseLocation()

            local ray = camera:ViewportPointToRay(cursor.X, cursor.Y)
            local result = workspace:Raycast(ray.Origin, ray.Direction * 2000, targetRayParams)
            return result and result.Position or (ray.Origin + ray.Direction * 2000)
        end
        local tracking = {}
        local function updateTracker(feature, partName, camera, dt)
            local joint = getLimbJoint(limbActiveClone, partName)
            if not joint then return end
            local state = tracking[feature]
            if not limbFeatureEnabled[feature] and not state then return end
            if not state or state.joint ~= joint then
                state = {joint=joint, rotation=CFrame.identity, jointState={}}
                tracking[feature] = state
            end
            if not limbFeatureEnabled[feature] then
                local alpha = 1 - math.exp(-24 * dt)
                state.rotation = state.rotation:Lerp(CFrame.identity, alpha)
                local done = restoreReleasedJoint(joint, state.jointState, alpha)
                if done and isNeutralPose(state.rotation, 0.004, 0.008) then
                    tracking[feature] = nil
                end
                return
            end
            local target = CFrame.identity
            if limbFeatureEnabled[feature] then
                local pivot = getPivot(joint)
                if pivot then
                    local relativeRotation = pivot.Rotation:Inverse() * camera.CFrame.Rotation
                    if feature == "Head" then

                        target = relativeRotation
                    elseif limbTorsoTrackingMode == "Free" then
                        
                        target = relativeRotation
                    else
                        local localLook = pivot.Rotation:Inverse() * camera.CFrame.LookVector
                        local yaw = math.atan2(localLook.X, -localLook.Z)
                        local pitch = math.asin(math.clamp(localLook.Y, -1, 1))
                        if limbTorsoTrackingMode == "180" then
                            
                            yaw = math.clamp(yaw, -math.pi/2, math.pi/2)
                            pitch = math.clamp(pitch, -math.rad(70), math.rad(70))
                            target = CFrame.fromEulerAnglesYXZ(pitch, -yaw, 0)
                        else
                            
                            target = CFrame.fromEulerAnglesYXZ(pitch * 2.25, -yaw, 0)
                        end
                    end
                end
            end
            local alpha = math.clamp(1-math.exp(-18*dt),0,1)
            state.rotation = state.rotation:Lerp(target,alpha)
            local base = captureBase(joint, state.jointState)
            writeJoint(joint,state.jointState,base,state.rotation)
        end
        limbConnection = SERVICES.RunService.Stepped:Connect(function(_, dtArg)
            local now = os.clock()
            local dt = math.clamp(dtArg or (now-lastStep), 0, 0.1)
            lastStep = now
            if not isOn() then return end
            local loaded = api or ensureLoaded()
            local clone = loaded and loaded.get_clone and loaded.get_clone(LocalPlayer)
            local camera = workspace.CurrentCamera
            if not clone or not clone.Parent or not camera then return end
            local hum = clone:FindFirstChildOfClass("Humanoid")
            if not hum or hum.RigType ~= Enum.HumanoidRigType.R15 then return end
            if limbActiveClone ~= clone then
                limbActiveClone, restStates, tracking = clone, {}, {}
            end
            local inputService = SERVICES.UserInputService
            local robloxMenuOpen = false
            pcall(function() robloxMenuOpen = game:GetService("GuiService").MenuIsOpen end)
            local allowInput = not inputService:GetFocusedTextBox() and not robloxMenuOpen

            local cursor = inputService:GetMouseLocation()
            local function pointInside(gui)
                if not gui or not gui.Parent or not gui.Visible then return false end
                local p, z = gui.AbsolutePosition, gui.AbsoluteSize
                return cursor.X >= p.X and cursor.X <= p.X + z.X
                    and cursor.Y >= p.Y and cursor.Y <= p.Y + z.Y
            end
            local overReanimUi = pointInside(menu) or pointInside(statusPill)
            local pointerInputAllowed = allowInput and not overReanimUi
                and not limbBindListeningFeature
            for feature, bindName in pairs(limbMouseBinds) do
                local inputType = Enum.UserInputType[bindName]
                local heldNow = false
                if pointerInputAllowed and limbFeatureEnabled[feature] and inputType then
                    pcall(function()
                        heldNow = inputService:IsMouseButtonPressed(inputType)
                    end)
                end
                limbMouseHeld[feature] = heldNow
            end

            local needsPointerRay = false
            for feature in pairs(limbs) do
                if limbFeatureEnabled[feature] and limbMouseHeld[feature] then
                    needsPointerRay = true
                    break
                end
            end
            local point = needsPointerRay and getPointerTarget(camera, clone) or nil
            for feature,names in pairs(limbs) do
                if limbFeatureEnabled[feature] or restStates[feature] then
                    updateLimb(feature,names,point,dt,allowInput)
                end
            end
            for feature,name in pairs({Head="Head",Torso="UpperTorso"}) do
                if limbFeatureEnabled[feature] or tracking[feature] then
                    updateTracker(feature,name,camera,dt)
                end
            end
        end)
    end

    local bridge = __KuronamiReanimBridge
    local slate = assert(bridge.Slate, "Kuronami Slatelib bridge is unavailable")
    local slateWindow = slate:CreateWindow({
        name = "KURONAMI  /  REANIMATION",
        subtitle = "ORIGINAL !REANIM MODULE",
        noBanner = true,
        theme = type(bridge.GetTheme) == "function" and bridge.GetTheme() or nil,
        sidebarLayout = true,
        size = UDim2.fromOffset(900, 660),
        showName = "Kuronami",
        showIconOnly = false,
    })
    _G.KuronamiReanimOriginalWindow = slateWindow

    local function sortedKeys(source)
        local result = {}
        for key in pairs(source or {}) do
            if type(key) == "string" then table.insert(result, key) end
        end
        table.sort(result, function(a,b) return a:lower() < b:lower() end)
        return result
    end
    local function entriesByName()
        local result = {}
        for name, url in pairs(library or {}) do
            if type(name) == "string" and type(url) == "string" then
                result[name] = {mode="url",url=url,_animId=url,_name=name}
            end
        end
        for name, entry in pairs(customAnimations or {}) do
            if type(name) == "string" and type(entry) == "table" then result[name] = entry end
        end
        return result
    end
    local function refreshDropdown(dropdown, values)
        if dropdown and type(dropdown.Refresh) == "function" then
            pcall(function() dropdown:Refresh(values) end)
        end
    end
    local function allNames()
        return sortedKeys(entriesByName())
    end
    local function currentStatus()
        return isOn() and "Reanimation is active." or "Reanimation is currently off."
    end

    local overview = slateWindow:CreateTab({name="Overview"})
    local libraryTab = slateWindow:CreateTab({name="Library"})
    local customTab = slateWindow:CreateTab({name="Custom"})
    local favoritesTab = slateWindow:CreateTab({name="Favorites"})
    local statesTab = slateWindow:CreateTab({name="States"})
    local speedTab = slateWindow:CreateTab({name="Speed"})
    local bindsTab = slateWindow:CreateTab({name="Binds"})
    local recentsTab = slateWindow:CreateTab({name="Recents"})
    local limbTab = slateWindow:CreateTab({name="Limbs"})

    overview:CreateSection({name="Reanimation"})
    overview:CreateText({name="Status",text=currentStatus()})
    overview:CreateToggle({name="Enable Reanimation",value=isOn(),callback=function(value)
        if (value == true) ~= isOn() then toggle() end
    end})
    overview:CreateButton({name="Stop animation",callback=function() stopAnimation() end})
    overview:CreateToggle({name="Network priority",value=networkPriorityEnabled == true,callback=function(value)
        networkPriorityEnabled = value == true
        if networkPriorityEnabled and api and isOn() then
            local clone = api.get_clone(LocalPlayer)
            if clone then applyNetworkPriority(clone) end
            applyNetworkPriority(LocalPlayer.Character)
        end
        saveReanimSettings()
    end})
    overview:CreateToggle({name="Linear interpolation",value=reanimLinearInterpolation==true,callback=function(value)
        reanimLinearInterpolation=value==true
        if not reanimLinearInterpolation then reanimCatmullInterpolation=false end
        saveReanimSettings()
    end})
    overview:CreateToggle({name="Smoother Catmull curves",value=reanimCatmullInterpolation==true,callback=function(value)
        reanimCatmullInterpolation=value==true
        if reanimCatmullInterpolation then reanimLinearInterpolation=true end
        saveReanimSettings()
    end})
    overview:CreateToggle({name="Smooth transitions",value=reanimTransitionBlend==true,callback=function(value)
        reanimTransitionBlend=value==true
        saveReanimSettings()
    end})
    overview:CreateToggle({name="Show custom animation durations",value=reanimShowDurationHover==true,callback=function(value)
        reanimShowDurationHover=value==true
        for label,entry in pairs(customDurationLabels or {}) do
            if label and label.Parent then
                label.Visible=value and (entry._durationRevealed==true or tonumber(entry.duration)~=nil)
            end
        end
        saveReanimSettings()
    end})
    overview:CreateText({name="Separate module",text="This is the original !reanim module. It uses Kuronami's shared Slatelib bridge and remains separate from !reanimv2."})

    libraryTab:CreateSection({name="Animation library"})
    local selectedLibrary = ""
    local libraryDropdown = libraryTab:CreateDropdown({name="Animation",options=sortedKeys(library),value="",callback=function(v) selectedLibrary=v end})
    libraryTab:CreateInput({name="Search library",placeholder="Filter animation names",clearOnFocus=false,callback=function(query)
        query=tostring(query or ""):lower()
        local filtered={}
        for _,name in ipairs(sortedKeys(library)) do
            if query=="" or name:lower():find(query,1,true) then table.insert(filtered,name) end
        end
        refreshDropdown(libraryDropdown,filtered)
    end})
    libraryTab:CreateButton({name="Play selected",callback=function()
        local url=library[selectedLibrary]
        if url then playEntry({mode="url",url=url,_animId=url,_name=selectedLibrary}) end
    end})
    libraryTab:CreateButton({name="Favorite selected",callback=function()
        local url=library[selectedLibrary]
        if url then toggleAnimationFavorite(selectedLibrary,{mode="url",url=url,_animId=url,_name=selectedLibrary}) end
    end})
    libraryTab:CreateButton({name="Refresh library",callback=function()
        task.spawn(function()
            local ok,err=pcall(fetchLibrary)
            if ok then
                local names=sortedKeys(library)
                refreshDropdown(libraryDropdown,names)
                selectedLibrary=names[1] or ""
            else
                showPillNotification("Library refresh failed: "..tostring(err),false)
            end
        end)
    end})

    customTab:CreateSection({name="Custom animation import"})
    local customName,customData,customMode="Custom Animation","","custom"
    customTab:CreateInput({name="Animation name",value=customName,placeholder="Animation name",clearOnFocus=false,callback=function(v) customName=v end})
    customTab:CreateDropdown({name="Source type",options={"custom","url"},value="custom",callback=function(v) customMode=v end})
    customTab:CreateInput({name="Animation data / URL",placeholder="Paste Lua, JSON, or URL",clearOnFocus=false,callback=function(v) customData=v end})
    customTab:CreateButton({name="Save custom animation",callback=function()
        local raw=tostring(customData or "")
        local name=tostring(customName or ""):gsub("^%s*(.-)%s*$","%1")
        if raw=="" then showPillNotification("Enter animation data first.",false) return end
        name=name~="" and name or "Custom Animation"
        task.spawn(function()
            if customMode=="url" then
                if not raw:match("^https?://") then showPillNotification("Enter a valid URL.",false) return end
                local ok,downloaded=pcall(function() return game:HttpGet(raw) end)
                if not ok or type(downloaded)~="string" or downloaded=="" then showPillNotification("Could not download animation.",false) return end
                raw=downloaded
            end
            local extension=type(jsonDecode(raw))=="table" and ".json" or ".lua"
            local frames,parseError=parseAnimationSource(raw,extension)
            if not frames then showPillNotification("Invalid animation data: "..tostring(parseError or "parse failed"),false) return end
            local path=saveAnimationSourceFile(name,raw,extension)
            if not path then showPillNotification("Could not save animation file.",false) return end
            local savedName=animationDisplayNameFromFile(path)
            customAnimations[savedName]={mode="table",kfData=frames,rawSrc=raw,sourceFile=path,duration=animationDuration(frames),_animId="file:"..path,_name=savedName}
            saveReanimAnimations()
            if refreshCustomAnimations then pcall(refreshCustomAnimations) end
            showPillNotification("Saved "..savedName..".",true)
        end)
    end})
    customTab:CreateButton({name="Refresh custom files",callback=function() if refreshCustomAnimations then task.spawn(refreshCustomAnimations) end end})
    customTab:CreateButton({name="Import Sl8 animation folder",callback=function()
        if customImportButton and customImportButton.Parent then
            pcall(function() customImportButton:Activate() end)
        else
            showPillNotification("The legacy import handler is unavailable.",false)
        end
    end})
    customTab:CreateButton({name="Stop playback",callback=function() stopAnimation() end})

    favoritesTab:CreateSection({name="Favorites"})
    local selectedFavorite=""
    local favoriteDropdown=favoritesTab:CreateDropdown({name="Favorite animation",options={},value="",callback=function(v) selectedFavorite=v end})
    local function refreshFavorites()
        local map=entriesByName()
        local values={}
        for name,entry in pairs(map) do if isAnimationFavorite(name,entry) then table.insert(values,name) end end
        table.sort(values,function(a,b) return a:lower()<b:lower() end)
        refreshDropdown(favoriteDropdown,values)
        if not table.find(values,selectedFavorite) then selectedFavorite=values[1] or "" end
    end
    favoritesTab:CreateButton({name="Refresh favorites",callback=refreshFavorites})
    favoritesTab:CreateButton({name="Play favorite",callback=function()
        local entry=entriesByName()[selectedFavorite]
        if entry then playEntry(entry) end
    end})
    favoritesTab:CreateButton({name="Remove favorite",callback=function()
        local entry=entriesByName()[selectedFavorite]
        if entry then toggleAnimationFavorite(selectedFavorite,entry); refreshFavorites() end
    end})

    statesTab:CreateSection({name="Automatic animation states"})
    statesTab:CreateText({name="State engine",text="Assign separate animations to Idle, Run, and Jump. Manual playback temporarily overrides the automatic state engine."})
    local stateDropdowns={}
    local function refreshStateChoices()
        local names=allNames()
        for _,dropdown in pairs(stateDropdowns) do refreshDropdown(dropdown,names) end
    end
    for _,stateName in ipairs({"Idle","Run","Jump"}) do
        stateDropdowns[stateName]=statesTab:CreateDropdown({
            name=stateName.." animation",
            options=allNames(),
            value=stateSelections[stateName] or "",
            callback=function(value)
                local entry=entriesByName()[value]
                stateSelections[stateName]=value
                stateSelectionEntries[stateName]=entry and {name=value,source=entry.mode=="table" and "C" or "L",entry=entry} or nil
                saveReanimAnimations()
                if scheduleStateResume then scheduleStateResume(0.1) end
            end,
        })
    end
    statesTab:CreateButton({name="Refresh animation choices",callback=refreshStateChoices})
    statesTab:CreateButton({name="Clear all states",callback=function()
        for _,stateName in ipairs({"Idle","Run","Jump"}) do stateSelections[stateName]=nil; stateSelectionEntries[stateName]=nil end
        saveReanimAnimations()
        refreshStateChoices()
    end})
    statesTab:CreateToggle({name="Automatic state engine",value=stateEngineConnection~=nil,callback=function(value)
        if value then
            if startStateEngine then startStateEngine() end
        elseif stateEngineConnection then
            safeDisconnect(stateEngineConnection)
            stateEngineConnection=nil
            stateEngineActiveAnimation=nil
            stateEngineLastMovementState=nil
        end
    end})
    statesTab:CreateSlider({name="Manual playback resume delay",range={0.05,1},increment=0.01,value=stateResumeDelay or 0.22,suffix="s",callback=function(value)
        stateResumeDelay=math.clamp(tonumber(value) or 0.22,0.05,1)
        saveReanimSettings()
    end})

    speedTab:CreateSection({name="Playback speed"})
    speedTab:CreateSlider({name="Speed",range={0,8},increment=0.05,value=speed or 1,suffix="x",callback=function(value)
        speed=math.clamp(tonumber(value) or 1,0,8)
        updateSpeedUI(speed,false)
        if api and api.set_animation_speed then pcall(api.set_animation_speed,speed) end
        saveReanimSettings()
    end})
    speedTab:CreateButton({name="Reset speed",callback=function()
        speed=1
        updateSpeedUI(speed,false)
        if api and api.set_animation_speed then pcall(api.set_animation_speed,speed) end
        saveReanimSettings()
    end})

    bindsTab:CreateSection({name="Animation keybinds"})
    local bindName,bindKey="", ""
    local bindDropdown=bindsTab:CreateDropdown({name="Animation",options=allNames(),value="",callback=function(v) bindName=v end})
    bindsTab:CreateInput({name="Key",placeholder="Example: G",clearOnFocus=false,callback=function(v) bindKey=v end})
    bindsTab:CreateButton({name="Set animation bind",callback=function()
        local entry=entriesByName()[bindName]
        local key=tostring(bindKey or ""):upper():gsub("%s+","")
        if entry and key~="" then setAnimationBind(entry,bindName,key) end
    end})
    bindsTab:CreateButton({name="Clear animation bind",callback=function()
        local entry=entriesByName()[bindName]
        if entry then setAnimationBind(entry,bindName,nil) end
    end})
    bindsTab:CreateSection({name="Speed keybinds"})
    local speedValue,speedKey="1.5",""
    bindsTab:CreateInput({name="Speed value",value="1.5",placeholder="1.5",clearOnFocus=false,callback=function(v) speedValue=v end})
    bindsTab:CreateInput({name="Speed key",placeholder="Example: H",clearOnFocus=false,callback=function(v) speedKey=v end})
    bindsTab:CreateButton({name="Set speed bind",callback=function()
        local value=tonumber(speedValue)
        local key=tostring(speedKey or ""):upper():gsub("%s+","")
        if value and key~="" then
            local owner=getKeybindOwner(key)
            if not owner then speedKeybinds[key]=math.clamp(value,0,8); saveReanimKeybinds()
            else showPillNotification(key.." is already bound to "..tostring(owner)..".",false) end
        end
    end})
    bindsTab:CreateButton({name="Clear speed bind",callback=function()
        local key=tostring(speedKey or ""):upper():gsub("%s+","")
        if key~="" then speedKeybinds[key]=nil; saveReanimKeybinds() end
    end})
    bindsTab:CreateText({name="Conflict handling",text="Animation, speed, limb, and Kuronami hotkeys share the same key space."})

    recentsTab:CreateSection({name="Recently played"})
    local selectedRecent=""
    local recentDropdown=recentsTab:CreateDropdown({name="Recent animation",options={},value="",callback=function(v) selectedRecent=v end})
    recentsTab:CreateButton({name="Refresh recents",callback=function()
        local values={}
        for _,item in ipairs(recentAnimations or {}) do if item.Name and not table.find(values,item.Name) then table.insert(values,item.Name) end end
        refreshDropdown(recentDropdown,values)
        selectedRecent=values[1] or ""
    end})
    recentsTab:CreateButton({name="Play recent",callback=function()
        local entry=entriesByName()[selectedRecent]
        if entry then playEntry(entry) end
    end})
    recentsTab:CreateButton({name="Clear recents",callback=function()
        table.clear(recentAnimations)
        saveReanimRecents()
        refreshDropdown(recentDropdown,{})
    end})

    limbTab:CreateSection({name="R15 limb manipulation"})
    limbTab:CreateText({name="Limb controls",text="Enable individual R15 limbs, head tracking, and torso tracking while Reanimation is active."})
    for _,feature in ipairs({"LeftArm","RightArm","LeftLeg","RightLeg","Head","Torso"}) do
        local featureName=feature
        limbTab:CreateToggle({name=featureName,value=limbFeatureEnabled[featureName]==true,callback=function(value)
            if value and featureName~="Head" and featureName~="Torso" then
                local loaded=api or ensureLoaded()
                local clone=loaded and loaded.get_clone and loaded.get_clone(LocalPlayer)
                local hum=clone and clone:FindFirstChildOfClass("Humanoid")
                if not hum or hum.RigType~=Enum.HumanoidRigType.R15 then
                    showPillNotification("Limb manipulation requires an R15 reanimation rig.",false)
                    return
                end
            end
            limbFeatureEnabled[featureName]=value==true
            if not value then limbMouseHeld[featureName]=false end
            saveReanimSettings()
        end})
    end
    limbTab:CreateDropdown({name="Torso tracking",options={"360","180","Free"},value=limbTorsoTrackingMode,callback=function(value)
        limbTorsoTrackingMode=value
        saveReanimSettings()
    end})
    limbTab:CreateDropdown({name="Toggle key",options={"L","K","J","U","I","O"},value=limbKeybinds.Toggle or "L",callback=function(value) limbKeybinds.Toggle=value; saveLimbKeybinds() end})
    limbTab:CreateDropdown({name="Extend key",options={"E","R","T","Y","U","I"},value=limbKeybinds.Extend or "E",callback=function(value) limbKeybinds.Extend=value; saveLimbKeybinds() end})
    limbTab:CreateDropdown({name="Retract key",options={"Q","F","G","H","J","K"},value=limbKeybinds.Retract or "Q",callback=function(value) limbKeybinds.Retract=value; saveLimbKeybinds() end})
    for _,feature in ipairs({"LeftArm","RightArm","LeftLeg","RightLeg"}) do
        local featureName=feature
        limbTab:CreateDropdown({
            name=featureName.." mouse bind",
            options={"MouseButton1","MouseButton2","MouseButton3"},
            value=limbMouseBinds[featureName] or "MouseButton1",
            callback=function(value)
                limbMouseBinds[featureName]=value
                limbMouseHeld[featureName]=false
                saveLimbKeybinds()
            end,
        })
    end
    limbTab:CreateButton({name="Reset limb settings",callback=function()
        limbFeatureEnabled={LeftArm=false,RightArm=false,LeftLeg=false,RightLeg=false,Head=false,Torso=false}
        limbKeybinds={Toggle="L",Extend="E",Retract="Q"}
        limbTorsoTrackingMode="360"
        saveLimbKeybinds()
        saveReanimSettings()
    end})

    local function refreshSlateTheme()
        if slateWindow and not slateWindow.unloaded and type(slateWindow.ChangeTheme)=="function" and type(bridge.GetTheme)=="function" then
            pcall(function() slateWindow:ChangeTheme(bridge.GetTheme()) end)
        end
    end
    Reanim.Open=function() if slateWindow and not slateWindow.unloaded then slateWindow:Show() end end
    Reanim.RecoverUI=Reanim.Open
    Reanim.Minimize=function() if slateWindow and not slateWindow.unloaded then slateWindow:Hide() end end
    Reanim.RefreshTheme=refreshSlateTheme
    Reanim.GetWindow=function() return slateWindow end
    if ScreenGui then ScreenGui.Enabled=false end
    slateWindow:Show()
    refreshFavorites()
    refreshStateChoices()
    refreshDropdown(bindDropdown,allNames())
    if type(bridge.RegisterReanim)=="function" then pcall(bridge.RegisterReanim,Reanim) end
    startLimbManipulator()
end

KuronamiOriginalReanimModule = {
    init = initReanim,
    Reanim = Reanim,
}
_G.KuronamiReanimOriginalModule = KuronamiOriginalReanimModule
return KuronamiOriginalReanimModule

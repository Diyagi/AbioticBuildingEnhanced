ModName, ModVersion = "Abiotic Building Enhanced", "1.1.0"

local UEHelpers = require("UEHelpers")
local Notify = require("notification")
local TraceHelper = require("traceHelper")
local Math = require("mathHelper")
local Config = require("../config").gridSnap

local ToggleSnap = true
local ToggleRotation = true
local GridSize = {T = Config.grid.defaultSize, B = Config.grid.defaultSize}
local GridAngle = Config.grid.defaultAngle
local ObjectAngle = 0
local Nudge = {T=0.0, B=0.0}
local SurfaceNormal = {X=0.0, Y=0.0, Z=0.0}
local HitActor = nil
local HologramMesh = nil
local PlayerController
local Character

local function EnsurePlayer()
    if PlayerController and PlayerController:IsValid() then return true end
    PlayerController = UEHelpers.GetPlayerController()
    return PlayerController:IsValid()
end

local function EnsureCharacter()
    if Character and Character:IsValid() then return true end
    if not EnsurePlayer() then return false end
    Character = PlayerController.MyPlayerCharacter
    return Character:IsValid()
end

local function SnapToSurface(loc)
    local T, B, N = Math.BuildTBN(SurfaceNormal, GridAngle)

    local u = loc.X*T.X + loc.Y*T.Y + loc.Z*T.Z
    local v = loc.X*B.X + loc.Y*B.Y + loc.Z*B.Z
    local w = loc.X*N.X + loc.Y*N.Y + loc.Z*N.Z

    u = math.floor(u / GridSize.T + 0.5) * GridSize.T
    v = math.floor(v / GridSize.B + 0.5) * GridSize.B

    u = u + Nudge.T
    v = v + Nudge.B

    return {
        X = u*T.X + v*B.X + w*N.X,
        Y = u*T.Y + v*B.Y + w*N.Y,
        Z = u*T.Z + v*B.Z + w*N.Z,
    }
end

local function GetObjectRotation()
    local T, B, N = Math.BuildTBN(SurfaceNormal, ObjectAngle)
    return {
        Pitch = math.deg(math.asin(T.Z)),
        Yaw   = math.deg(math.atan(T.Y, T.X)),
        Roll  = math.deg(math.atan(-B.Z, N.Z)),
    }
end

local function ShowNudge()
    Notify:ShowMessage(string.format("Nudging T:%.1f B:%.1f", Nudge.T, Nudge.B))
end

local function isInDeployMode()
    if EnsureCharacter() then
        return Character.IsDeployMode or Character.IsPlugPlacementMode
    end
    return false
end

-- Keybinds

local DeployHotkey = {}
local BaseHotkey = {}

setmetatable(DeployHotkey, {
    __index = function(_, key)
        local fn = BaseHotkey[key]
        if type(fn) == "function" then
            return function(self, ...)
                if not isInDeployMode() then return end
                return fn(self, ...)
            end
        end
        return fn
    end
})

function BaseHotkey:ChangeNudge(direction, amount)
    if not EnsurePlayer() then return end
    local pawn = PlayerController.Pawn

    local camVec
    if direction == "forward" or direction == "backward" then
        local isWall = math.abs(SurfaceNormal.Z) < 0.5
        camVec = isWall and pawn:GetActorUpVector() or pawn:GetActorForwardVector()
    elseif direction == "right" or direction == "left" then
        camVec = pawn:GetActorRightVector()
    end

    if direction == "backward" or direction == "left" then amount = -amount end

    local T, B = Math.BuildTBN(SurfaceNormal, GridAngle)
    local dotT = camVec.X*T.X + camVec.Y*T.Y + camVec.Z*T.Z
    local dotB = camVec.X*B.X + camVec.Y*B.Y + camVec.Z*B.Z

    if math.abs(dotT) > math.abs(dotB) then
        Nudge.T = Nudge.T + (dotT > 0 and amount or -amount)
    else
        Nudge.B = Nudge.B + (dotB > 0 and amount or -amount)
    end

    ShowNudge()
end

function BaseHotkey:ResetNudge()
    Nudge = {T=0.0, B=0.0}
    ShowNudge()
end

function BaseHotkey:ChangeGridSize(amount)
    GridSize.T = GridSize.T + amount
    GridSize.B = GridSize.T
    Notify:ShowMessage(string.format("Grid Size: %.1f", GridSize.T))
end

function BaseHotkey:ChangeGridRotation(amount)
    GridAngle = (GridAngle + amount) % 360
    Notify:ShowMessage(string.format("Grid Angle: %.1f°", GridAngle))
end

function BaseHotkey:ChangeObjectRotation(amount)
    ObjectAngle = (ObjectAngle + amount) % 360
    Notify:ShowMessage(string.format("Object Angle: %.1f°", ObjectAngle))
end

local function AdjustToDeployable()
    local actorLoc = HitActor:K2_GetActorLocation()
    local rot = HitActor:K2_GetActorRotation()
    GridAngle = rot.Yaw
    ObjectAngle = rot.Yaw

    local floorHit = TraceHelper.FindWorldSurface(
    actorLoc,
    {X = actorLoc.X, Y = actorLoc.Y, Z = actorLoc.Z - 500})
    local T, B = Math.BuildTBN(floorHit.ImpactNormal, rot.Yaw)

    local mesh = HitActor:GetDeployableMesh()
    local extent = Math.GetStaticMeshExtents(mesh.StaticMesh)

    GridSize.T = (math.floor(extent.X * 10 + 0.5) / 10) + 0.3
    GridSize.B = (math.floor(extent.Y * 10 + 0.5) / 10) + 0.3

    Nudge.T, Nudge.B = Math.CalcNudge(actorLoc, T, B, GridSize.T, GridSize.B)

    Notify:ShowMessage("Adjusted to Deployable.")
end

local function AdjustToWall()
    local wallAngle = math.deg(math.atan(SurfaceNormal.Y, SurfaceNormal.X))
    wallAngle = ((wallAngle % 360) + 360) % 360
    GridAngle = wallAngle
    ObjectAngle = wallAngle

    if not (HologramMesh and HologramMesh:IsValid()) then return end
    if not EnsurePlayer() then return end

    local pawn = PlayerController.Pawn
    local camLoc = pawn:K2_GetActorLocation()
    local camFwd = pawn:GetActorForwardVector()

    local wallHit = TraceHelper.FindWorldSurface(
    camLoc,
    {X = camLoc.X + camFwd.X*1000, Y = camLoc.Y + camFwd.Y*1000, Z = camLoc.Z + camFwd.Z*1000})

    local T, B = Math.BuildTBN({X=0, Y=0, Z=1}, wallAngle)
    local extent = Math.GetStaticMeshExtents(HologramMesh.StaticMesh)

    local adjustedLoc = {
        X = wallHit.ImpactPoint.X + SurfaceNormal.X * extent.X,
        Y = wallHit.ImpactPoint.Y + SurfaceNormal.Y * extent.X,
        Z = wallHit.ImpactPoint.Z + SurfaceNormal.Z * extent.X,
    }

    Nudge.T, Nudge.B = Math.CalcNudge(adjustedLoc, T, B, GridSize.T, GridSize.B)

    Notify:ShowMessage("Adjusted to Wall.")
end

function BaseHotkey:GridHelper()
    if not HitActor or not HitActor:IsValid() then return end

    if HitActor:GetFullName():find("Deployed", 1, true) then
        AdjustToDeployable()
    else
        AdjustToWall()
    end
end

function BaseHotkey:ResetObjectAngle()
    ObjectAngle = 0
    Notify:ShowMessage(string.format("Object Angle: %.1f°", ObjectAngle))
end

function BaseHotkey:ResetGridAngle()
    GridAngle = 0
    Notify:ShowMessage(string.format("Grid Angle: %.1f°", GridAngle))
end

function BaseHotkey:ResetGridSize()
    GridSize = {T=1, B=1}
    Notify:ShowMessage(string.format("Grid Size: %.1f", GridSize.T))
end

function BaseHotkey:ToggleSnap()
    ToggleSnap = not ToggleSnap
    Notify:ShowMessage(string.format("Snap %s", ToggleSnap and "Enabled" or "Disabled"))
end

function BaseHotkey:ToggleRotation()
    ToggleRotation = not ToggleRotation
    Notify:ShowMessage(string.format("Rotation Lock %s", ToggleRotation and "Enabled" or "Disabled"))
end

-- Keybind registration

RegisterKeyBind(Config.general.keybinds.toggleSnap,      DeployHotkey.ToggleSnap)
RegisterKeyBind(Config.general.keybinds.toggleRotation,  DeployHotkey.ToggleRotation)
RegisterKeyBind(Config.nudge.keybinds.reset,             DeployHotkey.ResetNudge)
RegisterKeyBind(Config.rotation.keybinds.reset,          DeployHotkey.ResetObjectAngle)
RegisterKeyBind(Config.grid.keybinds.resetAngle,         DeployHotkey.ResetGridAngle)
RegisterKeyBind(Config.grid.keybinds.resetSize,          DeployHotkey.ResetGridSize)
RegisterKeyBind(Config.gridHelper.keybinds.trigger,     DeployHotkey.GridHelper)

local nudgeKeys = Config.nudge.keybinds
local nudgeStep = Config.nudge.step
for _, dir in ipairs({"forward", "backward", "left", "right"}) do
    RegisterKeyBind(nudgeKeys[dir], {nudgeKeys.bigMod},   function() DeployHotkey:ChangeNudge(dir, nudgeStep.bigMod) end)
    RegisterKeyBind(nudgeKeys[dir],                       function() DeployHotkey:ChangeNudge(dir, nudgeStep.normal) end)
    RegisterKeyBind(nudgeKeys[dir], {nudgeKeys.smallMod}, function() DeployHotkey:ChangeNudge(dir, nudgeStep.smallMod) end)
end

RegisterKeyBind(Config.grid.keybinds.increase, {Config.grid.keybinds.bigMod},   function() DeployHotkey:ChangeGridSize(Config.grid.step.bigMod) end)
RegisterKeyBind(Config.grid.keybinds.increase,                                  function() DeployHotkey:ChangeGridSize(Config.grid.step.normal) end)
RegisterKeyBind(Config.grid.keybinds.increase, {Config.grid.keybinds.smallMod}, function() DeployHotkey:ChangeGridSize(Config.grid.step.smallMod) end)
RegisterKeyBind(Config.grid.keybinds.decrease, {Config.grid.keybinds.bigMod},   function() DeployHotkey:ChangeGridSize(-Config.grid.step.bigMod) end)
RegisterKeyBind(Config.grid.keybinds.decrease,                                  function() DeployHotkey:ChangeGridSize(-Config.grid.step.normal) end)
RegisterKeyBind(Config.grid.keybinds.decrease, {Config.grid.keybinds.smallMod}, function() DeployHotkey:ChangeGridSize(-Config.grid.step.smallMod) end)

RegisterKeyBind(Config.grid.keybinds.rotateRight, {Config.grid.keybinds.bigMod},   function() DeployHotkey:ChangeGridRotation( Config.grid.step.bigMod) end)
RegisterKeyBind(Config.grid.keybinds.rotateRight,                                  function() DeployHotkey:ChangeGridRotation( Config.grid.step.normal) end)
RegisterKeyBind(Config.grid.keybinds.rotateRight, {Config.grid.keybinds.smallMod}, function() DeployHotkey:ChangeGridRotation( Config.grid.step.smallMod) end)
RegisterKeyBind(Config.grid.keybinds.rotateLeft,  {Config.grid.keybinds.bigMod},   function() DeployHotkey:ChangeGridRotation(-Config.grid.step.bigMod) end)
RegisterKeyBind(Config.grid.keybinds.rotateLeft,                                   function() DeployHotkey:ChangeGridRotation(-Config.grid.step.normal) end)
RegisterKeyBind(Config.grid.keybinds.rotateLeft,  {Config.grid.keybinds.smallMod}, function() DeployHotkey:ChangeGridRotation(-Config.grid.step.smallMod) end)

RegisterKeyBind(Config.rotation.keybinds.increase, {Config.rotation.keybinds.bigMod},   function() DeployHotkey:ChangeObjectRotation( Config.rotation.step.bigMod) end)
RegisterKeyBind(Config.rotation.keybinds.increase,                                      function() DeployHotkey:ChangeObjectRotation( Config.rotation.step.normal) end)
RegisterKeyBind(Config.rotation.keybinds.increase, {Config.rotation.keybinds.smallMod}, function() DeployHotkey:ChangeObjectRotation( Config.rotation.step.smallMod) end)
RegisterKeyBind(Config.rotation.keybinds.decrease, {Config.rotation.keybinds.bigMod},   function() DeployHotkey:ChangeObjectRotation(-Config.rotation.step.bigMod) end)
RegisterKeyBind(Config.rotation.keybinds.decrease,                                      function() DeployHotkey:ChangeObjectRotation(-Config.rotation.step.normal) end)
RegisterKeyBind(Config.rotation.keybinds.decrease, {Config.rotation.keybinds.smallMod}, function() DeployHotkey:ChangeObjectRotation(-Config.rotation.step.smallMod) end)

-- Hook

local function CalculatePlacementOrientationHook(self, PlacementOrienationsAllowed, QueryComponent, TraceChannel, IsHit, Location, Rotation, TraceEnd, CanBePlaced, Normal)
    local ctx = self:get()
    HitActor = ctx.HitActor
    HologramMesh = ctx.DeployableHologramMesh

    local n = Normal:get()
    SurfaceNormal = {X=n.X, Y=n.Y, Z=n.Z}

    if ToggleSnap then
        local loc = Location:get()
        Location:set(SnapToSurface(loc))
    end

    if ToggleRotation then
        Rotation:set(GetObjectRotation())

        if ctx.CurrentDeployableRotation.Yaw == 180 then
            ctx.CurrentDeployableRotation.Yaw = 0
        end

        ObjectAngle = ObjectAngle + ctx.CurrentDeployableRotation.Yaw
        ctx.CurrentDeployableRotation.Yaw = 0
    end
end

local function TryRegisterHook()
    local asset = FindFirstOf("GameStateBase")
    if not asset:IsValid() then
        ExecuteWithDelay(500, TryRegisterHook)
        return
    end

    ExecuteInGameThread(function()
        RegisterHook("/Game/Blueprints/DeployedObjects/DeployCollisions/DeployProxy_ParentBP.DeployProxy_ParentBP_C:CalculatePlacementOrientation", CalculatePlacementOrientationHook)
    end)
end

TryRegisterHook()

local UEHelpers = require("UEHelpers")
local TraceHelper = {}

function TraceHelper.FindWorldSurface(startLoc, endLoc)
    local KismetSystemLibrary = StaticFindObject("/Script/Engine.Default__KismetSystemLibrary")
    local world = UEHelpers.GetWorld()
    local hitResult = {}

    KismetSystemLibrary:LineTraceSingleForObjects(
    world,                      -- WorldContextObject
    startLoc,                   -- Start
    endLoc,                     -- End
    {0},                        -- ObjectTypes: EObjectTypeQuery::WorldStatic
    false,                      -- bTraceComplex
    {},                         -- ActorsToIgnore
    0,                          -- DrawDebugType: None
    hitResult,                  -- OutHit
    false,                      -- bIgnoreSelf
    {R=1,G=0,B=0,A=1},          -- TraceColor
    {R=0,G=1,B=0,A=1},          -- TraceHitColor
    0                           -- DrawTime
)

return hitResult
end

return TraceHelper

local UEHelpers = require("UEHelpers")

local Notification = {}

local GameHud
local LastMessage = FText("")
local Color = 0

local function EnsureGameHud()
    if GameHud and GameHud:IsValid() then
        return true
    end
    
    local player = UEHelpers.GetPlayerController()
    if not player:IsValid() then
        return false
    end
    
    GameHud = player.PlayerHUDRef
    return GameHud:IsValid()
end

function Notification:ShowMessage(msg, removeLast)
    if EnsureGameHud() then
        ExecuteInGameThread(function()
            if removeLast == nil then removeLast = true end
            local text = FText(msg)
            
            if removeLast then
                GameHud:RemoveRedundantWarningMessages(LastMessage)
            end
            
            LastMessage = FText(msg)
            GameHud:DisplayWarningMessage(text, Color)
        end)
    else
        print(msg .. "\n")
    end
end

return Notification

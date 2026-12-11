--DebugService:Init( nil, true )
--------------------------------------------------------------------------------
local FOOD_COUNT = 0 -- кол-во еды в конюхе
local EXO_MOUNT_FEED = false -- id Брони
local MOUNT_FEED = false -- id маунта
local EVENT_FEED_FLAG = false -- рег ивент "кормить"
--------------------------------------------------------------------------------
local function LoadConfig()
    local config = userMods.GetGlobalConfigSection( common.GetAddonName() ) or {}
    return {
        exoMount = config.exoMount or false,
        mount = config.mount or false,
    }
end

local function SaveConfig( data )
    local config = LoadConfig()
    for k, v in pairs( data ) do
        config[ k ] = v
    end
    userMods.SetGlobalConfigSection( common.GetAddonName(), config )
    
    return config
end
--------------------------------------------------------------------------------
local config = LoadConfig()
if config.exoMount then mainForm.wtexoMount:SetVariant( 1 ) end
if config.mount then mainForm.wtmount:SetVariant( 1 ) end
--------------------------------------------------------------------------------
local function mountFeed()
    if EVENT_FEED_FLAG then
        advEvent.UnRegisterEventHandler( false, mountFeed, "EVENT_AVATAR_POS_CHANGED" )
        EVENT_FEED_FLAG = false
    end
    
    if EXO_MOUNT_FEED then
        mount.Feed( EXO_MOUNT_FEED )
        EXO_MOUNT_FEED = false
    end
    
    if MOUNT_FEED then
        mount.Feed( MOUNT_FEED )
        MOUNT_FEED = false
    end
end
--------------------------------------------------------------------------------
local function mountFeedRegistered( params )
    if FOOD_COUNT < 1 then return end
    local infoMount = mount.GetInfo( params.id )
    
    -- недопустить кормление пробников или не голодный
    if infoMount.isProbe or infoMount.satiationMs > 1000 then return end -- 1 секунда до голодовки = кормить
    
    if infoMount.isExoMount and config.exoMount then
        EXO_MOUNT_FEED = params.id
    elseif not infoMount.isExoMount and config.mount then
        MOUNT_FEED = params.id
    else
        return -- если не кормить
    end
    
    if not EVENT_FEED_FLAG then
        advEvent.RegisterEventHandler( false, mountFeed, "EVENT_AVATAR_POS_CHANGED" )
        EVENT_FEED_FLAG = true
    end
end
--------------------------------------------------------------------------------
local function foodCount()
    local stableInfo = mount.GetStableInfo()
    if stableInfo.foodCount then
        FOOD_COUNT = stableInfo.foodCount
    end
end
--------------------------------------------------------------------------------
local function Init()
    foodCount()
    for _, id in ipairs { mount.GetActive(), mount.GetExoMount() } do
        mountFeedRegistered { id = id }
    end
end
--------------------------------------------------------------------------------
local events = {
    { Init, "EVENT_AVATAR_CREATED" }, -- вылупился в мир
    { foodCount, "EVENT_STABLE_FOOD_CHANGED" }, -- изменяется кол-во корма у игрока
    { mountFeedRegistered, "EVENT_STABLE_MOUNT_HUNGRY" }, -- голод
    { Init, "EVENT_ACTIVE_MOUNT_CHANGED" }, -- садится на маунта или спешивается
}

advEvent.RegisterEventHandlers( false, events )
--------------------------------------------------------------------------------
if avatar.IsExist() then Init() end
--------------------------------------------------------------------------------
local mainPanel = common.GetAddonMainForm( "ContextStable" ):GetChildChecked( "MainPanel" )
mainPanel:GetChildChecked( "ExoTab" ):AddChild( mainForm.wtexoMount:GetRaw() ) -- вкладка брони
mainPanel:GetChildChecked( "StableTab" ):AddChild( mainForm.wtmount:GetRaw() ) -- вкладка маунты
--------------------------------------------------------------------------------
local function OnAutoMountFeed( widget )
    local isActive = widget:GetVariant() > 0
    widget:SetVariant( isActive and 0 or 1 )
    config = SaveConfig { [ widget:GetName() ] = not isActive }
    
    if isActive then -- если ранее голодовка зарегалась, но игрок стоя на месте, отключил AUTO
        if widget:GetName() == "exoMount" then
            EXO_MOUNT_FEED = false
        else
            MOUNT_FEED = false
        end
    else Init() end -- при включении AUTO, проверить на голодовку
end

mainForm.wtexoMount:RegisterReactionHandler( OnAutoMountFeed, "OnClick" )
mainForm.wtmount:RegisterReactionHandler( OnAutoMountFeed, "OnClick" )
--------------------------------------------------------------------------------

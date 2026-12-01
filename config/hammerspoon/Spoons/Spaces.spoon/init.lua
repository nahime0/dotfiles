--- === Spaces ===
--- Numbered native desktops, created on demand, on the active monitor.
local obj = {name = "Spaces", version = "1.0", author = "nahime", license = "MIT"}
obj.__index = obj

local function desktopIds(screen)
    local ids, err = hs.spaces.spacesForScreen(screen)
    if not ids then return nil, err end
    local desktops = {}
    for _, id in ipairs(ids) do
        if hs.spaces.spaceType(id) == "user" then table.insert(desktops, id) end
    end
    return desktops
end

local function childWithId(element, identifier)
    for _, child in ipairs(element and element.AXChildren or {}) do
        if child.AXIdentifier == identifier then return child end
    end
end

-- macOS 27 moved this AX tree from the Dock to WindowManager (#3897).
local function spaceControl(screen, identifier)
    for _, bundle in ipairs({"com.apple.WindowManager", "com.apple.dock"}) do
        local app = hs.application.applicationsForBundleID(bundle)[1]
        if app then
            local root = hs.axuielement.applicationElement(app)
            root = childWithId(root, "mc") or root
            for _, display in ipairs(root.AXChildren or {}) do
                if display.AXIdentifier == "mc.display" and display.AXDisplayID == screen:id() then
                    return childWithId(childWithId(display, "mc.spaces"), identifier)
                end
            end
        end
    end
end

function obj:finish(err)
    self.lastError = err
    hs.spaces.closeMissionControl()
    self.busy = false
    self.timer = nil
    self.buildTask = nil
    if err then hs.alert.show(tostring(err)) end
end

-- Yield while macOS builds Mission Control or finishes an asynchronous move.
function obj:waitFor(predicate, callback, timeout, message)
    local deadline = hs.timer.secondsSinceEpoch() + (timeout or 3)
    local function poll()
        local value = predicate()
        if value then
            self.timer = nil
            callback(value)
        elseif hs.timer.secondsSinceEpoch() >= deadline then
            self:finish(message or "Mission Control non risponde.")
        else
            self.timer = hs.timer.doAfter(0.05, poll)
        end
    end
    poll()
end

function obj:ensureDesktop(index, screen, callback)
    local ids, err = desktopIds(screen)
    if not ids then return self:finish("Impossibile leggere gli Spazi: " .. tostring(err)) end
    if ids[index] then return callback(ids[index]) end

    -- Observe each new desktop before adding another; keep Mission Control open.
    hs.spaces.openMissionControl()
    self:waitFor(function() return spaceControl(screen, "mc.spaces.add") end, function(button)
        local ok, addErr = button:performAction("AXPress")
        if not ok then return self:finish("Creazione Spazio non riuscita: " .. tostring(addErr)) end
        self:waitFor(function()
            local updated = desktopIds(screen)
            return updated and #updated > #ids
        end, function() self:ensureDesktop(index, screen, callback) end,
        3, "macOS non ha creato lo Spazio richiesto.")
    end)
end

function obj:begin(index)
    if self.busy then return false end
    if not hs.accessibilityState() then
        hs.alert.show("Abilita Accessibilità per Hammerspoon nelle impostazioni di macOS.")
        return false
    end
    if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > 9 then
        hs.alert.show("Numero Spazio non valido (1–9).")
        return false
    end
    self.busy = true
    return true
end

function obj:activateWithMissionControl(target, screen)
    hs.spaces.openMissionControl()
    self:waitFor(function()
        local list = spaceControl(screen, "mc.spaces.list")
        local allIds = hs.spaces.spacesForScreen(screen) or {}
        for position, id in ipairs(allIds) do
            if id == target then return list and (list.AXChildren or {})[position] end
        end
    end, function(button)
        local ok, err = button:performAction("AXPress")
        if not ok then return self:finish("Cambio Spazio non riuscito: " .. tostring(err)) end
        self:waitFor(function() return hs.spaces.activeSpaceOnScreen(screen) == target end,
            function() self:finish() end, 3, "macOS non ha attivato lo Spazio richiesto.")
    end)
end

-- Space Rabbit intercepts the system's Desktop-N key events, not AXPress.
-- Resolve the target by its global native index while preserving this Spoon's
-- per-monitor numbering. Fullscreen Spaces are skipped by both applications.
local function rabbitShortcut(target)
    if not hs.application.applicationsForBundleID("app.spacerabbit")[1] then return end
    local home = os.getenv("HOME")
    local settings = hs.plist.read(home .. "/Library/Preferences/app.spacerabbit.plist") or {}
    if settings["spacerabbit.enabled"] == false or settings["spacerabbit.enabled"] == 0
        or settings["spacerabbit.instantSwitch"] == false or settings["spacerabbit.instantSwitch"] == 0
        or settings["spacerabbit.switchSpeed"] == 0 then return end
    local globalIndex = 0
    for _, display in ipairs(hs.spaces.data_managedDisplaySpaces() or {}) do
        for _, space in ipairs(display.Spaces or {}) do
            if (space.type or 0) == 0 then
                globalIndex = globalIndex + 1
                if (space.id64 or space.ManagedSpaceID) == target then
                    if globalIndex > 9 then return end
                    local prefs = hs.plist.read(home .. "/Library/Preferences/com.apple.symbolichotkeys.plist") or {}
                    local entry = (prefs.AppleSymbolicHotKeys or {})[tostring(117 + globalIndex)]
                    if not entry or not (entry.enabled == true or entry.enabled == 1) then return end
                    local params = entry.value and entry.value.parameters
                    if not params or type(params[2]) ~= "number" or params[2] < 0 or params[2] >= 65535
                        or type(params[3]) ~= "number" then return end
                    local mods = {}
                    for _, flag in ipairs({{"shift", 0x20000}, {"ctrl", 0x40000}, {"alt", 0x80000}, {"cmd", 0x100000}}) do
                        if params[3] & flag[2] ~= 0 then table.insert(mods, flag[1]) end
                    end
                    if #mods > 0 then return mods, params[2] end
                    return
                end
            end
        end
    end
end

function obj:switchTo(index)
    if not self:begin(index) then return end
    local active = hs.spaces.focusedSpace()
    local screen = active and hs.screen.find(hs.spaces.spaceDisplay(active)) or hs.screen.mainScreen()
    if not screen then return self:finish("Monitor non disponibile.") end
    self:ensureDesktop(index, screen, function(target)
        if hs.spaces.activeSpaceOnScreen(screen) == target then return self:finish() end
        local mods, keycode = rabbitShortcut(target)
        if not mods then
            self.lastSwitchBackend = "Mission Control"
            return self:activateWithMissionControl(target, screen)
        end
        -- Close the overview only if creating this desktop opened it. The
        -- common path (an existing desktop) never opens Mission Control.
        hs.spaces.closeMissionControl()
        self.lastSwitchBackend = "Space Rabbit"
        hs.eventtap.keyStroke(mods, keycode, 0)
        local deadline = hs.timer.secondsSinceEpoch() + 0.6
        local function check()
            if hs.spaces.activeSpaceOnScreen(screen) == target then
                return self:finish()
            elseif hs.timer.secondsSinceEpoch() >= deadline then
                self.lastSwitchBackend = "Mission Control fallback"
                return self:activateWithMissionControl(target, screen)
            end
            self.timer = hs.timer.doAfter(0.01, check)
        end
        check()
    end)
end

function obj:withNativeMove(callback)
    if self.nativeMove then return callback(self.nativeMove.moveWindow) end
    -- Compile the checked-in source against the installed Lua headers and cache it.
    local build = hs.configdir .. "/Spoons/Spaces.spoon/build-native"
    self.buildTask = hs.task.new(build, function(code, stdout, stderr)
        self.buildTask = nil
        if code ~= 0 then return self:finish("Compilazione supporto Spazi fallita: " .. stderr) end
        local load, err = package.loadlib(stdout:match("^%s*(.-)%s*$"), "luaopen_dotfiles_spacemove")
        if not load then return self:finish("Supporto Spazi non disponibile: " .. tostring(err)) end
        self.nativeMove = load()
        callback(self.nativeMove.moveWindow)
    end, {})
    if not self.buildTask:start() then return self:finish("Impossibile compilare il supporto Spazi.") end
end

function obj:moveWindowTo(index)
    if not self:begin(index) then return end
    local win = hs.window.focusedWindow()
    if not win then return self:finish("Nessuna finestra selezionata.") end
    if win:isFullScreen() then return self:finish("Esci dallo schermo intero prima di spostare la finestra.") end
    local windowId, screen = win:id(), win:screen()
    self:ensureDesktop(index, screen, function(target)
        hs.spaces.closeMissionControl()
        local function arrived()
            for _, id in ipairs(hs.spaces.windowSpaces(windowId) or {}) do
                if id == target then return true end
            end
        end
        if arrived() then return self:finish() end
        local function move(backend)
            local called, ok, err = pcall(backend, windowId, target)
            if not called then return self:finish("Spostamento fallito: " .. tostring(ok)) end
            if not ok then return self:finish("Spostamento fallito: " .. tostring(err)) end
            -- Verify actual membership; the stock API can silently do nothing.
            self:waitFor(arrived, function() self:finish() end, 3,
                "macOS non ha spostato la finestra nello Spazio richiesto.")
        end
        if hs.host.operatingSystemVersion().major >= 26 then
            self:withNativeMove(move)
        else
            move(hs.spaces.moveWindowToSpace)
        end
    end)
end

function obj:bindHotkeys()
    for _, hotkey in ipairs(self.hotkeys or {}) do hotkey:delete() end
    self.hotkeys = {}
    for index = 1, 9 do
        local desktopIndex, key = index, tostring(index)
        table.insert(self.hotkeys, hs.hotkey.bind({"cmd"}, key, function() self:switchTo(desktopIndex) end))
        table.insert(self.hotkeys, hs.hotkey.bind({"cmd", "ctrl"}, key, function() self:moveWindowTo(desktopIndex) end))
    end
    table.insert(self.hotkeys, hs.hotkey.bind({"cmd"}, "0", function()
        hs.spaces.openMissionControl()
    end))
    return self
end

return obj

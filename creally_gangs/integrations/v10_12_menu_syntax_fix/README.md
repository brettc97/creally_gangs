# v1.0.12 Boss Menu Syntax Fix

## Fixed

`client/menu.lua` had an extra `end` after the boss menu options table:

```lua
local options = {
    ...
}
end

lib.registerContext(...)
```

That caused the boss menu event to close too early and made Lua throw an error around:

```lua
RegisterNetEvent('creally_gangs:client:openBossMenu', function(gangName)
```

This version removes the extra `end` and keeps the context registration inside the event function.

## Also verified

The boss menu now includes:

```txt
Gang Logs
Gang Balance
```

with logs in their own tab.

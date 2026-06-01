# creally_gangs v0.5.1 patch notes

Fixes:

- Restored `fx_version 'cerulean'` in `fxmanifest.lua`.
- Kept resource version on its own `version '0.5.1'` line.
- Added missing `creally_gangs:server:getTurfData` callback.
- Added `CG.GetTurfStatus` and `CG.GetGangTurfStatuses` server helpers.
- Made `server_scripts` load order explicit so utility functions load before modules that use them.

Replace the full resource folder with this version and restart `creally_gangs`.

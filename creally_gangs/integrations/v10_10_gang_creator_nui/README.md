# v1.0.10 Gang Creator NUI + Commands

## Commands

Open the NUI creator:

```txt
/creategang
/gangcreator
```

Quick-create a gang at your current location:

```txt
/creategang [gang_id] [Label]
```

Example:

```txt
/creategang ballas Ballas
/creategang vatos Vatos Locos
```

The quick command creates:
- gang entry
- Qbox gang data + shared grades
- boss menu at your location
- stash slightly beside you
- Block centered on you
- square Block map overlay
- Protection Money spot
- Traphouse entry

## Permissions

The creator uses the existing admin ACE:

```lua
Config.AdminAce
```

Default:

```txt
creallygangs.admin
```

## Persistence

Created gangs are saved in:

```sql
creally_created_gangs
```

On restart, the resource loads created gangs before registering Qbox gang data, stashes, Blocks, and map overlays.

## NUI Fields

The form lets you set:
- gang ID
- label
- theme color
- GTA blip color
- boss menu coords
- stash coords
- Block center
- Protection Money coords
- Traphouse center
- Block radius
- square map width/height
- stash slots/weight/min grade

## Notes

This creates runtime/config-backed gangs for this resource. It does not edit your `config.lua` file directly.

For long-term manual configs, you can copy the created gang settings out of the `creally_created_gangs.payload` JSON.

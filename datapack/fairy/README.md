# ✦ fairy: Twitch viewers as flying allays

A data pack for **Minecraft Java 26.3** (data pack format 121). Viewers join with a
normal vanilla client: no client mods or resource packs.

**Flight needs one server-side mod,** [Survival Fly](https://modrinth.com/mod/survival-fly)
(Fabric, with its dependencies Fabric API, Balm and Dillon Lib). It gives fairies
real creative-style flight. Simulating flight with vanilla gravity tricks was tried
first and never felt right. Without the mod everything else still works, but
fairies can't fly.

A fairy is an **adventure-mode** player who:

- looks like an **allay** to everyone else. Their own model is invisible and an allay with their name follows them.
- **flies** exactly like in creative: double-tap SPACE, then SPACE to rise and SHIFT to sink.
- **can't change the world**. They can't break, place, open, press, hit or pick up anything.
- has **powers** they can use on the streamer, each with a cooldown.

Whitelister turns fairies on and off. You can also do it by hand:

```
execute as <player> run function fairy:start
execute as <player> run function fairy:end
```

Both functions are safe to run more than once, and `fairy:end` is safe on players
who were never fairies. Neither function changes the gamemode. Whitelister sets
`gamemode adventure` before `fairy:start`.

## Install

1. Back up the world.
2. Install the server mods (Fabric server, 26.3): put these in the server's `mods/`
   folder, all from Modrinth, for Minecraft 26.3 / Fabric:
   [Survival Fly](https://modrinth.com/mod/survival-fly),
   [Fabric API](https://modrinth.com/mod/fabric-api),
   [Balm](https://modrinth.com/mod/balm) and
   [Dillon Lib](https://modrinth.com/mod/dillon-lib). Start the server once.
3. **Lock Survival Fly down.** By default *every* player may use `/flight` and change
   their own flight speed. In `config/survivalfly-common.toml` set

   ```toml
   permissions = "gamemaster"        # only ops (and data packs / the console) can use /flight
   flightSpeedModification = false   # players can't change their own speed
   friendlyFlight = "off"            # taking damage must not switch a fairy's flight off
   elytraFlight = false
   ```

   then restart the server.
4. Copy the `fairy` folder or `fairy.zip` into `<world>/datapacks/`.
5. Run `/reload`, or restart the server. Check with `/datapack list enabled`. If it
   shows as available but not enabled, run `/datapack enable "file/fairy"` (use
   `"file/fairy.zip"` for the zip).
6. Tag the streamer so powers have a target: `/tag <you> add fairy_target`. If
   several players have the tag, buffs go to all of them.
7. Recommended gamerule: see **Side effects** below.

## Controls (for the viewer)

| Key | Does |
|---|---|
| double-tap SPACE | Start or stop flying |
| SPACE / SHIFT (while flying) | Up / down |
| WASD | Fly around. Sprinting is faster. |

This is the game's own creative flight, so it feels exactly like it. There is no
fall damage.

## Powers

Type the command, or click the buttons in the welcome message.

| Command | Effect | Cooldown |
|---|---|---|
| `/trigger fairy_heal` | Regeneration I for 10s on the streamer, with hearts and a chime | 60s |
| `/trigger fairy_speed` | Speed I for 30s on the streamer | 60s |
| `/trigger fairy_haste` | Haste I for 30s on the streamer | 60s |
| `/trigger fairy_nightvision` | Night Vision for 60s on the streamer | 60s |
| `/trigger fairy_light` | A temporary light (level 15) where the fairy is, for 30s | 20s |
| `/trigger fairy_ping` | Marks the block the fairy looks at (up to 64 blocks) for 5s | 5s |
| `/trigger fairy_sparkle` | Particles and a bell, just for fun | 5s |

The four streamer buffs also share a **global** cooldown (15s), so a crowd of
fairies can't stack-spam the streamer. When a power is recharging, the fairy sees
the seconds left on their action bar. The streamer sees `✦ <viewer> healed you`
and similar messages. A disabled example "mischief" power (one second of
Levitation) lives in `function/power/mischief/` with instructions for turning it on.

## Tuning

All settings are in the CONFIG block of `data/fairy/function/load.mcfunction`.
They are only written when missing, so you can change them live and they survive
`/reload`.

```mcfunction
# Flight speed in percent (whole number, 1 to 100): 25 = creative, 10 = about walking.
data modify storage fairy:config flight_speed set value 25
function fairy:config/apply

# Cooldowns and durations (seconds)
scoreboard players set #cd_heal fairy_cfg 60      # also #cd_speed #cd_haste #cd_nightvision #cd_light #cd_ping #cd_sparkle
scoreboard players set #gcd fairy_cfg 15          # global cooldown on streamer buffs
scoreboard players set #light_secs fairy_cfg 30
scoreboard players set #ping_secs fairy_cfg 5
scoreboard players set #trail_ticks fairy_cfg 10  # ambient sparkle every N ticks, 0 = off

# Back to the defaults
function fairy:config/reset
```

The allay body sits just behind the fairy's head (1.25 blocks up, 0.7 back, following
yaw only). Anything behind the camera is never drawn in first person, so the fairy
doesn't see their own allay, while other players and the fairy's own third-person
view do. Change it in `function/body/move.mcfunction`, and change the matching click
shield offset in `move_shield.mcfunction`.

## How it works

- **Flight:** `fairy:start` runs `flight enable @s` and `flightspeed set <flight_speed> @s`
  from Survival Fly, which sets the vanilla "may fly" ability. Once a second the pack
  checks the ability is still on and turns it back on if not. `fairy:end` runs
  `flightspeed reset` and `flight disable` (only for players who really were fairies).
  The mod commands live in `function/flight/` on their own, so if the mod is missing
  only those functions fail to load.
- **Can't change the world:**
  - `block_interaction_range` and `entity_interaction_range` are set to 0 with modifiers.
  - Weakness 255 and adventure mode back this up.
  - Every empty inventory slot (and the offhand) holds an invisible filler item, so there is no room to pick anything up.
  - Fillers have `item_model minecraft:air` (they render as nothing when held) and Curse of Vanishing.
  - Dropped fillers are deleted and refilled.
- **Ignored by mobs:** vanilla mobs never target players on their own team, so
  once a second hostile mobs (`#fairy:calmable`) within 24 blocks of a fairy join
  the `fairies` team (tag `fairy_calm`) and leave it again when no fairy is within
  32 blocks. Knockback resistance is 1, so stray arrows don't push fairies.
- **Invisible and invulnerable:** infinite Invisibility, Resistance V (100%), Saturation and Weakness with hidden particles, plus fall damage ×0. These are re-applied automatically after milk or death.
- **Body:**
  - A `NoAI`, `Silent`, `Invulnerable`, persistent allay that carries the player's name and is teleported to them every tick.
  - An invisible `interaction` box around it catches other players' clicks, so nobody can hand the allay items.
  - Bodies whose owner is offline or no longer a fairy are removed once per second, including bodies that were left in a chunk that loads later.
- **Everything has fixed IDs:** modifiers `fairy:no_fall`, `fairy:no_block_reach`, `fairy:no_entity_reach` and `fairy:no_knockback`; tags `fairy`, `fairy_body`, `fairy_shield`, `fairy_light`, `fairy_ping` and `fairy_calm`; teams `fairies` and `fairy_bodies`. `fairy:end` removes exactly what `fairy:start` added. It only clears the four effects from players who really were fairies.

## Side effects (fairies are still real players)

| Effect | Mitigation |
|---|---|
| They keep chunks loaded and mobs spawn around them | None in vanilla. Keep the number of fairies reasonable. |
| Hostile mobs near a fairy (24 blocks) are put on the `fairies` team so they ignore fairies | They still attack everyone else. While calmed they don't push the streamer (team collision), and they go back to normal within a second once no fairy is within 32 blocks. Only mobs with no team are touched. |
| Phantoms spawn for players who haven't slept | Fairies' "time since rest" is kept at 0, so they never cause phantoms. |
| They count towards the sleep percentage | `/gamerule players_sleeping_percentage 0` lets the streamer skip the night alone (any one sleeper is enough) |
| They can set off pressure plates, tripwires and sculk sensors | They fly, so they rarely touch the ground. Build with this in mind. |
| They could trample farmland | Trampling isn't caused by fall *damage*, so `fall_damage_multiplier 0` doesn't stop it. Fairies usually hover; `/gamerule mob_griefing false` stops mob trampling only. Fence off important farms. |
| Their **own** items (if they had any) still work in the air (food, potions, ender pearls, bows) | Viewers normally join with empty inventories. Clear returning guests with `/clear`. |
| Armour they wear stays visible (invisibility hides the body, not worn armour) | Same as above |
| The click shield around each allay can catch the streamer's clicks when they aim right through a fairy | Move or ask the fairy to move |

## Files

```
data/fairy/function/
  load, tick, active, second        setup + the tick loop (cheap with no fairies online)
  start, end                        the public entry points
  config/                           derive, apply, reset
  flight/                           Survival Fly calls: enable, disable, speed, check
  player/                           effects, attributes, verify, rejoin/respawn recovery, welcome
  body/                             allay body + click shield
  mob/                              calm / uncalm hostile mobs near fairies
  filler/                           fill empty slots, purge dropped fillers
  power/<name>/try|run              each power (add your own the same way)
  light/, ping/                     timers for the light block and ping marker
data/fairy/predicate/               has_effects
data/fairy/item_modifier/           owner_name (copies the player's name onto the allay)
data/fairy/tags/block/              ray_passable (blocks the ping ray flies through)
data/fairy/tags/entity_type/        calmable (hostile mobs that ignore fairies)
```

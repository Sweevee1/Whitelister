# ✦ fairy: Twitch viewers as flying allays

A vanilla data pack for **Minecraft Java 26.3** (data pack format 121). It needs
no mods, plugins or resource packs, and viewers join with a normal vanilla client.

A fairy is an **adventure-mode** player who:

- looks like an **allay** to everyone else. Their own model is invisible and an allay with their name follows them.
- **flies** like in creative, with real collision. Hold SPACE to rise, SHIFT to sink, and let go to hover.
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
2. Copy the `fairy` folder or `fairy.zip` into `<world>/datapacks/`.
3. Run `/reload`, or restart the server. Check with `/datapack list enabled`. If it
   shows as available but not enabled, run `/datapack enable "file/fairy"` (use
   `"file/fairy.zip"` for the zip).
4. Tag the streamer so powers have a target: `/tag <you> add fairy_target`. If
   several players have the tag, buffs go to all of them.
5. Recommended gamerule: see **Side effects** below.

## Controls (for the viewer)

| Key | Does |
|---|---|
| SPACE (hold) | Float up |
| SHIFT (hold) | Drift down |
| neither / both | Hover in place |
| WASD | Fly around. Sprinting is faster. |

Up and down works exactly like creative flight: 7.5 blocks/s, reached (and
stopped) in about a quarter of a second. Sideways you fly at creative's 10.9
blocks/s (14 sprinting), but you glide for about a second after letting go,
because a non-creative player's push in the air is weaker (see Tuning).
In water you swim normally. There is no fall damage, and SPACE doesn't jump.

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
# Flight. Then apply to online fairies:
data modify storage fairy:config vertical_speed set value 7.5d   # blocks/s up and down, 1 to 8 (7.5 = creative)
data modify storage fairy:config air_drag set value 0.4d         # 0.3 to 2 (1.0 = vanilla), see below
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

Speed rules of thumb:

- Vertical movement copies creative flight: each tick the speed moves 40% of the
  way to the target (creative's ±0.15 push then ×0.6). `vertical_speed 7.5` is
  creative, 4.3 is walking.
- Horizontal speed comes from vanilla air movement. A non-creative player's push
  in the air is fixed at 0.02 blocks/tick (creative gets 0.05), so `air_drag` is
  the only lever, and a higher top speed means a longer glide when you let go:

  | `air_drag` | Speed (sprinting) | Stops in |
  |---|---|---|
  | 0.4 (default) | 10.9 b/s (14), creative's walking-fly speed | ~1.4 s |
  | 0.6 | 6.9 b/s (9) | ~0.9 s |
  | 1.0 (vanilla) | 4.0 b/s (5.3) | ~0.5 s |

The allay body sits just behind the fairy's head (1.25 blocks up, 0.7 back, following
yaw only). Anything behind the camera is never drawn in first person, so the fairy
doesn't see their own allay, while other players and the fairy's own third-person
view do. Change it in `function/body/move.mcfunction`, and change the matching click
shield offset in `move_shield.mcfunction`.

## How it works

- **Flight:** each tick the pack reads the player's SPACE/SHIFT input with the
  `minecraft:type_specific/player` `input` predicate and sets a `fairy:gravity`
  modifier on the `minecraft:gravity` attribute. The client simulates gravity
  itself, so movement is smooth and collision is real.
  - The server keeps a model of the fairy's vertical speed using the same physics
    as the client, and each tick sets the gravity that moves the client's next
    speed 40% of the way to the target, like creative flight, then the gravity
    that holds it (0 to hover). Ping only delays this.
  - Every 4 ticks the model is compared with the real position. Ticks and packets
    don't line up perfectly and ceilings stop you, so when the real speed is off
    by more than 0.006 blocks/tick the model takes the real value and steers back.
  - Vanilla zeroes vertical speeds below 0.003 blocks/tick; the model does too.
  - `jump_strength` is 0, so SPACE on the ground lifts off instead of jumping.
  - In water or lava gravity is 0 and vanilla swimming takes over.
  - Vanilla's "kicked for floating too long" counter keeps counting while you hover
    or rise, and its limit is based on gravity. Before any positive (downward)
    gravity after 0.6+ seconds in the air, the pack resets it with `tp @s ~ ~ ~`,
    which keeps position, facing and velocity. `allow-flight` is not needed.
- **Can't change the world:**
  - `block_interaction_range` and `entity_interaction_range` are set to 0 with modifiers.
  - Weakness 255 and adventure mode back this up.
  - Every empty inventory slot (and the offhand) holds an invisible filler item, so there is no room to pick anything up.
  - Fillers have `item_model minecraft:air` (they render as nothing when held) and Curse of Vanishing.
  - Dropped fillers are deleted and refilled.
- **Invisible and invulnerable:** infinite Invisibility, Resistance V (100%), Saturation and Weakness with hidden particles, plus fall damage ×0. These are re-applied automatically after milk or death.
- **Body:**
  - A `NoAI`, `Silent`, `Invulnerable`, persistent allay that carries the player's name and is teleported to them every tick.
  - An invisible `interaction` box around it catches other players' clicks, so nobody can hand the allay items.
  - Bodies whose owner is offline or no longer a fairy are removed once per second, including bodies that were left in a chunk that loads later.
- **Everything has fixed IDs:** modifiers `fairy:gravity`, `fairy:no_jump`, `fairy:no_fall`, `fairy:no_block_reach`, `fairy:no_entity_reach` and `fairy:air_drag`; tags `fairy`, `fairy_body`, `fairy_shield`, `fairy_light` and `fairy_ping`; teams `fairies` and `fairy_bodies`. `fairy:end` removes exactly what `fairy:start` added. It only clears the four effects from players who really were fairies.

## Side effects (fairies are still real players)

| Effect | Mitigation |
|---|---|
| They keep chunks loaded and mobs spawn around them | None in vanilla. Keep the number of fairies reasonable. |
| Hostile mobs may notice and follow them (no damage) | None needed. Mobs lose interest. |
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
  flight/                           input -> gravity (speed model, boosts, kick guard)
  player/                           effects, attributes, verify, rejoin/respawn recovery, welcome
  body/                             allay body + click shield
  filler/                           fill empty slots, purge dropped fillers
  power/<name>/try|run              each power (add your own the same way)
  light/, ping/                     timers for the light block and ping marker
data/fairy/predicate/               input/jump, input/sneak, has_effects, on_ground, in_fluid
data/fairy/item_modifier/           owner_name (copies the player's name onto the allay)
data/fairy/tags/block/              ray_passable (blocks the ping ray flies through)
```

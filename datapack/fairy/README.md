# ✦ fairy: Twitch viewers as flying allays

A data pack for **Minecraft Java 26.3** (data pack format 121). Viewers join with a
normal vanilla client: no client mods or resource packs.

**It needs three server-side Fabric mods** (viewers still use a plain vanilla client):

- [Survival Fly](https://modrinth.com/mod/survival-fly) (with Fabric API, Balm and
  Dillon Lib) gives fairies real creative-style flight. Simulating flight with
  vanilla gravity tricks was tried first and never felt right.
- **Disguises** ([Trexler180/mc-disguises](https://github.com/Trexler180/mc-disguises),
  version 1.2.0 for 26.3, built with the small `disguiseYOffsets` patch that ships
  next to this pack, see *Install*) makes other players see the fairy **as** an
  allay. An allay entity teleported after the fairy every tick was tried first: it
  lagged behind, got into the fairy's camera when flying backwards and swung
  through their view on fast turns.
- **Fairy World** (ours, in `datapack/mods/fairyworld`) keeps fairies from generating
  chunks, and from ever attracting phantoms or pushing anyone. See *Where fairies can fly*.

Without a mod, only the functions that call it fail to load (`function/flight/`,
`function/disguise/`). Everything else still works.

A fairy is an **adventure-mode** player who:

- looks like an **allay** with their name to everyone else, floating at chest height. On their own screen there is nothing at all, so no allay can ever get in their camera.
- **flies** exactly like in creative: SPACE to rise and SHIFT to sink. They never walk, so they have no footsteps.
- **can't change the world**. They can't break, place, open, press, hit or pick up anything.
- has **powers**, each with a cooldown. The buffs go to the closest non-fairy player.

Whitelister turns fairies on and off. You can also do it by hand:

```
execute as <player> run function fairy:start
execute as <player> run function fairy:end
```

Both functions are safe to run more than once, and `fairy:end` is safe on players
who were never fairies. Whitelister sets `gamemode adventure` before `fairy:start`.
`fairy:end` puts a real fairy back in survival mode. If they are in the air they get
Slow Falling and no fall damage until they land, even if they log off on the way.

## Install

1. Back up the world.
2. Install the server mods (Fabric server, 26.3): put these in the server's `mods/`
   folder, all for Minecraft 26.3 / Fabric:
   [Survival Fly](https://modrinth.com/mod/survival-fly),
   [Fabric API](https://modrinth.com/mod/fabric-api),
   [Balm](https://modrinth.com/mod/balm),
   [Dillon Lib](https://modrinth.com/mod/dillon-lib), and the patched Disguises jar
   (`disguises-1.2.0-yoffset.jar`: Disguises 1.2.0 from source plus
   `fairy-yoffset.patch`, which adds the height offset and keeps an invisible
   player's disguise visible), and `fairyworld-1.0.0.jar`
   (`python tools/build_fairyworld.py --server <a Fabric 26.3 server folder>`).
   Start the server once.
3. **Lock Survival Fly down.** By default *every* player may use `/flight` and change
   their own flight speed. In `config/survivalfly-common.toml` set

   ```toml
   permissions = "gamemaster"        # only ops (and data packs / the console) can use /flight
   flightSpeedModification = false   # players can't change their own speed
   friendlyFlight = "off"            # taking damage must not switch a fairy's flight off
   elytraFlight = false
   ```

   then restart the server.
4. In `config/disguises.json` set

   ```json
   "disguiseYOffsets": { "minecraft:allay": 1.0 },
   "showDisguiseActionBar": false,
   "persistDisguises": false
   ```

   The offset raises the allay 1 block, to the fairy's chest. Without it the allay
   sits at their feet. With `persistDisguises` off nobody keeps a disguise over a
   relog: the pack puts it back on every fairy that joins. Leave the permission
   levels at their defaults (2 and up) so only ops and data packs can disguise.
   Restart the server.
5. Copy the `fairy` folder or `fairy.zip` into `<world>/datapacks/`.
6. Run `/reload`, or restart the server. Check with `/datapack list enabled`. If it
   shows as available but not enabled, run `/datapack enable "file/fairy"` (use
   `"file/fairy.zip"` for the zip).
7. Optional: `/tag <you> add fairy_target` to get a chat line whenever a fairy pings
   something.
8. Recommended gamerule: see **Side effects** below.

## Controls (for the viewer)

| Key | Does |
|---|---|
| SPACE / SHIFT | Up / down |
| double-tap SPACE | Drop. They hover again when they land. |
| WASD | Fly around. Sprinting is faster. |

This is the game's own creative flight, so it feels exactly like it. There is no
fall damage. The one difference is that a fairy who touches the ground goes straight back
to hovering just above it (Fairy World mod), unless they hold SHIFT. That is what stops
their footsteps: a vanilla client plays its own, except when flying or sneaking. On a slow
connection a fast landing can still start one step, which is cut short.

## Where fairies can fly

Anywhere that has already been generated, however far away and with nobody else near.
They never generate new chunks, so they can't use up exploration for real players:

- A fairy loads chunks only where everything around them exists already. This is checked
  in the saved world, and `/tp` and portals follow the same rule.
- They stop where ungenerated land would come into view (the server's `view-distance`
  plus 1 chunk), so they only ever see the normal distance haze.
- The edge is an invisible wall that only their own client knows about, so they glide
  along it without snapping back. A few sparkles and "Nobody has explored beyond here
  yet" explain it. It moves outward as real players explore.
- Nether portals work if the other side is explored and already has a portal; the End
  works if it is explored. End gateways are closed to fairies.

**How far they see:** the server's own `view-distance`, like everyone else. The higher it
is, the further from ungenerated land they stop, and the closer (about one chunk to either
side) they must stay to a real player to follow them into land that is only just explored.

Mobs and plants keep running only within 4 chunks of a fairy (real players' areas are
unaffected).

## Powers

Every fairy gets an **ability item for each power in hotbar slots 2 to 8**. Slot 1
stays empty, so nothing shows in their hand by default. To use a power, **hold its
item and right-click**. Hover over an item in the inventory (E) to read what it
does. The items can't be moved, dropped or given away: they snap back into their
slot. You can also type the command, or click the buttons in the welcome message.

| Slot | Item looks like | Command |
|---|---|---|
| 2 | glistering melon | heal |
| 3 | sugar | speed |
| 4 | golden pickaxe | haste |
| 5 | eye of ender | night vision |
| 6 | glowstone dust | light |
| 7 | spectral arrow | ping |
| 8 | amethyst shard | sparkle |

| Command | Effect | Cooldown |
|---|---|---|
| `/trigger fairy_heal` | Regeneration I for 10s on the closest player, with hearts and a chime | 60s |
| `/trigger fairy_speed` | Speed I for 30s on the closest player | 60s |
| `/trigger fairy_haste` | Haste I for 30s on the closest player | 60s |
| `/trigger fairy_nightvision` | Night Vision for 60s on the closest player | 60s |
| `/trigger fairy_light` | A temporary light (level 15) where the fairy is, for 30s | 20s |
| `/trigger fairy_ping` | Marks the block the fairy looks at (up to 64 blocks) for 5s | 5s |
| `/trigger fairy_sparkle` | Particles and a bell, just for fun | 5s |

The four buffs go to the **closest player within 16 blocks who isn't a fairy** (or a
spectator); with nobody in range the fairy sees "No one nearby to receive magic".
A player who just got a buff can't get another from any fairy for 15 seconds
(`#gcd`), so a crowd of fairies can't stack-spam the streamer. The fairy then sees
"Player can't receive anymore magic (Ns)". When a power is recharging and the fairy
tries it, they see the seconds left on their action bar.

**Seeing cooldowns:** while a power recharges, the fairy has a matching effect icon at
the top right of their screen, with a timer in the inventory screen. Its item shows a
recharge bar that fills up and disappears when the power is ready.

| Power | Icon while recharging |
|---|---|
| heal | Regeneration |
| speed | Speed |
| haste | Haste |
| night vision | Night Vision |
| light | Fire Resistance |
| ping | Conduit Power |
| sparkle | Luck |

These are real effects, with particles hidden, and they're harmless to a fairy.
Night Vision really does brighten the fairy's view. The Speed icon's FOV zoom and
walking boost are cancelled by a matching modifier (`fairy:speed_icon_cancel`).
`/effect` can't show an icon without particles, so the pack applies them with a tiny
area effect cloud that lasts one tick (`function/cooldown/show`). The player who gets a buff sees `✦ <viewer> healed you`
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
scoreboard players set #gcd fairy_cfg 15          # per-player cooldown on receiving a buff
scoreboard players set #light_secs fairy_cfg 30
scoreboard players set #ping_secs fairy_cfg 5
scoreboard players set #trail_ticks fairy_cfg 10  # ambient sparkle every N ticks, 0 = off

# Back to the defaults
function fairy:config/reset
```

The allay's height above the fairy's feet is `disguiseYOffsets` in the Disguises
config (server restart to change). Cast effects, the sparkle and the trail are drawn
at that height, and only for other players.

The item lore states the default cooldowns and durations. If you change `#cd_*` or
`#light_secs`, the tooltips don't change, but the cooldowns, icons and bars do.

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
- **Allay:** `fairy:start` runs `disguise allay setCustomName "✦ <name>" noSelfView`
  (Disguises mod, in `function/disguise/`). Other players' clients are sent an allay
  with the fairy's own entity id instead of a player, 1 block higher (the patch),
  so it moves exactly with the fairy, with no lag. With `noSelfView` the fairy's own
  client never gets one. `fairy:end` runs `undisguise`. Rejoin and respawn re-apply it.
- **Everything has fixed IDs:** modifiers `fairy:no_fall`, `fairy:no_block_reach`, `fairy:no_entity_reach`, `fairy:no_knockback` and `fairy:speed_icon_cancel`; tags `fairy`, `fairy_recv`, `fairy_light`, `fairy_ping` and `fairy_calm`; team `fairies`. `fairy:end` removes exactly what `fairy:start` added. It only clears its effects (the four fairy effects and the seven cooldown icons) from players who really were fairies.

## Side effects (fairies are still real players)

| Effect | Mitigation |
|---|---|
| They keep generated chunks loaded around them | They never generate new ones. Mobs don't spawn because of them, only around real players. |
| Hostile mobs near a fairy (24 blocks) are put on the `fairies` team so they ignore fairies | They still attack everyone else. While calmed they don't push the streamer (team collision rule `pushOtherTeams`), and they go back to normal within a second once no fairy is within 32 blocks. Only mobs with no team are touched. |
| Phantoms spawn for players who haven't slept | The Fairy World mod keeps fairies' real "time since rest" statistic at 0, so they never cause phantoms. |
| They count towards the sleep percentage | `/gamerule players_sleeping_percentage 0` lets the streamer skip the night alone (any one sleeper is enough) |
| They can set off pressure plates, tripwires and sculk sensors | They fly, so they rarely touch the ground. Build with this in mind. |
| They could trample farmland | Trampling isn't caused by fall *damage*, so `fall_damage_multiplier 0` doesn't stop it. Fairies usually hover; `/gamerule mob_griefing false` stops mob trampling only. Fence off important farms. |
| Their **own** items (if they had any) still work in the air (food, potions, ender pearls, bows) | Viewers normally join with empty inventories. Clear returning guests with `/clear`. |
| Armour they wear stays visible (invisibility hides the body, not worn armour) | Same as above |
| The allay drawn for others isn't a real entity: clicks go to the invisible player inside it, which can't be traded with, and a disguised fairy can still be hit (Resistance V makes it harmless) | None needed |
| A held ability item is visible to others, floating where the fairy's invisible hand is | Slot 1 is empty, so fairies only hold a power while using it. No vanilla item model is hidden in hand but shown in the hotbar. |
| The inventory screen (E) shows no allay, only an empty space where the player model goes | Can't be done with a vanilla client and no resource pack. |
| If a fairy arrives with their own item in hotbar slots 2 to 8, that slot's ability item isn't placed | The power still works with `/trigger`. Clear returning guests with `/clear`. |

## Files

```
data/fairy/function/
  load, tick, active, second        setup + the tick loop (cheap with no fairies online)
  start, end                        the public entry points
  config/                           derive, apply, reset
  flight/                           Survival Fly calls: enable, disable, speed, check
  player/                           effects, attributes, verify, rejoin/respawn recovery, welcome
  disguise/                         Disguises mod calls: on (allay with the name), off
  landing/                          float down safely after the role ends
  body/                             removes allays left over from older versions
  mob/                              calm / uncalm hostile mobs near fairies
  filler/                           fill empty slots, purge dropped fillers and ability items
  item/                             ability items: give/<power>, keep (snap back), use (right-click)
  cooldown/                         effect icons, recharge bars, speed FOV fix
  power/<name>/try|run              each power (add your own the same way)
  light/, ping/                     timers for the light block and ping marker
data/fairy/predicate/               has_effects, cd/<power> (is the cooldown icon showing?)
data/fairy/item_modifier/           owner_name (reads the player's name for the disguise), cd_bar
data/fairy/tags/block/              ray_passable (blocks the ping ray flies through)
data/fairy/tags/entity_type/        calmable (hostile mobs that ignore fairies)
```

# Per fairy, every tick. Context: as + at the fairy.
scoreboard players operation #cur fairy_tmp = @s fairy_id

# Recovery after relog or death.
execute if score @s fairy_left matches 1.. run function fairy:player/rejoined
execute if score @s fairy_deaths matches 1.. run function fairy:player/respawned

# Milk etc. removed our effects -> put them back.
execute unless predicate fairy:has_effects run function fairy:player/effects

# Ability items: right-click use, then keep each one in its hotbar slot
# (before the fillers, so an empty ability slot gets its item, not a filler).
execute if score @s fairy_use matches 1.. run function fairy:item/use
function fairy:item/keep

# Keep every empty slot filled so nothing can be picked up.
function fairy:filler/fill

# Once a second: restore cooldown icons (death, milk) and move the bars along.
# Before power/check, so a cooldown started this tick isn't seen as missing.
execute if score #sec fairy_tmp matches 0 run function fairy:cooldown/sync

# Powers + cooldowns.
function fairy:power/check
function fairy:power/countdown

# Once per second: verify attribute modifiers + team.
execute if score #sec fairy_tmp matches 0 run function fairy:player/verify

# Ambient sparkle trail.
execute if score #trail_ticks fairy_cfg matches 1.. run function fairy:player/trail

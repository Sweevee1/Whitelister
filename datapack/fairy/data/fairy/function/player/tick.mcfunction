# Per fairy, every tick. Context: as + at the fairy.
scoreboard players operation #cur fairy_tmp = @s fairy_id

# Recovery after relog or death.
execute if score @s fairy_left matches 1.. run function fairy:player/rejoined
execute if score @s fairy_deaths matches 1.. run function fairy:player/respawned

# Milk etc. removed our effects -> put them back.
execute unless predicate fairy:has_effects run function fairy:player/effects

# Flight (settle first so a fresh hover is measured from the next tick).
execute if score @s fairy_settle matches 1.. run function fairy:flight/settle
function fairy:flight/update

# Body follows; summoned again if it is missing.
function fairy:body/follow

# Keep every empty slot filled so nothing can be picked up.
function fairy:filler/fill

# Powers + cooldowns.
function fairy:power/check
function fairy:power/countdown

# Once per second: verify attribute modifiers + team.
execute if score #sec fairy_tmp matches 0 run function fairy:player/verify

# Ambient sparkle trail.
execute if score #trail_ticks fairy_cfg matches 1.. run function fairy:player/trail

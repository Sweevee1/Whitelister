# ============================================================================
#  fairy:end - undo everything fairy:start added.
#  Whitelister runs:  execute as <name> run function fairy:end
#  Safe on players who were never fairies, and safe to run twice. A real fairy goes
#  from adventure to survival mode and floats down to the ground.
# ============================================================================
execute unless entity @s[type=player] run return fail

# Effects: only clear them if this player really was a fairy, so a normal
# player's own potion effects are never touched.
execute if entity @s[tag=fairy] run function fairy:player/clear_effects
# Flight off (Survival Fly mod). Only for real fairies, so it never touches the
# streamer or anyone else's own flight.
execute if entity @s[tag=fairy] run function fairy:flight/disable
# Allay disguise off (Disguises mod), same rule.
execute if entity @s[tag=fairy] run function fairy:disguise/off
# Back to a normal player, without falling to their death.
gamemode survival @s[tag=fairy,gamemode=adventure]
execute if entity @s[tag=fairy] run function fairy:landing/start

tag @s remove fairy

attribute @s minecraft:gravity modifier remove fairy:gravity
# (fairy:landing/done removes fairy:no_fall.)
execute unless entity @s[tag=fairy_landing] run attribute @s minecraft:fall_damage_multiplier modifier remove fairy:no_fall
attribute @s minecraft:block_interaction_range modifier remove fairy:no_block_reach
attribute @s minecraft:entity_interaction_range modifier remove fairy:no_entity_reach
attribute @s minecraft:knockback_resistance modifier remove fairy:no_knockback
attribute @s minecraft:air_drag_modifier modifier remove fairy:air_drag
attribute @s minecraft:jump_strength modifier remove fairy:no_jump
attribute @s minecraft:movement_speed modifier remove fairy:speed_icon_cancel

team leave @s[team=fairies]
clear @s *[custom_data~{fairy_filler:1b}]
clear @s *[custom_data~{fairy_item:1b}]

# Powers off (reset = trigger disabled).
scoreboard players reset @s fairy_heal
scoreboard players reset @s fairy_speed
scoreboard players reset @s fairy_haste
scoreboard players reset @s fairy_nightvision
scoreboard players reset @s fairy_light
scoreboard players reset @s fairy_ping
scoreboard players reset @s fairy_sparkle
scoreboard players reset @s fairy_tmp
scoreboard players reset @s fairy_use
# Cooldowns end with the role (their icons were cleared above).
scoreboard players reset @s fairy_cd_heal
scoreboard players reset @s fairy_cd_speed
scoreboard players reset @s fairy_cd_haste
scoreboard players reset @s fairy_cd_nightvision
scoreboard players reset @s fairy_cd_light
scoreboard players reset @s fairy_cd_ping
scoreboard players reset @s fairy_cd_sparkle

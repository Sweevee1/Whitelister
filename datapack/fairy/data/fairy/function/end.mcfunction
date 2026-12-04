# ============================================================================
#  fairy:end - undo everything fairy:start added.
#  Whitelister runs:  execute as <name> run function fairy:end
#  Safe on players who were never fairies, and safe to run twice. Leaves the
#  gamemode alone (Whitelister handles that).
# ============================================================================
execute unless entity @s[type=player] run return fail

# Effects: only clear them if this player really was a fairy, so a normal
# player's own potion effects are never touched.
execute if entity @s[tag=fairy] run function fairy:player/clear_effects
# Flight off (Survival Fly mod). Only for real fairies, so it never touches the
# streamer or anyone else's own flight.
execute if entity @s[tag=fairy] run function fairy:flight/disable

tag @s remove fairy

attribute @s minecraft:gravity modifier remove fairy:gravity
attribute @s minecraft:fall_damage_multiplier modifier remove fairy:no_fall
attribute @s minecraft:block_interaction_range modifier remove fairy:no_block_reach
attribute @s minecraft:entity_interaction_range modifier remove fairy:no_entity_reach
attribute @s minecraft:knockback_resistance modifier remove fairy:no_knockback
attribute @s minecraft:air_drag_modifier modifier remove fairy:air_drag
attribute @s minecraft:jump_strength modifier remove fairy:no_jump

team leave @s[team=fairies]
clear @s *[custom_data~{fairy_filler:1b}]

# Body + shield.
execute if score @s fairy_id matches 1.. run function fairy:body/remove_own

# Powers off (reset = trigger disabled).
scoreboard players reset @s fairy_heal
scoreboard players reset @s fairy_speed
scoreboard players reset @s fairy_haste
scoreboard players reset @s fairy_nightvision
scoreboard players reset @s fairy_light
scoreboard players reset @s fairy_ping
scoreboard players reset @s fairy_sparkle
scoreboard players reset @s fairy_tmp

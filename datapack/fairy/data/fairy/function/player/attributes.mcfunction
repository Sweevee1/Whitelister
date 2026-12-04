# (Re)apply every fairy attribute modifier. Fixed IDs, so fairy:end can remove
# exactly these. Safe to run repeatedly.
attribute @s minecraft:fall_damage_multiplier modifier remove fairy:no_fall
attribute @s minecraft:fall_damage_multiplier modifier add fairy:no_fall -1 add_multiplied_total
attribute @s minecraft:block_interaction_range modifier remove fairy:no_block_reach
attribute @s minecraft:block_interaction_range modifier add fairy:no_block_reach -1 add_multiplied_total
attribute @s minecraft:entity_interaction_range modifier remove fairy:no_entity_reach
attribute @s minecraft:entity_interaction_range modifier add fairy:no_entity_reach -1 add_multiplied_total
function fairy:player/air_drag with storage fairy:config derived
# Gravity: forget the current state so the next tick re-applies it.
scoreboard players set @s fairy_fly -1
scoreboard players set @s fairy_settle 0

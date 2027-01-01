# (Re)apply every fairy attribute modifier. Fixed IDs, so fairy:end can remove
# exactly these. Safe to run repeatedly.
attribute @s minecraft:fall_damage_multiplier modifier remove fairy:no_fall
attribute @s minecraft:fall_damage_multiplier modifier add fairy:no_fall -1 add_multiplied_total
attribute @s minecraft:block_interaction_range modifier remove fairy:no_block_reach
attribute @s minecraft:block_interaction_range modifier add fairy:no_block_reach -1 add_multiplied_total
attribute @s minecraft:entity_interaction_range modifier remove fairy:no_entity_reach
attribute @s minecraft:entity_interaction_range modifier add fairy:no_entity_reach -1 add_multiplied_total
attribute @s minecraft:knockback_resistance modifier remove fairy:no_knockback
attribute @s minecraft:knockback_resistance modifier add fairy:no_knockback 1 add_value
# Older versions of this pack simulated flight with these; make sure they're gone.
attribute @s minecraft:gravity modifier remove fairy:gravity
attribute @s minecraft:air_drag_modifier modifier remove fairy:air_drag
attribute @s minecraft:jump_strength modifier remove fairy:no_jump

# Succeeds only if all fairy modifiers are present.
execute unless score @s fairy_fly matches -1 store success score #ok fairy_tmp run attribute @s minecraft:gravity modifier value get fairy:gravity
execute if score @s fairy_fly matches -1 run scoreboard players set #ok fairy_tmp 1
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:fall_damage_multiplier modifier value get fairy:no_fall
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:block_interaction_range modifier value get fairy:no_block_reach
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:entity_interaction_range modifier value get fairy:no_entity_reach
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:air_drag_modifier modifier value get fairy:air_drag
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:jump_strength modifier value get fairy:no_jump
execute if score #ok fairy_tmp matches 0 run return fail
return 1

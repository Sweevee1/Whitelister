# Succeeds only if all fairy modifiers are present.
execute store success score #ok fairy_tmp run attribute @s minecraft:fall_damage_multiplier modifier value get fairy:no_fall
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:block_interaction_range modifier value get fairy:no_block_reach
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:entity_interaction_range modifier value get fairy:no_entity_reach
execute if score #ok fairy_tmp matches 0 run return fail
execute store success score #ok fairy_tmp run attribute @s minecraft:knockback_resistance modifier value get fairy:no_knockback
execute if score #ok fairy_tmp matches 0 run return fail
return 1

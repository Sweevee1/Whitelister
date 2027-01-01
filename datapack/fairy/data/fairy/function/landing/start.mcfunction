# An ex-fairy may be high up when their time ends: let them float down unharmed.
# The tag and the effect are saved with the player, so this also works if they are
# kicked in mid-air and come back later. fairy:landing/tick ends it.
tag @s add fairy_landing
effect give @s minecraft:slow_falling infinite 0 true
attribute @s minecraft:fall_damage_multiplier modifier remove fairy:no_fall
attribute @s minecraft:fall_damage_multiplier modifier add fairy:no_fall -1 add_multiplied_total

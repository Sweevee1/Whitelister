# Input -> flight state. 0 = hover, 1 = rise (SPACE), 2 = sink (SHIFT).
# Both or neither held = hover. Attributes only change when the state changes.
scoreboard players set #new fairy_tmp 0
execute if predicate fairy:input/jump unless predicate fairy:input/sneak run scoreboard players set #new fairy_tmp 1
execute if predicate fairy:input/sneak unless predicate fairy:input/jump run scoreboard players set #new fairy_tmp 2
execute unless score @s fairy_fly = #new fairy_tmp run function fairy:flight/change

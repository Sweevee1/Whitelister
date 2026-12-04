# Vertical flight, every tick. Context: as + at the fairy.
# The server keeps a model of the fairy's vertical speed (fairy_v) using the
# same physics as the client, so it knows exactly which gravity reaches the new
# target speed in 3 ticks. That makes the feel independent of ping.

# Water / lava: vanilla swimming (zero gravity, SPACE swims up, SHIFT sinks).
execute if predicate fairy:in_fluid run return run function fairy:flight/fluid
execute if predicate fairy:on_ground run scoreboard players set @s fairy_v 0

execute if score @s fairy_boost matches 1.. run function fairy:flight/boost_tick

# Input -> state. 0 = hover, 1 = up (SPACE), 2 = down (SHIFT). Both = hover.
scoreboard players set #new fairy_tmp 0
execute if predicate fairy:input/jump unless predicate fairy:input/sneak run scoreboard players set #new fairy_tmp 1
execute if predicate fairy:input/sneak unless predicate fairy:input/jump run scoreboard players set #new fairy_tmp 2
execute unless score @s fairy_fly = #new fairy_tmp run function fairy:flight/change
scoreboard players add @s fairy_steady 1

function fairy:flight/model
execute if score #q4 fairy_tmp matches 0 run function fairy:flight/resync

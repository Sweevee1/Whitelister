# Vertical flight, every tick. Context: as + at the fairy.
# Copies creative flight: each tick the vertical speed moves 40% of the way to
# the target (creative: +-0.15 impulse, then x0.6), reaching 0.375 blocks/tick
# (7.5 b/s) up or down and stopping just as quickly.
# The server keeps a model of the fairy's vertical speed (fairy_v) with the same
# physics as the client, and sets the gravity that makes the client's next speed
# follow that curve. Every 4 ticks the model is checked against the real position
# and corrected (fairy:flight/resync).

# Water / lava: vanilla swimming (zero gravity, SPACE swims up, SHIFT sinks).
execute if predicate fairy:in_fluid run return run function fairy:flight/fluid
execute if predicate fairy:on_ground if score @s fairy_v matches ..-1 run scoreboard players set @s fairy_v 0

# Input -> state. 0 = hover, 1 = up (SPACE), 2 = down (SHIFT). Both = hover.
scoreboard players set #new fairy_tmp 0
execute if predicate fairy:input/jump unless predicate fairy:input/sneak run scoreboard players set #new fairy_tmp 1
execute if predicate fairy:input/sneak unless predicate fairy:input/jump run scoreboard players set #new fairy_tmp 2
execute unless score @s fairy_fly = #new fairy_tmp run function fairy:flight/change
scoreboard players add @s fairy_steady 1

execute if score @s fairy_boost matches 1 run function fairy:flight/approach
# Resync only looks at movement from after the last gravity change.
execute if score @s fairy_boost matches 1 run scoreboard players set @s fairy_steady 0
function fairy:flight/model
execute if score #q4 fairy_tmp matches 0 run function fairy:flight/resync

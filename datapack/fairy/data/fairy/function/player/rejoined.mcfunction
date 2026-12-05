# The fairy logged out and back in (Whitelister also re-runs fairy:start).
scoreboard players set @s fairy_left 0
function fairy:player/effects
function fairy:player/attributes
# The disguise is not kept over a relog (persistDisguises is off), so put it back.
execute at @s run function fairy:disguise/on

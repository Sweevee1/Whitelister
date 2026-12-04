# Died: wait until respawned (alive again), then restore everything.
execute unless entity @e[type=player,distance=0,limit=1] run return 0
scoreboard players set @s fairy_deaths 0
function fairy:player/effects
function fairy:player/attributes

# Input changed: start moving the vertical speed toward the new target.
scoreboard players operation @s fairy_fly = #new fairy_tmp
scoreboard players set @s fairy_steady 0
function fairy:flight/start_approach

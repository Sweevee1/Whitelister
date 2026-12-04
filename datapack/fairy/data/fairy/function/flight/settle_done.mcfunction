scoreboard players set @s fairy_settle 0
execute if score @s fairy_tmp matches 1 run function fairy:flight/hover with storage fairy:config derived
scoreboard players set @s fairy_tmp 0

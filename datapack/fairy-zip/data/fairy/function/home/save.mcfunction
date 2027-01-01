data remove storage fairy:tmp home
execute store result storage fairy:tmp home.id int 1 run scoreboard players get @s fairy_id
data modify storage fairy:tmp home.x set from entity @s Pos[0]
data modify storage fairy:tmp home.y set from entity @s Pos[1]
data modify storage fairy:tmp home.z set from entity @s Pos[2]
data modify storage fairy:tmp home.dim set from entity @s Dimension
function fairy:home/store with storage fairy:tmp home

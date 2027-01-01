data remove storage fairy:tmp home
execute store result storage fairy:tmp home.id int 1 run scoreboard players get @s fairy_id
function fairy:home/load with storage fairy:tmp home
function fairy:home/go with storage fairy:tmp home

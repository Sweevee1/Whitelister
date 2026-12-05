# Run any power whose /trigger was used.
execute if score @s fairy_heal matches 1.. run function fairy:power/heal/try
execute if score @s fairy_speed matches 1.. run function fairy:power/speed/try
execute if score @s fairy_haste matches 1.. run function fairy:power/haste/try
execute if score @s fairy_nightvision matches 1.. run function fairy:power/nightvision/try
execute if score @s fairy_light matches 1.. run function fairy:power/light/try
execute if score @s fairy_ping matches 1.. run function fairy:power/ping/try
execute if score @s fairy_sparkle matches 1.. run function fairy:power/sparkle/try
# Nobody keeps the "receives this buff" tag between powers.
tag @a[tag=fairy_recv] remove fairy_recv

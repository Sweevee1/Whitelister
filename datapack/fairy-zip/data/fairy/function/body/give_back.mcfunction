execute at @p[tag=!fairy,gamemode=!spectator] run summon minecraft:item ~ ~ ~ {Tags:["fairy_back"],Item:{id:"minecraft:stone",count:1}}
item replace entity @e[type=minecraft:item,tag=fairy_back,limit=1] contents from entity @s weapon.mainhand
tag @e[type=minecraft:item,tag=fairy_back] remove fairy_back
item replace entity @s weapon.mainhand with minecraft:air

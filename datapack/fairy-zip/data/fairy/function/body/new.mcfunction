summon minecraft:allay ~ ~0.1 ~ {Tags:["fairy_body","fairy_cur"],NoAI:1b,Silent:1b,Invulnerable:1b,NoGravity:1b,PersistenceRequired:1b,CustomNameVisible:1b}
scoreboard players operation @e[type=minecraft:allay,tag=fairy_cur] fairy_id = #cur fairy_tmp
team join fairies @e[type=minecraft:allay,tag=fairy_cur]
# The player's plain name.
summon minecraft:item_display ~ ~ ~ {Tags:["fairy_namer"],item:{id:"minecraft:paper",count:1}}
item modify entity @e[type=item_display,tag=fairy_namer,limit=1] contents fairy:owner_name
data modify storage fairy:tmp name.name set from entity @e[type=item_display,tag=fairy_namer,limit=1] item.components."minecraft:custom_name".insertion
kill @e[type=item_display,tag=fairy_namer]
function fairy:body/name with storage fairy:tmp name

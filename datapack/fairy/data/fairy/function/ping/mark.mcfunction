summon minecraft:text_display ~ ~ ~ {Tags:["fairy_ping","fairy_new"],text:{text:"✦",color:"gold",bold:true},billboard:"center",see_through:1b,shadow:1b,background:0,brightness:{sky:15,block:15},transformation:{left_rotation:[0f,0f,0f,1f],right_rotation:[0f,0f,0f,1f],translation:[0f,-0.4f,0f],scale:[3f,3f,3f]}}
scoreboard players operation @e[type=text_display,tag=fairy_new] fairy_timer = #ping_secs fairy_cfg
tag @e[type=text_display,tag=fairy_new] remove fairy_new
particle minecraft:end_rod ~ ~ ~ 0.3 0.3 0.3 0.05 20 force
particle minecraft:wax_off ~ ~ ~ 0.5 0.5 0.5 1 15 force
playsound minecraft:block.note_block.bell player @a ~ ~ ~ 2 1.6
tellraw @a[tag=fairy_target] [{text:"✦ ",color:"gold"},{selector:"@s",color:"gold"},{text:" pinged something!",color:"gold"}]

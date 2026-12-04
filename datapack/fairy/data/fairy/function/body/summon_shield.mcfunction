# An invisible interaction box around the allay. Other players' clicks hit it
# first, so nobody can hand the allay items. It does nothing when clicked.
summon minecraft:interaction ~ ~0.45 ~ {width:0.8f,height:0.9f,response:0b,Tags:["fairy_shield","fairy_new"]}
scoreboard players operation @e[type=interaction,tag=fairy_new] fairy_id = #cur fairy_tmp
tag @e[type=interaction,tag=fairy_new] remove fairy_new

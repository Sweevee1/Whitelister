# Context: as + at the owner. Summons the allay body with the owner's id + name.
summon minecraft:allay ~ ~1.25 ~ {NoAI:1b,Silent:1b,Invulnerable:1b,PersistenceRequired:1b,NoGravity:1b,CanPickUpLoot:0b,CustomNameVisible:1b,DuplicationCooldown:2147483647L,Tags:["fairy_body","fairy_new"]}
scoreboard players operation @e[type=allay,tag=fairy_new] fairy_id = #cur fairy_tmp
team join fairy_bodies @e[type=allay,tag=fairy_new]
# Copy the owner's name: resolve {selector:"@s"} into an item name while
# running as the owner, then move it onto the allay.
item replace entity @e[type=allay,tag=fairy_new,limit=1] weapon.mainhand with minecraft:paper
item modify entity @e[type=allay,tag=fairy_new,limit=1] weapon.mainhand fairy:owner_name
data modify entity @e[type=allay,tag=fairy_new,limit=1] CustomName set from entity @e[type=allay,tag=fairy_new,limit=1] equipment.mainhand.components."minecraft:custom_name"
item replace entity @e[type=allay,tag=fairy_new,limit=1] weapon.mainhand with minecraft:air
data remove entity @e[type=allay,tag=fairy_new,limit=1] CustomName.hover_event
data remove entity @e[type=allay,tag=fairy_new,limit=1] CustomName.insertion
data remove entity @e[type=allay,tag=fairy_new,limit=1] CustomName.click_event
tag @e[type=allay,tag=fairy_new] remove fairy_new

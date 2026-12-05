# Push the flight speed to every online fairy.
execute as @a[tag=fairy] run function fairy:flight/speed with storage fairy:config
tellraw @a[tag=fairy_target] [{text:"✦ Fairy config applied",color:"light_purple"}]

# Re-derive config and push it to every online fairy.
function fairy:config/derive
execute as @a[tag=fairy] run function fairy:player/attributes
tellraw @a[tag=fairy_target] [{text:"✦ Fairy config applied",color:"light_purple"}]

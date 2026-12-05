# Macro: $(score) = cooldown objective, $(name) = power name.
$scoreboard players operation @s fairy_msg = @s $(score)
scoreboard players add @s fairy_msg 19
scoreboard players operation @s fairy_msg /= #20 fairy_cfg
$title @s actionbar [{text:"✦ $(name) recharging: ",color:"gray"},{score:{name:"@s",objective:"fairy_msg"},color:"white"},{text:"s",color:"gray"}]

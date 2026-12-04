# The streamer was buffed by a fairy very recently (shared cooldown).
scoreboard players operation @s fairy_msg = #gcd fairy_timer
scoreboard players add @s fairy_msg 19
scoreboard players operation @s fairy_msg /= #20 fairy_cfg
title @s actionbar [{text:"✦ The streamer's magic is recharging: ",color:"gray"},{score:{name:"@s",objective:"fairy_msg"},color:"white"},{text:"s",color:"gray"}]

# The chosen player got a buff from some fairy very recently (their own receive
# cooldown, #gcd seconds).
scoreboard players operation @s fairy_msg = @a[tag=fairy_recv,limit=1] fairy_recv_cd
scoreboard players add @s fairy_msg 19
scoreboard players operation @s fairy_msg /= #20 fairy_cfg
title @s actionbar [{text:"✦ Player can't receive anymore magic (",color:"gray"},{score:{name:"@s",objective:"fairy_msg"},color:"white"},{text:"s)",color:"gray"}]

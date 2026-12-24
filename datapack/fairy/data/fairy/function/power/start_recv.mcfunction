# The receiving player can't get another buff from any fairy for #gcd seconds.
scoreboard players operation @a[tag=fairy_recv] fairy_recv_cd = #gcd fairy_cfg
scoreboard players operation @a[tag=fairy_recv] fairy_recv_cd *= #20 fairy_cfg

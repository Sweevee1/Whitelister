# As + at the fairy: tag the player who gets a buff (heal, speed, haste, night
# vision) with fairy_recv: the closest player within 16 blocks who isn't a
# fairy or a spectator. Fails if there is nobody. Change the range here.
tag @a[tag=fairy_recv] remove fairy_recv
tag @p[tag=!fairy,gamemode=!spectator,distance=..16] add fairy_recv
execute if entity @a[tag=fairy_recv,limit=1] run return 1
return fail

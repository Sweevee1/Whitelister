# Damps leftover vertical speed after letting go of SPACE/SHIFT.
# vy (1e-4 blocks/tick) is measured from the position change; gravity is set
# to gain * vy, so it pushes against the motion and fades to zero.
execute store result score @s fairy_y run data get entity @s Pos[1] 10000
scoreboard players operation #vy fairy_tmp = @s fairy_y
scoreboard players operation #vy fairy_tmp -= @s fairy_py
scoreboard players operation @s fairy_py = @s fairy_y
scoreboard players remove @s fairy_settle 1
# Close enough to still (under 0.003 blocks/tick) or out of time -> plain hover.
execute if score #vy fairy_tmp matches -30..30 run return run function fairy:flight/settle_done
execute if score @s fairy_settle matches ..0 run return run function fairy:flight/settle_done
# gravity (1e-6) = vy(1e-4) * gain(percent); modifier = gravity - 0.08
scoreboard players operation #vy fairy_tmp *= #settle_gain fairy_cfg
scoreboard players remove #vy fairy_tmp 80000
execute store result storage fairy:tmp settle.g double 0.000001 run scoreboard players get #vy fairy_tmp
function fairy:flight/settle_apply with storage fairy:tmp settle
scoreboard players set @s fairy_tmp 1

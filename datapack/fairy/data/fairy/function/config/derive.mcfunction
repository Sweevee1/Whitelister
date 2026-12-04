# Turns the flight config into the numbers the flight code uses.
# Speeds are in 1e-5 blocks/tick, gravities in 1e-5 blocks/tick^2,
# friction factors in 1e-4.

# Target vertical speed: blocks/second * 5000 (= /20 ticks * 1e5). 1..8 b/s.
# (Above 8, reversing direction needs gravity strong enough that vanilla's
# floating kick could fire within ~20 ticks; see flight/change.)
execute store result score #T fairy_cfg run data get storage fairy:config vertical_speed 5000
execute if score #T fairy_cfg matches ..4999 run scoreboard players set #T fairy_cfg 5000
execute if score #T fairy_cfg matches 40001.. run scoreboard players set #T fairy_cfg 40000

# Air drag 0.3..2 -> modifier (air_drag - 1, add_multiplied_base).
execute store result score #v fairy_tmp run data get storage fairy:config air_drag 10000
execute if score #v fairy_tmp matches ..2999 run scoreboard players set #v fairy_tmp 3000
execute if score #v fairy_tmp matches 20001.. run scoreboard players set #v fairy_tmp 20000
scoreboard players operation #drag fairy_cfg = #v fairy_tmp
scoreboard players remove #v fairy_tmp 10000
execute store result storage fairy:config derived.drag double 0.0001 run scoreboard players get #v fairy_tmp

# Vertical air friction per tick: F = 1 - 0.02 * air_drag (vanilla LivingEntity).
scoreboard players set #F fairy_cfg 10000
scoreboard players operation #v fairy_tmp = #drag fairy_cfg
scoreboard players operation #v fairy_tmp /= #50 fairy_cfg
scoreboard players operation #F fairy_cfg -= #v fairy_tmp
# Gravity that holds speed T: v = (v - g) * F  ->  g = T * (F - 1) / F.
scoreboard players operation #hold_up fairy_cfg = #F fairy_cfg
scoreboard players remove #hold_up fairy_cfg 10000
scoreboard players operation #hold_up fairy_cfg *= #T fairy_cfg
scoreboard players operation #hold_up fairy_cfg /= #F fairy_cfg
scoreboard players operation #hold_dn fairy_cfg = #hold_up fairy_cfg
scoreboard players operation #hold_dn fairy_cfg *= #-1 fairy_cfg

# Vanilla kicks a floating player after 80 * 0.08 / gravity ticks. While
# sinking slowly, reset well before half of that (see flight/air).
scoreboard players set #sink_air_max fairy_cfg 320000
scoreboard players operation #sink_air_max fairy_cfg /= #hold_dn fairy_cfg

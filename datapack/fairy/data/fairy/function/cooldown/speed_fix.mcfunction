# The Speed icon is a real Speed effect, which would widen the fairy's view
# (FOV) and speed up walking. While the speed cooldown runs, a matching -1/6
# modifier cancels it exactly (1.2 x 5/6 = 1). Uses the score, not the effect:
# the effect only lands later in the same tick.
execute if score @s fairy_cd_speed matches 1.. run return run attribute @s minecraft:movement_speed modifier add fairy:speed_icon_cancel -0.1666667 add_multiplied_total
attribute @s minecraft:movement_speed modifier remove fairy:speed_icon_cancel

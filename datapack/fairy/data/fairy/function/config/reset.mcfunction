# Forget all runtime config changes and restore the defaults from fairy:load.
data remove storage fairy:config rise_gravity
data remove storage fairy:config sink_gravity
data remove storage fairy:config air_drag
scoreboard players reset #settle_gain fairy_cfg
scoreboard players reset #settle_ticks fairy_cfg
scoreboard players reset #cd_heal fairy_cfg
scoreboard players reset #cd_speed fairy_cfg
scoreboard players reset #cd_haste fairy_cfg
scoreboard players reset #cd_nightvision fairy_cfg
scoreboard players reset #cd_light fairy_cfg
scoreboard players reset #cd_ping fairy_cfg
scoreboard players reset #cd_sparkle fairy_cfg
scoreboard players reset #gcd fairy_cfg
scoreboard players reset #light_secs fairy_cfg
scoreboard players reset #ping_secs fairy_cfg
scoreboard players reset #trail_ticks fairy_cfg
function fairy:load
function fairy:config/apply

# ============================================================================
#  fairy:load  -  runs on world load and on /reload
#  Scoreboards, teams and DEFAULT CONFIG.
#  Config values are only written when missing, so values you change at runtime
#  (with /scoreboard or /data) survive /reload. Run `function fairy:config/reset`
#  to go back to these defaults, and `function fairy:config/apply` after changing
#  any flight value so online fairies pick it up.
# ============================================================================

# --- internal objectives ----------------------------------------------------
scoreboard objectives add fairy_id dummy
scoreboard objectives add fairy_tmp dummy
scoreboard objectives add fairy_cfg dummy
scoreboard objectives add fairy_fly dummy
scoreboard objectives add fairy_v dummy
scoreboard objectives add fairy_g dummy
scoreboard objectives add fairy_boost dummy
scoreboard objectives add fairy_steady dummy
scoreboard objectives add fairy_y4 dummy
scoreboard objectives add fairy_air dummy
scoreboard objectives add fairy_ay dummy
scoreboard objectives add fairy_timer dummy
scoreboard objectives add fairy_msg dummy
scoreboard objectives add fairy_deaths deathCount
scoreboard objectives add fairy_left minecraft.custom:minecraft.leave_game

# --- per-fairy cooldowns (ticks) ----------------------------------------------
scoreboard objectives add fairy_cd_heal dummy
scoreboard objectives add fairy_cd_speed dummy
scoreboard objectives add fairy_cd_haste dummy
scoreboard objectives add fairy_cd_nightvision dummy
scoreboard objectives add fairy_cd_light dummy
scoreboard objectives add fairy_cd_ping dummy
scoreboard objectives add fairy_cd_sparkle dummy

# --- power triggers (/trigger <name>) -----------------------------------------
scoreboard objectives add fairy_heal trigger
scoreboard objectives add fairy_speed trigger
scoreboard objectives add fairy_haste trigger
scoreboard objectives add fairy_nightvision trigger
scoreboard objectives add fairy_light trigger
scoreboard objectives add fairy_ping trigger
scoreboard objectives add fairy_sparkle trigger

# --- teams --------------------------------------------------------------------
# Fairy players: hidden name tags (the allay body shows the name), no pushing,
# and fairies don't see each other as see-through ghosts.
team add fairies
team modify fairies nametagVisibility never
team modify fairies collisionRule never
team modify fairies seeFriendlyInvisibles false
team modify fairies deathMessageVisibility always
# Allay bodies: name visible (pink with a sparkle), never pushed.
team add fairy_bodies
team modify fairy_bodies color light_purple
team modify fairy_bodies prefix "✦ "
team modify fairy_bodies collisionRule never
team modify fairy_bodies nametagVisibility always

# --- constants ------------------------------------------------------------------
scoreboard players set #20 fairy_cfg 20
scoreboard players set #-1 fairy_cfg -1
scoreboard players set #5 fairy_cfg 5
scoreboard players set #4 fairy_cfg 4
scoreboard players set #50 fairy_cfg 50
scoreboard players set #10000 fairy_cfg 10000

# ============================================================================
#  CONFIG  (edit here, or change live and run fairy:config/apply)
# ============================================================================
# Flight (storage fairy:config). Feels like creative flight at walking speed:
# pressing or releasing SPACE/SHIFT reaches the new vertical speed in 3 ticks.
#   vertical_speed  blocks/second up (SPACE) and down (SHIFT). 1 to 10.
#                   4.0 is about walking speed (walking is 4.3).
#   air_drag        1.0 = vanilla air drag, 0.5 to 2. Horizontal flying speed is
#                   about 4.0 b/s (5.3 sprinting) at 1.0, which matches walking.
#                   Lower = faster but more coasting.
# (Older versions of this pack used these; remove them.)
data remove storage fairy:config rise_gravity
data remove storage fairy:config sink_gravity
data remove storage fairy:config derived
execute unless data storage fairy:config vertical_speed run data modify storage fairy:config vertical_speed set value 4.0d
execute unless data storage fairy:config air_drag run data modify storage fairy:config air_drag set value 1.0d

# Power cooldowns per fairy, in SECONDS.
execute unless score #cd_heal fairy_cfg = #cd_heal fairy_cfg run scoreboard players set #cd_heal fairy_cfg 60
execute unless score #cd_speed fairy_cfg = #cd_speed fairy_cfg run scoreboard players set #cd_speed fairy_cfg 60
execute unless score #cd_haste fairy_cfg = #cd_haste fairy_cfg run scoreboard players set #cd_haste fairy_cfg 60
execute unless score #cd_nightvision fairy_cfg = #cd_nightvision fairy_cfg run scoreboard players set #cd_nightvision fairy_cfg 60
execute unless score #cd_light fairy_cfg = #cd_light fairy_cfg run scoreboard players set #cd_light fairy_cfg 20
execute unless score #cd_ping fairy_cfg = #cd_ping fairy_cfg run scoreboard players set #cd_ping fairy_cfg 5
execute unless score #cd_sparkle fairy_cfg = #cd_sparkle fairy_cfg run scoreboard players set #cd_sparkle fairy_cfg 5

# GLOBAL cooldown (seconds) on effects given to the streamer (heal, speed,
# haste, night vision), shared by all fairies so they can't stack-spam.
execute unless score #gcd fairy_cfg = #gcd fairy_cfg run scoreboard players set #gcd fairy_cfg 15

# Durations in SECONDS.
execute unless score #light_secs fairy_cfg = #light_secs fairy_cfg run scoreboard players set #light_secs fairy_cfg 30
execute unless score #ping_secs fairy_cfg = #ping_secs fairy_cfg run scoreboard players set #ping_secs fairy_cfg 5

# Ambient sparkle trail interval in ticks (0 = off).
execute unless score #trail_ticks fairy_cfg = #trail_ticks fairy_cfg run scoreboard players set #trail_ticks fairy_cfg 10

# Derive the attribute-modifier values from the config above.
function fairy:config/derive

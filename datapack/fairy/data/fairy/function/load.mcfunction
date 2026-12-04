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
scoreboard objectives add fairy_settle dummy
scoreboard objectives add fairy_y dummy
scoreboard objectives add fairy_py dummy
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

# ============================================================================
#  CONFIG  (edit here, or change live and run fairy:config/apply)
# ============================================================================
# Flight (storage fairy:config). Gravity is blocks/tick^2; vanilla is 0.08.
# Vertical top speed is about  |gravity| * 20 * (1 - 0.02*air_drag) / (0.02*air_drag)
# blocks/second: with air_drag 0.85 that is |gravity| * 1156 (0.0035 -> ~4 b/s).
#   rise_gravity  negative = float up while holding SPACE
#   sink_gravity  positive = drift down while holding SHIFT
#   IMPORTANT: |gravity| must be at least 0.0031. Vanilla zeroes any velocity
#   below 0.003 blocks/tick every tick, so weaker gravity can't start you moving
#   from a standstill. fairy:config/derive enforces this minimum.
#   air_drag      1.0 = vanilla air drag. Lower = faster horizontal flying but more
#                 coasting (0.85 is about 4.8 b/s, 6.3 b/s sprinting; 1.0 is 4 / 5.3).
execute unless data storage fairy:config rise_gravity run data modify storage fairy:config rise_gravity set value -0.0035d
execute unless data storage fairy:config sink_gravity run data modify storage fairy:config sink_gravity set value 0.0035d
execute unless data storage fairy:config air_drag run data modify storage fairy:config air_drag set value 0.85d

# Hover settling: when you let go of SPACE/SHIFT, gravity briefly pushes against
# your leftover vertical speed so you stop quickly instead of drifting.
#   #settle_gain   strength in percent (20 is stable; higher can wobble)
#   #settle_ticks  maximum ticks to spend settling
execute unless score #settle_gain fairy_cfg = #settle_gain fairy_cfg run scoreboard players set #settle_gain fairy_cfg 20
execute unless score #settle_ticks fairy_cfg = #settle_ticks fairy_cfg run scoreboard players set #settle_ticks fairy_cfg 30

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

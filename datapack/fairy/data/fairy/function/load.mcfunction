# ============================================================================
#  fairy:load  -  runs on world load and on /reload
#  Scoreboards, teams and DEFAULT CONFIG.
#  Config values are only written when missing, so values you change at runtime
#  (with /scoreboard or /data) survive /reload. Run `function fairy:config/reset`
#  to go back to these defaults, and `function fairy:config/apply` after changing
#  flight_speed so online fairies pick it up.
# ============================================================================

# --- internal objectives ----------------------------------------------------
scoreboard objectives add fairy_id dummy
scoreboard objectives add fairy_tmp dummy
scoreboard objectives add fairy_cfg dummy
scoreboard objectives add fairy_timer dummy
scoreboard objectives add fairy_msg dummy
scoreboard objectives add fairy_deaths deathCount
scoreboard objectives add fairy_left minecraft.custom:minecraft.leave_game
scoreboard objectives add fairy_rest minecraft.custom:minecraft.time_since_rest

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
# Fairy players (and hostile mobs calmed near them, see fairy:mob/calm);
# fairies don't see each other as see-through ghosts.
team add fairies
# Calmed hostile mobs (fairy:mob/calm) join this team too, so: name tags stay
# visible (invisible fairies' own tags are hidden by invisibility anyway), and
# members only push each other (fairies never push the streamer).
team modify fairies nametagVisibility always
team modify fairies collisionRule pushOwnTeam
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
# Flight comes from the Survival Fly server mod (double-tap SPACE, like creative).
#   flight_speed  percentage, 1 to 100. 25 = creative flying speed (10.9 b/s);
#                 10 is about walking speed. Apply with fairy:config/apply.
execute unless data storage fairy:config flight_speed run data modify storage fairy:config flight_speed set value 25
# (Older versions of this pack simulated flight; remove their settings.)
data remove storage fairy:config rise_gravity
data remove storage fairy:config sink_gravity
data remove storage fairy:config vertical_speed
data remove storage fairy:config air_drag
data remove storage fairy:config derived
scoreboard objectives remove fairy_fly
scoreboard objectives remove fairy_settle
scoreboard objectives remove fairy_y
scoreboard objectives remove fairy_py
scoreboard objectives remove fairy_v
scoreboard objectives remove fairy_g
scoreboard objectives remove fairy_boost
scoreboard objectives remove fairy_steady
scoreboard objectives remove fairy_y4
scoreboard objectives remove fairy_air
scoreboard objectives remove fairy_ay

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


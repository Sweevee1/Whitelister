# ============================================================================
#  fairy:load  -  runs on world load and on /reload
#  Scoreboards, teams and DEFAULT CONFIG.
#  Config values are only written when missing, so values you change at runtime
#  (with /scoreboard or /data) survive /reload. Run `function fairy:config/reset`
#  to go back to these defaults.
# ============================================================================

# --- internal objectives ----------------------------------------------------
scoreboard objectives add fairy_id dummy
scoreboard objectives add fairy_tmp dummy
scoreboard objectives add fairy_cfg dummy
scoreboard objectives add fairy_timer dummy
scoreboard objectives add fairy_msg dummy
# Buff receive cooldown per player (ticks), see power/start_recv.
scoreboard objectives add fairy_recv_cd dummy
# (Older versions had one global cooldown timer.)
scoreboard players reset #gcd fairy_timer
scoreboard objectives add fairy_deaths deathCount
scoreboard objectives add fairy_left minecraft.custom:minecraft.leave_game
# (Older versions tried to stop phantoms with a score; the Fairy World mod does it.)
scoreboard objectives remove fairy_rest
# Right-clicks with a carrot on a stick (every ability item is one).
scoreboard objectives add fairy_use minecraft.used:minecraft.carrot_on_a_stick
# (Older versions moved a real allay body; the Disguises mod replaced it.)
scoreboard objectives remove fairy_hide

# --- per-fairy cooldowns (ticks) ----------------------------------------------
scoreboard objectives add fairy_cd_heal dummy
scoreboard objectives add fairy_cd_speed dummy
scoreboard objectives add fairy_cd_haste dummy
scoreboard objectives add fairy_cd_nightvision dummy
scoreboard objectives add fairy_cd_light dummy
scoreboard objectives add fairy_cd_ping dummy
scoreboard objectives add fairy_cd_sparkle dummy
# Pings used and not back yet (see power/ping/try).
scoreboard objectives add fairy_ping_used dummy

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
# members only push each other, never the streamer. In the game's code that is
# `pushOtherTeams`; `pushOwnTeam` does the opposite of its name.
team modify fairies nametagVisibility always
team modify fairies collisionRule pushOtherTeams
team modify fairies seeFriendlyInvisibles false
team modify fairies deathMessageVisibility always
# (Older versions had a team for the allay bodies.)
team remove fairy_bodies

# --- constants ------------------------------------------------------------------
scoreboard players set #20 fairy_cfg 20
scoreboard players set #-1 fairy_cfg -1
scoreboard players set #5 fairy_cfg 5
scoreboard players set #2 fairy_cfg 2
scoreboard players set #4 fairy_cfg 4
scoreboard players set #8 fairy_cfg 8
scoreboard players set #16 fairy_cfg 16
scoreboard players set #1000 fairy_cfg 1000

# Ability items: hotbar slot and cooldown icon (effect) of each power. Used by
# the item/ and cooldown/ macros. Not a setting.
data merge storage fairy:powers {heal:{power:"heal",slot:1,effect:"regeneration"},speed:{power:"speed",slot:2,effect:"speed"},haste:{power:"haste",slot:3,effect:"haste"},nightvision:{power:"nightvision",slot:4,effect:"night_vision"},light:{power:"light",slot:5,effect:"fire_resistance"},ping:{power:"ping",slot:6,effect:"conduit_power"},sparkle:{power:"sparkle",slot:7,effect:"luck"}}

# ============================================================================
#  CONFIG  (edit here, or change live)
# ============================================================================
# Flight comes from our mod (double-tap SPACE, like creative): players tagged "fairy" can fly.
#   flight_speed  percentage, 1 to 100. 25 = creative flying speed (10.9 b/s);
#                 10 is about walking speed. Works at once.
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

# Pings a fairy can hold. Each used one comes back after #cd_ping seconds, one at a time.
execute unless score #ping_charges fairy_cfg = #ping_charges fairy_cfg run scoreboard players set #ping_charges fairy_cfg 3

# RECEIVE cooldown (seconds): after a player gets a buff (heal, speed, haste,
# night vision) from any fairy, they can't get another one for this long, so
# fairies can't stack-spam one player.
execute unless score #gcd fairy_cfg = #gcd fairy_cfg run scoreboard players set #gcd fairy_cfg 15

# Durations in SECONDS.
execute unless score #light_secs fairy_cfg = #light_secs fairy_cfg run scoreboard players set #light_secs fairy_cfg 30
execute unless score #ping_secs fairy_cfg = #ping_secs fairy_cfg run scoreboard players set #ping_secs fairy_cfg 5

# (Settings from the old allay body, no longer used.)
scoreboard players reset #body_lead fairy_cfg
scoreboard players reset #hide_ticks fairy_cfg

# Ambient sparkle trail interval in ticks (0 = off).
execute unless score #trail_ticks fairy_cfg = #trail_ticks fairy_cfg run scoreboard players set #trail_ticks fairy_cfg 10


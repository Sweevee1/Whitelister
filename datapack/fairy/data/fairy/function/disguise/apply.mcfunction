# Macro: $(name). Disguises mod command, kept on its own so that without the mod
# only this function fails to load. Self-view off: only OTHER players see the
# allay. Its height comes from disguiseYOffsets in config/disguises.json.
$disguise allay setCustomName "§d✦ $(name)" noSelfView

# Macro: $(effect), $(ticks). Give the fairy an effect whose ICON shows (top
# right, with a timer in the inventory) but with NO particles. /effect can't do
# that (icon and particles are one switch), so a tiny one-shot area effect cloud
# applies it: Age 4 makes it apply on this very tick (functions run before
# entities tick), Radius 0.05 means only the entity standing exactly here, and
# RadiusOnUse -1 removes it after its first target. Clients never see it.
$summon minecraft:area_effect_cloud ~ ~ ~ {Age:4,WaitTime:0,Duration:6,Radius:0.05f,RadiusOnUse:-1f,potion_duration_scale:1f,potion_contents:{custom_effects:[{id:"minecraft:$(effect)",duration:$(ticks),amplifier:0b,show_particles:0b,show_icon:1b}]}}

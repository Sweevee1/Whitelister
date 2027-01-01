# Disguises 1.2.0 with the fairy patch

The fairy data pack makes other players see each fairy as an allay with the
[Disguises](https://github.com/Trexler180/mc-disguises) server mod (Fabric,
CC0 licence). `fairy-yoffset.patch` adds two things to it:

- `disguiseYOffsets` in `config/disguises.json`: per disguise type, how many blocks
  above the real entity other players see it (`{"minecraft:allay": 1.0}` puts the
  allay at a fairy's chest instead of their feet). The spawn, position-sync and
  teleport packets carry the offset; relative moves need nothing.
- A disguise's own invisibility decides whether others see it, not the real
  entity's. Without this an invisible fairy's allay would be invisible too.

## Build

Needs JDK 25 and Gradle 9.4.1.

```
git clone https://github.com/Trexler180/mc-disguises.git
cd mc-disguises
git checkout 318d130
git apply path/to/fairy-yoffset.patch
gradle build -x test
```

The jar is `build/libs/disguises-1.2.0.jar` (for Minecraft 26.3).

Don't install it by itself: `tools/build_fairyworld.py` packs it into `fairies.jar`.

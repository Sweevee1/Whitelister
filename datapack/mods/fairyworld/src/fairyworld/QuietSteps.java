package fairyworld;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import net.minecraft.core.BlockPos;
import net.minecraft.network.protocol.game.ClientboundStopSoundPacket;
import net.minecraft.resources.Identifier;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.sounds.SoundEvents;
import net.minecraft.sounds.SoundSource;
import net.minecraft.tags.BlockTags;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.level.chunk.LevelChunk;

/**
 * Fairies don't hear their own footsteps. A vanilla client plays those by itself and nothing
 * makes it skip them, but the server can stop a sound. Answering each step would leave one
 * ping's worth of it, so while a fairy moves on or just above the ground their client gets a
 * steady stream of "stop" for the step sounds of the blocks around their feet. Whatever the
 * ping, a step is cut off a moment after it starts. How they move is not touched.
 */
final class QuietSteps {
    private static final int PERIOD_MS = 10;
    /** Keep going this long after they last moved. */
    private static final int LINGER_TICKS = 10;
    /** Blocks around and below the feet: their client is ahead of what the server knows. */
    private static final int AROUND = 2, BELOW = 3;

    private record Target(ServerPlayer player, List<ClientboundStopSoundPacket> stops, long until) {}

    private static final Map<UUID, Target> TARGETS = new ConcurrentHashMap<>();

    private double x, y, z;
    private int movedAt = Integer.MIN_VALUE / 2;

    static void start() {
        Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t = new Thread(r, "fairyworld-quiet-steps");
            t.setDaemon(true);
            return t;
        }).scheduleAtFixedRate(QuietSteps::pulse, PERIOD_MS, PERIOD_MS, TimeUnit.MILLISECONDS);
    }

    private static void pulse() {
        long now = System.nanoTime();
        for (Target t : TARGETS.values()) {
            // Also ends by itself if the player left or the server hangs.
            if (now - t.until > 0) TARGETS.remove(t.player.getUUID(), t);
            else t.stops.forEach(t.player.connection::send);
        }
    }

    void tick(ServerPlayer player, int now) {
        if (player.getX() != x || player.getY() != y || player.getZ() != z) {
            x = player.getX();
            y = player.getY();
            z = player.getZ();
            movedAt = now;
        }
        List<ClientboundStopSoundPacket> stops = now - movedAt > LINGER_TICKS ? List.of() : stops(player);
        if (stops.isEmpty()) stop(player);
        else TARGETS.put(player.getUUID(), new Target(player, stops, System.nanoTime() + 250_000_000L));
    }

    static void stop(ServerPlayer player) {
        TARGETS.remove(player.getUUID());
    }

    private static List<ClientboundStopSoundPacket> stops(ServerPlayer player) {
        ServerLevel level = player.level();
        BlockPos feet = player.blockPosition();
        Set<Identifier> sounds = new HashSet<>();
        for (int bx = feet.getX() - AROUND; bx <= feet.getX() + AROUND; bx++) {
            for (int bz = feet.getZ() - AROUND; bz <= feet.getZ() + AROUND; bz++) {
                LevelChunk chunk = level.getChunkSource().getChunkNow(bx >> 4, bz >> 4);  // never loads
                if (chunk == null) continue;
                for (int by = feet.getY() - BELOW; by <= feet.getY(); by++) {
                    BlockState state = chunk.getBlockState(new BlockPos(bx, by, bz));
                    if (state.isAir()) continue;
                    sounds.add(state.getSoundType().getStepSound().location());
                    if (state.is(BlockTags.CRYSTAL_SOUND_BLOCKS)) sounds.add(SoundEvents.AMETHYST_BLOCK_CHIME.location());
                }
            }
        }
        List<ClientboundStopSoundPacket> stops = new ArrayList<>();
        for (Identifier sound : sounds) stops.add(new ClientboundStopSoundPacket(sound, SoundSource.PLAYERS));
        return stops;
    }
}

package fairyworld;

import it.unimi.dsi.fastutil.longs.Long2IntOpenHashMap;
import it.unimi.dsi.fastutil.longs.Long2LongOpenHashMap;
import it.unimi.dsi.fastutil.longs.LongOpenHashSet;
import java.util.concurrent.ConcurrentLinkedQueue;
import net.minecraft.server.level.ChunkMap;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.world.level.ChunkPos;
import net.minecraft.world.level.chunk.status.ChunkStatus;
import net.minecraft.world.level.chunk.storage.SerializableChunkData;

/** What we know about which chunks of one dimension are fully generated.
 *  Looks in memory and in the saved world, off the server thread; never generates. */
final class GeneratedChunks {
    enum Answer { YES, NO, UNKNOWN }

    private static final int RETRY_TICKS = 100;
    private static final int PENDING = Integer.MAX_VALUE;

    private final ChunkMap chunkMap;
    private final int margin;
    private final LongOpenHashSet full = new LongOpenHashSet();
    /** Not generated when last looked: tick at which to read the file again, or PENDING. */
    private final Long2IntOpenHashMap missing = new Long2IntOpenHashMap();
    private final LongOpenHashSet neverRead = new LongOpenHashSet();
    /** Centre chunks whose whole surroundings are generated (never becomes false). */
    private final LongOpenHashSet open = new LongOpenHashSet();
    /** Centre chunk -> the missing chunk that closed it, to answer quickly next time. */
    private final Long2LongOpenHashMap blocker = new Long2LongOpenHashMap();
    private final ConcurrentLinkedQueue<long[]> results = new ConcurrentLinkedQueue<>();
    private int now;

    GeneratedChunks(ServerLevel level, int margin) {
        this.chunkMap = level.getChunkSource().chunkMap;
        this.margin = margin;
    }

    void tick(int now) {
        this.now = now;
        for (long[] r; (r = results.poll()) != null; ) store(r[0], r[1] == 1);
    }

    private void store(long pos, boolean isFull) {
        neverRead.remove(pos);
        if (isFull) {
            full.add(pos);
            missing.remove(pos);
        } else {
            missing.put(pos, now + RETRY_TICKS);
        }
    }

    private static boolean isFullTag(java.util.Optional<net.minecraft.nbt.CompoundTag> tag) {
        return tag.isPresent()
                && SerializableChunkData.getChunkStatusFromTag(tag.get()) == ChunkStatus.FULL;
    }

    private Answer isGenerated(long pos, boolean wait) {
        if (full.contains(pos)) return Answer.YES;
        if (chunkMap.getLatestStatus(pos) == ChunkStatus.FULL) {
            store(pos, true);
            return Answer.YES;
        }
        int retryAt = missing.getOrDefault(pos, 0);
        if (wait && (retryAt == 0 || neverRead.contains(pos))) {
            boolean f;
            try {
                f = isFullTag(((ChunkReader) chunkMap).fairyworld$read(ChunkPos.unpack(pos)).join());
            } catch (RuntimeException e) {
                f = false;
            }
            store(pos, f);
            return f ? Answer.YES : Answer.NO;
        }
        if (retryAt == 0 || retryAt <= now) {
            if (retryAt == 0) neverRead.add(pos);
            missing.put(pos, PENDING);
            ((ChunkReader) chunkMap).fairyworld$read(ChunkPos.unpack(pos))
                    .thenApply(GeneratedChunks::isFullTag).exceptionally(e -> false)
                    .thenAccept(f -> results.add(new long[] {pos, f ? 1 : 0}));
        }
        return neverRead.contains(pos) ? Answer.UNKNOWN : Answer.NO;
    }

    /** Is everything a fairy in this chunk would load or see already generated? */
    Answer isOpen(int cx, int cz, boolean wait) {
        long centre = ChunkPos.pack(cx, cz);
        if (open.contains(centre)) return Answer.YES;
        if (blocker.containsKey(centre) && isGenerated(blocker.get(centre), false) == Answer.NO) {
            return Answer.NO;
        }
        Answer answer = Answer.YES;
        for (int x = cx - margin; x <= cx + margin; x++) {
            for (int z = cz - margin; z <= cz + margin; z++) {
                long pos = ChunkPos.pack(x, z);
                Answer a = isGenerated(pos, wait);  // no early exit: starts all the reads
                if (a == Answer.NO) {
                    blocker.put(centre, pos);
                    answer = Answer.NO;
                } else if (a == Answer.UNKNOWN && answer == Answer.YES) {
                    answer = Answer.UNKNOWN;
                }
            }
        }
        if (answer == Answer.YES) {
            open.add(centre);
            blocker.remove(centre);
        }
        return answer;
    }
}

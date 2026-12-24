package fairyworld;

import java.util.Optional;
import java.util.concurrent.CompletableFuture;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.world.level.ChunkPos;

/** ChunkMap's saved-chunk reader (see ChunkMapMixin). Reading never generates anything. */
public interface ChunkReader {
    CompletableFuture<Optional<CompoundTag>> fairyworld$read(ChunkPos pos);
}

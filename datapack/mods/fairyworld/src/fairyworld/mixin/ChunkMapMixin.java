package fairyworld.mixin;

import fairyworld.ChunkReader;
import fairyworld.FairyWorld;
import java.util.Optional;
import java.util.concurrent.CompletableFuture;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.server.level.ChunkMap;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.level.ChunkPos;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(ChunkMap.class)
abstract class ChunkMapMixin implements ChunkReader {
    @Shadow
    private CompletableFuture<Optional<CompoundTag>> readChunk(ChunkPos pos) {
        throw new AssertionError();
    }

    /** Vanilla's switch for spectators with spectators_generate_chunks off: this player
     *  loads nothing by themselves. FairyWorld adds a ticket for generated areas only. */
    @Inject(method = "skipPlayer", at = @At("HEAD"), cancellable = true)
    private void fairyworld$fairiesLoadNothing(ServerPlayer player, CallbackInfoReturnable<Boolean> ci) {
        if (FairyWorld.isFairy(player)) ci.setReturnValue(true);
    }

    @Inject(method = "getPlayerViewDistance", at = @At("RETURN"), cancellable = true)
    private void fairyworld$viewDistance(ServerPlayer player, CallbackInfoReturnable<Integer> ci) {
        if (FairyWorld.isFairy(player)) {
            ci.setReturnValue(Math.min(ci.getReturnValue(), FairyWorld.viewDistance(player.level())));
        }
    }

    @Override
    public CompletableFuture<Optional<CompoundTag>> fairyworld$read(ChunkPos pos) {
        return readChunk(pos);
    }
}

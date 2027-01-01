package fairyworld.mixin;

import fairyworld.FairyWorld;
import java.util.List;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.server.players.SleepStatus;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.ModifyVariable;

@Mixin(SleepStatus.class)
abstract class SleepStatusMixin {
    /** Fairies can't sleep, so they must not keep the others from skipping the night. */
    @ModifyVariable(method = "update", at = @At("HEAD"), argsOnly = true)
    private List<ServerPlayer> fairyworld$withoutFairies(List<ServerPlayer> players) {
        return players.stream().filter(p -> !FairyWorld.isTagged(p)).toList();
    }
}

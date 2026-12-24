package fairyworld.mixin;

import fairyworld.FairyWorld;
import net.minecraft.core.BlockPos;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.PortalProcessor;
import net.minecraft.world.level.block.Portal;
import net.minecraft.world.level.portal.TeleportTransition;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

/** A fairy may use a portal only if the other side exists already. */
@Mixin(PortalProcessor.class)
abstract class PortalProcessorMixin {
    @Shadow private Portal portal;
    @Shadow private BlockPos entryPosition;

    @Inject(method = "getPortalDestination", at = @At("HEAD"), cancellable = true)
    private void fairyworld$checkOtherSide(ServerLevel level, Entity entity,
                                           CallbackInfoReturnable<TeleportTransition> ci) {
        if (entity instanceof ServerPlayer player && FairyWorld.isFairy(player)
                && !FairyWorld.mayUsePortal(level, player, portal, entryPosition)) {
            ci.setReturnValue(null);
        }
    }
}

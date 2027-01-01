package fairyworld.mixin;

import fairyworld.FairyWorld;
import java.util.Set;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.server.level.ServerPlayer;
import net.minecraft.world.entity.Relative;
import net.minecraft.world.entity.projectile.throwableitemprojectile.ThrownEnderpearl;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(ServerPlayer.class)
abstract class ServerPlayerMixin {
    /** /tp loads its destination, which would generate it. */
    @Inject(method = "teleportTo(Lnet/minecraft/server/level/ServerLevel;DDDLjava/util/Set;FFZ)Z",
            at = @At("HEAD"), cancellable = true)
    private void fairyworld$generatedPlacesOnly(ServerLevel level, double x, double y, double z,
            Set<Relative> relative, float yaw, float pitch, boolean resetCamera,
            CallbackInfoReturnable<Boolean> ci) {
        ServerPlayer player = (ServerPlayer) (Object) this;
        if (!FairyWorld.isFairy(player)) return;
        double toX = relative.contains(Relative.X) ? player.getX() + x : x;
        double toZ = relative.contains(Relative.Z) ? player.getZ() + z : z;
        if (!FairyWorld.mayTeleport(level, player, toX, toZ)) ci.setReturnValue(false);
    }

    /** A flying ender pearl loads the chunks around it, so it could generate them too. */
    @Inject(method = "registerAndUpdateEnderPearlTicket", at = @At("HEAD"), cancellable = true)
    private void fairyworld$pearlsLoadNothing(ThrownEnderpearl pearl, CallbackInfoReturnable<Long> ci) {
        if (FairyWorld.isFairy((ServerPlayer) (Object) this)) ci.setReturnValue(0L);
    }
}

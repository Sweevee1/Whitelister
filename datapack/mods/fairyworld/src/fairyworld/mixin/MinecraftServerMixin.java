package fairyworld.mixin;

import fairyworld.FairyWorld;
import java.util.function.BooleanSupplier;
import net.minecraft.server.MinecraftServer;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(MinecraftServer.class)
abstract class MinecraftServerMixin {
    @Inject(method = "tickChildren", at = @At("HEAD"))
    private void fairyworld$tick(BooleanSupplier haveTime, CallbackInfo ci) {
        FairyWorld.tick((MinecraftServer) (Object) this);
    }
}

package fairyworld;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.google.gson.JsonObject;
import com.google.gson.JsonParseException;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import net.fabricmc.loader.api.FabricLoader;
import net.fabricmc.loader.api.entrypoint.PreLaunchEntrypoint;

/** Writes the Disguises settings that fairies need, before that mod reads them. Everything
 *  else in the file stays as it is. */
public final class Setup implements PreLaunchEntrypoint {
    private static final Gson GSON = new GsonBuilder().setPrettyPrinting().disableHtmlEscaping().create();

    @Override
    public void onPreLaunch() {
        Path file = FabricLoader.getInstance().getConfigDir().resolve("disguises.json");
        try {
            JsonObject config = Files.exists(file)
                    ? GSON.fromJson(Files.readString(file), JsonObject.class) : null;
            if (config == null) config = new JsonObject();
            JsonObject before = config.deepCopy();
            config.addProperty("showDisguiseActionBar", false);
            config.addProperty("persistDisguises", false);
            if (!config.has("disguiseYOffsets") || !config.get("disguiseYOffsets").isJsonObject()) {
                config.add("disguiseYOffsets", new JsonObject());
            }
            // Puts the allay at a fairy's chest instead of their feet.
            config.getAsJsonObject("disguiseYOffsets").addProperty("minecraft:allay", 1.0);
            if (config.equals(before)) return;
            Files.createDirectories(file.getParent());
            Files.writeString(file, GSON.toJson(config));
        } catch (IOException | JsonParseException e) {
            FairyWorld.LOGGER.error("Could not set up {}: the allay may be at the wrong height", file, e);
        }
    }
}

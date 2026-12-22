# Whitelister

A self-hosted service that whitelists Twitch viewers on your AMP Minecraft server. A viewer redeems a channel points reward and enters their Minecraft username. Whitelister adds them through AMP for a set time (default 2 hours), then removes them.

It's a great tool to reward dedicated channel viewers, with the ability to walk around your Minecraft world for a limited time (giving them whatever role you choose).

## Getting started

You need three things before installing:

| Where                                                            | What                                                                                                                                                                                                               |
| ---------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Minecraft Server `server.properties`                             | `white-list=true`                                                                                                                                                                                                  |
| AMP (CubeCoders)                                                 | A running Minecraft instance, the URL of your AMP **ADS panel** (for example `http://192.168.1.50:8080`)                                                                                                           |
| [dev.twitch.tv/console/apps](https://dev.twitch.tv/console/apps) | Register an application with the OAuth Redirect URL `https://YOUR-SERVER-IP:8765/twitch/callback` and Category **Other**. Click **Manage**, then **New Secret**, and copy the **Client ID** and **Client Secret**. |

Channel points rewards need a Twitch Affiliate or Partner channel.

## Install on Unraid/Docker

In the Unraid **Docker** tab, click **Add Container**.

| Field | Value |
| --- | --- |
| Name | `Whitelister` |
| Repository | `ghcr.io/sweevee1/whitelister:latest` |
| Network Type | `Bridge` |
| Port | Container `8765` → Host `8765` |
| Port | Container `8764` → Host `8764` (optional, redirects to `8765`) |
| Path | Container `/config` → Host `/mnt/user/appdata/whitelister` |

Open the dashboard at: `https://YOUR-SERVER-IP:8765`

The container generates a self-signed certificate on first boot, so your browser will show a warning. Click through to accept it.

The dashboard has no login. Keep it on your home network or behind a reverse proxy with authentication. Do not expose these ports directly to the internet.

### Docker Compose

```bash
git clone https://github.com/Sweevee1/Whitelister.git
cd Whitelister
docker compose up -d --build
```

Data is stored in `/mnt/user/appdata/whitelister`. Edit the volume in `docker-compose.yml` if your path differs.

## Connect AMP and Twitch

1. Open **Settings → AMP Connection** and enter your **Panel URL**, username and password.
2. Click **Load**, then click **Use** next to your Minecraft instance.
3. Open **Settings → Twitch Integration** and enter your Client ID, Client Secret and channel name. Leave **OAuth Redirect URL** as pre-filled. It must match the URL you registered with Twitch, so open the dashboard using that same address.
4. Click **Authorize with Twitch**, log in and approve.
5. Click **Save Settings**.

The header shows a status icon for each connection. Twitch tokens are saved automatically, so you do not need to reconnect after a restart.

## Add a Reward

1. Create a channel points reward on Twitch that asks the viewer for text, for example "Enter your Minecraft username".
2. Open **Settings → Channel Point Rewards** and click **Load Rewards**.
3. Pick your reward and click **Add**. The new row defaults to `survival`. You can change it to `creative`, `adventure` or `spectator`, or to `✦ Fairy` if the [fairy role](#fairy-role) is enabled.
4. Click **Save Settings**.

Each reward can grant a different gamemode. The gamemode applies when the player joins the server.

Use the **Players** tab to add or remove people by hand, optionally with a role. Each guest shows their role. **Permanently Whitelisted** lists names on your Minecraft whitelist that Whitelister does not track, such as ones you added through the console.

## Fairy role

An optional extra role for viewers. A **fairy** joins in adventure mode and looks like a flying allay with their name above it to everyone else. They fly like in creative and can't break, place, open or pick up anything. With the ability items in their hotbar (or `/trigger` commands) they can send buffs to the closest player, place temporary lights and ping blocks. Viewers use a normal vanilla client with no mods or resource packs.

It runs on a data pack plus three server-side Fabric mods: [Survival Fly](https://modrinth.com/mod/survival-fly) for flight, a patched build of [Disguises](https://github.com/Trexler180/mc-disguises) for the allay, and our own [Fairy World](datapack/mods/fairyworld), which keeps fairies from generating new chunks.

**Install the mods and data pack**

1. Back up your world.
2. Install the server mods and set their configs, as described in the data pack's [README](datapack/fairy/README.md#install). Don't skip the Survival Fly config: by default every player can use `/flight`. Build steps for the other two are in [`datapack/mods`](datapack/mods).
3. Download `fairy.zip` from the [releases page](https://github.com/Sweevee1/Whitelister/releases), or build it with `python tools/build_datapack.py`. The source is in [`datapack/fairy`](datapack/fairy).
4. In AMP's file manager, upload it to `world/datapacks/`.
5. In the console, run `reload`, then `datapack list enabled`. If it is only listed as available, run `datapack enable "file/fairy.zip"`.
6. Optional: `tag <you> add fairy_target`, to get a chat line whenever a fairy pings something.
7. Optional: `gamerule players_sleeping_percentage 0`, so fairies don't block you from skipping the night.

**Turn it on in Whitelister:** **Settings → Fairy role → Enable**, save, then set a reward's role to `✦ Fairy`.

| Key | Default | Meaning |
| --- | --- | --- |
| `fairy.enabled` | `false` | Off by default, so servers without the data pack never get fairy commands |
| `fairy.kick_on_expiry` | `true` | Kick the fairy when their time runs out |
| `fairy.view_distance` | `18` | The most chunks a fairy sees (3-32). They also never see more than the server's own `view-distance` minus 2, and stop 2 chunks further than they see from ungenerated land |
| `fairy.expiry_message` | `Your fairy time is up. Thanks for visiting! ✦` | Kick reason (one line, max 200 characters) |

What Whitelister sends to the console:

- **A fairy joins** (every join while their time lasts): `gamemode adventure <name>`, then `execute as <name> run function fairy:start`.
- **Anyone else joins** (fairy role enabled): `execute as <name> run function fairy:end`. This cleans up if they were a fairy before. It does nothing for normal players. Reward gamemodes still apply on first join as before. Commands that fail are tried again every few seconds.
- **A fairy's time runs out, or you remove them:** `execute as <name> run function fairy:end`, then `kick <name> <message>` (if enabled), then `whitelist remove <name>`. `fairy:end` puts them in survival mode, and if they were in the air they float down safely.

**Permanent players are protected:** a redemption naming someone on your Minecraft whitelist whom Whitelister doesn't track (you, for example) is ignored, whatever the reward's role. You can still change them from the Players tab.

Roles are stored in the database, so a restart doesn't forget who is a fairy. The data pack's own [README](datapack/fairy/README.md) covers controls, powers, tuning and side effects. For example, fairies still count as players for mob spawning and pressure plates.

## Settings

Whitelister saves settings to `/config/config.yaml`. Restart the container after changing anything marked below. Everything else applies on save.

| Setting | Default | Restart? |
| --- | --- | --- |
| Whitelist Duration | 2 hours | Yes |
| Expiry Check Interval | 60 seconds | Yes |
| Secret Token | empty | Yes |
| Log Level, Log File | `INFO`, none | Yes |
| Fairy role (enabled, kick, message) | off, kick, see above | No |

If you set a **Secret Token**, `POST /whitelist` requires `Authorization: Bearer <token>`.

## API

Add a player. `duration_seconds` is optional (minimum 60). `role` is optional: `survival`, `creative`, `adventure` or `spectator` (applied on their first join), or `fairy` (only when the fairy role is enabled). `DELETE /whitelist/<name>` removes a player. Both need the secret token if one is set. If you leave `role` out, the player keeps their current role, so you can just extend their time. Usernames are 3-16 letters, numbers or underscores.

```bash
curl -k -X POST https://YOUR-SERVER-IP:8765/whitelist \
  -H "Authorization: Bearer YOUR-TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"username": "Steve", "duration_seconds": 3600, "role": "survival"}'
```

`-k` skips the check for the self-signed certificate. Leave the `Authorization` header out if you have no Secret Token.

`DELETE /whitelist/<username>` removes a player and `GET /whitelist` lists active players. Neither checks the Secret Token. `GET /health` is a liveness check.

## Development

Requires Python 3.

```powershell
python -m venv venv
venv\Scripts\pip install -r requirements.txt
$env:CONFIG_PATH="config.dev.yaml"
venv\Scripts\flask --app "whitelister.app:create_app()" run --port 8765
```

The dev server runs plain HTTP. To test expiry quickly, set `whitelist_duration_seconds: 10` and `expiry_check_interval_seconds: 5` in `config.dev.yaml`.

Run the tests with:

```powershell
venv\Scripts\pip install -r requirements-dev.txt
venv\Scripts\python -m pytest
```

To try the fairy role without AMP, run a throwaway local server with RCON enabled and point `amp.url` at the dev-only RCON shim: `venv\Scripts\python tools/fake_amp.py --server-dir <server folder> --rcon-port <port> --rcon-password <password>`. It listens on `http://127.0.0.1:8090`. `python tools/build_datapack.py --check` validates the data pack.

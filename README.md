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
3. Pick your reward and click **Add**. The new row defaults to `survival`. You can change it to `creative`, `adventure` or `spectator`.
4. Click **Save Settings**.

Each reward can grant a different gamemode. The gamemode applies when the player joins the server.

Use the **Players** tab to add or remove people by hand. **Permanently Whitelisted** lists names on your Minecraft whitelist that Whitelister does not track, such as ones you added through the console.

## Settings

Whitelister saves settings to `/config/config.yaml`. Restart the container after changing anything marked below. Everything else applies on save.

| Setting | Default | Restart? |
| --- | --- | --- |
| Whitelist Duration | 2 hours | Yes |
| Expiry Check Interval | 60 seconds | Yes |
| Secret Token | empty | Yes |
| Log Level, Log File | `INFO`, none | Yes |

If you set a **Secret Token**, `POST /whitelist` requires `Authorization: Bearer <token>`.

## API

Add a player. `duration_seconds` is optional (minimum 60). Usernames are 3-16 letters, numbers or underscores.

```bash
curl -k -X POST https://YOUR-SERVER-IP:8765/whitelist \
  -H "Authorization: Bearer YOUR-TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"username": "Steve", "duration_seconds": 3600}'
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

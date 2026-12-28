# Bitwarden Lite

This app runs Bitwarden's official single-container server, `ghcr.io/bitwarden/lite`, with a SQLite
database. No separate database app is needed. Bitwarden recommends Lite for personal use and home
labs, not for businesses.

It needs about 500 MB of free memory.

## Set up

1. Get an installation ID and key at <https://bitwarden.com/host/>.
2. In the **Configuration** tab, fill in the domain, installation ID and installation key.
3. Choose how HTTPS works (see below). Bitwarden does not work over plain HTTP.
4. Start the app. The first start creates the database, so give it a minute.
5. Open the web UI and create your account.
6. Turn on **Disable new accounts** and restart the app.

In the Bitwarden apps and extensions, choose **Self-hosted** on the sign-in screen and enter
`https://` followed by your domain option.

## HTTPS

**Certificate from Home Assistant.** Keep `ssl` on and set `certfile` and `keyfile` to files in
`/ssl`, for example `fullchain.pem` and `privkey.pem`. The app reads them when it starts, so restart
it after the certificate renews.

**Reverse proxy or tunnel.** Turn `ssl` off and point the proxy at port 8443 of your Home Assistant
machine over HTTP. The port keeps its number but then speaks plain HTTP, so do not open it to the
internet. The proxy must support WebSockets. The **Open web UI** button uses HTTP in this mode, so
open the vault through your domain instead.

**Self-signed.** Keep `ssl` on and leave both file options empty. Browsers show a warning, and the
mobile apps refuse the certificate unless you install it on the device. Use this only to try the app.

## Options

| Option | Meaning |
| --- | --- |
| `domain` | Host name you open Bitwarden on, without `https://`. Add the port unless it is 443: `vault.example.com:8443`. |
| `installation_id`, `installation_key` | From <https://bitwarden.com/host/>. |
| `ssl` | Serve HTTPS. On by default. |
| `certfile`, `keyfile` | Certificate and private key, as file names in `/ssl`. |
| `disable_user_registration` | Stops new accounts from being created. |
| `admin_emails` | Who may sign in to the admin portal at `/admin`. It emails a sign-in link, so SMTP must work. |
| `smtp_host`, `smtp_port`, `smtp_ssl`, `smtp_username`, `smtp_password`, `smtp_from` | Outgoing mail. Turn `smtp_ssl` on for port 465, and off for STARTTLS on port 587. |
| `env_vars` | Any other [Bitwarden Lite variable](https://bitwarden.com/help/install-and-deploy-lite/#optional-environment-variables), as `name` and `value`. The options above win over these. |

For example, to turn off website icons and save some memory:

```yaml
env_vars:
  - name: BW_ENABLE_ICONS
    value: "false"
```

## Backups

Home Assistant backups include the whole Bitwarden data directory: the database, attachments and the
keys that protect them. The app stops for a moment during a backup so that the copy is consistent.
Bitwarden's own daily backup is turned off because it would store the same data twice.

**Treat these backups like the vault itself.** They hold your installation key, SMTP password and
server keys, so use encrypted backups. Uninstalling the app can delete its data, so make a backup or
export your vault first.

## Logs

The **Log** tab shows the output of all Bitwarden services, each line marked with the service name.

If the services stop right after starting with `Installation Id must be set`, check the installation
ID.

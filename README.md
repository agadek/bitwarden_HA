# Bitwarden Lite for Home Assistant

A Home Assistant app repository with one app, [Bitwarden Lite](bitwarden_lite/DOCS.md): the
official single-container Bitwarden server (`ghcr.io/bitwarden/lite`) with its data in SQLite.

This is a community project. It is not affiliated with Bitwarden Inc. or Home Assistant.

## Install

[![Add this repository to Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fagadek%2Fbitwarden_HA)

Or add it by hand: open the app store in Home Assistant, choose **Repositories** from the menu, and
add `https://github.com/agadek/bitwarden_HA`.

Then install **Bitwarden Lite**. Home Assistant builds the image on your machine, on top of the
official Bitwarden one.

## Configure

1. Get a free installation ID and key at <https://bitwarden.com/host/>.
2. In the app's **Configuration** tab, fill in the options. For example, with a certificate that
   Home Assistant already has in `/ssl`:

   ```yaml
   domain: vault.example.com:8443
   installation_id: 00000000-0000-0000-0000-000000000000
   installation_key: your-installation-key
   ssl: true
   certfile: fullchain.pem
   keyfile: privkey.pem
   disable_user_registration: false
   admin_emails: []
   env_vars: []
   ```

3. Start the app. The first start creates the database, so give it a minute.
4. Open `https://` followed by your domain and create your account.
5. Set `disable_user_registration` to `true` and restart the app, so nobody else can sign up.
6. In the Bitwarden apps and extensions, choose **Self-hosted** when signing in and enter the same
   address.

`domain` is the address you open Bitwarden on, without `https://`. Include the port unless it is 443.

Bitwarden needs HTTPS. Pick one:

| Setup | Options |
| --- | --- |
| Certificate in `/ssl` | `ssl: true`, with `certfile` and `keyfile` |
| Reverse proxy or tunnel that adds HTTPS | `ssl: false`, and point the proxy at port 8443 over HTTP |
| Just trying it out | `ssl: true`, without `certfile` and `keyfile`. Uses a self-signed certificate, which the mobile apps refuse. |

Email, the admin portal, backups and all other options are described in the
[app documentation](bitwarden_lite/DOCS.md).

## Develop

```sh
docker build -t local/bitwarden-lite bitwarden_lite
tests/smoke.sh local/bitwarden-lite
```

### New Bitwarden versions

Every day, a [workflow](.github/workflows/update.yaml) looks for a new Bitwarden Lite version. If
there is one, it opens a pull request that updates the image, app version and changelog, and runs the
smoke test on it. Home Assistant offers the update after the pull request is merged. To check sooner,
run the workflow from the **Actions** tab, or run `scripts/update-bitwarden.sh` locally.

The workflow needs **Settings > Actions > General > Allow GitHub Actions to create and approve pull
requests** to be on.

## Source and maintainer

- **This app:** [agadek/bitwarden_HA](https://github.com/agadek/bitwarden_HA). Report problems with the
  app in its [issues](https://github.com/agadek/bitwarden_HA/issues).
- **Bitwarden Lite image:** [bitwarden/self-host](https://github.com/bitwarden/self-host/tree/main/bitwarden-lite),
  which packages the server from [bitwarden/server](https://github.com/bitwarden/server).
- **Maintainer:** Andrzej ([@agadek](https://github.com/agadek))

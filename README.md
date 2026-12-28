# Bitwarden Lite for Home Assistant

A Home Assistant app repository with one app, [Bitwarden Lite](bitwarden_lite/DOCS.md): the
official single-container Bitwarden server (`ghcr.io/bitwarden/lite`) with its data in SQLite.

This is a community project. It is not affiliated with Bitwarden Inc. or Home Assistant.

## Install

[![Add this repository to Home Assistant](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fagadek%2Fbitwarden_HA)

Or add it by hand: open the app store in Home Assistant, choose **Repositories** from the menu, and
add `https://github.com/agadek/bitwarden_HA`.

Then install **Bitwarden Lite** and follow [its documentation](bitwarden_lite/DOCS.md). Home Assistant
builds the image on your machine, on top of the official Bitwarden one.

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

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

To move to a new Bitwarden release, change the tag in `bitwarden_lite/Dockerfile`, raise `version`
in `bitwarden_lite/config.yaml`, add a `CHANGELOG.md` entry, and run the smoke test.

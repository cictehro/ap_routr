# Hotspot

Share the Wi-Fi your Linux laptop is already on, from the same Wi-Fi card.

## Install

Download the package for your distribution from [Releases](https://github.com/cictehro/ap_routr/releases/latest), or run:

```
curl -fsSLO https://raw.githubusercontent.com/cictehro/ap_routr/main/install.sh
sudo bash install.sh
```

On GNOME, log out and in, then turn on the top-bar menu:

```
gnome-extensions enable hotspot@local
```

The first password is random. You can see and change it in the app.

## Works with

- Fedora, openSUSE Tumbleweed, Ubuntu 24.04+, Debian 13+ and Arch, on x86_64
- NetworkManager
- A Wi-Fi card that can be connected and host at the same time

Built and used on Fedora with an Intel 7265. Other distributions and cards are not tested on real hardware yet.

## Updates

The app checks GitHub once a day and installs new releases. You can turn that off in Settings.

## Coming from the old script install

Install the package, then run `sudo /usr/lib/ap-routr/migrate`. Your name, password and settings move over.

# hypr-kdeconnect-nix

NixOS/Home Manager packaging for
[hypr-kdeconnect-fix](https://github.com/gfhdhytghd/hypr-kdeconnect-fix) —
the small `xdg-desktop-portal` bridge that makes **KDE Connect remote input**
(mouse/keyboard from phone to desktop) work on Hyprland and other Wayland
compositors.

---

## Files at a glance

```
flake.nix        – flake entry point; exposes packages, modules
package.nix      – the derivation (builds from source)
module.nix       – NixOS system module  (firewall, D-Bus, kdeconnect)
hm-module.nix   – Home Manager module  (portals.conf, systemd user unit)
```

---

## Step 0 — pin the real commit hash

Before anything builds you must replace the placeholder hash in `package.nix`.

1. Find the latest commit SHA on GitHub:
   ```
   https://github.com/gfhdhytghd/hypr-kdeconnect-fix/commits/master
   ```

2. Prefetch it:
   ```bash
   nix-prefetch-url --unpack \
     https://github.com/gfhdhytghd/hypr-kdeconnect-fix/archive/<COMMIT_SHA>.tar.gz
   ```
   Copy the hash it prints.

3. Edit `package.nix`, replace the two placeholders:
   ```nix
   rev    = "<COMMIT_SHA>";
   sha256 = "<hash from step 2>";
   ```

Alternatively, run `nix build .#` and let Nix print the correct hash in the
error message, then paste it in.

---

## Usage — Option A: Flake with Home Manager (recommended)

This is the smoothest setup. Home Manager handles `portals.conf`, the systemd
user service, and symlinking the D-Bus/portal metadata files.

### 1. Add the input to your flake

```nix
# flake.nix
inputs = {
  nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  home-manager = {
    url = "github:nix-community/home-manager";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  hypr-kdeconnect-fix = {
    url = "path:/path/to/this/repo";      # or a github: URL once published
    inputs.nixpkgs.follows = "nixpkgs";
  };
};
```

### 2. Enable the NixOS module (system-level concerns)

```nix
# nixosConfigurations.mymachine in flake.nix
modules = [
  inputs.hypr-kdeconnect-fix.nixosModules.default
  {
    services.hypr-kdeconnect-fix.enable = true;
    # Firewall ports are opened automatically.
    # programs.kdeconnect.enable is set to true automatically.
  }
];
```

### 3. Enable the Home Manager module (user-level concerns)

Pick your compositor preset — it fills in the correct `portals.conf` automatically.

**Hyprland:**
```nix
{ inputs, ... }:
{
  imports = [ inputs.hypr-kdeconnect-fix.homeManagerModules.default ];

  services.hypr-kdeconnect-fix = {
    enable     = true;
    compositor = "hyprland";  # routes ScreenCast/Screenshot/GlobalShortcuts to hyprland backend
  };
}
```

**niri:**
```nix
services.hypr-kdeconnect-fix = {
  enable     = true;
  compositor = "niri";   # routes Access/Notification to gtk, Secret to gnome-keyring
};
```

**sway / river / Wayfire / labwc / other wlroots:**
```nix
services.hypr-kdeconnect-fix = {
  enable     = true;
  compositor = "sway";   # or "generic" — only wires RemoteDesktop, leaves everything else alone
};
```

**Need to add one extra interface the preset doesn't cover?** Use `extraPortalsConf` — it appends on top of the preset, not instead of it:
```nix
services.hypr-kdeconnect-fix = {
  enable           = true;
  compositor       = "hyprland";
  extraPortalsConf = ''
    org.freedesktop.impl.portal.FileChooser=gtk
  '';
};
```

### 4. Rebuild

```bash
sudo nixos-rebuild switch --flake .#mymachine
```

Home Manager will:
- write `~/.config/xdg-desktop-portal/portals.conf`
- install and **enable** the `hypr-kdeconnect-portal.service` systemd user unit
- symlink the `.portal` and D-Bus `.service` metadata files

---

## Usage — Option B: NixOS module only (no Home Manager)

If you don't use Home Manager, enable the NixOS module as above, then manage
`portals.conf` manually:

```ini
# ~/.config/xdg-desktop-portal/portals.conf
[preferred]
default=gtk
org.freedesktop.impl.portal.ScreenCast=hyprland
org.freedesktop.impl.portal.Screenshot=hyprland
org.freedesktop.impl.portal.GlobalShortcuts=hyprland
org.freedesktop.impl.portal.RemoteDesktop=hypr-kdeconnect
```

Then reload:
```bash
systemctl --user daemon-reload
systemctl --user restart xdg-desktop-portal
```

---

## Usage — Option C: just the package (imperative)

```bash
nix profile install .#        # or nix build . && result/bin/...
```

Then follow the upstream README's "Build" and "Portal Configuration" sections.

---

## After installing — first-time setup

### 1. Reload the portal

```bash
systemctl --user daemon-reload
systemctl --user restart xdg-desktop-portal
```

### 2. Check the bridge is running

```bash
systemctl --user status hypr-kdeconnect-portal
```

### 3. Verify RemoteDesktop is registered

```bash
busctl --user introspect \
  org.freedesktop.portal.Desktop \
  /org/freedesktop/portal/desktop \
  org.freedesktop.portal.RemoteDesktop
```
You should see a list of methods, not an error.

### 4. Quick self-tests (move your pointer!)

```bash
hypr-kdeconnect-portal --self-test-motion 120 0
hypr-kdeconnect-portal --self-test-absolute 1440 900
hypr-kdeconnect-portal --self-test-scroll 0 120
```

### 5. Open KDE Connect on your phone → Remote Input

The pointer should now move on your desktop.

---

## Firewall

The NixOS module opens TCP/UDP 1714–1764 automatically. If you manage your
firewall manually:

```bash
# nftables / iptables equivalent handled by NixOS networking.firewall options:
networking.firewall.allowedTCPPortRanges = [{ from = 1714; to = 1764; }];
networking.firewall.allowedUDPPortRanges = [{ from = 1714; to = 1764; }];
```

---

## Troubleshooting

| Problem | Command |
|---|---|
| Bridge not running | `journalctl --user _COMM=hypr-kdeconnect --since '5 min ago'` |
| Wrong binary path | `busctl --user status org.freedesktop.impl.portal.desktop.hypr_kdeconnect` |
| portals.conf ignored | `cat ~/.config/xdg-desktop-portal/portals.conf` |
| Old process lingering | `systemctl --user stop hypr-kdeconnect-portal && systemctl --user start hypr-kdeconnect-portal` |
| Hyprland device check | `hyprctl devices \| grep -i 'virtual\|kdeconnect'` |

---

## Uninstall

Remove the module from your flake/config and rebuild. The Home Manager module
will clean up `portals.conf`, the systemd unit, and the symlinks automatically.

If you installed imperatively:
```bash
nix profile remove hypr-kdeconnect-fix
systemctl --user daemon-reload
systemctl --user restart xdg-desktop-portal
```

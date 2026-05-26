# hm-module.nix
#
# Home Manager module.
#
self: { config, lib, pkgs, ... }:

let
  cfg = config.services.hypr-kdeconnect-fix;

  # ── Per-compositor presets ──────────────────────────────────────────────
  presets = {
    hyprland = {
      default = [ "gtk" ];
      preferred = {
        "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "hyprland" ];
        "org.freedesktop.impl.portal.GlobalShortcuts" = [ "hyprland" ];
        "org.freedesktop.impl.portal.RemoteDesktop" = [ "hypr-kdeconnect" ];
      };
    };

    niri = {
      default = [ "gnome" "gtk" ];
      preferred = {
        "org.freedesktop.impl.portal.Access" = [ "gtk" ];
        "org.freedesktop.impl.portal.Notification" = [ "gtk" ];
        "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
        "org.freedesktop.impl.portal.RemoteDesktop" = [ "hypr-kdeconnect" ];
      };
    };

    sway = {
      default = [ "gtk" ];
      preferred = {
        "org.freedesktop.impl.portal.RemoteDesktop" = [ "hypr-kdeconnect" ];
      };
    };

    generic = {
      default = [ "gtk" ];
      preferred = {
        "org.freedesktop.impl.portal.RemoteDesktop" = [ "hypr-kdeconnect" ];
      };
    };
  };

  activePreset = presets.${cfg.compositor} or presets.generic;

in
{
  options.services.hypr-kdeconnect-fix = {
    enable = lib.mkEnableOption "hypr-kdeconnect-fix — KDE Connect remote input bridge";

    package = lib.mkOption {
      type    = lib.types.package;
      default = self.packages.${pkgs.system}.default;
      defaultText = lib.literalExpression "self.packages.\${pkgs.system}.default";
      description = "The hypr-kdeconnect-fix package to use.";
    };

    compositor = lib.mkOption {
      type = lib.types.enum [ "hyprland" "niri" "sway" "generic" ];
      default = "hyprland";
      description = "Compositor preset to use for portals.conf routing.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    # Use Home Manager's built-in portal config management
    xdg.portal.config.${cfg.compositor} = lib.mkDefault (activePreset // {
      # Merge with any user-provided preferred portals if we wanted to expose that,
      # but for now we just use the preset.
    });

    systemd.user.services.hypr-kdeconnect-portal = {
      Unit = {
        Description = "hypr-kdeconnect-fix RemoteDesktop portal bridge";
        After = [ "graphical-session.target" ];
        PartOf = [ "graphical-session.target" ];
      };

      Service = {
        ExecStart = "${cfg.package}/bin/hypr-kdeconnect-portal";
        Restart = "on-failure";
        RestartSec = "3s";
        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = "read-only";
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectKernelModules = true;
        ProtectKernelTunables = true;
        ProtectControlGroups = true;
      };

      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}

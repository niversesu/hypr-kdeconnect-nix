# module.nix
#
# NixOS system-level module.
#
self: { config, lib, pkgs, ... }:

let
  cfg = config.services.hypr-kdeconnect-fix;
in
{
  options.services.hypr-kdeconnect-fix = {
    enable = lib.mkEnableOption "hypr-kdeconnect-fix portal bridge";

    package = lib.mkOption {
      type        = lib.types.package;
      default     = self.packages.${pkgs.system}.default;
      defaultText = lib.literalExpression "self.packages.\${pkgs.system}.default";
      description = "The hypr-kdeconnect-fix package to use.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    programs.kdeconnect.enable = lib.mkDefault true;

    xdg.portal = {
      enable = lib.mkDefault true;
    };

    networking.firewall = {
      allowedTCPPortRanges = lib.mkDefault [{ from = 1714; to = 1764; }];
      allowedUDPPortRanges = lib.mkDefault [{ from = 1714; to = 1764; }];
    };

    services.dbus.packages = [ cfg.package ];
  };
}

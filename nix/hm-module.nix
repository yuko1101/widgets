# Home Manager module for widgets.
#
#   imports = [ inputs.widgets.homeManagerModules.default ];
#   programs.widgets.enable = true;
self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.widgets;
  inherit (lib) mkEnableOption mkIf mkOption types;
in
{
  options.programs.widgets = {
    enable = mkEnableOption "widgets, a compositor-agnostic Wayland status bar built with Quickshell";

    package = mkOption {
      type = types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      defaultText = lib.literalExpression "widgets.packages.\${pkgs.stdenv.hostPlatform.system}.default";
      description = ''
        The widgets package: a `widgets` command that runs Quickshell with this configuration.
        Override it to use a different Quickshell build, e.g.
        `widgets.packages.''${system}.default.override { quickshell = …; }`.
      '';
    };

    systemd = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "Whether to start the bar automatically with a systemd user service.";
      };

      target = mkOption {
        type = types.str;
        default = "graphical-session.target";
        description = "The systemd user target (or unit) the service is started with and bound to.";
      };
    };

    fonts = {
      text = {
        name = mkOption {
          type = types.str;
          default = "Noto Sans CJK JP";
          description = "Font family for UI text.";
        };
        package = mkOption {
          type = types.nullOr types.package;
          default = pkgs.noto-fonts-cjk-sans;
          defaultText = lib.literalExpression "pkgs.noto-fonts-cjk-sans";
          description = "Package providing the text font, or null to not install one.";
        };
      };
      mono = {
        name = mkOption {
          type = types.str;
          default = "Maple Mono NF CN";
          description = "Monospace font family for numbers and the clock.";
        };
        package = mkOption {
          type = types.nullOr types.package;
          default = pkgs.maple-mono.NF-CN;
          defaultText = lib.literalExpression "pkgs.maple-mono.NF-CN";
          description = "Package providing the monospace font, or null to not install one.";
        };
      };
    };
  };

  config = mkIf cfg.enable (
    let
      fontPackages = lib.filter (p: p != null) [
        cfg.fonts.text.package
        cfg.fonts.mono.package
      ];
      # Passes the font names to the QML (src/config/Theme.qml reads these variables)
      finalPackage = pkgs.writeShellApplication {
        name = "widgets";
        text = ''
          export WIDGETS_FONT_FAMILY=${lib.escapeShellArg cfg.fonts.text.name}
          export WIDGETS_MONO_FONT_FAMILY=${lib.escapeShellArg cfg.fonts.mono.name}
          exec ${lib.getExe cfg.package} "$@"
        '';
      };
    in
    {
    home.packages = [ finalPackage ] ++ fontPackages;

    fonts.fontconfig.enable = mkIf (fontPackages != [ ]) true;

    systemd.user.services.widgets = mkIf cfg.systemd.enable {
      Unit = {
        Description = "widgets: Quickshell status bar";
        Documentation = "https://github.com/yuko1101/widgets";
        PartOf = [ cfg.systemd.target ];
        After = [ cfg.systemd.target ];
        ConditionEnvironment = "WAYLAND_DISPLAY";
      };

      Service = {
        ExecStart = lib.getExe finalPackage;
        Restart = "on-failure";
        RestartSec = 1;
      };

      Install.WantedBy = [ cfg.systemd.target ];
    };
    }
  );
}

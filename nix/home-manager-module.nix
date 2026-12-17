self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.wechat-devtools;
in
{
  options.programs.wechat-devtools = {
    enable = lib.mkEnableOption "WeChat DevTools for Linux";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.wechat-devtools;
      description = "The wechat-devtools package to install.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];
    xdg.mimeApps.enable = true;
    xdg.mimeApps.defaultApplications."x-scheme-handler/wechatide" = "wechat-devtools.desktop";
  };
}

{
  lib,
  mkEffect,
  notify-telegram,
}:
{
  extraText ? "",
  secret ? "telegram",
  when ? { },
}:
mkEffect {
  name = "notify-telegram";
  inherit when;
  inputs = [ notify-telegram ];
  secretsMap.telegram = secret;
  effectScript = ''
    notify-telegram ${lib.escapeShellArg extraText}
  '';
}

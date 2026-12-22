{
  lib,
  packages,
  mkEffect,
}:
let
  mkCacheEffect = import ./cache-effect.nix { inherit lib mkEffect; };
  mkPublishCacheEffect = import ../actions/publish-cache/effect.nix {
    inherit lib mkCacheEffect;
    inherit (packages) publish-cache;
  };
in
{
  inherit mkEffect mkPublishCacheEffect;
  mkPublishEffect = mkPublishCacheEffect;
  mkPublishClosuresEffect = import ../actions/publish-closures/effect.nix {
    inherit lib mkCacheEffect;
    inherit (packages) publish-closures;
  };
  mkTelegramEffect = import ../actions/notify-telegram/effect.nix {
    inherit lib mkEffect;
    inherit (packages) notify-telegram;
  };
}

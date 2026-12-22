{ pkgs }:
let
  cacheLib = pkgs.callPackage ../lib/cache.nix { };
  publish-cache = pkgs.callPackage ./publish-cache/package.nix { inherit cacheLib; };
in
{
  inherit publish-cache;
  publish-closures = pkgs.callPackage ./publish-closures/package.nix {
    inherit cacheLib publish-cache;
  };
  notify-telegram = pkgs.callPackage ./notify-telegram/package.nix { };
}

{
  lib,
  mkCacheEffect,
  publish-cache,
}:
{
  cache,
  paths,
  audience ? cache,
  lock ? null,
  after ? [ ],
}:
assert lib.assertMsg (
  builtins.isList paths && paths != [ ]
) "Origami requires at least one store path";
mkCacheEffect {
  inherit
    cache
    audience
    lock
    after
    ;
  package = publish-cache;
  args = paths;
}

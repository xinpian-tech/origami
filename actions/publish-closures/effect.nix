{
  lib,
  mkCacheEffect,
  publish-closures,
}:
{
  cache,
  closures,
  audience ? cache,
  keepPrevious ? true,
  lock ? "publish-closures",
  after ? [ ],
}:
let
  names = builtins.attrNames closures;
  validPin =
    name:
    builtins.match "[a-zA-Z0-9_][a-zA-Z0-9._-]*" name != null
    && builtins.stringLength name <= (if keepPrevious then 247 else 256)
    && !(keepPrevious && builtins.hasAttr "${name}-previous" closures);
in
assert lib.assertMsg (
  builtins.isAttrs closures && names != [ ] && builtins.all validPin names
) "Origami requires a nonempty set of valid, non-overlapping niks3 pins";
assert lib.assertMsg (
  builtins.isString lock && lock != ""
) "Pin updates require a named Nixbot lock";
mkCacheEffect {
  inherit
    cache
    audience
    lock
    after
    ;
  package = publish-closures;
  args = lib.optional (!keepPrevious) "--no-previous" ++ [ (builtins.toJSON closures) ];
}

{ lib, mkEffect }:
{
  cache,
  audience ? cache,
  package,
  args,
  lock ? null,
  after ? [ ],
}:
assert lib.assertMsg (
  builtins.isString cache && builtins.match "https://[^ \t\r\n/]+(/[^ \t\r\n]*)?" cache != null
) "Origami requires an HTTPS cache URL";
assert lib.assertMsg (
  builtins.isString audience && audience != ""
) "Origami requires a nonempty token audience";
let
  program = package.meta.mainProgram;
in
mkEffect {
  name = program;
  inherit lock after;
  idTokenAudiences = [ audience ];
  inputs = [ package ];
  effectScript = ''
    export ORIGAMI_CACHE=${lib.escapeShellArg cache}
    export ORIGAMI_AUDIENCE=${lib.escapeShellArg audience}
    ${lib.escapeShellArgs ([ program ] ++ args)}
  '';
}

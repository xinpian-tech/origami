{
  lib,
  replaceVarsWith,
  writeShellApplication,
  cacert,
  python3,
}:
let
  # niks3 parses its token command independently of the effect shell. Pass an
  # executable path, keeping caller-supplied audiences out of command strings.
  token = writeShellApplication {
    name = "origami-cache-token";
    text = ''
      exec nixbot-id-token --json -- "''${ORIGAMI_AUDIENCE:?Set ORIGAMI_AUDIENCE}"
    '';
  };
in
python3.pkgs.toPythonModule (replaceVarsWith {
  name = "origami_cache.py";
  src = ./cache.py;
  dir = python3.sitePackages;
  replacements = {
    caBundle = "${cacert}/etc/ssl/certs/ca-bundle.crt";
    tokenScript = lib.getExe token;
  };
  postCheck = ''
    ${lib.getExe python3} -I -c 'import os, py_compile, sys; py_compile.compile(sys.argv[1], cfile=os.path.join(os.environ["TMPDIR"], "check.pyc"), doraise=True)' "$target"
  '';
  meta = {
    description = "Shared Nixbot cache helpers for Origami actions";
    license = lib.licenses.agpl3Only;
  };
})

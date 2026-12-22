{
  lib,
  replaceVarsWith,
  python3,
  niks3,
  cacheLib,
}:
let
  python = python3.withPackages (_: [ cacheLib ]);
in
replaceVarsWith {
  name = "publish-cache";
  src = ./publish-cache.py;
  dir = "bin";
  isExecutable = true;
  replacements = {
    python3 = lib.getExe python;
    niks3 = lib.getExe niks3;
  };
  postCheck = ''
    ${lib.getExe python} -I -c 'import os, py_compile, sys; py_compile.compile(sys.argv[1], cfile=os.path.join(os.environ["TMPDIR"], "check.pyc"), doraise=True)' "$target"
  '';
  meta = {
    description = "Upload Nix store paths to a niks3 binary cache";
    license = lib.licenses.agpl3Only;
    mainProgram = "publish-cache";
  };
}

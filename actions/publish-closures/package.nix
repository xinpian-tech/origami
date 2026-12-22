{
  lib,
  replaceVarsWith,
  python3,
  niks3,
  publish-cache,
  cacheLib,
}:
let
  python = python3.withPackages (_: [ cacheLib ]);
in
replaceVarsWith {
  name = "publish-closures";
  src = ./publish-closures.py;
  dir = "bin";
  isExecutable = true;
  replacements = {
    python3 = lib.getExe python;
    niks3 = lib.getExe niks3;
    publishCache = lib.getExe publish-cache;
  };
  postCheck = ''
    ${lib.getExe python} -I -c 'import os, py_compile, sys; py_compile.compile(sys.argv[1], cfile=os.path.join(os.environ["TMPDIR"], "check.pyc"), doraise=True)' "$target"
  '';
  meta = {
    description = "Upload closures and manage release pins in a niks3 cache";
    license = lib.licenses.agpl3Only;
    mainProgram = "publish-closures";
  };
}

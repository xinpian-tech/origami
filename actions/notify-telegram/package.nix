{
  lib,
  replaceVarsWith,
  python3,
  cacert,
}:
replaceVarsWith {
  name = "notify-telegram";
  src = ./notify.py;
  dir = "bin";
  isExecutable = true;
  replacements = {
    python3 = lib.getExe python3;
    caBundle = "${cacert}/etc/ssl/certs/ca-bundle.crt";
  };
  postCheck = ''
    ${lib.getExe python3} -I -c 'import os, py_compile, sys; py_compile.compile(sys.argv[1], cfile=os.path.join(os.environ["TMPDIR"], "check.pyc"), doraise=True)' "$target"
  '';
  meta = {
    description = "Send a Nixbot build_finished notification to Telegram";
    license = lib.licenses.agpl3Only;
    mainProgram = "notify-telegram";
  };
}

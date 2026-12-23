{
  lib,
  stdenvNoCC,
  python3,
}:

# A program in one file, on Python's standard library alone. Compiled ahead, because the ones
# bound to a key start anew with every press: compiling 700 lines each time took 20 of 55 ms.
# -I and -S leave out the user's Python environment and the site module.
{
  name,
  src,
  description,
}:

stdenvNoCC.mkDerivation {
  inherit name src;
  dontUnpack = true;

  nativeBuildInputs = [ python3 ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/bin $out/lib/${name}
    # unchecked-hash: no time stamp in the store, and none looked for at start.
    python3 -c 'import py_compile, sys; py_compile.compile(sys.argv[1], sys.argv[2],
      dfile=sys.argv[3], doraise=True, optimize=1,
      invalidation_mode=py_compile.PycInvalidationMode.UNCHECKED_HASH)' \
      $src $out/lib/${name}/${name}.pyc ${name}
    cat >$out/bin/${name} <<EOF
    #!${stdenvNoCC.shell}
    exec ${lib.getExe python3} -IS $out/lib/${name}/${name}.pyc "\$@"
    EOF
    chmod +x $out/bin/${name}
    runHook postInstall
  '';

  meta = {
    inherit description;
    mainProgram = name;
    platforms = lib.platforms.linux;
  };
}

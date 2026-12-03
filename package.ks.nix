{ lib, tree-sitter, stdenvNoCC }:

stdenvNoCC.mkDerivation {
  name = "treesitter-ks";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;

    fileset = lib.fileset.unions [
      ./src
      ./LICENSE
    ];
  };

  propagatedBuildInputs = [
    tree-sitter
  ];

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp -r src $out/src
    cp LICENSE $out/LICENSE
  '';

  passthru = {
    kastDeps = [ ];
  };
}

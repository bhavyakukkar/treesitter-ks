{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    kast.url = "github:kast-lang/kast";
    # my patch that adds a flake package for libtree-sitter.a
    tree-sitter.url = "github:bhavyakukkar/tree-sitter/feat/flake-pkg-lib-a-off-0.27.2";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = inputs:
    inputs.flake-utils.lib.eachDefaultSystem (system:
      let
        overlays = [ ];
        pkgs = import inputs.nixpkgs { inherit system overlays; };

        kast = inputs.kast.packages.${system}.default;
        tree-sitter = inputs.tree-sitter.packages.${system};
      in {
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            rlwrap
            (pkgs.writeShellScriptBin "kast" ''
              systemd-run --quiet --user --scope -p MemoryMax=5G \
                rlwrap ${kast}/bin/kast "$@"
            '')
            libbacktrace
            libunwind
            clang
          ];
          KAST_SRC = "${inputs.kast}";
          KAST_LIB = "${kast}";
          KAST_C_SRC = "${kast}/c-runtime/src/*";
          TS_DYLIB = "${tree-sitter.lib}/lib";
          TS_LIB = "${tree-sitter.lib-a}/lib/libtree-sitter.a";
          TS_GRAMMAR_JSON_O = "${pkgs.tree-sitter-grammars.tree-sitter-json}/parser";
          TS_GRAMMAR_C_O = "${pkgs.tree-sitter-grammars.tree-sitter-c}/parser";
          TS_API_H = "${inputs.tree-sitter}/lib/include/tree_sitter/api.h";
          CC = "clang";
          C_INCLUDE_PATH = "${inputs.tree-sitter}/lib/include:${kast}/c-runtime/include";
          CFLAGS = "-O0 -g -fsanitize=address,undefined,leak -lbacktrace -lunwind";
        };
      });
}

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

        treesitter-ks = pkgs.callPackage ./package.ks.nix { };
      in {
        packages = {
          default = treesitter-ks;
          inherit treesitter-ks;
          # TODO HERE:
        };
        devShells.default = pkgs.mkShell {
          packages = with pkgs; [
            rlwrap
            (pkgs.writeShellScriptBin "kast" ''
              systemd-run --quiet --user --scope -p MemoryMax=5G \
                rlwrap ${kast}/bin/kast "$@"
            '')
            libbacktrace
            libunwind
            stdenv.cc
            pkg-config
          ];
          inputsFrom = [
            inputs.self.packages.${system}.default
          ];
          shellHook = ''
            export TS_API_H = "$(pkg-config --variable=includedir tree-sitter)";
            export C_INCLUDE_PATH="$TS_API_H:$C_INCLUDE_PATH"
            export CFLAGS="$CFLAGS `pkg-config --libs tree-sitter`"
          '';
          KAST_SRC = "${inputs.kast}";
          KAST_LIB = "${kast}";
          KAST_C_SRC = "${kast}/c-runtime/src/*";
          TS_GRAMMAR_JSON_O = "${pkgs.tree-sitter-grammars.tree-sitter-json}/parser";
          TS_GRAMMAR_C_O = "${pkgs.tree-sitter-grammars.tree-sitter-c}/parser";
          #CC = "clang";
          #C_INCLUDE_PATH = "${inputs.tree-sitter}/lib/include:${kast}/c-runtime/include";
          C_INCLUDE_PATH = "${kast}/c-runtime/include";
          CFLAGS = "-O0 -g -fsanitize=address,undefined,leak -lbacktrace -lunwind";
        };
      });
}

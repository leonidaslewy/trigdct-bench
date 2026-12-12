{
  description = "trigdct-bench: pinned environment (clang, R, Quarto, LaTeX, GNU Make)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # Only for Quarto: the 26.05 package does not work with the pandoc it ships.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system: f nixpkgs.legacyPackages.${system} nixpkgs-unstable.legacyPackages.${system}
        );
    in
    {
      devShells = forAllSystems (
        pkgs: unstable:
        let
          llvm = pkgs.llvmPackages_21;

          rPackages = with pkgs.rPackages; [
            tidyverse
            DoE_base
            Rmpfr
            patchwork
            ggrepel
            png
            jpeg
            knitr
            rmarkdown
          ];

          r = pkgs.rWrapper.override { packages = rPackages; };

          # Quarto runs its own R; make it the same R with the same packages.
          quarto = unstable.quarto.override {
            rWrapper = pkgs.rWrapper;
            rPackages = pkgs.rPackages;
            extraRPackages = rPackages;
          };

          tex = pkgs.texliveMedium.withPackages (
            ps: with ps; [
              acmart
              latexmk
              babel-portuges
              hyphen-portuguese
              # acmart dependencies missing from scheme-medium
              comment
              draftwatermark
              environ
              framed
              hyperxmp
              ifmtarg
              inconsolata
              libertine
              ncctools
              newtx
              pbalance
              preprint
              totpages
              upquote
              xstring
              zref
            ]
          );
        in
        {
          default = (pkgs.mkShell.override { stdenv = llvm.stdenv; }) {
            packages = [
              pkgs.gnumake
              r
              quarto
              tex
            ]
            # memory campaigns (callgrind); valgrind does not run on aarch64-darwin
            ++ pkgs.lib.optionals pkgs.stdenv.isLinux [ pkgs.valgrind ];
          };
        }
      );
    };
}

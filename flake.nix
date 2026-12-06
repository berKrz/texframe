{
  description = "texframe: LaTeX template for articles and theses";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (
        pkgs:
        let
          tex = pkgs.texliveSmall.withPackages (
            ps: with ps; [
              latexmk
              cleveref
              natbib
              babel-portuges
              hyphen-portuguese
              siunitx
              booktabs
              adjustbox
              pdfpages # scanned approval page (extras/approval.pdf)
              eso-pic # pdfpages' own dependency

              abntex2
              # abnTeX2's own dependencies, which nixpkgs doesn't pull in
              enumitem
              ifoddpage
              relsize
              translations
              varwidth
              setspace

              newtx
              # newtx's own dependencies, which nixpkgs doesn't pull in
              xstring
              mweights
              fontaxes
              carlisle
              kastrup
              oberdiek # provides centernot.sty
              etextools
              trimspaces
              txfonts # monospaced font (txtt) newtxtext uses for \texttt

              # Helvetica (the "Arial-like" font option)
              psnfss
              helvetic
            ]
          );
        in
        {
          default = pkgs.mkShell {
            packages = [
              tex
              (pkgs.python3.withPackages (ps: [ ps.matplotlib ]))
              pkgs.just
            ];
          };
        }
      );
    };
}

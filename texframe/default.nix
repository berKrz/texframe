# texframe's environment: what its styles and tools need
# `just update` manages this file; your flake.nix imports it and adds your own packages:
#   import ./texframe {
#     inherit pkgs;
#     extraTexPackages = ps: [ ps.tikz-cd ];          # more TeX Live packages
#     extraPythonPackages = ps: [ ps.scikit-learn ];  # for your generators
#   }
{
  pkgs,
  extraTexPackages ? (ps: [ ]),
  extraPythonPackages ? (ps: [ ]),
}:
let
  texPackages =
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

      minted # code listings (\inputCode)
      # minted's own dependencies, which nixpkgs doesn't pull in
      fvextra
      fancyvrb
      upquote
      lineno
      latex2pydata
      pgf # provides pgfkeys
      pgfopts
      catchfile
      etoolbox
      float
      newfloat
      xcolor

      # just count, just diff
      texcount
      latexdiff
      latexpand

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
    ];
  pythonPackages = ps: [ ps.matplotlib ];

  tex = pkgs.texliveSmall.withPackages (ps: texPackages ps ++ extraTexPackages ps);
  python = pkgs.python3.withPackages (ps: pythonPackages ps ++ extraPythonPackages ps);
in
{
  inherit tex python;
  # Everything a dev shell needs
  packages = [
    tex
    python
    pkgs.just
    pkgs.latexminted # the Python helper minted runs to highlight code
    pkgs.poppler-utils # pdftotext, for the line count of just count
  ];
}

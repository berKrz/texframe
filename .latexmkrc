# Main document; plain `latexmk` from the repo root builds it
@default_files = ('paper/main.tex');

# Regenerate the section order before compiling
system('tools/order.sh') == 0 or die "tools/order.sh failed\n";

# cd into paper/ before compiling, so \input paths are relative to paper/
$do_cd   = 1;
# Output paths become relative to paper/ as well, hence ../build
$out_dir = '../build';

# pdfLaTeX by default, a style can override this in its own snippet
$pdf_mode = 1;
set_tex_cmds('-interaction=nonstopmode -file-line-error -synctex=1 %O %S');

# Per-style settings (engine, bibtex tweaks), loaded if the active style has one
my $style_rc = 'paper/style/latexmkrc';
do "./$style_rc" if -e $style_rc;

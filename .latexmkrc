# Settings for the real paper by default; tools/demo.sh changes them through
# the environment to build demo/ instead:
#   TEXFRAME_PROJECT  folder holding paper/ (default: the repo root)
#   TEXFRAME_BUILD    build folder, absolute path (default: build/)
my $project = $ENV{TEXFRAME_PROJECT} // '.';

# Main document; plain `latexmk` from the repo root builds it
@default_files = ("$project/paper/main.tex");

# Regenerate the section order before compiling
system('tools/order.sh', $project) == 0 or die "tools/order.sh failed\n";

# cd into paper/ before compiling, so \input paths are relative to paper/
$do_cd   = 1;
# Output paths become relative to paper/ as well, hence ../build
$out_dir = $ENV{TEXFRAME_BUILD} // '../build';

# Don't wrap log lines at 79 characters, so tools/report.py can read them
$ENV{max_print_line} = 10000; # bibtex rejects larger values

# pdfLaTeX by default, a style can override this in its own snippet
$pdf_mode = 1;
set_tex_cmds('-interaction=nonstopmode -file-line-error -synctex=1 %O %S');

# Per-style settings (engine, bibtex tweaks), loaded if the active style has one
my $style_rc = "$project/paper/style/latexmkrc";
do "./$style_rc" if -e $style_rc;

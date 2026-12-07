# Your latexmk settings go here, texframe's come from texframe/latexmkrc, which
# `just update` manages; settings you add below override them
do './texframe/latexmkrc';
die "texframe/latexmkrc: $@" if $@;

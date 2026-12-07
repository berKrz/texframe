# Where styles live, for scripts that source this file (from the repo root):
# texframe's in texframe/styles/, the project's own in styles/
# A project style with the same name as one of texframe's takes its place

# Every style name, sorted, once each
style_names() {
    local dir
    for dir in texframe/styles/*/ styles/*/; do
        [[ -f $dir/frame.tex ]] && basename "$dir"
    done | sort -u
}

# The folder of style NAME, relative to the repo root (fails when none)
style_dir() {
    if [[ -f styles/$1/frame.tex ]]; then
        echo "styles/$1"
    elif [[ -f texframe/styles/$1/frame.tex ]]; then
        echo "texframe/styles/$1"
    else
        return 1
    fi
}

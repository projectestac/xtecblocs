#!/usr/bin/env bash
#
# Adds a commit with an official version of WordPress to the branch wordpress-vendor, which is the base of the branch
# of XTECBlocs. The code comes from the tag of the version in the official repository (in English, without language
# packs) and goes to html/. Neither the working tree nor the current branch are changed.
#
# Usage: ./update_base.sh <version> [<branch>]
#   <version>  Official version of WordPress, such as 7.1.5
#   <branch>   Branch to update (default: wordpress-vendor)
#
# Afterwards, rebase the branch of XTECBlocs onto the updated branch:
#   git branch backup/xtecblocs-7.x-<previous version> xtecblocs-7.x
#   git rebase wordpress-vendor xtecblocs-7.x

set -euo pipefail

readonly UPSTREAM_URL='https://github.com/WordPress/WordPress.git'
readonly CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/xtecblocs-wordpress-upstream.git"
readonly PREFIX='html'

die() {
    echo "ERROR: $*" >&2
    exit 1
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
    die "Usage: $0 <version> [<branch>]"
fi

version="$1"
branch="${2:-wordpress-vendor}"

[[ "$version" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || die "The version must be like 7.1 or 7.1.5: $version"

cd "$(dirname "$0")"
git rev-parse --git-dir >/dev/null 2>&1 || die 'The script must be in the root of the repository'

parent=$(git rev-parse --verify --quiet "refs/heads/$branch^{commit}") || die "The branch $branch doesn't exist"

# Updating the checked out branch would leave the index and the working tree out of date
if [[ "$(git symbolic-ref --quiet HEAD || true)" == "refs/heads/$branch" ]]; then
    die "The branch $branch is checked out. Check out another branch first"
fi

current_version=$(git show "$parent:$PREFIX/wp-includes/version.php" 2>/dev/null \
    | sed -n "s/^\$wp_version = '\([^']*\)';.*/\1/p")
if [[ "$current_version" == "$version" ]]; then
    echo "The branch $branch already has WordPress $version"
    exit 0
fi

# Only the commit of the tag is downloaded, to a cache outside the repository
if [[ ! -d "$CACHE_DIR" ]]; then
    git init --quiet --bare "$CACHE_DIR"
fi
echo "Downloading WordPress $version from $UPSTREAM_URL..."
git -C "$CACHE_DIR" fetch --quiet --depth=1 --no-tags "$UPSTREAM_URL" "+refs/tags/$version:refs/tags/$version" \
    || die "The tag $version doesn't exist in $UPSTREAM_URL"
upstream_commit=$(git -C "$CACHE_DIR" rev-parse "refs/tags/$version^{commit}")

tag_version=$(git -C "$CACHE_DIR" show "$upstream_commit:wp-includes/version.php" \
    | sed -n "s/^\$wp_version = '\([^']*\)';.*/\1/p")
[[ "$tag_version" == "$version" ]] || die "The tag $version contains the version $tag_version"

work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT

mkdir "$work_dir/root"
git -C "$CACHE_DIR" archive --prefix="$PREFIX/" "$upstream_commit" | tar -x -C "$work_dir/root"

# The tree is built with a temporary index. The files are added with -f, so that .gitignore doesn't leave any out
export GIT_INDEX_FILE="$work_dir/index"
git --work-tree="$work_dir/root" add --all --force .
tree=$(git write-tree)
unset GIT_INDEX_FILE

if [[ "$tree" == "$(git rev-parse "$parent^{tree}")" ]]; then
    echo "The branch $branch already has the code of WordPress $version"
    exit 0
fi

message="WordPress $version

Official version from $UPSTREAM_URL, tag $version (commit $upstream_commit)."
commit=$(git commit-tree "$tree" -p "$parent" -m "$message")

# The branch is updated only if it hasn't changed in the meantime
git update-ref -m "update_base.sh: WordPress $version" "refs/heads/$branch" "$commit" "$parent"

echo "Branch $branch: ${current_version:-?} -> $version ($(git rev-parse --short "$commit"))"
echo "Next steps:"
echo "  git branch backup/xtecblocs-7.x-${current_version:-previous} xtecblocs-7.x"
echo "  git rebase $branch xtecblocs-7.x"

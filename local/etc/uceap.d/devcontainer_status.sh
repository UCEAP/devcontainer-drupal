function devcontainer_status() {
	# The setup belongs to the container's user; a root shell (`sudo -i`) has
	# none of it under its own HOME and would report every step as missing.
	[ "$(id -un)" = vscode ] || return 0

	# Every check reads local files only, so each new shell starts quickly. A
	# token that GitHub or Pantheon has since revoked passes here and fails at
	# first use.
	local steps=()

	# gh's login lives on the project's gh-config named volume. gh also
	# honors GITHUB_TOKEN, which Codespaces sets.
	if ! gh auth token --hostname github.com >/dev/null 2>&1; then
		steps+=("GitHub is not logged in.|gh auth login -p https -s project")
	fi

	# Terminus keeps its machine token on the project's terminus-cache named
	# volume, one file per account under tokens/. Projects that still pass
	# TERMINUS_TOKEN in need no login.
	if [ -z "$TERMINUS_TOKEN" ] && ! compgen -G "$HOME/.terminus/cache/tokens/*" >/dev/null; then
		steps+=("Pantheon is not logged in. Paste a machine token from the Pantheon dashboard:|read -rs TOKEN && terminus auth:login --machine-token=\"\$TOKEN\"; unset TOKEN")
	fi

	# devcontainer-on-create leaves this marker when it skips downloading the
	# site's files; a rebuild with a Terminus login downloads them.
	local rebuild_needed=false
	[ -e "$HOME/.cache/uceap/site-files-pending" ] && rebuild_needed=true

	[ ${#steps[@]} -eq 0 ] && ! $rebuild_needed && return 0

	echo
	echo 'Finish setting up this devcontainer:'
	local step problem command
	for step in "${steps[@]}"; do
		IFS='|' read -r problem command <<<"$step"
		echo
		echo "* $problem"
		echo "    $command"
	done
	if $rebuild_needed; then
		echo
		if [ ${#steps[@]} -eq 0 ]; then
			echo "* The site's files were not downloaded when this container was created. Rebuild the container to download them."
		else
			echo "Then rebuild the container once to download the site's files. The logins persist across rebuilds."
		fi
	fi
	echo
}

_devcontainer_status_desc='lists the devcontainer setup still missing'
_devcontainer_status_help='
Lists the devcontainer setup that the container cannot do for itself, and prints nothing when there is none.

# Usage

``` zsh
uceap devcontainer-status
```

## Description

Every new interactive shell runs this command, because the warnings from `devcontainer-on-create` and `devcontainer-post-create` scroll past in the creation log. It reports:

- a missing `gh auth login`
- a missing Terminus login
- the rebuild still needed to download the site'"'"'s files, when on-create skipped that for want of a Terminus login

Each check reads local files only, so a token that GitHub or Pantheon has since revoked is not caught here.
'

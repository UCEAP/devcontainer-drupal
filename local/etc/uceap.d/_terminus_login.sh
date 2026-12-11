function _terminus_login() {
	# CI passes a machine token. In a devcontainer, the developer's own login
	# lives on the project's terminus-cache named volume (~/.terminus/cache),
	# and `terminus auth:login` without a token logs in again from the token
	# saved there.
	if [ -n "$TERMINUS_TOKEN" ]; then
		terminus auth:login --machine-token="$TERMINUS_TOKEN"
	elif ! terminus auth:login; then
		echo "Terminus has no login. Paste a machine token from the Pantheon dashboard:" >&2
		echo "  read -rs TOKEN && terminus auth:login --machine-token=\"\$TOKEN\"; unset TOKEN" >&2
		return 1
	fi
}

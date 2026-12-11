function devcontainer_post_create() {
	_cwd_workspace

	# set global ServerName so that apachectl isn't chatty
	if [[ -n "$CODESPACE_NAME" ]]; then
		SERVER_NAME="$CODESPACE_NAME-8080.app.github.dev"
		HTTP_ADDRESS="$SERVER_NAME"
		HTTP_PROTOCOL="https"
	else
		SERVER_NAME="localhost"
		HTTP_ADDRESS="$SERVER_NAME:8080"
		HTTP_PROTOCOL="http"
	fi
	echo "ServerName $SERVER_NAME" | sudo tee /etc/apache2/conf-available/global-servername.conf
	sudo a2enconf global-servername

	# Setup drush
	mkdir -p drush
	export HTTP_ADDRESS
	export HTTP_PROTOCOL
	templater.sh /usr/local/share/drush/example.drush.yml > drush/drush.yml

	# set httpd port to be publicly accessible
	if [[ -n "$CODESPACE_NAME" ]]; then
		gh codespace ports visibility 8080:public -c $CODESPACE_NAME
	fi

	# gh's login lives on the project's gh-config named volume.
	# Codespaces sets GITHUB_TOKEN, so stay quiet there.
	if [[ -z "$GITHUB_TOKEN" ]] && ! gh auth status --hostname github.com >/dev/null 2>&1; then
		echo "[postCreate] WARNING: gh has no working login. Run 'gh auth login -p https -s project'; it persists across rebuilds." >&2
	fi

	# Terminus's login lives on the project's terminus-cache named volume.
	# `auth:whoami` exits 0 either way; it prints the account only when logged in.
	if [[ -z "$(terminus auth:whoami 2>/dev/null)" ]]; then
		echo "[postCreate] WARNING: Terminus has no login, so the steps that need Pantheon were skipped. Paste a machine token from the Pantheon dashboard with" >&2
		echo "  read -rs TOKEN && terminus auth:login --machine-token=\"\$TOKEN\"; unset TOKEN" >&2
		echo "then rebuild the container. The login persists across rebuilds." >&2
	fi

	# Run local devcontainer lifecycle scripts
	if [ -x .devcontainer/postCreate.sh ]; then
		.devcontainer/postCreate.sh
	fi
}

_devcontainer_post_create_desc='runs after the devcontainer is created'
_devcontainer_post_create_help='
This command implements the `postCreateCommand` lifecycle event for dev containers.

# Usage

Add the following to your `devcontainer.json` file:

``` json
{
	"postCreateCommand": "uceap devcontainer-post-create"
}
```

## Description

This command is the last of three that finalizes container setup when a dev container is created. It happens after `updateContentCommand` and once the dev container has been assigned to a user for the first time.

Cloud services can use this command to take advantage of user specific secrets and permissions.
'

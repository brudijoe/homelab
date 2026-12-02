# homelab
Homelab playground for learning DevOps with a Raspberry Pi

## Setup

### Install Ansible on WSL

You can use the install_ansible.sh script to install ansible on your WSL.

```bash
sudo bash ./ansible-pi-docker/install_ansible.sh
```

### Ansible Vault – Creating secrets.pass

The `secrets.pass` file is **not** stored in this repository (see `.gitignore`).
It must be created locally once:

```bash
echo "yourSecureVaultPassword" > ./ansible-pi-docker/secrets.pass
```

This file acts as the key to decrypt `vault.yml`, which contains the SSH
credentials for the Raspberry Pi.

The encrypted `vault.yml` is then created like this:

```bash
ansible-vault create ./ansible-pi-docker/group_vars/myhosts/vault.yml --vault-password-file=./ansible-pi-docker/secrets.pass
```

Enter the following content in the editor and save:

```yaml
vault_ansible_ssh_pass: "yourRaspberryPiSSHPassword"
```

For Subchecker, add a database password and an ntfy topic to the encrypted
vault. For Mediamanager, add a separate `vault_mediamanager_db_password`.
Generate URL-safe hexadecimal passwords (for example, `openssl rand -hex 32`)
so they can be used in `DATABASE_URL` without escaping:

```yaml
vault_subchecker_db_password: "64-hexadecimal-characters"
vault_subchecker_ntfy_topic: "a-long-random-private-topic"
vault_mediamanager_db_password: "64-different-hexadecimal-characters"
vault_mediamanager_ntfy_topic: "another-long-random-private-topic"
```

Add these entries with `ansible-vault edit
./ansible-pi-docker/group_vars/myhosts/vault.yml`. Do not put them in the
unencrypted `vars.yml`.

The Subchecker role builds the backend and frontend images on the Raspberry Pi,
starts PostgreSQL with a persistent Docker volume, applies the database schema,
and publishes the frontend at port `5173`. It requires the `community.docker`
collection and the Docker Python package; both are installed through the
repository's Ansible requirements and Docker role.

The Mediamanager role uses a separate PostgreSQL container and persistent
volume, builds the backend and frontend on the Pi, applies the database schema,
and publishes the frontend at `http://192.168.0.9:5174/`. Add
`vault_mediamanager_db_password` to the encrypted vault using a URL-safe
hexadecimal password (for example, `openssl rand -hex 32`). Set
`vault_mediamanager_ntfy_topic` to a private topic name for subtitle
notifications. Optionally add `vault_mediamanager_youtube_api_key` to enable
YouTube Data API metadata lookups.

Deploy only Mediamanager from the homelab repository root in WSL:

```bash
ansible-galaxy collection install -r ansible-pi-docker/requirements.yml
ansible-playbook ansible-pi-docker/site.yml --tags mediamanager
```

The playbook expects the sibling `mediamanager` checkout to be present beside
the `homelab` checkout; it copies the local frontend proxy configuration to the
Pi before building the image.

> **Note:** Never commit `secrets.pass`. The `vault.yml` on the other hand is
> encrypted and can safely be checked into the repository.

## Git Commit Message Conventions

This project follows a simple and consistent commit message style.

### Common Types

- **feat**: Introduces a new feature
  *Example:* `feat: add user authentication`

- **fix**: Fixes a bug or incorrect behavior
  *Example:* `fix: resolve crash on startup`

- **chore**: Maintenance tasks that do not affect production code
  (e.g. dependencies, tooling, configs)
  *Example:* `chore: update npm dependencies`

- **format**: Code formatting only (no logic changes)
  *Example:* `format: apply prettier formatting`

- **docs**: Documentation changes only
  *Example:* `docs: update README with setup instructions`

- **refactor**: Code changes that neither fix a bug nor add a feature
  *Example:* `refactor: simplify validation logic`

- **test**: Adding or updating tests
  *Example:* `test: add unit tests for auth service`

- **perf**: Performance improvements
  *Example:* `perf: optimize database queries`

- **ci**: Changes to CI/CD configuration
  *Example:* `ci: add GitHub Actions workflow`

- **build**: Changes that affect the build system or external dependencies
  *Example:* `build: configure webpack for production`
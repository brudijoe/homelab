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

For Mediamanager, add a database password and ntfy topic to the encrypted
vault. Generate a URL-safe hexadecimal password (for example,
`openssl rand -hex 32`) so it can be used in `DATABASE_URL` without escaping:

```yaml
vault_mediamanager_db_password: "64-hexadecimal-characters"
vault_mediamanager_ntfy_topic: "a-long-random-private-topic"
```

Add these entries with `ansible-vault edit
./ansible-pi-docker/group_vars/myhosts/vault.yml`. Do not put them in the
unencrypted `vars.yml`.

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
Pi before building the image. Subchecker is no longer included in the regular
playbook.

To retire the existing Subchecker deployment on the Pi, run this from the
homelab repository root in WSL. This removes its frontend, backend, and
database containers, the `subchecker-postgres-data` volume (permanently
deleting the database), and its Docker network. The `/opt/subchecker` checkout
is retained:

```bash
ansible-playbook ansible-pi-docker/retire-subchecker.yml \
  --extra-vars confirm_subchecker_purge=true \
  --ask-become-pass
```

### Restore a Mediamanager backup

Mediamanager backups are `.dump` files that a Windows PC downloads from the Pi
every day (see `scripts/backup/README.md` in the mediamanager repository).
To load one back into the Pi, run this from the homelab repository root in
WSL. Windows drives are under `/mnt/`, so `D:\Backups\...` becomes
`/mnt/d/Backups/...`:

```bash
ansible-playbook ansible-pi-docker/restore-mediamanager.yml --ask-become-pass \
  --extra-vars dump_file=/mnt/d/Backups/mediamanager/mediamanager-2026-12-07.dump \
  --extra-vars confirm_mediamanager_restore=true
```

This **replaces all data** in the Mediamanager database. Mediamanager must
already be deployed; on a new Pi, run
`ansible-playbook ansible-pi-docker/site.yml --ask-become-pass` first. The full step-by-step guide for a broken Pi is in the mediamanager
backup README.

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
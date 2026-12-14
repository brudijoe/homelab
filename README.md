# homelab
Homelab playground for learning DevOps with a Raspberry Pi

## Setup

### Install Ansible on WSL

You can use the install_ansible.sh script to install ansible on your WSL.
Run it as your normal user, without `sudo`; it asks for your password for the
apt steps. Open a new terminal afterwards so `ansible` is on your `PATH`.

```bash
bash ./ansible-pi-docker/install_ansible.sh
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
volume, pulls the backend and frontend images from the GitHub Container
Registry (`ghcr.io/brudijoe/mediamanager-*`), and publishes the frontend at
`http://192.168.0.9:5174/`. The backend applies the database migrations
itself when it starts; the deploy waits until `/health` reports the backend
and database as healthy. Its non-secret settings (port, paths, database
name) are in `ansible-pi-docker/roles/mediamanager/defaults/main.yml`. Add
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

The images are built by the "Docker images" GitHub Actions workflow in the
mediamanager repository on every push to `main`. Wait until that run has
finished before deploying, otherwise the Pi pulls the previous images. A
local `mediamanager` checkout is not needed.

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

This **replaces all data** in the Mediamanager database: the playbook empties
it first, so a backup from an older app version loads exactly as it was, and
the backend updates it to the current schema when it starts. Mediamanager must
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
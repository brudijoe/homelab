# CLAUDE.md

Ansible setup for the Raspberry Pi (64-bit ARM, `aarch64`). See
[README.md](./README.md) for setup and commands.

The deployment spans two repositories that sit next to each other:

- **mediamanager** builds the Docker images with GitHub Actions
  (`.github/workflows/docker-images.yml`) and pushes them to `ghcr.io`.
- **homelab** (this repo) pulls the images on the Pi and starts the
  containers (`ansible-pi-docker/roles/mediamanager`).

## Context: a home lab, not a public production app

- The Pi is only reachable inside the home network. Nothing is exposed to
  the internet (no port forwarding).
- It only connects outwards for what it needs: pulling images (`ghcr.io`,
  Docker Hub), ntfy notifications and the YouTube API.
- One user, no uptime guarantees, small hardware (limited RAM, SD card).

Most best-practice guides assume a public production app. Weigh each rule
against this context:

- **Always apply:** rules about what runs on the Pi and where it comes from
  (supply chain, pinned versions, updates), reproducible rebuilds of a broken
  Pi, secrets, and resource limits (the Pi has little RAM).
- **Not automatically required:** rules that only protect against internet
  exposure or scale, e.g. high availability, zero-downtime deploys, public
  TLS, external secret managers, central monitoring.
- Skipping a rule because of this context is a decision: name the rule and
  the reason, and ask. Never replace it with a self-made solution.

## The most important rule: documented best practices only

1. Every pattern in Ansible roles, Dockerfiles and workflows follows the
   official documentation of the tool (Docker, GitHub, Node.js, Ansible,
   Drizzle). No self-made workarounds and no special cases.
2. Before adding something new, find the official page that recommends it and
   link it in the commit message or a comment. The rules below already list
   the sources.
3. If no official source is found, or two sources disagree, **ask first**
   instead of inventing a solution.
4. If existing code breaks one of these rules, point it out instead of
   copying the pattern.

## Docker images

Source: [Docker build best practices](https://docs.docker.com/build/building/best-practices/)

- Use multi-stage builds; the final stage contains only what runs in
  production ([#use-multi-stage-builds](https://docs.docker.com/build/building/best-practices/#use-multi-stage-builds)).
- Pin base images to a version tag, and keep them updated with Dependabot
  (`package-ecosystem: "docker"`) ([#pin-base-image-versions](https://docs.docker.com/build/building/best-practices/#pin-base-image-versions)).
- Keep a `.dockerignore` next to every Dockerfile
  ([#exclude-with-dockerignore](https://docs.docker.com/build/building/best-practices/#exclude-with-dockerignore)).
- Use the exec form `CMD ["executable", "param"]`
  ([#cmd](https://docs.docker.com/build/building/best-practices/#cmd)).
- Run as a non-root user with `USER`
  ([#user](https://docs.docker.com/build/building/best-practices/#user)).
- Use `COPY`, not `ADD`, for local files
  ([#add-or-copy](https://docs.docker.com/build/building/best-practices/#add-or-copy)).
- Package manager caches use a cache mount, e.g.
  `RUN --mount=type=cache,target=/root/.npm npm ci`
  ([Optimize cache usage](https://docs.docker.com/build/cache/optimize/#use-cache-mounts)).

## Node.js containers

Source: [Node.js Docker best practices](https://github.com/nodejs/docker-node/blob/main/docs/BestPractices.md)

- Set `NODE_ENV=production`.
- Run as the `node` user that the official image provides.
- Start Node directly (`CMD ["node", "dist/index.js"]`), not through `npm`,
  so signals reach Node.
- Node must not run as PID 1: start the container with an init process
  (`init: true` in `community.docker.docker_container`, like `docker run --init`).
- The guide recommends memory limits when several containers share a host.
  **Decision: no memory limits on this Pi.** Its kernel starts with
  `cgroup_disable=memory`, so Docker ignores limits ("No memory limit
  support"). Enabling it means editing `/boot/firmware/cmdline.txt` and,
  according to Docker, costs about 10 % performance
  ([Troubleshooting](https://docs.docker.com/engine/install/troubleshoot/)).
  Revisit only if a container actually runs out of control.

## GitHub Actions and the container registry

Sources: [Secure use reference](https://docs.github.com/en/actions/reference/security/secure-use),
[Working with the Container registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry),
[Docker: GitHub Actions](https://docs.docker.com/build/ci/github-actions/)

- Pin third-party actions to a full commit SHA with the version as a comment
  on the same line (`uses: owner/action@<sha> # v1.2.3`), so Dependabot can
  update them. GitHub names a workflow dependency lockfile
  (`gh actions-lock`) as the better option, but it needs the GitHub CLI.
  Decision: SHA pinning, no lockfile and no GitHub CLI.
- Give `GITHUB_TOKEN` the least privilege: read-only at the top of the
  workflow, raise permissions only in the jobs that need them.
- Publish to `ghcr.io` with `GITHUB_TOKEN`, not a personal access token.
- Generate tags and OCI labels (including `org.opencontainers.image.source`)
  with `docker/metadata-action` instead of writing them by hand
  ([Manage tags and labels](https://docs.docker.com/build/ci/github-actions/manage-tags-labels/)).
- Use the GitHub Actions cache backend `type=gha`
  ([Cache management](https://docs.docker.com/build/ci/github-actions/cache/)).
- Build on `ubuntu-24.04-arm`, the standard ARM runner, free for public
  repositories
  ([Choose the runner](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/choose-the-runner-for-a-job)).
- New container packages are private by default; the Pi needs them public.

## Ansible

Source: [Ansible tips and tricks](https://docs.ansible.com/ansible/latest/tips_tricks/ansible_tips_tricks.html)

- Use fully qualified collection names (`ansible.builtin.file`,
  `community.docker.docker_container`).
- Name every play, task and block; the name says what it does and why.
- Always set `state` explicitly.
- Secrets live only in the encrypted `group_vars/myhosts/vault.yml` with a
  `vault_` prefix; never in `vars.yml`.
- Check changes with `ansible-playbook ansible-pi-docker/site.yml --syntax-check`
  and [ansible-lint](https://docs.ansible.com/projects/lint/).

## Database schema (Mediamanager)

Source: [Drizzle migrations](https://orm.drizzle.team/docs/migrations)

- The schema lives as versioned SQL migrations in the mediamanager repo
  (`mediamanager-backend/drizzle/`, made with `drizzle-kit generate`). The
  backend applies them with `migrate()` at startup, so the role needs no
  migration step of its own.
- A database that was set up with the old `drizzle-kit push` flow (Pi until
  December 2026, older backups) is taken over by the backend itself: it
  records the first migration as applied without running it.
- A failed migration makes the backend exit and restart in a loop; the role
  catches this by waiting for `/health` at the end of the deploy.

## Commits

Conventional Commits as described in the README. Only commit when asked.

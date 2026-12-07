#!/bin/bash
# Run as your normal WSL user, without sudo. Only the apt steps need root, so
# Ansible ends up in your own ~/.local/bin instead of root's.

set -euxo pipefail # Strict mode: abort on errors/unset vars and print execution trace

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this script without sudo; it calls sudo itself where needed." >&2
  exit 1
fi

echo "Refresh the package list"
# Downloads the latest package information and available versions.
# Does not install anything yet.
sudo apt update

echo "Install Python, pip and pipx"
# python3-pip = Python package manager
# pipx = installs Python applications in isolated environments
sudo apt install -y python3 python3-pip pipx

echo "Install Ansible in an isolated Python environment"
# Installs Ansible with all required dependencies.
# Using pipx avoids conflicts with other Python packages.
pipx install ansible --include-deps

echo "Add pipx binaries to the PATH environment variable"
# Adds ~/.local/bin to PATH in your shell profile. Open a new terminal (or run
# "source ~/.bashrc") afterwards so the ansible commands are found.
pipx ensurepath

echo "Check installed Ansible version"
"$HOME/.local/bin/ansible" --version

#!/usr/bin/env bash
set -euo pipefail

sudo apt update -o Acquire::Retries=3 && sudo apt install apache2 -y -o Acquire::Retries=3
sudo systemctl enable --now apache2

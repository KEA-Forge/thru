# Thru Docker Environment

A ready-to-use Docker container with the full Thru development environment pre-installed. This is the recommended way to get started on **Windows** and **macOS**, and a great option for Linux users who prefer containerized, isolated development environments.

## Why Docker?

- **Windows support** — Thru CLI targets Linux natively. Docker gives Windows users a fully working Linux environment without WSL hassle.
- **macOS support** — Works on both Intel and Apple Silicon Macs via Docker Desktop (emulated `linux/amd64`).
- **Isolation** — Keep your host system clean. Everything runs inside the container.
- **Reproducible** — Same environment everywhere. No "works on my machine" issues.
- **SSH access** — Connect via SSH from your favorite terminal or IDE (VS Code Remote, JetBrains Gateway, etc.).

## What's Included

The container comes pre-installed with:

- **thru** CLI
- **Rust** toolchain (rustc + cargo)
- **RISC-V cross-compiler toolchain** + C SDK
- **buf** (Protobuf tooling)
- **grpcurl** (gRPC debugging)
- **Developer tools**: git, jq, vim, tmux, htop, curl, wget

## Quick Start

### 1. Clone the repo

```sh
git clone https://github.com/KEA-Forge/thru.git
cd thru/docker
```

### 2. (Optional) Add your SSH public key

```sh
cp ~/.ssh/id_ed25519.pub ssh-keys/
```

### 3. Build and start

```sh
docker compose up -d
```

The first build takes a few minutes (compiling thru from source + downloading toolchain).

### 4. Connect

**Via SSH:**

```sh
# Check generated password
docker exec thru-workstation cat /home/thru/.thru/.ssh_password

# Connect
ssh thru@localhost -p 2222
```

**Or if you added your SSH key in step 2:**

```sh
ssh thru@localhost -p 2222
```

**Direct shell (no SSH):**

```sh
docker exec -it -u thru thru-workstation bash
```

## Directory Structure

```
docker/
  Dockerfile        # Container image definition
  compose.yml       # Docker Compose configuration
  entrypoint.sh     # Container startup script
  data/             # Persistent thru data (keys, config) — mounted as volume
  ssh-keys/         # Place your .pub SSH keys here for key-based auth
  programs/         # Your thru programs — mounted as volume, survives rebuilds
```

## Volumes

| Host Path | Container Path | Purpose |
|---|---|---|
| `./data` | `/home/thru/.thru` | Thru config, keys, SDK, toolchain |
| `./ssh-keys` | `/ssh-keys` | SSH public keys for authentication |
| `./programs` | `/home/thru/programs` | Your program source code |

Your data and programs persist across container restarts and rebuilds.

## Configuration

### Resource Limits

Default limits in `compose.yml`:

- **Memory**: 2 GB (128 MB reserved)
- **CPU**: 2 cores

Adjust in `compose.yml` if needed:

```yaml
mem_limit: 4g
cpus: 4.0
```

### Custom Registries

The Dockerfile uses standard public registries (Docker Hub, crates.io, GitHub). To use your own mirrors or proxy registries, create a `config/` directory and modify the Dockerfile to COPY your custom configs:

- **apt sources**: Create `config/sources.list` with your mirror URLs
- **cargo registry**: Create `config/cargo-config.toml` with your registry config

### SSH Port

Default SSH port is `2222`. Change in `compose.yml`:

```yaml
ports:
  - "2222:22"  # Change 2222 to your preferred port
```

## Rebuild

To rebuild after updates:

```sh
docker compose down
docker compose build --no-cache
docker compose up -d
```

Your `data/` and `programs/` volumes are preserved.

## KEA Forge Ecosystem

- [ThruScan](https://thruscan.net) — block explorer for the Thru network
- [KEA Wallet](https://keawallet.com) — wallet for the Thru network
- [Faucet](https://faucet.thruscan.net) — get tokens and try it out

## Community

- [Telegram](https://t.me/thru_chat) — join the community chat

## Author

Follow [@_anvme_](https://x.com/_anvme_) on X

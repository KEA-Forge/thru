# Thru

Thru CLI — command-line tool for the [Thru](https://thru.org) network.

## Quick Install

```sh
curl -fsSL https://raw.githubusercontent.com/KEA-Forge/thru/main/install.sh | sh
```

Non-interactive mode (auto-yes to all prompts):

```sh
THRU_NONINTERACTIVE=1 curl -fsSL https://raw.githubusercontent.com/KEA-Forge/thru/main/install.sh | sh
```

The installer will set up:

- **Rust** (via rustup, if not already installed)
- **thru** CLI (`cargo install thru`)
- **buf** (Protobuf tooling)
- **grpcurl** (gRPC debugging tool)
- **RISC-V toolchain + C SDK** (on supported platforms)

## Supported Platforms

### Full Install

Full install includes the Thru CLI, RISC-V toolchain, C SDK, and all developer tools.

| OS | Toolchain | SDK | buf | grpcurl |
|---|---|---|---|---|
| Ubuntu 24.04 | Yes | Yes | Yes | Yes |
| AlmaLinux 10 | Yes | Yes | Yes | Yes |
| Arch Linux | Yes | Yes | Yes | Yes |
| CentOS 10 Stream | Yes | Yes | Yes | Yes |
| Debian 13 (Trixie) | Yes | Yes | Yes | Yes |
| Fedora 42 | Yes | Yes | Yes | Yes |
| Fedora 43 | Yes | Yes | Yes | Yes |
| Fedora 44 | Yes | Yes | Yes | Yes |
| Rocky Linux 10 | Yes | Yes | Yes | Yes |

### CLI Only

These platforms install the Thru CLI and developer tools successfully, but the **RISC-V cross-compiler toolchain** requires glibc >= 2.38 and will not work. You can still use `thru` for all non-compilation tasks.

| OS | thru | buf | grpcurl | Limitation |
|---|---|---|---|---|
| AlmaLinux 9 | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 (has 2.34) |
| CentOS 9 Stream | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 (has 2.34) |
| Debian 11 (Bullseye) | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 (has 2.31) |
| Debian 12 (Bookworm) | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 (has 2.36) |
| openSUSE Leap 15 | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 |
| openSUSE Leap 16 | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 |
| Rocky Linux 8 | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 (has 2.28) |
| Rocky Linux 9 | Yes | Yes | Yes | Toolchain needs glibc >= 2.38 (has 2.34) |
| Alpine Linux | Yes | Yes | Yes | No toolchain (musl libc, no glibc) |

## Requirements

- `curl` (to run the installer)
- `sh` (POSIX shell)
- Internet connection

The installer will automatically install all other dependencies (gcc, make, openssl-dev, pkg-config) using your system's package manager.

## Manual Install

If you prefer to install manually:

```sh
# Install Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

# Install thru
cargo install thru
```

## KEA Forge Ecosystem

- [ThruScan](https://thruscan.net) — block explorer for the Thru network
- [KEA Wallet](https://keawallet.com) — wallet for the Thru network
- [Faucet](https://faucet.thruscan.net) — get tokens and try it out

## Community

- [Telegram](https://t.me/thru_chat) — join the community chat

## Author

Follow [@_anvme_](https://x.com/_anvme_) on X

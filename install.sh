#!/bin/sh
# Thru CLI Installer
# Linux / macOS: curl -fsSL thru.kea.sh | sh
#
# Non-interactive mode (auto-yes to all prompts):
#   THRU_NONINTERACTIVE=1 curl -fsSL thru.kea.sh | sh
#
# Wrapping in { } guards against partial download when piped via curl.
{
set -e

# ── Configuration ─────────────────────────────────────────────────────
THRU_NONINTERACTIVE="${THRU_NONINTERACTIVE:-0}"
BUF_VERSION="1.66.1"

# ── Colors ─────────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# ── Output helpers ─────────────────────────────────────────────────────
say()  { printf "${GREEN}${BOLD}%s${NC}\n" "$1"; }
warn() { printf "${YELLOW}%s${NC}\n" "$1"; }
err()  { printf "${RED}Error: %s${NC}\n" "$1" >&2; exit 1; }

# ── Privilege helper (skip sudo when already root) ───────────────────
if [ "$(id -u)" = "0" ]; then
    SUDO=""
else
    SUDO="sudo"
fi

need_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        err "'$1' is required but not found. Please install it and re-run."
    fi
}

# ── Banner ─────────────────────────────────────────────────────────────
printf "\n"
printf "${CYAN}${BOLD}Thru CLI Installer${NC}\n"
printf "${CYAN}══════════════════════════════════════${NC}\n"
printf "\n"

# ── Detect OS ──────────────────────────────────────────────────────────
OS="unknown"
OS_LABEL="unknown"

case "$(uname -s)" in
    Linux)
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            OS="$ID"
            OS_LABEL="$PRETTY_NAME"
        else
            OS="linux-unknown"
            OS_LABEL="Linux (unknown distro)"
        fi
        ;;
    Darwin)
        OS="macos"
        OS_LABEL="macOS $(sw_vers -productVersion 2>/dev/null || echo '')"
        ;;
    FreeBSD)
        OS="freebsd"
        OS_LABEL="FreeBSD $(freebsd-version 2>/dev/null || uname -r)"
        ;;
    *)
        err "Unsupported operating system: $(uname -s). Use Linux, macOS, or FreeBSD."
        ;;
esac

# ── Detect architecture ───────────────────────────────────────────────
ARCH="unknown"

case "$(uname -m)" in
    x86_64|amd64)   ARCH="x86_64" ;;
    aarch64|arm64)   ARCH="aarch64" ;;
    *)               err "Unsupported architecture: $(uname -m). Thru requires x86_64 or arm64." ;;
esac

printf "  Detected: ${BOLD}%s${NC} (%s)\n\n" "$OS_LABEL" "$ARCH"

# ── Toolchain support check ───────────────────────────────────────────
# The RISC-V cross-compilation toolchain is only available as prebuilt
# binaries for Linux x86_64 and macOS arm64 (Apple Silicon).
TOOLCHAIN_SUPPORTED=false

if [ "$OS" = "macos" ] && [ "$ARCH" = "aarch64" ]; then
    TOOLCHAIN_SUPPORTED=true
elif [ "$OS" != "macos" ] && [ "$OS" != "freebsd" ] && [ "$ARCH" = "x86_64" ]; then
    # Any Linux distro on x86_64
    TOOLCHAIN_SUPPORTED=true
elif [ "$OS" = "freebsd" ] && [ "$ARCH" = "x86_64" ]; then
    # FreeBSD x86_64 — toolchain may work if glibc-compatible
    TOOLCHAIN_SUPPORTED=false
fi

if [ "$TOOLCHAIN_SUPPORTED" = false ]; then
    printf "${YELLOW}${BOLD}════════════════════════════════════════════════════════════${NC}\n"
    printf "${YELLOW}${BOLD}  WARNING: Limited platform support${NC}\n"
    printf "${YELLOW}${BOLD}════════════════════════════════════════════════════════════${NC}\n"
    printf "\n"
    printf "  The thru development toolchain (RISC-V cross-compiler) is\n"
    printf "  ${BOLD}not available${NC} for ${BOLD}%s %s${NC}.\n\n" "$OS_LABEL" "$ARCH"
    printf "  The installer will set up:\n"
    printf "    ${GREEN}+${NC} thru CLI      (account management, queries, deployments)\n"
    printf "    ${GREEN}+${NC} thru C SDK    (header files, architecture-independent)\n"
    printf "\n"
    printf "  ${BOLD}To build programs${NC}, use one of these platforms:\n"
    printf "    - Linux x86_64       (any distro)\n"
    printf "    - macOS Apple Silicon (M1/M2/M3/M4)\n"
    printf "\n"

    if [ "$OS" = "macos" ] && [ "$ARCH" = "x86_64" ]; then
        printf "  ${CYAN}Tip: You appear to be on an Intel Mac. If you have an Apple\n"
        printf "  Silicon Mac, make sure you're not running under Rosetta.${NC}\n\n"
    fi

    printf "${YELLOW}${BOLD}════════════════════════════════════════════════════════════${NC}\n"
    printf "\n"
    printf "Continue with partial install? (Y/n): "
    if [ "$THRU_NONINTERACTIVE" = "1" ]; then
        CONTINUE="Y"; printf "Y (non-interactive)\n"
    else
        read -r CONTINUE < /dev/tty
    fi
    case "$CONTINUE" in
        [Nn]*) printf "\nInstallation cancelled.\n"; exit 0 ;;
    esac
    printf "\n"
fi

# ── Load proxy config (if user has one) ────────────────────────────────
CARGO_REGISTRY=""
GITHUB_PROXY=""

if [ -f "$HOME/.thru/proxy.conf" ]; then
    say "Loading proxy config from ~/.thru/proxy.conf"
    # Source only known variables (security: don't blindly eval)
    CARGO_REGISTRY=$(grep '^CARGO_REGISTRY=' "$HOME/.thru/proxy.conf" 2>/dev/null | cut -d= -f2- || true)
    GITHUB_PROXY=$(grep '^GITHUB_PROXY=' "$HOME/.thru/proxy.conf" 2>/dev/null | cut -d= -f2- || true)
fi

# ── Check: curl ────────────────────────────────────────────────────────
need_cmd curl

# ── Check/install: Rust ────────────────────────────────────────────────
if command -v cargo >/dev/null 2>&1; then
    RUST_VERSION=$(rustc --version 2>/dev/null || echo "unknown")
    say "Rust already installed: $RUST_VERSION"
else
    printf "${YELLOW}Rust is not installed.${NC}\n"
    printf "Rust is required to compile the thru CLI from source.\n\n"
    printf "Install Rust via rustup? (Y/n): "
    if [ "$THRU_NONINTERACTIVE" = "1" ]; then
        INSTALL_RUST="Y"; printf "Y (non-interactive)\n"
    else
        read -r INSTALL_RUST < /dev/tty
    fi
    case "$INSTALL_RUST" in
        [Nn]*)
            err "Rust is required. Install it manually: https://rustup.rs"
            ;;
    esac

    printf "\n"
    say "Installing Rust..."
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y

    # Source cargo environment
    if [ -f "$HOME/.cargo/env" ]; then
        . "$HOME/.cargo/env"
    elif [ -f "$HOME/.cargo/bin/cargo" ]; then
        export PATH="$HOME/.cargo/bin:$PATH"
    fi

    if ! command -v cargo >/dev/null 2>&1; then
        err "Rust installation succeeded but cargo not found in PATH. Restart your shell and re-run."
    fi

    say "Rust installed: $(rustc --version)"
fi

# ── Check/install: gcc + make + OpenSSL dev ──────────────────────────
install_build_tools() {
    warn "Installing build tools (gcc, make, OpenSSL dev, pkg-config)..."
    case "$OS" in
        ubuntu|debian|raspbian|linuxmint|pop)
            $SUDO apt-get update -qq && $SUDO apt-get install -y -qq gcc make pkg-config libssl-dev
            ;;
        fedora)
            $SUDO dnf install -y -q gcc make pkg-config openssl-devel
            ;;
        centos|rhel|rocky|almalinux)
            if command -v dnf >/dev/null 2>&1; then
                $SUDO dnf install -y -q gcc make pkg-config openssl-devel
            else
                $SUDO yum install -y -q gcc make pkgconfig openssl-devel
            fi
            ;;
        arch|manjaro|endeavouros)
            $SUDO pacman -S --noconfirm --needed gcc make pkg-config openssl
            ;;
        alpine)
            $SUDO apk add --quiet gcc make musl-dev pkgconf openssl-dev openssl-libs-static
            ;;
        opensuse*|sles)
            $SUDO zypper -n -q install gcc make pkg-config libopenssl-devel tar gzip
            ;;
        freebsd)
            $SUDO pkg install -y gcc gmake pkgconf openssl
            # FreeBSD base ld (lld) has bugs with Rust proc-macro linking.
            # Configure cargo to use GCC as the linker instead.
            _rust_target=$(rustc --version --verbose 2>/dev/null | grep '^host:' | awk '{print $2}')
            if [ -n "$_rust_target" ]; then
                mkdir -p "$HOME/.cargo"
                printf '[target.%s]\nlinker = "gcc"\n' "$_rust_target" >> "$HOME/.cargo/config.toml"
            fi
            ;;
        macos)
            if ! xcode-select -p >/dev/null 2>&1; then
                warn "Installing Xcode Command Line Tools (includes gcc/make)..."
                xcode-select --install 2>/dev/null || true
                printf "\n${YELLOW}If a dialog appeared, complete the installation and re-run this script.${NC}\n"
                exit 0
            fi
            ;;
        *)
            printf "${YELLOW}Cannot auto-install build tools on %s.${NC}\n" "$OS"
            printf "Please install gcc and make manually, then re-run.\n"
            exit 1
            ;;
    esac
}

if command -v gcc >/dev/null 2>&1 && command -v make >/dev/null 2>&1 \
    && command -v pkg-config >/dev/null 2>&1 \
    && pkg-config --exists openssl 2>/dev/null; then
    say "Build tools found: $(gcc --version | head -n1)"
else
    install_build_tools
    # Verify
    if ! command -v gcc >/dev/null 2>&1; then
        err "gcc installation failed. Please install gcc manually."
    fi
    say "Build tools installed: $(gcc --version | head -n1)"
fi

# ── Install buf (required build dependency) ──────────────────────────
printf "\n"
if command -v buf >/dev/null 2>&1; then
    say "buf already installed: $(buf --version 2>/dev/null)"
else
    say "Installing buf (required to compile thru CLI)..."
    BUF_OS=""
    BUF_ARCH=""
    case "$OS" in
        macos)   BUF_OS="Darwin" ;;
        freebsd) BUF_OS="Linux" ;;  # No FreeBSD binary; Linux binary via compat layer
        *)       BUF_OS="Linux" ;;
    esac
    case "$ARCH" in
        x86_64)  BUF_ARCH="x86_64" ;;
        aarch64) BUF_ARCH="arm64" ;;
    esac

    BUF_URL="https://github.com/bufbuild/buf/releases/download/v${BUF_VERSION}/buf-${BUF_OS}-${BUF_ARCH}"
    if [ -n "$GITHUB_PROXY" ]; then
        BUF_URL="${GITHUB_PROXY}/bufbuild/buf/releases/download/v${BUF_VERSION}/buf-${BUF_OS}-${BUF_ARCH}"
    fi

    INSTALL_DIR="$HOME/.local/bin"
    mkdir -p "$INSTALL_DIR"
    curl -sSL "$BUF_URL" -o "$INSTALL_DIR/buf"
    chmod +x "$INSTALL_DIR/buf"

    # Ensure ~/.local/bin is in PATH
    case ":$PATH:" in
        *":$INSTALL_DIR:"*) ;;
        *) export PATH="$INSTALL_DIR:$PATH" ;;
    esac

    if ! command -v buf >/dev/null 2>&1; then
        err "buf installation failed. It is required to compile thru CLI."
    fi
    say "buf installed: $(buf --version 2>/dev/null || echo v${BUF_VERSION})"
fi

# ── Install thru CLI ──────────────────────────────────────────────────
printf "\n"
say "Installing thru CLI..."

if [ -n "$CARGO_REGISTRY" ]; then
    # Use custom registry if configured
    mkdir -p "$HOME/.cargo"
    printf '[source.crates-io]\nreplace-with = "custom"\n\n[source.custom]\nregistry = "%s"\n' \
        "$CARGO_REGISTRY" > "$HOME/.cargo/config.toml.thru-backup"
    warn "Using custom cargo registry: $CARGO_REGISTRY"
fi

cargo install thru

say "thru CLI installed: $(thru --version 2>/dev/null || echo 'installed')"

# ── Install toolchain + SDK ────────────────────────────────────────────
printf "\n"

if [ "$TOOLCHAIN_SUPPORTED" = true ]; then
    say "Installing thru development toolchain..."
    printf "  This downloads the RISC-V cross-compilation toolchain.\n"
    printf "  Size: ~1.1 GB (Linux) / ~127 MB (macOS)\n\n"

    TOOLCHAIN_OK=false
    for i in 1 2 3; do
        if thru dev toolchain install; then
            TOOLCHAIN_OK=true
            break
        else
            if [ "$i" -lt 3 ]; then
                warn "Attempt $i failed, retrying in 10s..."
                sleep 10
            fi
        fi
    done

    if [ "$TOOLCHAIN_OK" = false ]; then
        warn "Toolchain installation failed after 3 attempts."
        warn "You can retry later: thru dev toolchain install"
    else
        say "Toolchain installed successfully"
    fi

    printf "\n"
    say "Installing thru C SDK..."
    if thru dev sdk install c; then
        say "C SDK installed"
    else
        warn "C SDK build failed (toolchain may not work on this platform)."
        warn "You can retry later: thru dev sdk install c"
    fi
else
    say "Installing thru C SDK..."
    printf "  (SDK headers are architecture-independent)\n"
    if thru dev sdk install c; then
        say "C SDK installed"
    else
        warn "C SDK build failed (toolchain may not work on this platform)."
        warn "You can retry later: thru dev sdk install c"
    fi

    printf "\n"
    printf "  ${CYAN}Reminder: To build programs, you need the toolchain.${NC}\n"
    printf "  ${CYAN}Supported platforms: Linux x86_64 or macOS Apple Silicon.${NC}\n"
fi

# ── Verify ─────────────────────────────────────────────────────────────
printf "\n"
say "Verifying installation..."
thru --version

# ── Optional tools ─────────────────────────────────────────────────────
printf "\n"
printf "${CYAN}${BOLD}Optional Tools${NC}\n"
printf "${CYAN}══════════════════════════════════════${NC}\n"
printf "\n"

# buf is already installed above (required build dependency)
BUF_INSTALLED=true

# ── Optional: grpcurl ──────────────────────────────────────────────────
printf "\n"
GRPCURL_INSTALLED=false

if command -v grpcurl >/dev/null 2>&1; then
    say "grpcurl already installed: $(grpcurl --version 2>&1 | head -n1)"
    GRPCURL_INSTALLED=true
else
    printf "${BOLD}grpcurl${NC} — gRPC debugging tool\n"
    printf "\n"
    printf "  ${CYAN}What:${NC}  Command-line tool to interact with gRPC servers (like curl for gRPC)\n"
    printf "  ${CYAN}When:${NC}  Useful for debugging and inspecting thru node endpoints\n"
    printf "\n"
    printf "  ${CYAN}Examples:${NC}\n"
    printf "    \$ grpcurl grpc.alphanet.thruput.org:443 list\n"
    printf "      -> lists all available gRPC services on alphanet\n"
    printf "\n"
    printf "    \$ grpcurl grpc.alphanet.thruput.org:443 thru.node.v1.NodeService/GetStatus\n"
    printf "      -> check node status\n"
    printf "\n"
    printf "    \$ grpcurl -plaintext localhost:50051 describe\n"
    printf "      -> inspect your local node's gRPC API\n"
    printf "\n"
    printf "Install grpcurl? (Y/n): "
    if [ "$THRU_NONINTERACTIVE" = "1" ]; then
        INSTALL_GRPCURL="Y"; printf "Y (non-interactive)\n"
    else
        read -r INSTALL_GRPCURL < /dev/tty
    fi
    case "$INSTALL_GRPCURL" in
        [Nn]*) printf "  Skipped. Install later: https://github.com/fullstorydev/grpcurl\n\n" ;;
        *)
            warn "Fetching latest grpcurl release..."
            GRPCURL_VERSION=$(curl -sS https://api.github.com/repos/fullstorydev/grpcurl/releases/latest | \
                grep '"tag_name"' | sed 's/.*"v\([^"]*\)".*/\1/')

            if [ -z "$GRPCURL_VERSION" ]; then
                warn "Could not determine latest grpcurl version. Skipping."
            else
                GRPCURL_OS=""
                GRPCURL_ARCH=""
                GRPCURL_EXT="tar.gz"

                case "$OS" in
                    macos) GRPCURL_OS="osx" ;;
                    *)     GRPCURL_OS="linux" ;;
                esac
                case "$ARCH" in
                    x86_64)  GRPCURL_ARCH="x86_64" ;;
                    aarch64) GRPCURL_ARCH="arm64" ;;
                esac

                GRPCURL_FILE="grpcurl_${GRPCURL_VERSION}_${GRPCURL_OS}_${GRPCURL_ARCH}.${GRPCURL_EXT}"
                GRPCURL_URL="https://github.com/fullstorydev/grpcurl/releases/download/v${GRPCURL_VERSION}/${GRPCURL_FILE}"
                if [ -n "$GITHUB_PROXY" ]; then
                    GRPCURL_URL="${GITHUB_PROXY}/fullstorydev/grpcurl/releases/download/v${GRPCURL_VERSION}/${GRPCURL_FILE}"
                fi

                warn "Downloading grpcurl v${GRPCURL_VERSION}..."
                INSTALL_DIR="$HOME/.local/bin"
                mkdir -p "$INSTALL_DIR"
                curl -sSL "$GRPCURL_URL" | tar xz -C "$INSTALL_DIR" grpcurl
                chmod +x "$INSTALL_DIR/grpcurl"

                # Ensure ~/.local/bin is in PATH
                case ":$PATH:" in
                    *":$INSTALL_DIR:"*) ;;
                    *)
                        export PATH="$INSTALL_DIR:$PATH"
                        warn "Added $INSTALL_DIR to PATH for this session."
                        ;;
                esac

                say "grpcurl installed: $(grpcurl --version 2>&1 | head -n1)"
                GRPCURL_INSTALLED=true
            fi
            ;;
    esac
fi

# ── Summary ────────────────────────────────────────────────────────────
printf "\n"
printf "${GREEN}${BOLD}══════════════════════════════════════════════${NC}\n"
printf "${GREEN}${BOLD}  Thru CLI installed successfully!${NC}\n"
printf "${GREEN}${BOLD}══════════════════════════════════════════════${NC}\n"
printf "\n"
printf "  ${BOLD}Installed:${NC}\n"
printf "    ${GREEN}+${NC} thru CLI        $(thru --version 2>/dev/null || echo '')\n"

if [ "$TOOLCHAIN_SUPPORTED" = true ]; then
    printf "    ${GREEN}+${NC} Toolchain       (RISC-V cross-compiler)\n"
fi

printf "    ${GREEN}+${NC} C SDK           (headers + build scripts)\n"

if [ "$BUF_INSTALLED" = true ]; then
    printf "    ${GREEN}+${NC} buf             $(buf --version 2>/dev/null || echo '')\n"
fi
if [ "$GRPCURL_INSTALLED" = true ]; then
    printf "    ${GREEN}+${NC} grpcurl         $(grpcurl --version 2>&1 | head -n1 || echo '')\n"
fi

if [ "$TOOLCHAIN_SUPPORTED" = false ]; then
    printf "\n"
    printf "  ${YELLOW}Note: Toolchain not installed (unsupported platform).${NC}\n"
    printf "  ${YELLOW}Build programs on Linux x86_64 or macOS Apple Silicon.${NC}\n"
fi

printf "\n"
printf "  ${BOLD}Get started:${NC}\n"
printf "    \$ thru --help\n"
printf "    \$ thru dev program new my-program\n"
printf "\n"
printf "  ${BOLD}Update later:${NC}\n"
printf "    \$ cargo install thru\n"
printf "\n"

# Check if ~/.local/bin or ~/.cargo/bin need to be added to PATH permanently
NEED_PATH_HINT=false
case ":$PATH:" in
    *":$HOME/.cargo/bin:"*) ;;
    *) NEED_PATH_HINT=true ;;
esac

if [ "$NEED_PATH_HINT" = true ]; then
    printf "  ${YELLOW}Don't forget to add cargo to your PATH:${NC}\n"
    printf "    ${BOLD}source \$HOME/.cargo/env${NC}\n"
    printf "\n"
fi

printf "  ${BOLD}KEA Forge Ecosystem:${NC}\n"
printf "    ThruScan (explorer)   https://thruscan.net\n"
printf "    KEA Wallet            https://keawallet.com\n"
printf "    Faucet                https://faucet.thruscan.net\n"
printf "\n"
printf "  ${BOLD}Community:${NC}  https://t.me/thru_chat\n"
printf "  ${BOLD}Author:${NC}     https://x.com/_anvme_\n"
printf "\n"

} # End of { } wrapper — protects against partial curl download

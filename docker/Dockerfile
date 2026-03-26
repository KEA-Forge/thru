FROM rust:1.94-trixie

ARG BUF_VERSION=1.66.1

# ── System dependencies ──────────────────────────────────────────────

RUN apt-get update && apt-get install -y \
    gcc make openssh-server sudo \
    git jq vim tmux htop \
    curl wget zip unzip \
    iputils-ping dnsutils \
    && rm -rf /var/lib/apt/lists/*

# ── SSH server ───────────────────────────────────────────────────────

RUN mkdir -p /run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config

EXPOSE 22

# ── Create thru user ────────────────────────────────────────────────

RUN useradd -m -s /bin/bash thru && \
    echo "thru ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/thru && \
    mkdir -p /home/thru/.ssh && chmod 700 /home/thru/.ssh && \
    chown -R thru:thru /home/thru/.ssh

# buf (required by thru-grpc-client for protobuf compilation)
RUN curl -sSL "https://github.com/bufbuild/buf/releases/download/v${BUF_VERSION}/buf-Linux-x86_64" \
      -o /usr/local/bin/buf && chmod +x /usr/local/bin/buf

# grpcurl (gRPC debugging — thru nodes use gRPC)
RUN GRPCURL_VERSION=$(curl -s https://api.github.com/repos/fullstorydev/grpcurl/releases/latest | grep -oP '"tag_name":\s*"v\K[^"]+') && \
    curl -sSL "https://github.com/fullstorydev/grpcurl/releases/download/v${GRPCURL_VERSION}/grpcurl_${GRPCURL_VERSION}_linux_amd64.deb" \
      -o /tmp/grpcurl.deb && \
    curl -sSL "https://github.com/fullstorydev/grpcurl/releases/download/v${GRPCURL_VERSION}/grpcurl_${GRPCURL_VERSION}_checksums.txt" \
      -o /tmp/checksums.txt && \
    EXPECTED=$(grep "linux_amd64.deb" /tmp/checksums.txt | awk '{print $1}') && \
    ACTUAL=$(sha256sum /tmp/grpcurl.deb | awk '{print $1}') && \
    [ "$EXPECTED" = "$ACTUAL" ] && echo "grpcurl checksum OK" || (echo "CHECKSUM MISMATCH" && exit 1) && \
    dpkg -i /tmp/grpcurl.deb && \
    rm -f /tmp/grpcurl.deb /tmp/checksums.txt

# ── Install thru + toolchain + SDK ───────────────────────────────────

RUN cargo install thru

RUN for i in 1 2 3; do \
      thru dev toolchain install && break || \
      echo "Attempt $i failed, retrying in 10s..." && sleep 10; \
    done

RUN thru dev sdk install c

RUN thru --version

# Copy toolchain + SDK to thru user home (built as root, needs to be available for thru user)
RUN cp -r /root/.thru /home/thru/.thru && \
    chown -R thru:thru /home/thru/.thru

# ── VPS-like runtime ─────────────────────────────────────────────────

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]

# Tempo Node Installation Guide

Step-by-step guide to setting up a Tempo RPC/Follower node on Ubuntu.

## Prerequisites

### System Requirements

```
OS: Ubuntu 22.04 or 24.04 LTS
CPU: 8+ cores (12+ recommended)
RAM: 32GB minimum (48GB+ recommended)
Storage: 500GB+ NVMe SSD
Network: 100Mbps+ (1Gbps recommended)
```

### Required Tools

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Install dependencies
sudo apt install -y curl git build-essential pkg-config libssl-dev

# Install Foundry (for cast command)
curl -L https://foundry.paradigm.xyz | bash
source ~/.bashrc
foundryup
```

## Installation Methods

### Method 1: Pre-built Binary (Recommended)

```bash
# Install Tempo
curl -L https://tempo.xyz/install | bash

# Add to PATH (if not automatic)
export PATH="$HOME/.tempo/bin:$PATH"
echo 'export PATH="$HOME/.tempo/bin:$PATH"' >> ~/.bashrc

# Verify installation
tempo --version
```

### Method 2: Build from Source

```bash
# Install Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source $HOME/.cargo/env

# Clone and build
git clone https://github.com/tempoxyz/tempo.git
cd tempo
git checkout v1.4.0  # Use latest stable version
cargo build --release --bin tempo

# Install
sudo cp target/release/tempo /usr/local/bin/
tempo --version
```

### Method 3: Docker

```bash
# Pull image
docker pull ghcr.io/tempoxyz/tempo:latest

# Run
docker run -d \
  --name tempo \
  -p 8545:8545 \
  -p 30303:30303 \
  -v ~/.tempo:/root/.tempo \
  ghcr.io/tempoxyz/tempo:latest \
  node --chain moderato --follow --http
```

## Initial Setup

### 1. Create Directories

```bash
mkdir -p ~/.tempo/data
mkdir -p ~/tempo
```

### 2. Download Snapshot

Syncing from genesis takes days. Use a snapshot:

```bash
# Automatic download (recommended)
tempo download --chain moderato

# Or manual download
cd ~/.tempo/data
curl -L https://snapshots.tempoxyz.dev/moderato/latest.tar.lz4 | lz4 -d | tar -xf -
```

### 3. Configure Firewall

```bash
# Allow P2P port
sudo ufw allow 30303/tcp
sudo ufw allow 30303/udp

# Allow RPC (optional, only if external access needed)
sudo ufw allow 8545/tcp

# Enable firewall
sudo ufw enable
sudo ufw status
```

## Running the Node

### Manual Start (Testing)

```bash
tempo node \
  --chain moderato \
  --datadir ~/.tempo/data \
  --follow \
  --port 30303 \
  --discovery.addr 0.0.0.0 \
  --discovery.port 30303 \
  --http \
  --http.addr 0.0.0.0 \
  --http.port 8545 \
  --http.api eth,net,web3,txpool,trace \
  --metrics 9000
```

### Systemd Service (Production)

```bash
# Create service file
sudo tee /etc/systemd/system/tempo.service > /dev/null <<EOF
[Unit]
Description=Tempo RPC Node
After=network.target
Wants=network.target

[Service]
Type=simple
User=root
Group=root
Environment=RUST_LOG=info
WorkingDirectory=/root/tempo
ExecStart=/root/.tempo/bin/tempo node \\
  --chain moderato \\
  --datadir /root/.tempo/data \\
  --follow \\
  --port 30303 \\
  --discovery.addr 0.0.0.0 \\
  --discovery.port 30303 \\
  --http \\
  --http.addr 0.0.0.0 \\
  --http.port 8545 \\
  --http.api eth,net,web3,txpool,trace \\
  --metrics 9000
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal
SyslogIdentifier=tempo
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
EOF

# Start service
sudo systemctl daemon-reload
sudo systemctl enable tempo
sudo systemctl start tempo

# Check status
sudo systemctl status tempo
```

### Verify Node is Running

```bash
# Check service status
sudo systemctl status tempo

# View logs
journalctl -u tempo -f

# Check RPC is responding
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","id":1}' \
  http://localhost:8545

# Check sync status
cast block-number --rpc-url http://localhost:8545
```

## Upgrading

```bash
# Stop service
sudo systemctl stop tempo

# If using pre-built binary
curl -L https://tempo.xyz/install | bash

# If building from source
cd ~/tempo
git fetch --all --tags
git checkout v1.4.0  # New version
cargo build --release --bin tempo
sudo cp target/release/tempo /root/.tempo/bin/tempo

# Verify version
tempo --version

# Start service
sudo systemctl start tempo
journalctl -u tempo -f
```

## Configuration Options

| Flag | Description | Default |
|------|-------------|---------|
| `--chain` | Network (moderato, mainnet) | Required |
| `--datadir` | Data directory | ~/.tempo |
| `--follow` | Follow consensus via RPC | Required for sync |
| `--http` | Enable HTTP RPC | Disabled |
| `--http.addr` | RPC bind address | 127.0.0.1 |
| `--http.port` | RPC port | 8545 |
| `--http.api` | Enabled RPC modules | eth,net,web3 |
| `--port` | P2P port | 30303 |
| `--metrics` | Prometheus metrics port | Disabled |

## Next Steps

1. Set up monitoring — See `scripts/sync-check.sh`
2. Configure Telegram alerts — See `scripts/telegram-alert.sh`
3. Review common issues — See [TROUBLESHOOTING.md](TROUBLESHOOTING.md)

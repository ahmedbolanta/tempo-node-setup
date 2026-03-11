# Tempo Node Setup

A comprehensive guide and scripts for running a [Tempo](https://tempo.xyz) RPC/Follower node on the Moderato testnet, based on hands-on experience operating a node from January–February 2026.

## Overview

This repo documents my experience running a Tempo RPC node on a Hetzner VPS (48GB RAM, 12 vCPU, 1TB NVMe). It includes installation guides, systemd service files, monitoring scripts, and troubleshooting notes from real-world operation.

**Node operation period:** January – February 2026  
**Versions tested:** v1.0.0-rc.3 → v1.0.0-rc.5 → v1.1.1 → v1.1.4 → v1.3.1  
**Network:** Moderato testnet

## Contents

```
tempo-node-setup/
├── README.md                    # This file
├── INSTALL.md                   # Step-by-step installation guide
├── TROUBLESHOOTING.md           # Common issues and solutions
├── scripts/
│   ├── tempo.service            # Systemd service file
│   ├── sync-check.sh            # Node sync status checker
│   └── telegram-alert.sh        # Telegram alerting script
└── docs/
    └── BUGS-REPORTED.md         # GitHub issues filed during operation
```

## Quick Start

### Prerequisites

- Ubuntu 22.04+ (tested on 24.04)
- 8+ CPU cores
- 32GB+ RAM (48GB recommended)
- 500GB+ NVMe SSD
- Stable internet connection

### Installation

```bash
# Install Tempo via pre-built binary
curl -L https://tempo.xyz/install | bash
tempo --version

# Download snapshot (speeds up initial sync significantly)
tempo download --chain moderato

# Start node
tempo node \
  --chain moderato \
  --datadir ~/.tempo/data \
  --follow \
  --http --http.addr 0.0.0.0 --http.port 8545 \
  --http.api eth,net,web3,txpool,trace
```

See [INSTALL.md](INSTALL.md) for detailed instructions including systemd setup.

## Systemd Service

```bash
# Copy service file
sudo cp scripts/tempo.service /etc/systemd/system/

# Enable and start
sudo systemctl daemon-reload
sudo systemctl enable tempo
sudo systemctl start tempo

# Check status
sudo systemctl status tempo
journalctl -u tempo -f
```

## Useful Commands

```bash
# Check sync status
cast block-number --rpc-url http://localhost:8545

# Check if syncing
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_syncing","params":[],"id":1}' \
  http://localhost:8545

# Compare with public RPC
cast block-number --rpc-url https://rpc.moderato.tempo.xyz

# View logs
journalctl -u tempo -f

# Restart service
sudo systemctl restart tempo
```

## Hardware Recommendations

| Component | Minimum | Recommended |
|-----------|---------|-------------|
| CPU | 8 cores | 12+ cores |
| RAM | 32 GB | 48-64 GB |
| Storage | 500 GB NVMe | 1 TB NVMe |
| Network | 100 Mbps | 1 Gbps |

### VPS Providers Tested

| Provider | Model | Specs | Monthly | Notes |
|----------|-------|-------|---------|-------|
| Contabo | VPS L | 12 vCPU, 48GB, 1TB | ~€35 | Good value, used for testnet |
| Hetzner | AX52 | 8c/16t, 64GB, 2x512GB NVMe | ~€58 | Better for mainnet |

## Issues Encountered

During operation, I encountered recurring gas validation errors at multiple block heights. These were documented via GitHub issues:

| Issue | Block | Version | Status |
|-------|-------|---------|--------|
| Gas validation mismatch | 301,479 | rc.3 | Filed |
| Gas validation mismatch | 4,943,007 | v1.1.4 | Filed |
| Recurring sync failures | 6,031,548+ | v1.3.1 | Filed |

See [BUGS-REPORTED.md](docs/BUGS-REPORTED.md) for full details.

## Monitoring

The repo includes scripts for:

- **sync-check.sh** — Comprehensive sync status report
- **telegram-alert.sh** — Send alerts via Telegram bot

These integrate with Prometheus/Grafana for full observability.

## Validator Keys

If you plan to run a validator (permissioned), backup your keys:

```bash
# View keys
cat ~/.tempo/validator-keys/private_key.json

# Backup
cp ~/.tempo/validator-keys/private_key.json ~/validator_key_backup.json
```

**Important:** Validator keys are your permanent identity. Keep them secure and backed up.

## Version History

| Version | Date | Notes |
|---------|------|-------|
| v1.0.0-rc.3 | Jan 2026 | Initial install, gas bug at block 301,479 |
| v1.0.0-rc.5 | Jan 2026 | Attempted fix, same issues |
| v1.1.1 | Feb 2026 | Moderato testnet |
| v1.1.4 | Feb 2026 | Gas bug at block 4,943,007 |
| v1.3.1 | Feb 2026 | Final version before shutdown |
| v1.4.0 | Mar 2026 | T1C network upgrade (required) |

## Lessons Learned

1. **Snapshot sync is essential** — Syncing from genesis takes forever
2. **Gas validation bugs are network issues** — Not your node's fault
3. **File GitHub issues** — Helps the team and documents your contribution
4. **Backup validator keys** — They're portable and permanent
5. **Monitor actively** — Telegram alerts catch issues early

## Resources

- [Tempo Documentation](https://docs.tempo.xyz)
- [Tempo GitHub](https://github.com/tempoxyz/tempo)
- [Moderato Testnet RPC](https://rpc.moderato.tempo.xyz)
- [Snapshots](https://snapshots.tempoxyz.dev)

## License

MIT

## Author

Ahmed ([@ahmedbolanta](https://twitter.com/ahmedbolanta))

---

Built from real-world experience running Tempo nodes on Moderato testnet.

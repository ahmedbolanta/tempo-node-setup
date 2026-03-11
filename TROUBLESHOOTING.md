# Troubleshooting Guide

Common issues encountered while running a Tempo node and how to resolve them.

## Connection Issues

### "Connection reset by peer (os error 104)"

```
Error: execution node failed
Caused by:
   0: failed launching execution node
   1: IO error: Connection reset by peer (os error 104)
```

**Cause:** WebSocket connection to consensus RPC was rejected.

**Solutions:**
1. Check if Tempo's RPC is accessible:
   ```bash
   curl -I https://rpc.moderato.tempo.xyz
   ```
2. Wait and retry — RPC may be overloaded
3. Check your firewall isn't blocking outbound connections

### "0 peers connected"

**Cause:** P2P discovery not working or port blocked.

**Solutions:**
1. Open P2P ports:
   ```bash
   sudo ufw allow 30303/tcp
   sudo ufw allow 30303/udp
   ```
2. Check discovery flags in your config:
   ```
   --discovery.addr 0.0.0.0
   --discovery.port 30303
   ```
3. Note: `--follow` mode may show low peer count — this is normal since you're following consensus via RPC, not P2P consensus.

## Sync Issues

### Node Stuck at Same Block

**Symptoms:**
- RPC returns same block number for hours
- Logs show "Status ... checkpoint=X" repeating
- No "Importing block" messages

**Cause:** Usually a gas validation error at a specific block.

**Diagnosis:**
```bash
# Check for validation errors
journalctl -u tempo --since "1 hour ago" | grep -E "validation error|gas.*mismatch|bad_block"

# Check current vs expected block
cast block-number --rpc-url http://localhost:8545
cast block-number --rpc-url https://rpc.moderato.tempo.xyz
```

**Solutions:**
1. This is usually a network bug, not your node
2. Check GitHub issues for known problems
3. Wait for a new release that fixes it
4. File a bug report with logs

### Gas Validation Mismatch

```
ERROR Stage encountered a validation error: block gas used mismatch: 
got 2970646, expected 2968546
stage=Execution bad_block=301479
```

**Cause:** Your node's execution differs from what validators signed. This is a network-level issue.

**Solutions:**
1. This is NOT your fault — it's a testnet bug
2. Try upgrading to the latest version
3. File a GitHub issue with:
   - Block number
   - Error message
   - Tempo version
   - Your environment

### Unwind Loop

**Symptoms:**
- Node syncs to block X
- Hits validation error
- Rewinds to earlier block
- Tries again, same result
- Infinite loop

**Solutions:**
1. Check if the block is known-bad on GitHub
2. Wait for network fix or new release
3. You can't skip bad blocks — must wait for fix

## RPC Issues

### RPC Not Responding

```bash
# Test RPC
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","id":1}' \
  http://localhost:8545
```

**If no response:**
1. Check service is running: `systemctl status tempo`
2. Check RPC is enabled in flags: `--http --http.port 8545`
3. Check binding address: `--http.addr 0.0.0.0` for external access
4. Check firewall: `sudo ufw status`

### "Method not found"

```json
{"jsonrpc":"2.0","id":1,"error":{"code":-32601,"message":"Method not found"}}
```

**Cause:** RPC method not enabled.

**Solution:** Add the module to `--http.api`:
```
--http.api eth,net,web3,txpool,trace,tempo,consensus
```

## Resource Issues

### Out of Memory

**Symptoms:**
- Node crashes or gets killed
- `dmesg | grep -i "out of memory"` shows OOM kills

**Solutions:**
1. Increase RAM (48GB+ recommended)
2. Add swap space:
   ```bash
   sudo fallocate -l 16G /swapfile
   sudo chmod 600 /swapfile
   sudo mkswap /swapfile
   sudo swapon /swapfile
   echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
   ```
3. Reduce other services on the VPS

### Disk Full

```bash
# Check disk usage
df -h

# Check Tempo data size
du -sh ~/.tempo/
```

**Solutions:**
1. Prune old data if supported
2. Expand disk
3. Move to larger storage

## Service Issues

### Service Won't Start

```bash
# Check detailed status
systemctl status tempo -l

# Check logs for errors
journalctl -u tempo -n 100 --no-pager
```

**Common causes:**
1. Binary not found — check `ExecStart` path
2. Permission denied — check file permissions
3. Port already in use — another service using 8545 or 30303
4. Config file error — check TOML syntax if using config file

### Service Keeps Restarting

**Check logs:**
```bash
journalctl -u tempo -f
```

**Common causes:**
1. Crash on startup (missing dependencies, bad config)
2. Network issues (can't reach consensus RPC)
3. Resource exhaustion (OOM)

## Upgrade Issues

### Incompatible Database

After upgrade, if you see database errors:

```bash
# Backup current data
cp -r ~/.tempo/data ~/.tempo/data.backup

# Try resyncing from snapshot
rm -rf ~/.tempo/data/*
tempo download --chain moderato
```

### Wrong Version

Always verify version after upgrade:
```bash
tempo --version

# Check which binary is being used
which tempo
```

## Getting Help

1. **Check GitHub Issues:** https://github.com/tempoxyz/tempo/issues
2. **File a Bug Report:** Include version, logs, environment
3. **Discord:** Join Tempo's Discord for community support

## Filing Good Bug Reports

Include:
- Tempo version (`tempo --version`)
- OS and hardware specs
- Full error message
- Steps to reproduce
- Relevant logs

Example:
```markdown
## Environment
- Version: v1.3.1 (202f2ee)
- Network: Moderato testnet
- OS: Ubuntu 24.04, 48GB RAM

## Error
Stage encountered a validation error: block gas used mismatch

## Steps
1. Start node with --follow
2. Sync to block 6,033,686
3. Node fails and unwinds

## Logs
[paste relevant logs]
```

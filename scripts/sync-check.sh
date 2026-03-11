#!/bin/bash

# ============================================================================
# Tempo Sync Status Check
# ============================================================================
# Comprehensive sync status report for Tempo nodes
# Shows service status, sync progress, peer connectivity, and errors
#
# Usage: ./sync-check.sh
#
# Author: Ahmed (@ahmedbolanta)
# ============================================================================

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
RPC_URL="http://localhost:8545"
PUBLIC_RPC="https://rpc.moderato.tempo.xyz"
SERVICE_NAME="tempo"

echo "=========================================="
echo -e "${CYAN}TEMPO SYNC STATUS CHECK${NC}"
echo "Date: $(date)"
echo "=========================================="

# Service Status
echo ""
echo -e "${YELLOW}=== SERVICE STATUS ===${NC}"
SERVICE_STATUS=$(systemctl is-active $SERVICE_NAME 2>/dev/null)
if [ "$SERVICE_STATUS" = "active" ]; then
    echo -e "${GREEN}✅ Service: $SERVICE_STATUS${NC}"
    STARTED=$(systemctl show $SERVICE_NAME --property=ActiveEnterTimestamp | cut -d'=' -f2)
    echo "Started: $STARTED"
else
    echo -e "${RED}❌ Service: $SERVICE_STATUS${NC}"
fi

# RPC Status
echo ""
echo -e "${YELLOW}=== RPC STATUS ===${NC}"
RPC_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" \
    --data '{"jsonrpc":"2.0","method":"eth_blockNumber","id":1}' \
    $RPC_URL 2>/dev/null)

if [ -n "$RPC_RESPONSE" ] && echo "$RPC_RESPONSE" | grep -q "result"; then
    echo -e "${GREEN}✅ RPC is responding${NC}"
    
    # Get local block number
    LOCAL_HEX=$(echo "$RPC_RESPONSE" | grep -o '"result":"[^"]*"' | cut -d'"' -f4)
    LOCAL_BLOCK=$((LOCAL_HEX))
    echo "Local Block: $LOCAL_BLOCK"
    
    # Get public RPC block
    PUBLIC_RESPONSE=$(curl -s -X POST -H "Content-Type: application/json" \
        --data '{"jsonrpc":"2.0","method":"eth_blockNumber","id":1}' \
        $PUBLIC_RPC 2>/dev/null)
    
    if [ -n "$PUBLIC_RESPONSE" ]; then
        PUBLIC_HEX=$(echo "$PUBLIC_RESPONSE" | grep -o '"result":"[^"]*"' | cut -d'"' -f4)
        PUBLIC_BLOCK=$((PUBLIC_HEX))
        echo "Network Block: $PUBLIC_BLOCK"
        
        # Calculate difference
        DIFF=$((PUBLIC_BLOCK - LOCAL_BLOCK))
        if [ $DIFF -eq 0 ]; then
            echo -e "${GREEN}✅ Fully synced!${NC}"
        elif [ $DIFF -lt 100 ]; then
            echo -e "${GREEN}✅ Nearly synced (${DIFF} blocks behind)${NC}"
        elif [ $DIFF -lt 1000 ]; then
            echo -e "${YELLOW}⚠️ Syncing... (${DIFF} blocks behind)${NC}"
        else
            echo -e "${RED}❌ Far behind (${DIFF} blocks)${NC}"
        fi
    fi
else
    echo -e "${RED}❌ RPC not responding${NC}"
fi

# Sync Details
echo ""
echo -e "${YELLOW}=== SYNC DETAILS ===${NC}"
SYNC_STATUS=$(curl -s -X POST -H "Content-Type: application/json" \
    --data '{"jsonrpc":"2.0","method":"eth_syncing","params":[],"id":1}' \
    $RPC_URL 2>/dev/null)

if echo "$SYNC_STATUS" | grep -q '"result":false'; then
    echo -e "${GREEN}✅ Not syncing (fully synced or idle)${NC}"
elif echo "$SYNC_STATUS" | grep -q "currentBlock"; then
    CURRENT=$(echo "$SYNC_STATUS" | grep -o '"currentBlock":"[^"]*"' | cut -d'"' -f4)
    HIGHEST=$(echo "$SYNC_STATUS" | grep -o '"highestBlock":"[^"]*"' | cut -d'"' -f4)
    echo "Current: $((CURRENT))"
    echo "Highest: $((HIGHEST))"
fi

# Recent Activity
echo ""
echo -e "${YELLOW}=== RECENT ACTIVITY (Last 2 minutes) ===${NC}"
LOG_LINES=$(journalctl -u $SERVICE_NAME --since "2 minutes ago" --no-pager 2>/dev/null | wc -l)
echo "Log lines in last 2 min: $LOG_LINES"
if [ $LOG_LINES -gt 10 ]; then
    echo -e "${GREEN}✅ High activity${NC}"
elif [ $LOG_LINES -gt 0 ]; then
    echo -e "${YELLOW}⚠️ Low activity${NC}"
else
    echo -e "${RED}❌ No activity${NC}"
fi

# Live Block Reception
echo ""
echo -e "${YELLOW}=== LIVE BLOCK RECEPTION (Last 1 minute) ===${NC}"
BLOCKS_RECEIVED=$(journalctl -u $SERVICE_NAME --since "1 minute ago" --no-pager 2>/dev/null | grep -c "Received")
echo "Blocks received in last minute: $BLOCKS_RECEIVED"
if [ $BLOCKS_RECEIVED -gt 0 ]; then
    echo -e "${GREEN}✅ Receiving live blocks${NC}"
    LATEST=$(journalctl -u $SERVICE_NAME --since "1 minute ago" --no-pager 2>/dev/null | grep "Received" | tail -1 | grep -oE "block=[0-9]+" | cut -d'=' -f2)
    [ -n "$LATEST" ] && echo "Latest block received: $LATEST"
else
    echo -e "${YELLOW}⚠️ No blocks received recently${NC}"
fi

# Error Check
echo ""
echo -e "${YELLOW}=== ERROR CHECK (Last 5 minutes) ===${NC}"
ERRORS=$(journalctl -u $SERVICE_NAME --since "5 minutes ago" --no-pager 2>/dev/null | grep -iE "error|failed|mismatch" | wc -l)
if [ $ERRORS -eq 0 ]; then
    echo -e "${GREEN}✅ No errors in last 5 minutes${NC}"
else
    echo -e "${RED}❌ Found $ERRORS error(s)${NC}"
    echo "Recent errors:"
    journalctl -u $SERVICE_NAME --since "5 minutes ago" --no-pager 2>/dev/null | grep -iE "error|failed|mismatch" | tail -3
fi

# Peer Connectivity
echo ""
echo -e "${YELLOW}=== PEER CONNECTIVITY ===${NC}"
PEERS=$(journalctl -u $SERVICE_NAME --since "1 minute ago" --no-pager 2>/dev/null | grep -oE "connected_peers=[0-9]+" | tail -1 | cut -d'=' -f2)
if [ -n "$PEERS" ]; then
    echo "Connected peers: $PEERS"
    if [ $PEERS -gt 5 ]; then
        echo -e "${GREEN}✅ Good connectivity${NC}"
    elif [ $PEERS -gt 0 ]; then
        echo -e "${YELLOW}⚠️ Low peer count${NC}"
    else
        echo -e "${RED}❌ No peers${NC}"
    fi
else
    echo "Peer count not found in recent logs"
fi

# Resource Usage
echo ""
echo -e "${YELLOW}=== RESOURCE USAGE ===${NC}"
PID=$(pgrep -f "tempo node" | head -1)
if [ -n "$PID" ]; then
    MEM=$(ps -o rss= -p $PID 2>/dev/null | awk '{print int($1/1024)}')
    [ -n "$MEM" ] && echo "Memory: $MEM MB"
    
    CPU=$(ps -o %cpu= -p $PID 2>/dev/null)
    [ -n "$CPU" ] && echo "CPU: $CPU%"
fi

# Disk Usage
echo ""
echo -e "${YELLOW}=== DISK USAGE ===${NC}"
if [ -d "$HOME/.tempo" ]; then
    TEMPO_SIZE=$(du -sh $HOME/.tempo 2>/dev/null | cut -f1)
    echo "Tempo data: $TEMPO_SIZE"
fi
DISK_FREE=$(df -h / | tail -1 | awk '{print $4}')
echo "Free space: $DISK_FREE"

echo ""
echo "=========================================="
echo "Check complete at $(date +%H:%M:%S)"
echo "=========================================="

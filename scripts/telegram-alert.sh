#!/bin/bash

# ============================================================================
# Tempo Telegram Alert Script
# ============================================================================
# Send alerts to Telegram when node issues are detected
#
# Usage: 
#   ./telegram-alert.sh "Your message here"
#   ./telegram-alert.sh --check  # Run health check and alert if issues
#
# Cron example (check every 5 minutes):
#   */5 * * * * /root/tempo-node-setup/scripts/telegram-alert.sh --check
#
# Author: Ahmed (@ahmedbolanta)
# ============================================================================

# Configuration
TELEGRAM_BOT_TOKEN="YOUR_TELEGRAM_BOT_TOKEN"
TELEGRAM_CHAT_ID="YOUR_TELEGRAM_CHAT_ID"

# Node configuration
NODE_NAME="Tempo-Node"
RPC_URL="http://localhost:8545"
PUBLIC_RPC="https://rpc.moderato.tempo.xyz"
SERVICE_NAME="tempo"
MAX_BLOCK_LAG=100  # Alert if more than 100 blocks behind

# ============================================
# Send Telegram Message
# ============================================
send_telegram() {
    local message="$1"
    
    if [ -z "$TELEGRAM_BOT_TOKEN" ] || [ "$TELEGRAM_BOT_TOKEN" = "YOUR_TELEGRAM_BOT_TOKEN" ]; then
        echo "Telegram not configured. Message: $message"
        return 1
    fi
    
    curl -s -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
        -d chat_id="${TELEGRAM_CHAT_ID}" \
        -d text="${message}" \
        -d parse_mode="HTML" > /dev/null 2>&1
    
    echo "Alert sent: $message"
}

# ============================================
# Get Block Number from RPC
# ============================================
get_block_number() {
    local rpc="$1"
    local response=$(curl -s -X POST -H "Content-Type: application/json" \
        --data '{"jsonrpc":"2.0","method":"eth_blockNumber","id":1}' \
        "$rpc" 2>/dev/null)
    
    if [ -n "$response" ]; then
        local hex=$(echo "$response" | grep -o '"result":"[^"]*"' | cut -d'"' -f4)
        if [ -n "$hex" ]; then
            echo $((hex))
            return 0
        fi
    fi
    echo "0"
    return 1
}

# ============================================
# Health Check
# ============================================
run_health_check() {
    local issues=""
    local status="✅"
    
    # Check service status
    if ! systemctl is-active --quiet $SERVICE_NAME; then
        issues="${issues}\n❌ Service not running"
        status="🚨"
    fi
    
    # Check RPC
    local local_block=$(get_block_number "$RPC_URL")
    if [ "$local_block" = "0" ]; then
        issues="${issues}\n❌ RPC not responding"
        status="🚨"
    else
        # Check sync status
        local public_block=$(get_block_number "$PUBLIC_RPC")
        if [ "$public_block" != "0" ]; then
            local lag=$((public_block - local_block))
            if [ $lag -gt $MAX_BLOCK_LAG ]; then
                issues="${issues}\n⚠️ Behind by ${lag} blocks (local: ${local_block}, network: ${public_block})"
                [ "$status" != "🚨" ] && status="⚠️"
            fi
        fi
    fi
    
    # Check for recent errors
    local errors=$(journalctl -u $SERVICE_NAME --since "5 minutes ago" --no-pager 2>/dev/null | grep -ciE "error|failed|mismatch")
    if [ $errors -gt 5 ]; then
        issues="${issues}\n⚠️ ${errors} errors in last 5 minutes"
        [ "$status" != "🚨" ] && status="⚠️"
    fi
    
    # Check disk space
    local disk_pct=$(df / | tail -1 | awk '{print $5}' | tr -d '%')
    if [ $disk_pct -gt 90 ]; then
        issues="${issues}\n⚠️ Disk ${disk_pct}% full"
        [ "$status" != "🚨" ] && status="⚠️"
    fi
    
    # Send alert if issues found
    if [ -n "$issues" ]; then
        local message="${status} <b>${NODE_NAME} Alert</b>\n"
        message="${message}Time: $(date '+%Y-%m-%d %H:%M:%S')\n"
        message="${message}${issues}"
        send_telegram "$message"
        return 1
    fi
    
    return 0
}

# ============================================
# Main
# ============================================

if [ "$1" = "--check" ]; then
    run_health_check
elif [ -n "$1" ]; then
    send_telegram "📢 <b>${NODE_NAME}</b>\n$1"
else
    echo "Usage:"
    echo "  $0 \"Your message here\"   - Send custom message"
    echo "  $0 --check                - Run health check"
    echo ""
    echo "Configure TELEGRAM_BOT_TOKEN and TELEGRAM_CHAT_ID first."
fi

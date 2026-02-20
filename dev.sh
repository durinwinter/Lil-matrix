#!/usr/bin/env bash
# dev.sh — Local development orchestrator for Durins-Forge
set -euo pipefail

# Ensure we are in the root directory
cd "$(dirname "$0")"

# Colors
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
NC='\033[0m'
UNDERLINE='\033[4m'

echo -e "${BOLD}${GREEN}⚒️  Starting Durins-Forge Platform...${NC}"

# 1. Port Discovery function
find_free_port() {
    local port=$1
    while ss -tln | grep -q ":$port "; do
        ((port++))
    done
    echo "$port"
}

export ZENOH_HOST_PORT=$(find_free_port 7447)
export ZENOH_WS_HOST_PORT=$(find_free_port 8000)
export FORGE_UI_PORT=$(find_free_port 8080)

echo -e "  ${CYAN}ℹ${NC}  Using Zenoh TCP port: ${BOLD}$ZENOH_HOST_PORT${NC}"
echo -e "  ${CYAN}ℹ${NC}  Using Zenoh WS port:  ${BOLD}$ZENOH_WS_HOST_PORT${NC}"
echo -e "  ${CYAN}ℹ${NC}  Using Forge UI port:  ${BOLD}$FORGE_UI_PORT${NC}"

# ... rest of script ...
# (Keeping cleanup and setup logic same)

# 2. Cleanup old instances
docker stop durins-zenoh-router durins-forge-platform >/dev/null 2>&1 || true
docker rm durins-zenoh-router durins-forge-platform >/dev/null 2>&1 || true
docker network rm durins-forge-net >/dev/null 2>&1 || true

# 3. Network Setup
docker network create durins-forge-net >/dev/null

# 4. Ensure Zenoh config
mkdir -p ops/config
if [ ! -f ops/config/zenoh-router.json5 ]; then
    cat > ops/config/zenoh-router.json5 <<EOF
{
    "listen": {
        "endpoints": ["tcp/0.0.0.0:7447", "ws/0.0.0.0:8000"]
    }
}
EOF
fi

# 5. Starting Zenoh Router
echo -e "  ${YELLOW}🚀${NC}  Starting Zenoh Router..."
docker run -d \
    --name durins-zenoh-router \
    --network durins-forge-net \
    -p "${ZENOH_HOST_PORT}:7447" \
    -p "${ZENOH_WS_HOST_PORT}:8000" \
    -v "$(pwd)/ops/config/zenoh-router.json5:/etc/zenoh/config.json5:ro" \
    eclipse/zenoh:latest \
    --config /etc/zenoh/config.json5 >/dev/null

# 6. Build and Start Forge Platform
echo -e "  ${YELLOW}🏗️${NC}  Building Forge Platform image..."
docker build -t durins-forge-platform -f harness/gateway/Dockerfile . >/dev/null

echo -e "  ${YELLOW}🚀${NC}  Starting Forge Platform Gateway..."
docker run -d \
    --name durins-forge-platform \
    --network durins-forge-net \
    -p "${FORGE_UI_PORT}:8080" \
    -v "$(pwd)/harness/ui:/app/ui:ro" \
    -e ZENOH_ROUTER="tcp/durins-zenoh-router:7447" \
    durins-forge-platform >/dev/null

echo -e "\n${BOLD}${GREEN}  ╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${GREEN}  ║              FORGE PLATFORM IS RUNNING                      ║${NC}"
echo -e "${BOLD}${GREEN}  ╚═══════════════════════════════════════════════════════════╝${NC}\n"

echo -e "  ${BOLD}Forge UI:${NC}       ${UNDERLINE}${CYAN}http://localhost:${FORGE_UI_PORT}${NC}"
echo -e "  ${BOLD}Zenoh Router:${NC}   ${CYAN}tcp/localhost:${ZENOH_HOST_PORT}${NC}"
echo -e "  ${BOLD}Zenoh WS:${NC}       ${CYAN}ws/localhost:${ZENOH_WS_HOST_PORT}${NC}"

echo -e "\n${BOLD}Monitor logs:${NC}"
echo -e "  ${DIM}•${NC} docker logs -f durins-forge-platform"
echo -e "  ${DIM}•${NC} docker logs -f durins-zenoh-router"

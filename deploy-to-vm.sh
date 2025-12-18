#!/bin/bash
# Helper script to deploy build-docker-images.sh to a VM
# Usage: ./deploy-to-vm.sh <vm-ip-address>

set -e

# Check if IP address is provided
if [ -z "$1" ]; then
    echo "Usage: $0 <vm-ip-address>"
    echo "Example: $0 192.168.1.100"
    exit 1
fi

VM_IP="$1"
VM_USER="kevin"
SCRIPT_NAME="build-docker-images.sh"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}Deploying Docker build script to VM${NC}"
echo -e "${BLUE}VM IP: $VM_IP${NC}"
echo -e "${BLUE}User: $VM_USER${NC}"
echo ""

# Check if script exists
if [ ! -f "$SCRIPT_NAME" ]; then
    echo -e "${RED}Error: $SCRIPT_NAME not found in current directory${NC}"
    exit 1
fi

# Copy script to VM
echo -e "${YELLOW}Copying $SCRIPT_NAME to VM...${NC}"
if scp "$SCRIPT_NAME" "${VM_USER}@${VM_IP}:~/"; then
    echo -e "${GREEN}✓ Script copied successfully${NC}"
else
    echo -e "${RED}✗ Failed to copy script${NC}"
    exit 1
fi

# Make script executable on VM
echo -e "${YELLOW}Making script executable on VM...${NC}"
if ssh "${VM_USER}@${VM_IP}" "chmod +x ~/$SCRIPT_NAME"; then
    echo -e "${GREEN}✓ Script is now executable${NC}"
else
    echo -e "${RED}✗ Failed to make script executable${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}Deployment complete!${NC}"
echo ""
echo -e "${BLUE}To run the build script on the VM:${NC}"
echo -e "  ssh ${VM_USER}@${VM_IP}"
echo -e "  ./$SCRIPT_NAME"
echo ""
echo -e "${BLUE}Or run directly:${NC}"
echo -e "  ssh ${VM_USER}@${VM_IP} './$SCRIPT_NAME'"

# Justfile for frontendx Docker build automation with Multipass

vm_name := "frontendx-build"

# Complete quickstart workflow
quickstart: launch wait-init deploy run-build

simplestart: launch wait-init clone build disk-usage
# Launch VM with cloud-init
launch:
    multipass launch --name {{vm_name}} \
        --cpus 4 \
        --memory 16G \
        --disk 14G \
        --cloud-init cloud-init.yaml

# Wait for cloud-init to complete
wait-init:
    multipass exec {{vm_name}} -- cloud-init status --wait

# Deploy build script to VM
deploy:
    multipass transfer build-docker-images.sh {{vm_name}}:/tmp/
    multipass exec {{vm_name}} -- sudo mv /tmp/build-docker-images.sh /home/kevin/
    multipass exec {{vm_name}} -- sudo chown kevin:kevin /home/kevin/build-docker-images.sh
    multipass exec {{vm_name}} -- sudo chmod +x /home/kevin/build-docker-images.sh

# Clone or update frontendx repository
clone:
    #!/usr/bin/env bash
    set -euo pipefail
    if multipass exec {{vm_name}} -- sudo -u kevin test -d /home/kevin/frontendx-builds/frontendx; then
        echo "Repository exists, updating..."
        multipass exec {{vm_name}} -- sudo -u kevin bash -c 'cd /home/kevin/frontendx-builds/frontendx && git fetch origin && git checkout develop && git pull origin develop'
    else
        echo "Cloning repository..."
        multipass exec {{vm_name}} -- sudo -u kevin mkdir -p /home/kevin/frontendx-builds
        multipass exec {{vm_name}} -- sudo -u kevin git clone -b develop https://github.com/dictyBase/frontendx /home/kevin/frontendx-builds/frontendx
    fi
    echo "✓ Repository ready"

# Run the build script on the VM
run-build:
    multipass exec {{vm_name}} -- sudo -u kevin -i ./build-docker-images.sh

# Build all Docker images directly
build:
    @echo "Building dictybase-frontpage..."
    multipass exec {{vm_name}} -- sudo -u kevin docker build -f /home/kevin/frontendx-builds/frontendx/docker/Dockerfile.frontpage -t dictybase-frontpage:latest /home/kevin/frontendx-builds/frontendx
    @echo "Building dictybase-genomepage..."
    multipass exec {{vm_name}} -- sudo -u kevin docker build -f /home/kevin/frontendx-builds/frontendx/docker/Dockerfile.genomepage -t dictybase-genomepage:latest /home/kevin/frontendx-builds/frontendx
    @echo "Building dictybase-publication..."
    multipass exec {{vm_name}} -- sudo -u kevin docker build -f /home/kevin/frontendx-builds/frontendx/docker/Dockerfile.publication -t dictybase-publication:latest /home/kevin/frontendx-builds/frontendx
    @echo "Building dictybase-stock-center..."
    multipass exec {{vm_name}} -- sudo -u kevin docker build -f /home/kevin/frontendx-builds/frontendx/docker/Dockerfile.stock-center -t dictybase-stock-center:latest /home/kevin/frontendx-builds/frontendx
    @echo "✓ All builds complete"

# Get VM info
info:
    multipass info {{vm_name}}

# List all VMs
list:
    multipass list

# List log files
logs-list:
    multipass exec {{vm_name}} -- sudo -u kevin ls -lh /home/kevin/frontendx-builds/docker-build-logs/

# View summary log
logs-summary:
    multipass exec {{vm_name}} -- sudo -u kevin bash -c 'cat /home/kevin/frontendx-builds/docker-build-logs/build_summary_*.log'

# View specific app log (usage: just logs-app frontpage)
logs-app app:
    multipass exec {{vm_name}} -- sudo -u kevin bash -c 'cat /home/kevin/frontendx-builds/docker-build-logs/dictybase-{{app}}_*.log'

# Tail logs in real-time
logs-tail:
    multipass exec {{vm_name}} -- sudo -u kevin bash -c 'tail -f /home/kevin/frontendx-builds/docker-build-logs/build_summary_*.log'

# Check disk usage on VM
disk-usage:
    @echo "=== Filesystem Usage ==="
    @multipass exec {{vm_name}} -- df -h
    @echo ""
    @echo "=== Docker Disk Usage ==="
    @multipass exec {{vm_name}} -- sudo -u kevin docker system df
    @echo ""
    @echo "=== Docker Storage Locations ==="
    @multipass exec {{vm_name}} -- sudo bash -c 'du -sh /var/lib/docker /var/lib/containerd 2>/dev/null'
    @echo ""
    @echo "=== Largest Directories (Top 15) ==="
    @multipass exec {{vm_name}} -- sudo bash -c 'du -sh /* 2>/dev/null | sort -h | tail -15'

# Delete the VM
delete:
    multipass delete {{vm_name}}
    multipass purge

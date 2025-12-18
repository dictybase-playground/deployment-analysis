# Justfile for frontendx Docker build automation with Multipass

vm_name := "frontendx-build"

# Complete quickstart workflow
quickstart: launch wait-init deploy run-build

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

# Run the build script on the VM
run-build:
    multipass exec {{vm_name}} -- sudo -u kevin -i ./build-docker-images.sh

# Get VM info
info:
    multipass info {{vm_name}}

# List all VMs
list:
    multipass list

# List log files
logs-list:
    multipass exec {{vm_name}} -- sudo -u kevin ls -lh ~/frontendx-builds/docker-build-logs/

# View summary log
logs-summary:
    multipass exec {{vm_name}} -- sudo -u kevin cat ~/frontendx-builds/docker-build-logs/build_summary_*.log

# View specific app log (usage: just logs-app frontpage)
logs-app app:
    multipass exec {{vm_name}} -- sudo -u kevin cat ~/frontendx-builds/docker-build-logs/dictybase-{{app}}_*.log

# Tail logs in real-time
logs-tail:
    multipass exec {{vm_name}} -- sudo -u kevin tail -f ~/frontendx-builds/docker-build-logs/build_summary_*.log

# Delete the VM
delete:
    multipass delete {{vm_name}}
    multipass purge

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
    multipass transfer build-docker-images.sh {{vm_name}}:/home/kevin/
    multipass exec {{vm_name}} -- chown kevin:kevin /home/kevin/build-docker-images.sh
    multipass exec {{vm_name}} -- chmod +x /home/kevin/build-docker-images.sh

# Run the build script on the VM
run-build:
    multipass exec {{vm_name}} -- su - kevin -c "./build-docker-images.sh"

# Get VM info
info:
    multipass info {{vm_name}}

# List all VMs
list:
    multipass list

# Delete the VM
delete:
    multipass delete {{vm_name}}
    multipass purge

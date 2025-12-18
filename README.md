# Deployment Test Scripts

This directory contains scripts and configuration files for deploying and testing Docker builds in a cloud VM environment.

## Files

### 1. cloud-init.yaml
Cloud-init configuration file for VM initialization.

**Features:**
- Creates user `kevin` with password `itsoktouseai`
- Grants passwordless sudo access
- Installs and configures Docker
- Updates OS packages
- Installs Git and other development tools

**Usage:**
Use this file when creating a new VM with any cloud provider (AWS, GCP, Azure, DigitalOcean, etc.)

### 2. build-docker-images.sh
Main build script that clones the frontendx repository and builds all Docker images with comprehensive disk usage monitoring.

**Features:**
- Clones https://github.com/dictyBase/frontendx
- Checks out the `develop` branch
- Builds 4 Docker images (frontpage, genomepage, publication, stock-center)
- Logs disk usage before and after each build
- Saves detailed logs to `~/frontendx-builds/docker-build-logs/`

**Usage:**
```bash
# On the VM
./build-docker-images.sh

# With custom build state
BUILD_STATE=development ./build-docker-images.sh
```

### 3. BUILD_SCRIPT_README.md
Comprehensive documentation for the build-docker-images.sh script, including:
- Detailed feature descriptions
- Usage examples
- Troubleshooting guide
- Deployment instructions
- Performance tips

### 4. deploy-to-vm.sh
Helper script to easily deploy the build script to your VM from your local machine.

**Usage:**
```bash
# From your local machine
./deploy-to-vm.sh <vm-ip-address>

# Example
./deploy-to-vm.sh 192.168.1.100
```

This will:
- Copy `build-docker-images.sh` to the VM
- Make it executable
- Display commands to run it

## Quick Start Guide

### Step 1: Create VM with Cloud-Init
1. Create a new VM with your cloud provider
2. Use `cloud-init.yaml` as the user data/cloud-init configuration
3. Wait for VM to initialize (Docker installation may take a few minutes)

### Step 2: Deploy Build Script
```bash
# Option A: Use the helper script
./deploy-to-vm.sh <your-vm-ip>

# Option B: Manual deployment
scp build-docker-images.sh kevin@<your-vm-ip>:~/
```

### Step 3: Run the Build
```bash
# SSH into the VM
ssh kevin@<your-vm-ip>

# Run the build script
./build-docker-images.sh
```

### Step 4: Review Results
Logs will be saved in `~/frontendx-builds/docker-build-logs/` on the VM.

```bash
# View summary log
cat ~/frontendx-builds/docker-build-logs/build_summary_*.log

# View specific app log
cat ~/frontendx-builds/docker-build-logs/dictybase-frontpage_*.log
```

## System Requirements

### VM Requirements
- **OS:** Ubuntu 20.04+ or Debian 10+ (recommended)
- **CPU:** 2+ cores (4+ recommended for faster builds)
- **RAM:** 4GB minimum (8GB+ recommended)
- **Disk:** 20GB+ free space
- **Network:** Internet connection for cloning repository and downloading dependencies

### Local Machine Requirements
- SSH client installed
- SCP available (for deploying scripts)

## Applications Built

The script builds Docker images for these frontendx applications:

1. **dictybase-frontpage** - Main front page application
2. **dictybase-genomepage** - Genome page application
3. **dictybase-publication** - Publication management application
4. **dictybase-stock-center** - Stock center application

Each image is tagged with:
- `latest` tag
- Timestamp tag (e.g., `20251218_143022`)

## Monitoring

### Real-time Monitoring
While builds are running, you can monitor in a separate SSH session:

```bash
# Watch disk usage
watch -n 5 'df -h && echo "" && docker system df'

# Monitor Docker
watch -n 5 'docker images'

# View system resources
htop
```

### Log Analysis
Each build generates detailed logs including:
- Disk usage before build
- Complete build output
- Disk usage after build
- Build duration
- Final image size

## Troubleshooting

### VM Not Accessible
- Verify security groups/firewall rules allow SSH (port 22)
- Check VM is running
- Verify IP address is correct

### Docker Not Installed
- Check cloud-init logs: `sudo cat /var/log/cloud-init-output.log`
- Manually install Docker: `curl -fsSL https://get.docker.com | sh`

### Build Failures
- Check disk space: `df -h`
- Review application logs in `~/frontendx-builds/docker-build-logs/`
- Verify internet connectivity: `ping github.com`

### Out of Disk Space
```bash
# Clean up Docker
docker system prune -a -f

# Remove old logs
rm -rf ~/frontendx-builds/docker-build-logs/old_*
```

## Security Notes

**Password Warning:** The cloud-init configuration uses a plaintext password (`itsoktouseai`) for demo purposes. For production use:
- Use SSH keys instead of password authentication
- Set `ssh_pwauth: false` in cloud-init
- Use a strong, unique password
- Consider using secrets management

## Documentation Links

- [Cloud-init Documentation](https://cloudinit.readthedocs.io/)
- [Docker Documentation](https://docs.docker.com/)
- [frontendx Repository](https://github.com/dictyBase/frontendx)
- [Build Script Detailed Docs](./BUILD_SCRIPT_README.md)

## Support

For issues or questions about:
- **frontendx project:** Check the [GitHub repository](https://github.com/dictyBase/frontendx)
- **Cloud-init:** See [official documentation](https://cloudinit.readthedocs.io/)
- **Docker:** Visit [Docker docs](https://docs.docker.com/)

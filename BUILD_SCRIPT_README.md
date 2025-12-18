# Docker Build Script Documentation

## Overview
`build-docker-images.sh` automates the building of all Docker images for the frontendx project with comprehensive disk usage monitoring. This script is designed to run on a VM initialized with the provided cloud-init configuration.

## Features
- Clones the frontendx repository from GitHub
- Automatically checks out the `develop` branch
- Builds all 4 application Docker images from the frontendx project
- Monitors disk usage at multiple stages:
  - Initial system state
  - Before each image build
  - After each image build
  - Final system state
- Saves detailed logs to separate files
- Provides build duration and image size metrics
- Color-coded console output for easy reading
- Validates branch and project directory

## Applications Built
1. **dictybase-frontpage** (Dockerfile.frontpage)
2. **dictybase-genomepage** (Dockerfile.genomepage)
3. **dictybase-publication** (Dockerfile.publication)
4. **dictybase-stock-center** (Dockerfile.stock-center)

## Usage

### Basic Usage
```bash
./build-docker-images.sh
```

### Specify Build State
```bash
BUILD_STATE=development ./build-docker-images.sh
```

### Environment Variables
- `BUILD_STATE`: Build environment (default: `production`)
  - Options: `production`, `development`, `staging`, etc.

## Output

### Directory Structure
The script creates the following structure in `~/frontendx-builds/`:
```
~/frontendx-builds/
├── frontendx/                                  # Cloned repository
│   └── docker/                                 # Dockerfiles location
└── docker-build-logs/                          # Build logs
    ├── build_summary_YYYYMMDD_HHMMSS.log          # Overall build summary
    ├── dictybase-frontpage_YYYYMMDD_HHMMSS.log    # Frontpage build logs
    ├── dictybase-genomepage_YYYYMMDD_HHMMSS.log   # Genomepage build logs
    ├── dictybase-publication_YYYYMMDD_HHMMSS.log  # Publication build logs
    └── dictybase-stock-center_YYYYMMDD_HHMMSS.log # Stock center build logs
```

### Log Contents
Each log file contains:
- Disk usage before build
- Complete Docker build output
- Disk usage after build
- Build duration
- Final image size
- Docker system information

### Disk Monitoring Information
The script captures:
- **Overall Disk Usage**: Root filesystem usage
- **Docker Disk Usage**: Images, containers, volumes, cache
- **Docker Images**: List of all images with sizes
- **Timestamps**: For each measurement point

## Docker Images Created
Each successful build creates two tags:
- `{app-name}:latest`
- `{app-name}:YYYYMMDD_HHMMSS`

### Example
```
dictybase-frontpage:latest
dictybase-frontpage:20251218_143022
```

## Prerequisites
- Docker installed and running (automatically installed via cloud-init)
- Git installed (usually pre-installed on most Linux distributions)
- Internet connection to clone repository from GitHub
- Sufficient disk space for builds (recommended: 20GB+ free space)
- VM initialized with the provided cloud-init configuration

## Exit Codes
- `0`: All builds successful
- `1`: One or more builds failed or prerequisites not met

## Monitoring Disk Usage

### View Real-time Disk Usage
While the script runs, you can monitor disk usage in another terminal:
```bash
watch -n 5 'df -h && echo "" && docker system df'
```

### Clean Up After Builds
Remove dangling images and build cache:
```bash
docker system prune -f
```

Remove all build artifacts:
```bash
docker system prune -a -f
```

## Troubleshooting

### Build Fails
- Check individual application log files in `docker-build-logs/`
- Review Docker daemon logs: `journalctl -u docker`
- Ensure sufficient disk space

### Out of Disk Space
- Clean up unused Docker resources: `docker system prune -a -f`
- Remove old logs from `docker-build-logs/`
- Check disk usage: `df -h`

### Repository Issues
If repository clone fails:
- Check internet connectivity: `ping github.com`
- Verify GitHub is accessible: `curl -I https://github.com`
- Manually clone to test: `git clone https://github.com/dictyBase/frontendx`

### Subsequent Runs
The script automatically handles repository updates:
- If repository exists, it fetches and pulls latest changes
- Automatically switches to `develop` branch if on a different branch
- No need to manually manage the repository

## Advanced Usage

### Build Specific Images Only
Edit the `APPLICATIONS` array in the script to include only desired applications.

### Change Project Directory
Modify the `PROJECT_DIR` variable at the top of the script.

### Customize Log Directory
Modify the `LOG_DIR` variable at the top of the script.

## Performance Tips
- Ensure Docker BuildKit is enabled for faster builds: `export DOCKER_BUILDKIT=1`
- Use Docker layer caching effectively
- Close unnecessary applications during build
- Monitor system resources: `htop` or `top`

## Deploying to VM

### Step 1: Initialize VM with Cloud-Init
Use the provided `cloud-init.yaml` to create your VM with your cloud provider.

### Step 2: Copy Script to VM
```bash
# From your local machine
scp build-docker-images.sh kevin@<vm-ip>:~/
```

### Step 3: Run the Script
```bash
# SSH into the VM
ssh kevin@<vm-ip>

# Make script executable (if not already)
chmod +x build-docker-images.sh

# Run the build
./build-docker-images.sh
```

### Step 4: Monitor Progress
The script will:
1. Clone the frontendx repository
2. Checkout the develop branch
3. Build each Docker image sequentially
4. Log disk usage at each stage
5. Display a summary when complete

## Related Documentation
- [Cloud-init Documentation](https://cloudinit.readthedocs.io/)
- [Docker Build Documentation](https://docs.docker.com/engine/reference/commandline/build/)
- [Docker System Commands](https://docs.docker.com/engine/reference/commandline/system/)
- [frontendx Repository](https://github.com/dictyBase/frontendx)

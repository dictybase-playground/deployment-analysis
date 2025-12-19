#!/bin/bash
# Script to build Docker images for frontendx project with disk usage monitoring
# Documentation: Clones frontendx repo and builds all application images

set -e  # Exit on error

# Configuration
REPO_URL="https://github.com/dictyBase/frontendx"
BRANCH="develop"
WORK_DIR="$HOME/frontendx-builds"
PROJECT_DIR="$WORK_DIR/frontendx"
DOCKER_DIR="$PROJECT_DIR/docker"
LOG_DIR="$WORK_DIR/docker-build-logs"
BUILD_STATE="${BUILD_STATE:-development}"  # Default to development, can be overridden
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Applications to build (Dockerfile name : image tag)
declare -A APPLICATIONS=(
    ["Dockerfile.frontpage"]="dictybase-frontpage"
    ["Dockerfile.genomepage"]="dictybase-genomepage"
    ["Dockerfile.publication"]="dictybase-publication"
    ["Dockerfile.stock-center"]="dictybase-stock-center"
)

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Create log directory
mkdir -p "$LOG_DIR"
MAIN_LOG="$LOG_DIR/build_summary_${TIMESTAMP}.log"

# Function to log disk usage
log_disk_usage() {
    local stage="$1"
    local app_name="$2"
    local log_file="$3"

    echo "=== Disk Usage: $stage ===" | tee -a "$log_file"
    echo "Timestamp: $(date '+%Y-%m-%d %H:%M:%S')" | tee -a "$log_file"
    echo "" | tee -a "$log_file"

    # Overall disk usage
    echo "--- Overall Disk Usage ---" | tee -a "$log_file"
    df -h / | tee -a "$log_file"
    echo "" | tee -a "$log_file"

    # Docker disk usage
    echo "--- Docker Disk Usage ---" | tee -a "$log_file"
    docker system df -v | tee -a "$log_file"
    echo "" | tee -a "$log_file"

    # Docker images size
    echo "--- Docker Images ---" | tee -a "$log_file"
    docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}\t{{.CreatedAt}}" | tee -a "$log_file"
    echo "" | tee -a "$log_file"

    echo "========================================" | tee -a "$log_file"
    echo "" | tee -a "$log_file"
}

# Function to build a single application
build_application() {
    local dockerfile="$1"
    local image_name="$2"
    local app_log="$LOG_DIR/${image_name}_${TIMESTAMP}.log"

    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}Building: $image_name${NC}"
    echo -e "${BLUE}Dockerfile: $dockerfile${NC}"
    echo -e "${BLUE}Build State: $BUILD_STATE${NC}"
    echo -e "${BLUE}========================================${NC}"

    # Log initial state
    log_disk_usage "BEFORE BUILD - $image_name" "$image_name" "$app_log"

    # Record build start time
    local start_time=$(date +%s)

    # Build the Docker image
    echo -e "${YELLOW}Starting Docker build for $image_name...${NC}" | tee -a "$app_log"

    if docker build \
        -f "$DOCKER_DIR/$dockerfile" \
        -t "$image_name:latest" \
        -t "$image_name:${TIMESTAMP}" \
        --build-arg BUILD_STATE="$BUILD_STATE" \
        "$PROJECT_DIR" 2>&1 | tee -a "$app_log"; then

        # Record build end time
        local end_time=$(date +%s)
        local duration=$((end_time - start_time))

        echo -e "${GREEN}✓ Successfully built $image_name${NC}" | tee -a "$app_log"
        echo "Build duration: ${duration}s" | tee -a "$app_log"

        # Log final state
        log_disk_usage "AFTER BUILD - $image_name" "$image_name" "$app_log"

        # Get image size
        local image_size=$(docker images "$image_name:latest" --format "{{.Size}}")
        echo "Final image size: $image_size" | tee -a "$app_log"

        # Log to summary
        echo "✓ $image_name - SUCCESS (${duration}s, $image_size)" >> "$MAIN_LOG"

        return 0
    else
        echo -e "${RED}✗ Failed to build $image_name${NC}" | tee -a "$app_log"
        echo "✗ $image_name - FAILED" >> "$MAIN_LOG"

        # Log failure state
        log_disk_usage "AFTER FAILED BUILD - $image_name" "$image_name" "$app_log"

        return 1
    fi
}

# Main execution
main() {
    echo -e "${GREEN}Docker Image Build Script${NC}"
    echo -e "${GREEN}Project: frontendx${NC}"
    echo -e "${GREEN}Repository: $REPO_URL${NC}"
    echo -e "${GREEN}Branch: $BRANCH${NC}"
    echo -e "${GREEN}Timestamp: $TIMESTAMP${NC}"
    echo -e "${GREEN}Log Directory: $LOG_DIR${NC}"
    echo ""

    # Create work directory
    mkdir -p "$WORK_DIR"
    cd "$WORK_DIR"

    # Clone or update repository
    if [ -d "$PROJECT_DIR" ]; then
        echo -e "${BLUE}Repository already exists, updating...${NC}"
        cd "$PROJECT_DIR"

        # Fetch latest changes
        git fetch origin

        # Check current branch
        current_branch=$(git branch --show-current)

        if [ "$current_branch" != "$BRANCH" ]; then
            echo -e "${YELLOW}Switching from $current_branch to $BRANCH branch${NC}"
            git checkout "$BRANCH"
        fi

        # Pull latest changes
        echo -e "${BLUE}Pulling latest changes from $BRANCH...${NC}"
        git pull origin "$BRANCH"
    else
        echo -e "${BLUE}Cloning repository from $REPO_URL...${NC}"
        git clone -b "$BRANCH" "$REPO_URL" "$PROJECT_DIR"
        cd "$PROJECT_DIR"
    fi

    current_branch=$(git branch --show-current)
    latest_commit=$(git rev-parse --short HEAD)
    echo -e "${GREEN}✓ Repository ready${NC}"
    echo -e "${GREEN}Branch: $current_branch${NC}"
    echo -e "${GREEN}Commit: $latest_commit${NC}"
    echo ""

    # Log initial system state
    echo "Build Summary - $TIMESTAMP" > "$MAIN_LOG"
    echo "Repository: $REPO_URL" >> "$MAIN_LOG"
    echo "Project Directory: $PROJECT_DIR" >> "$MAIN_LOG"
    echo "Branch: $current_branch" >> "$MAIN_LOG"
    echo "Commit: $latest_commit" >> "$MAIN_LOG"
    echo "Build State: $BUILD_STATE" >> "$MAIN_LOG"
    echo "" >> "$MAIN_LOG"

    log_disk_usage "INITIAL SYSTEM STATE" "system" "$MAIN_LOG"

    # Build each application
    local success_count=0
    local fail_count=0

    for dockerfile in "${!APPLICATIONS[@]}"; do
        image_name="${APPLICATIONS[$dockerfile]}"

        if build_application "$dockerfile" "$image_name"; then
            ((success_count++)) || true
        else
            ((fail_count++)) || true
        fi

        echo ""
    done

    # Final system state
    log_disk_usage "FINAL SYSTEM STATE" "system" "$MAIN_LOG"

    # Summary
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Build Summary${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo -e "Total applications: ${#APPLICATIONS[@]}"
    echo -e "${GREEN}Successful builds: $success_count${NC}"
    if [ $fail_count -gt 0 ]; then
        echo -e "${RED}Failed builds: $fail_count${NC}"
    else
        echo -e "Failed builds: $fail_count"
    fi
    echo -e "Logs saved to: $LOG_DIR"
    echo ""

    # Summary to log file
    echo "" >> "$MAIN_LOG"
    echo "========================================" >> "$MAIN_LOG"
    echo "FINAL SUMMARY" >> "$MAIN_LOG"
    echo "========================================" >> "$MAIN_LOG"
    echo "Total applications: ${#APPLICATIONS[@]}" >> "$MAIN_LOG"
    echo "Successful builds: $success_count" >> "$MAIN_LOG"
    echo "Failed builds: $fail_count" >> "$MAIN_LOG"

    if [ $fail_count -gt 0 ]; then
        exit 1
    fi
}

# Run main function
main "$@"

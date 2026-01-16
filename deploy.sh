#!/usr/bin/env bash

set -euo pipefail

# Clever Cluster Deployment Script
# This script manages the deployment of multiple Phoenix instances on Clever Cloud
# forming a distributed Erlang cluster.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/.deploy-config.json"
APP_PREFIX="${APP_PREFIX:-clever-cluster}"
APP_TYPE="elixir"
REGION="${REGION:-par}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}ℹ${NC} $*"
}

log_success() {
    echo -e "${GREEN}✓${NC} $*"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC} $*"
}

log_error() {
    echo -e "${RED}✗${NC} $*"
}

# Check if clever-tools is installed and logged in
check_prerequisites() {
    log_info "Checking prerequisites..."

    if ! command -v clever &> /dev/null; then
        log_error "clever-tools is not installed or not in PATH"
        exit 1
    fi

    if ! clever profile &> /dev/null; then
        log_error "Not logged in to Clever Cloud. Run: clever login"
        exit 1
    fi

    log_success "Prerequisites check passed"
}

# Generate a SECRET_KEY_BASE
generate_secret() {
    if command -v mix &> /dev/null; then
        mix phx.gen.secret
    else
        openssl rand -base64 48
    fi
}

# Create a single application instance
create_instance() {
    local instance_name="$1"
    local index="$2"
    local release_cookie="${3:-}"  # Optional cookie parameter

    log_info "Creating instance: ${instance_name}"

    # Create the application
    local app_id=$(clever create --type "${APP_TYPE}" "${instance_name}" --region "${REGION}" --format json | jq -r '.id')

    if [ -z "$app_id" ] || [ "$app_id" = "null" ]; then
        log_error "Failed to create application ${instance_name}"
        return 1
    fi

    log_success "Created application ${instance_name} (${app_id})"

    # Set environment variables
    log_info "Configuring environment variables for ${instance_name}..."

    local secret_key_base=$(generate_secret)

    clever env set SECRET_KEY_BASE "${secret_key_base}" --alias "${instance_name}"
    clever env set PHX_SERVER true --alias "${instance_name}"
    clever env set PHX_HOST "${instance_name}.cleverapps.io" --alias "${instance_name}"
    clever env set CC_ELIXIR_VERSION "1.19" --alias "${instance_name}"
    clever env set CC_MIX_BUILD_GOAL "deploy.release" --alias "${instance_name}"
    clever env set CC_RUN_COMMAND "_build/prod/rel/clever_cluster/bin/clever_cluster start" --alias "${instance_name}"

    # Set Erlang node configuration for clustering
    local node_name="${instance_name}@${instance_name}.cleverapps.io"
    clever env set RELEASE_NODE "${node_name}" --alias "${instance_name}"

    # Use provided cookie or generate a new one
    if [ -z "$release_cookie" ]; then
        release_cookie="clever_cluster_cookie_$(generate_secret | head -c 32)"
    fi
    clever env set RELEASE_COOKIE "${release_cookie}" --alias "${instance_name}"

    log_success "Environment configured for ${instance_name}"

    # Store instance info
    echo "{\"name\":\"${instance_name}\",\"id\":\"${app_id}\",\"node\":\"${node_name}\"}" >> "${CONFIG_FILE}.tmp"
}

# Deploy application code to an instance
deploy_instance() {
    local instance_name="$1"

    log_info "Deploying code to ${instance_name}..."

    clever deploy --alias "${instance_name}"

    log_success "Deployed to ${instance_name}"
}

# Deploy N instances
deploy_cluster() {
    local count="${1:-3}"

    log_info "Deploying cluster with ${count} instances"

    # Generate a shared cookie for all instances in the cluster
    local shared_cookie="clever_cluster_cookie_$(generate_secret | head -c 32)"
    log_info "Generated shared RELEASE_COOKIE for cluster"

    # Initialize config file
    echo "[]" > "${CONFIG_FILE}.tmp"

    # Create all instances
    for i in $(seq 1 "$count"); do
        local instance_name="${APP_PREFIX}-${i}"
        create_instance "${instance_name}" "$i" "${shared_cookie}" || {
            log_error "Failed to create instance ${instance_name}"
            continue
        }
    done

    # Convert temp file to proper JSON array
    jq -s '.' "${CONFIG_FILE}.tmp" > "${CONFIG_FILE}"
    rm -f "${CONFIG_FILE}.tmp"

    # Deploy to all instances
    log_info "Deploying application code to all instances..."

    local instances=$(jq -r '.[].name' "${CONFIG_FILE}")
    for instance_name in $instances; do
        deploy_instance "${instance_name}" || log_warning "Failed to deploy to ${instance_name}"
    done

    log_success "Cluster deployment complete!"
    log_info "Configuration saved to ${CONFIG_FILE}"

    # Display next steps
    echo ""
    log_info "Next steps:"
    echo "  1. Create a network group in Clever Cloud Console or via API"
    echo "  2. Add all instances to the network group:"
    jq -r '.[].id' "${CONFIG_FILE}" | while read -r app_id; do
        echo "     - ${app_id}"
    done
    echo "  3. Configure DNS or use the Network Group IPs for node discovery"
}

# Add a new instance to the cluster
add_instance() {
    log_info "Adding new instance to cluster"

    if [ ! -f "${CONFIG_FILE}" ]; then
        log_error "No existing cluster found. Deploy a cluster first."
        exit 1
    fi

    # Get the existing cookie from the first instance
    local first_instance=$(jq -r '.[0].name' "${CONFIG_FILE}")
    local existing_cookie=$(clever env --alias "${first_instance}" 2>/dev/null | grep "RELEASE_COOKIE" | cut -d'=' -f2- | tr -d '"')

    if [ -z "$existing_cookie" ]; then
        log_error "Could not retrieve RELEASE_COOKIE from existing instances"
        exit 1
    fi

    log_info "Using existing RELEASE_COOKIE from cluster"

    local current_count=$(jq 'length' "${CONFIG_FILE}")
    local new_index=$((current_count + 1))
    local instance_name="${APP_PREFIX}-${new_index}"

    create_instance "${instance_name}" "${new_index}" "${existing_cookie}" || {
        log_error "Failed to create instance ${instance_name}"
        exit 1
    }

    # Update config file
    local new_entry=$(tail -1 "${CONFIG_FILE}.tmp")
    jq ". += [${new_entry}]" "${CONFIG_FILE}" > "${CONFIG_FILE}.new"
    mv "${CONFIG_FILE}.new" "${CONFIG_FILE}"
    rm -f "${CONFIG_FILE}.tmp"

    deploy_instance "${instance_name}"

    log_success "Instance ${instance_name} added to cluster"
    log_info "Don't forget to add it to your network group!"
}

# Remove an instance from the cluster
remove_instance() {
    local instance_name="$1"

    if [ ! -f "${CONFIG_FILE}" ]; then
        log_error "No existing cluster found"
        exit 1
    fi

    log_warning "Removing instance: ${instance_name}"

    clever delete --alias "${instance_name}" --yes || {
        log_error "Failed to delete ${instance_name}"
        exit 1
    }

    # Update config file
    jq "map(select(.name != \"${instance_name}\"))" "${CONFIG_FILE}" > "${CONFIG_FILE}.new"
    mv "${CONFIG_FILE}.new" "${CONFIG_FILE}"

    log_success "Instance ${instance_name} removed"
}

# Remove all instances
remove_all() {
    if [ ! -f "${CONFIG_FILE}" ]; then
        log_warning "No existing cluster found"
        exit 0
    fi

    log_warning "Removing all instances..."

    local instances=$(jq -r '.[].name' "${CONFIG_FILE}")
    for instance_name in $instances; do
        log_info "Deleting ${instance_name}..."
        clever delete --alias "${instance_name}" --yes || log_warning "Failed to delete ${instance_name}"
    done

    rm -f "${CONFIG_FILE}"

    log_success "All instances removed"
}

# List all instances in the cluster
list_instances() {
    if [ ! -f "${CONFIG_FILE}" ]; then
        log_warning "No cluster deployed yet"
        exit 0
    fi

    log_info "Cluster instances:"
    jq -r '.[] | "  - \(.name) (\(.id)) - Node: \(.node)"' "${CONFIG_FILE}"
}

# Show help
show_help() {
    cat << EOF
Clever Cluster Deployment Script

USAGE:
    ./deploy.sh <command> [options]

COMMANDS:
    deploy <N>           Deploy a cluster with N instances (default: 3)
    add                  Add a new instance to the existing cluster
    remove <name>        Remove a specific instance
    remove-all           Remove all instances
    list                 List all instances in the cluster
    help                 Show this help message

ENVIRONMENT VARIABLES:
    APP_PREFIX          Prefix for application names (default: clever-cluster)
    REGION              Clever Cloud region (default: par)

EXAMPLES:
    ./deploy.sh deploy 5        # Deploy 5 instances
    ./deploy.sh add             # Add one more instance
    ./deploy.sh remove clever-cluster-3
    ./deploy.sh list
    ./deploy.sh remove-all

EOF
}

# Main command dispatcher
main() {
    local command="${1:-help}"

    case "$command" in
        deploy)
            check_prerequisites
            local count="${2:-3}"
            deploy_cluster "$count"
            ;;
        add)
            check_prerequisites
            add_instance
            ;;
        remove)
            check_prerequisites
            if [ -z "${2:-}" ]; then
                log_error "Please specify instance name to remove"
                exit 1
            fi
            remove_instance "$2"
            ;;
        remove-all)
            check_prerequisites
            remove_all
            ;;
        list)
            list_instances
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            log_error "Unknown command: $command"
            show_help
            exit 1
            ;;
    esac
}

main "$@"

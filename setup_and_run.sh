#!/bin/bash

# Kubernetes /etc/passwd Privilege Escalation Lab Setup Script
# This script automates the setup and testing of the passwd vulnerability lab

set -e

NAMESPACE="passwd-lab"
IMAGE_NAME="passwd-lab"
IMAGE_TAG="latest"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[+]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[+]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

print_error() {
    echo -e "${RED}[-]${NC} $1"
}

# Function to check if kubectl/oc is available
check_kubectl() {
    if command -v oc >/dev/null 2>&1; then
        KUBECTL_CMD="oc"
        print_success "Found OpenShift CLI (oc)"
    elif command -v kubectl >/dev/null 2>&1; then
        KUBECTL_CMD="kubectl"
        print_success "Found Kubernetes CLI (kubectl)"
    else
        print_error "Neither kubectl nor oc found. Please install one of them."
        exit 1
    fi
}

# Function to check cluster connectivity
check_cluster() {
    print_status "Checking cluster connectivity..."
    if $KUBECTL_CMD cluster-info >/dev/null 2>&1; then
        print_success "Cluster connectivity confirmed"
    else
        print_error "Cannot connect to cluster. Please check your kubeconfig."
        exit 1
    fi
}

# Function to create namespace
create_namespace() {
    print_status "Creating namespace: $NAMESPACE"
    if $KUBECTL_CMD get namespace $NAMESPACE >/dev/null 2>&1; then
        print_warning "Namespace $NAMESPACE already exists"
    else
        $KUBECTL_CMD create namespace $NAMESPACE
        print_success "Namespace $NAMESPACE created"
    fi
}

# Function to create BuildConfig (OpenShift only)
create_buildconfig() {
    if [ "$KUBECTL_CMD" = "oc" ]; then
        print_status "Creating BuildConfig for OpenShift..."
        
        # Create ImageStream
        if ! $KUBECTL_CMD get imagestream $IMAGE_NAME -n $NAMESPACE >/dev/null 2>&1; then
            $KUBECTL_CMD create imagestream $IMAGE_NAME -n $NAMESPACE
            print_success "ImageStream created"
        fi
        
        # Create BuildConfig
        cat > buildconfig.yaml << EOF
apiVersion: build.openshift.io/v1
kind: BuildConfig
metadata:
  name: ${IMAGE_NAME}-build
  namespace: ${NAMESPACE}
spec:
  source:
    type: Binary
    binary: {}
  strategy:
    type: Docker
    dockerStrategy:
      dockerfilePath: Dockerfile
  output:
    to:
      kind: ImageStreamTag
      name: ${IMAGE_NAME}:${IMAGE_TAG}
  triggers: []
EOF
        
        if $KUBECTL_CMD get buildconfig ${IMAGE_NAME}-build -n $NAMESPACE >/dev/null 2>&1; then
            print_warning "BuildConfig already exists, updating..."
            $KUBECTL_CMD apply -f buildconfig.yaml
        else
            $KUBECTL_CMD create -f buildconfig.yaml
        fi
        
        print_success "BuildConfig created"
        rm -f buildconfig.yaml
    else
        print_warning "Not using OpenShift, skipping BuildConfig creation"
    fi
}

# Function to build image
build_image() {
    print_status "Building Docker image..."
    
    if [ "$KUBECTL_CMD" = "oc" ]; then
        print_status "Building image in OpenShift..."
        $KUBECTL_CMD start-build ${IMAGE_NAME}-build -n $NAMESPACE --from-dir=. --follow
        print_success "Image built successfully in OpenShift"
    else
        print_status "Building image locally with Docker..."
        if command -v docker >/dev/null 2>&1; then
            docker build -t ${IMAGE_NAME}:${IMAGE_TAG} .
            print_success "Image built successfully with Docker"
        else
            print_error "Docker not found. Please install Docker or use OpenShift."
            exit 1
        fi
    fi
}

# Function to deploy pods
deploy_pods() {
    print_status "Deploying test pods..."
    
    # Delete existing pods if they exist
    $KUBECTL_CMD delete pod vuln-passwd-pod secure-passwd-pod -n $NAMESPACE --ignore-not-found=true
    
    # Wait a moment for cleanup
    sleep 2
    
    # Deploy vulnerable pod
    print_status "Deploying vulnerable pod..."
    $KUBECTL_CMD create -f vuln-pod.yaml
    print_success "Vulnerable pod deployed"
    
    # Deploy secure pod
    print_status "Deploying secure pod..."
    $KUBECTL_CMD create -f secure-pod.yaml
    print_success "Secure pod deployed"
}

# Function to wait for pods to be ready
wait_for_pods() {
    print_status "Waiting for pods to be ready..."
    
    # Wait for vulnerable pod
    print_status "Waiting for vuln-passwd-pod..."
    $KUBECTL_CMD wait --for=condition=Ready pod/vuln-passwd-pod -n $NAMESPACE --timeout=300s
    
    # Wait for secure pod
    print_status "Waiting for secure-passwd-pod..."
    $KUBECTL_CMD wait --for=condition=Ready pod/secure-passwd-pod -n $NAMESPACE --timeout=300s
    
    print_success "All pods are ready!"
}

# Function to run tests
run_tests() {
    print_status "Running vulnerability tests..."
    
    print_status "Testing vulnerable pod..."
    echo "=========================================="
    $KUBECTL_CMD exec -it vuln-passwd-pod -n $NAMESPACE -- python3 simplified_passwd_test.py
    
    echo ""
    print_status "Testing secure pod..."
    echo "=========================================="
    $KUBECTL_CMD exec -it secure-passwd-pod -n $NAMESPACE -- python3 simplified_passwd_test.py
}

# Function to show pod status
show_status() {
    print_status "Current pod status:"
    $KUBECTL_CMD get pods -n $NAMESPACE
}

# Function to cleanup
cleanup() {
    print_status "Cleaning up resources..."
    
    # Delete pods
    $KUBECTL_CMD delete pod vuln-passwd-pod secure-passwd-pod -n $NAMESPACE --ignore-not-found=true
    
    # Delete BuildConfig and ImageStream (OpenShift only)
    if [ "$KUBECTL_CMD" = "oc" ]; then
        $KUBECTL_CMD delete buildconfig ${IMAGE_NAME}-build -n $NAMESPACE --ignore-not-found=true
        $KUBECTL_CMD delete imagestream $IMAGE_NAME -n $NAMESPACE --ignore-not-found=true
    fi
    
    # Delete namespace
    $KUBECTL_CMD delete namespace $NAMESPACE --ignore-not-found=true
    
    print_success "Cleanup completed"
}

# Function to show help
show_help() {
    echo "Kubernetes /etc/passwd Privilege Escalation Lab Setup Script"
    echo ""
    echo "Usage: $0 [COMMAND]"
    echo ""
    echo "Commands:"
    echo "  setup     - Complete setup (namespace, build, deploy)"
    echo "  build     - Build Docker image only"
    echo "  deploy    - Deploy pods only"
    echo "  test      - Run vulnerability tests"
    echo "  status    - Show pod status"
    echo "  cleanup   - Remove all resources"
    echo "  help      - Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 setup    # Complete setup and test"
    echo "  $0 test     # Run tests on existing pods"
    echo "  $0 cleanup  # Remove everything"
}

# Main script logic
main() {
    case "${1:-setup}" in
        "setup")
            print_status "Starting complete setup..."
            check_kubectl
            check_cluster
            create_namespace
            create_buildconfig
            build_image
            deploy_pods
            wait_for_pods
            show_status
            print_success "Setup completed! Run '$0 test' to run the vulnerability tests."
            ;;
        "build")
            check_kubectl
            check_cluster
            create_namespace
            create_buildconfig
            build_image
            ;;
        "deploy")
            check_kubectl
            check_cluster
            deploy_pods
            wait_for_pods
            show_status
            ;;
        "test")
            check_kubectl
            check_cluster
            run_tests
            ;;
        "status")
            check_kubectl
            check_cluster
            show_status
            ;;
        "cleanup")
            check_kubectl
            check_cluster
            cleanup
            ;;
        "help"|"-h"|"--help")
            show_help
            ;;
        *)
            print_error "Unknown command: $1"
            show_help
            exit 1
            ;;
    esac
}

# Run main function with all arguments
main "$@"
#!/bin/bash
# =============================================================================
# PaddlePaddle & PaddleOCR Installation Script for Jetson AGX Orin (SM87)
# =============================================================================
# This script downloads and installs the latest releases from:
# - https://github.com/thomas-hiddenpeak/RMinte-Orin-Paddle
# - https://github.com/thomas-hiddenpeak/RMinte-Orin-PaddleOCR
#
# Features:
# - Creates isolated virtual environment using uv or conda
# - Uses uv pip for fast package installation
# - Supports both fresh install and existing environment update
# =============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
PADDLE_REPO="thomas-hiddenpeak/RMinte-Orin-Paddle"
PADDLEOCR_REPO="thomas-hiddenpeak/RMinte-Orin-PaddleOCR"
TEMP_DIR="/tmp/paddle_install_$$"
DEFAULT_ENV_NAME="paddleocr-orin"
PYTHON_VERSION="3.12"

# Parse arguments
ENV_NAME="${DEFAULT_ENV_NAME}"
USE_CONDA=false
USE_UV=false
SKIP_ENV_CREATE=false

print_banner() {
    echo -e "${BLUE}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║   PaddlePaddle & PaddleOCR Installer                         ║"
    echo "║   for Jetson AGX Orin (SM87)                                 ║"
    echo "╠══════════════════════════════════════════════════════════════╣"
    echo "║   GPU: SM87 (Ampere Jetson)  |  CUDA: 12.6  |  Python: 3.12  ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

print_usage() {
    echo "Usage: $0 [ENV_NAME] [OPTIONS]"
    echo ""
    echo "Arguments:"
    echo "  ENV_NAME          Name for the virtual environment (default: paddleocr-orin)"
    echo ""
    echo "Options:"
    echo "  --conda           Force use conda for environment management"
    echo "  --uv              Force use uv for environment management"
    echo "  --skip-env        Skip environment creation (install to current env)"
    echo "  --help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                           # Create env 'paddleocr-orin' with auto-detected tool"
    echo "  $0 myenv --conda             # Create conda env named 'myenv'"
    echo "  $0 --skip-env                # Install to current active environment"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --conda)
            USE_CONDA=true
            shift
            ;;
        --uv)
            USE_UV=true
            shift
            ;;
        --skip-env)
            SKIP_ENV_CREATE=true
            shift
            ;;
        --help|-h)
            print_usage
            exit 0
            ;;
        -*)
            echo -e "${RED}Unknown option: $1${NC}"
            print_usage
            exit 1
            ;;
        *)
            ENV_NAME="$1"
            shift
            ;;
    esac
done

print_banner

# Check if running on aarch64
check_architecture() {
    ARCH=$(uname -m)
    if [ "$ARCH" != "aarch64" ]; then
        echo -e "${RED}Error: This script is designed for aarch64 (ARM64) architecture.${NC}"
        echo "Current architecture: $ARCH"
        exit 1
    fi
    echo -e "${GREEN}✓ Architecture: ${ARCH}${NC}"
}

# Check for CUDA
check_cuda() {
    if [ -d "/usr/local/cuda" ]; then
        CUDA_VERSION=$(nvcc --version 2>/dev/null | grep "release" | sed -n 's/.*release \([0-9]*\.[0-9]*\).*/\1/p')
        echo -e "${GREEN}✓ CUDA detected: ${CUDA_VERSION}${NC}"
    else
        echo -e "${YELLOW}⚠ Warning: CUDA not found. GPU acceleration may not work.${NC}"
    fi
}

# Detect and setup package manager (uv or conda)
setup_package_manager() {
    echo -e "\n${CYAN}[Setup] Detecting package manager...${NC}"
    
    # Check for uv
    if command -v uv &> /dev/null; then
        UV_VERSION=$(uv --version 2>/dev/null | head -1)
        echo -e "${GREEN}✓ uv found: ${UV_VERSION}${NC}"
        HAS_UV=true
    else
        HAS_UV=false
    fi
    
    # Check for conda
    if command -v conda &> /dev/null; then
        CONDA_VERSION=$(conda --version 2>/dev/null)
        echo -e "${GREEN}✓ conda found: ${CONDA_VERSION}${NC}"
        HAS_CONDA=true
    else
        HAS_CONDA=false
    fi
    
    # Determine which to use
    if $USE_UV && ! $HAS_UV; then
        echo -e "${RED}Error: --uv specified but uv is not installed${NC}"
        echo "Install uv: curl -LsSf https://astral.sh/uv/install.sh | sh"
        exit 1
    fi
    
    if $USE_CONDA && ! $HAS_CONDA; then
        echo -e "${RED}Error: --conda specified but conda is not installed${NC}"
        exit 1
    fi
    
    # Auto-select: prefer uv, fallback to conda
    if $USE_UV || ($HAS_UV && ! $USE_CONDA); then
        PACKAGE_MANAGER="uv"
        echo -e "${BLUE}→ Using uv for environment management${NC}"
    elif $USE_CONDA || $HAS_CONDA; then
        PACKAGE_MANAGER="conda"
        echo -e "${BLUE}→ Using conda for environment management${NC}"
    else
        echo -e "${RED}Error: Neither uv nor conda found.${NC}"
        echo ""
        echo "Please install one of:"
        echo "  uv:    curl -LsSf https://astral.sh/uv/install.sh | sh"
        echo "  conda: https://docs.conda.io/en/latest/miniconda.html"
        exit 1
    fi
}

# Create virtual environment
create_environment() {
    if $SKIP_ENV_CREATE; then
        echo -e "\n${CYAN}[Setup] Skipping environment creation (--skip-env)${NC}"
        # Verify we have a Python environment
        if ! command -v python3 &> /dev/null; then
            echo -e "${RED}Error: No Python found in current environment${NC}"
            exit 1
        fi
        return
    fi
    
    echo -e "\n${CYAN}[Setup] Creating virtual environment: ${ENV_NAME}${NC}"
    
    if [ "$PACKAGE_MANAGER" = "uv" ]; then
        # Create uv venv
        ENV_PATH="$HOME/.venvs/${ENV_NAME}"
        
        if [ -d "$ENV_PATH" ]; then
            echo -e "${YELLOW}Environment already exists at ${ENV_PATH}${NC}"
            read -p "Recreate? (y/n) " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                rm -rf "$ENV_PATH"
            fi
        fi
        
        if [ ! -d "$ENV_PATH" ]; then
            uv venv "$ENV_PATH" --python ${PYTHON_VERSION}
        fi
        
        # Activate
        source "$ENV_PATH/bin/activate"
        echo -e "${GREEN}✓ Created and activated uv environment: ${ENV_PATH}${NC}"
        
        # Store activation command for later
        ACTIVATE_CMD="source $ENV_PATH/bin/activate"
        
    elif [ "$PACKAGE_MANAGER" = "conda" ]; then
        # Initialize conda for script
        eval "$(conda shell.bash hook)"
        
        # Check if env exists
        if conda env list | grep -q "^${ENV_NAME} "; then
            echo -e "${YELLOW}Conda environment '${ENV_NAME}' already exists${NC}"
            read -p "Recreate? (y/n) " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                conda env remove -n "$ENV_NAME" -y
                conda create -n "$ENV_NAME" python=${PYTHON_VERSION} -y
            fi
        else
            conda create -n "$ENV_NAME" python=${PYTHON_VERSION} -y
        fi
        
        conda activate "$ENV_NAME"
        echo -e "${GREEN}✓ Created and activated conda environment: ${ENV_NAME}${NC}"
        
        # Store activation command for later
        ACTIVATE_CMD="conda activate $ENV_NAME"
    fi
    
    # Ensure uv is available for pip operations
    if ! command -v uv &> /dev/null; then
        echo -e "${CYAN}Installing uv for fast package installation...${NC}"
        curl -LsSf https://astral.sh/uv/install.sh | sh
        export PATH="$HOME/.local/bin:$PATH"
    fi
}

# Function to get latest release asset URL
get_latest_release_url() {
    local repo=$1
    local pattern=$2
    
    local api_url="https://api.github.com/repos/${repo}/releases/latest"
    local download_url=$(curl -s "$api_url" | grep "browser_download_url" | grep "$pattern" | head -1 | cut -d '"' -f 4)
    
    if [ -z "$download_url" ]; then
        echo -e "${RED}Error: Could not find release asset matching '$pattern' in $repo${NC}" >&2
        return 1
    fi
    
    echo "$download_url"
}

# Install packages using uv pip
install_packages() {
    # Create temp directory
    mkdir -p "$TEMP_DIR"
    cd "$TEMP_DIR"
    
    # ============================================
    # Step 1: Install PaddlePaddle
    # ============================================
    echo -e "\n${CYAN}[1/4] Downloading PaddlePaddle GPU (SM87 optimized)...${NC}"
    
    PADDLE_URL=$(get_latest_release_url "$PADDLE_REPO" "paddlepaddle_gpu.*\.whl")
    if [ $? -ne 0 ]; then
        echo -e "${RED}Failed to get PaddlePaddle download URL${NC}"
        exit 1
    fi
    
    echo "Download URL: $PADDLE_URL"
    PADDLE_WHEEL=$(basename "$PADDLE_URL")
    curl -L -o "$PADDLE_WHEEL" "$PADDLE_URL" --progress-bar
    
    echo -e "${CYAN}Installing PaddlePaddle with uv pip...${NC}"
    uv pip install "$PADDLE_WHEEL" --force-reinstall
    
    # ============================================
    # Step 2: Install PaddleOCR
    # ============================================
    echo -e "\n${CYAN}[2/4] Downloading PaddleOCR...${NC}"
    
    PADDLEOCR_URL=$(get_latest_release_url "$PADDLEOCR_REPO" "paddleocr.*\.whl")
    if [ $? -ne 0 ]; then
        echo -e "${RED}Failed to get PaddleOCR download URL${NC}"
        exit 1
    fi
    
    echo "Download URL: $PADDLEOCR_URL"
    PADDLEOCR_WHEEL=$(basename "$PADDLEOCR_URL")
    curl -L -o "$PADDLEOCR_WHEEL" "$PADDLEOCR_URL" --progress-bar
    
    echo -e "${CYAN}Installing PaddleOCR with uv pip...${NC}"
    uv pip install "$PADDLEOCR_WHEEL" --force-reinstall
    
    # ============================================
    # Step 3: Install Full Dependencies
    # ============================================
    echo -e "\n${CYAN}[3/4] Installing full PaddleOCR dependencies...${NC}"
    uv pip install "paddlex[ocr,genai-client,ie,trans]>=3.3.0,<3.4.0"
    
    # ============================================
    # Step 4: Cleanup
    # ============================================
    echo -e "\n${CYAN}[4/4] Cleaning up...${NC}"
    cd /
    rm -rf "$TEMP_DIR"
}

# Verify installation
verify_installation() {
    echo -e "\n${CYAN}[Verify] Checking installation...${NC}"
    
    python3 << 'PYEOF'
import sys

def check_import(name, package=None):
    package = package or name
    try:
        module = __import__(package)
        version = getattr(module, '__version__', 'unknown')
        print(f"  ✓ {name}: {version}")
        return True
    except ImportError as e:
        print(f"  ✗ {name}: {e}")
        return False

print("")
all_ok = True

# Core packages
all_ok &= check_import("PaddlePaddle", "paddle")
all_ok &= check_import("PaddleOCR", "paddleocr")

# Check CUDA
import paddle
if paddle.device.is_compiled_with_cuda():
    gpu_count = paddle.device.cuda.device_count()
    print(f"  ✓ CUDA enabled, {gpu_count} GPU(s) available")
else:
    print("  ⚠ CUDA not available")

# Optional packages
check_import("OpenAI", "openai")
check_import("LangChain", "langchain")
check_import("python-docx", "docx")

# Quick OCR test
print("\n  Testing OCR initialization...")
try:
    from paddleocr import PaddleOCR
    import os
    os.environ['DISABLE_MODEL_SOURCE_CHECK'] = 'True'
    ocr = PaddleOCR(lang='en', show_log=False)
    print("  ✓ PaddleOCR initialization successful")
except Exception as e:
    print(f"  ✗ PaddleOCR initialization failed: {e}")
    all_ok = False

sys.exit(0 if all_ok else 1)
PYEOF
}

# Print completion message
print_completion() {
    echo -e "\n${GREEN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                  Installation Complete!                       ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    if [ -n "$ACTIVATE_CMD" ]; then
        echo -e "${YELLOW}To activate the environment:${NC}"
        echo -e "  ${CYAN}${ACTIVATE_CMD}${NC}"
        echo ""
    fi
    
    echo -e "${YELLOW}Available features:${NC}"
    echo "  • PP-OCRv5       : Text detection & recognition"
    echo "  • PP-StructureV3 : Document parsing"
    echo "  • PP-ChatOCRv4   : Intelligent extraction"
    echo "  • PaddleOCR-VL   : Vision-language model"
    echo "  • Doc Translation: Multi-language translation"
    echo ""
    echo -e "${YELLOW}Quick start:${NC}"
    echo "  paddleocr ocr -i image.jpg"
    echo "  paddleocr pp_structurev3 -i document.pdf"
    echo ""
    echo -e "${YELLOW}Run tests:${NC}"
    echo "  python test_paddleocr_agx.py"
    echo ""
    echo -e "${GREEN}GPU optimized for: SM87 (Jetson AGX Orin)${NC}"
}

# Main execution
main() {
    check_architecture
    check_cuda
    setup_package_manager
    create_environment
    install_packages
    verify_installation
    print_completion
}

main

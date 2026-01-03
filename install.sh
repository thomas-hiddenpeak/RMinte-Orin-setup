#!/bin/bash
# =============================================================================
# PaddlePaddle & PaddleOCR Installation Script for Jetson AGX Orin (SM87)
# =============================================================================
# This script downloads and installs the latest releases from:
# - https://github.com/thomas-hiddenpeak/RMinte-Orin-Paddle
# - https://github.com/thomas-hiddenpeak/RMinte-Orin-PaddleOCR
# =============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
PADDLE_REPO="thomas-hiddenpeak/RMinte-Orin-Paddle"
PADDLEOCR_REPO="thomas-hiddenpeak/RMinte-Orin-PaddleOCR"
TEMP_DIR="/tmp/paddle_install_$$"

echo -e "${BLUE}"
echo "========================================"
echo " PaddlePaddle & PaddleOCR Installer"
echo " for Jetson AGX Orin (SM87)"
echo "========================================"
echo -e "${NC}"

# Check if running on aarch64
ARCH=$(uname -m)
if [ "$ARCH" != "aarch64" ]; then
    echo -e "${RED}Error: This script is designed for aarch64 (ARM64) architecture.${NC}"
    echo "Current architecture: $ARCH"
    exit 1
fi

# Check Python version
PYTHON_VERSION=$(python3 --version 2>&1 | grep -oP '\d+\.\d+')
echo -e "${YELLOW}Detected Python version: ${PYTHON_VERSION}${NC}"
if [[ "$PYTHON_VERSION" != "3.12" ]]; then
    echo -e "${YELLOW}Warning: These packages were built for Python 3.12${NC}"
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Check for CUDA
if [ -d "/usr/local/cuda" ]; then
    CUDA_VERSION=$(nvcc --version 2>/dev/null | grep "release" | sed -n 's/.*release \([0-9]*\.[0-9]*\).*/\1/p')
    echo -e "${GREEN}CUDA detected: ${CUDA_VERSION}${NC}"
else
    echo -e "${RED}Warning: CUDA not found. GPU acceleration may not work.${NC}"
fi

# Create temp directory
mkdir -p "$TEMP_DIR"
cd "$TEMP_DIR"

# Function to get latest release asset URL
get_latest_release_url() {
    local repo=$1
    local pattern=$2
    
    # Use GitHub API to get latest release
    local api_url="https://api.github.com/repos/${repo}/releases/latest"
    local download_url=$(curl -s "$api_url" | grep "browser_download_url" | grep "$pattern" | head -1 | cut -d '"' -f 4)
    
    if [ -z "$download_url" ]; then
        echo -e "${RED}Error: Could not find release asset matching '$pattern' in $repo${NC}" >&2
        return 1
    fi
    
    echo "$download_url"
}

# ============================================
# Step 1: Install PaddlePaddle
# ============================================
echo ""
echo -e "${BLUE}[1/3] Downloading PaddlePaddle GPU (SM87 optimized)...${NC}"

PADDLE_URL=$(get_latest_release_url "$PADDLE_REPO" "paddlepaddle_gpu.*\.whl")
if [ $? -ne 0 ]; then
    echo -e "${RED}Failed to get PaddlePaddle download URL${NC}"
    exit 1
fi

echo "Download URL: $PADDLE_URL"
PADDLE_WHEEL=$(basename "$PADDLE_URL")
curl -L -o "$PADDLE_WHEEL" "$PADDLE_URL"

echo -e "${BLUE}Installing PaddlePaddle...${NC}"
pip install "$PADDLE_WHEEL" --force-reinstall

# ============================================
# Step 2: Install PaddleOCR
# ============================================
echo ""
echo -e "${BLUE}[2/3] Downloading PaddleOCR...${NC}"

PADDLEOCR_URL=$(get_latest_release_url "$PADDLEOCR_REPO" "paddleocr.*\.whl")
if [ $? -ne 0 ]; then
    echo -e "${RED}Failed to get PaddleOCR download URL${NC}"
    exit 1
fi

echo "Download URL: $PADDLEOCR_URL"
PADDLEOCR_WHEEL=$(basename "$PADDLEOCR_URL")
curl -L -o "$PADDLEOCR_WHEEL" "$PADDLEOCR_URL"

echo -e "${BLUE}Installing PaddleOCR...${NC}"
pip install "$PADDLEOCR_WHEEL" --force-reinstall

# ============================================
# Step 3: Install Full Dependencies
# ============================================
echo ""
echo -e "${BLUE}[3/3] Installing full PaddleOCR dependencies...${NC}"
pip install "paddlex[ocr,genai-client,ie,trans]>=3.3.0,<3.4.0"

# ============================================
# Cleanup
# ============================================
cd /
rm -rf "$TEMP_DIR"

# ============================================
# Verification
# ============================================
echo ""
echo -e "${BLUE}Verifying installation...${NC}"
python3 << 'PYEOF'
import paddle
print(f"✓ PaddlePaddle version: {paddle.__version__}")
print(f"  CUDA available: {paddle.device.is_compiled_with_cuda()}")
if paddle.device.is_compiled_with_cuda():
    print(f"  GPU count: {paddle.device.cuda.device_count()}")

import paddleocr
print(f"✓ PaddleOCR version: {paddleocr.__version__}")

from paddleocr import PaddleOCR
print("✓ PaddleOCR import successful")

try:
    import openai
    import langchain
    print("✓ Full dependencies installed (ie, trans, genai-client)")
except ImportError as e:
    print(f"⚠ Some optional dependencies missing: {e}")
PYEOF

echo ""
echo -e "${GREEN}========================================"
echo " Installation Complete!"
echo "========================================"
echo ""
echo " Available features:"
echo "   - PP-OCRv5       : Text detection & recognition"
echo "   - PP-StructureV3 : Document parsing"
echo "   - PP-ChatOCRv4   : Intelligent extraction"
echo "   - PaddleOCR-VL   : Vision-language model"
echo "   - Doc Translation: Multi-language translation"
echo ""
echo " Quick start:"
echo "   paddleocr ocr -i image.jpg"
echo "   paddleocr pp_structurev3 -i document.pdf"
echo ""
echo " GPU optimized for: SM87 (Jetson AGX Orin)"
echo -e "========================================${NC}"

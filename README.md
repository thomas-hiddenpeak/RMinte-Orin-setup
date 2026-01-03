# RMinte-Orin-PaddleOCR-setup

One-click installation script for **PaddlePaddle** and **PaddleOCR** on NVIDIA Jetson AGX Orin (SM87).

## Overview

This repository provides an automated installation script that downloads and installs pre-built wheels from:

- [RMinte-Orin-Paddle](https://github.com/thomas-hiddenpeak/RMinte-Orin-Paddle) - PaddlePaddle compiled for SM87
- [RMinte-Orin-PaddleOCR](https://github.com/thomas-hiddenpeak/RMinte-Orin-PaddleOCR) - PaddleOCR with Jetson optimizations

## Hardware Requirements

- **Device**: NVIDIA Jetson AGX Orin
- **GPU Architecture**: SM87 (Ampere Jetson)
- **CUDA**: 12.6
- **Python**: 3.12

## Quick Installation

### One-liner (creates new virtual environment)

```bash
curl -fsSL https://raw.githubusercontent.com/thomas-hiddenpeak/RMinte-Orin-PaddleOCR-setup/main/install.sh | bash
```

### Manual Installation

```bash
# Clone this repository
git clone https://github.com/thomas-hiddenpeak/RMinte-Orin-PaddleOCR-setup.git
cd RMinte-Orin-PaddleOCR-setup

# Run the installation script (auto-detects uv or conda)
chmod +x install.sh
./install.sh

# Or specify environment name
./install.sh myenv

# Or use specific package manager
./install.sh myenv --conda
./install.sh myenv --uv

# Or install to current active environment
./install.sh --skip-env
```

### Options

| Option | Description |
|--------|-------------|
| `ENV_NAME` | Name for the virtual environment (default: `paddleocr-orin`) |
| `--conda` | Force use conda for environment management |
| `--uv` | Force use uv for environment management |
| `--skip-env` | Skip environment creation, install to current environment |
| `--help` | Show help message |

## Run Tests

After installation, run the comprehensive test script to verify everything works:

```bash
python test_paddleocr_agx.py
```

This tests:
- Environment setup (PaddlePaddle, PaddleOCR, CUDA)
- Text detection & recognition
- OCR pipeline (Chinese & English)
- Table recognition
- Layout analysis
- Formula recognition
- Seal recognition
- GPU memory management
- Real image OCR

## What Gets Installed

### PaddlePaddle GPU (SM87)
- Version: 3.4.0.dev20260101
- Features: Flash Attention enabled, CINN disabled for stability
- Size: ~354 MB

### PaddleOCR
- Version: 3.4.0.dev62
- Includes all dependency groups:
  - `ocr-core`: Basic PP-OCRv5
  - `ocr`: Full OCR (tables, formulas, seals)
  - `doc-parser`: PP-StructureV3, PaddleOCR-VL
  - `ie`: PP-ChatOCRv4 information extraction
  - `trans`: Document translation
  - `genai-client`: OpenAI/GenAI client

## Available Features

| Feature | Description | Command |
|---------|-------------|---------|
| PP-OCRv5 | Text detection & recognition | `paddleocr ocr -i image.jpg` |
| PP-StructureV3 | Document structure parsing | `paddleocr pp_structurev3 -i doc.pdf` |
| PP-ChatOCRv4 | Intelligent info extraction | `paddleocr pp_chatocrv4_doc -i doc.jpg` |
| PaddleOCR-VL | Vision-language parsing | `paddleocr doc_parser -i doc.png` |

## Python API Example

```python
from paddleocr import PaddleOCR

# Initialize OCR
ocr = PaddleOCR(
    use_doc_orientation_classify=False,
    use_doc_unwarping=False,
    use_textline_orientation=False
)

# Run inference
result = ocr.predict(input="image.jpg")

# Print results
for res in result:
    res.print()
    res.save_to_img("output")
```

## Build from Source

If you need to build from source instead of using pre-built wheels:

### PaddlePaddle
```bash
git clone https://github.com/thomas-hiddenpeak/RMinte-Orin-Paddle.git
cd RMinte-Orin-Paddle
git checkout orin-sm87-build
# See build instructions in the repository
```

### PaddleOCR C++ Inference
```bash
git clone https://github.com/thomas-hiddenpeak/RMinte-Orin-PaddleOCR.git
cd RMinte-Orin-PaddleOCR
git checkout orin-sm87-build
cd deploy/cpp_infer
./build_jetson.sh
```

## Upstream Repositories

This project is based on:
- [PaddlePaddle/Paddle](https://github.com/PaddlePaddle/Paddle) - Apache 2.0 License
- [PaddlePaddle/PaddleOCR](https://github.com/PaddlePaddle/PaddleOCR) - Apache 2.0 License

## Changes from Upstream

### PaddlePaddle
- Fix type mismatch in `roi_align_kernel.cu` for Jetson build

### PaddleOCR
- Add OpenCV path detection for aarch64 platforms
- Add `build_jetson.sh` script for C++ inference
- Add comprehensive test script

## License

Apache 2.0 License - Same as upstream projects.

## Contributing

Contributions are welcome! If you find issues or have improvements:

1. Fork this repository
2. Create a feature branch
3. Submit a Pull Request

For major changes to the core functionality, consider contributing directly to the upstream PaddlePaddle and PaddleOCR projects.

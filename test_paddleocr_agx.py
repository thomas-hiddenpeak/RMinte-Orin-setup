#!/usr/bin/env python3
"""
PaddleOCR 功能测试脚本 - Jetson AGX Orin SM87
测试主要功能模块，确保在 AGX Orin 上正常工作
"""

import os
import sys
import time
import tempfile
import numpy as np
from pathlib import Path

# 测试结果记录
test_results = []

def log_test(name, passed, message="", elapsed=0):
    """记录测试结果"""
    status = "✅ PASS" if passed else "❌ FAIL"
    test_results.append((name, passed, message))
    time_str = f" ({elapsed:.2f}s)" if elapsed > 0 else ""
    print(f"{status} | {name}{time_str}")
    if message and not passed:
        print(f"       └─ {message}")

def test_environment():
    """测试 1: 环境检查"""
    print("\n" + "="*60)
    print("测试 1: 环境检查")
    print("="*60)
    
    # 检查 PaddlePaddle
    try:
        import paddle
        paddle_version = paddle.__version__
        cuda_available = paddle.device.is_compiled_with_cuda()
        log_test("PaddlePaddle 导入", True, f"版本: {paddle_version}")
        log_test("CUDA 支持 (Paddle)", cuda_available, 
                 "GPU 可用" if cuda_available else "GPU 不可用")
    except Exception as e:
        log_test("PaddlePaddle 导入", False, str(e))
        return False
    
    # 检查 PyTorch (可选)
    try:
        import torch
        torch_version = torch.__version__
        torch_cuda = torch.cuda.is_available()
        log_test("PyTorch 导入", True, f"版本: {torch_version}")
        log_test("CUDA 支持 (PyTorch)", torch_cuda,
                 "GPU 可用" if torch_cuda else "GPU 不可用")
    except ImportError:
        log_test("PyTorch 导入", True, "未安装 (可选)")
    except Exception as e:
        log_test("PyTorch 导入", False, str(e))
    
    # 检查 PaddleOCR
    try:
        import paddleocr
        log_test("PaddleOCR 导入", True)
    except Exception as e:
        log_test("PaddleOCR 导入", False, str(e))
        return False
    
    # 检查 GPU 设备
    try:
        gpu_count = paddle.device.cuda.device_count()
        log_test("GPU 设备检测", gpu_count > 0, f"检测到 {gpu_count} 个 GPU")
    except Exception as e:
        log_test("GPU 设备检测", False, str(e))
    
    return True

def test_ocr_detection():
    """测试 2: 文字检测"""
    print("\n" + "="*60)
    print("测试 2: 文字检测 (Text Detection)")
    print("="*60)
    
    try:
        from paddleocr import TextDetection
        
        start = time.time()
        detector = TextDetection(device='gpu')
        elapsed = time.time() - start
        log_test("TextDetection 初始化", True, elapsed=elapsed)
        
        # 创建测试图像
        test_img = np.random.randint(0, 255, (480, 640, 3), dtype=np.uint8)
        
        start = time.time()
        result = detector.predict(test_img)
        elapsed = time.time() - start
        log_test("文字检测推理", True, f"检测到 {len(result)} 个结果", elapsed)
        
        return True
    except Exception as e:
        log_test("文字检测", False, str(e))
        return False

def test_ocr_recognition():
    """测试 3: 文字识别"""
    print("\n" + "="*60)
    print("测试 3: 文字识别 (Text Recognition)")
    print("="*60)
    
    try:
        from paddleocr import TextRecognition
        
        start = time.time()
        recognizer = TextRecognition(device='gpu')
        elapsed = time.time() - start
        log_test("TextRecognition 初始化", True, elapsed=elapsed)
        
        # 创建测试文本图像 (模拟裁剪的文字区域)
        test_img = np.random.randint(0, 255, (32, 320, 3), dtype=np.uint8)
        
        start = time.time()
        result = recognizer.predict(test_img)
        elapsed = time.time() - start
        log_test("文字识别推理", True, elapsed=elapsed)
        
        return True
    except Exception as e:
        log_test("文字识别", False, str(e))
        return False

def test_ocr_pipeline():
    """测试 4: 完整 OCR Pipeline"""
    print("\n" + "="*60)
    print("测试 4: 完整 OCR Pipeline")
    print("="*60)
    
    try:
        from paddleocr import PaddleOCR
        
        # 中文 OCR
        start = time.time()
        ocr_ch = PaddleOCR(lang='ch', device='gpu')
        elapsed = time.time() - start
        log_test("中文 OCR 初始化", True, elapsed=elapsed)
        
        # 测试推理
        test_img = np.random.randint(0, 255, (480, 640, 3), dtype=np.uint8)
        
        start = time.time()
        result = ocr_ch.predict(test_img)
        elapsed = time.time() - start
        log_test("中文 OCR 推理", True, elapsed=elapsed)
        
        # 英文 OCR
        start = time.time()
        ocr_en = PaddleOCR(lang='en', device='gpu')
        elapsed = time.time() - start
        log_test("英文 OCR 初始化", True, elapsed=elapsed)
        
        start = time.time()
        result = ocr_en.predict(test_img)
        elapsed = time.time() - start
        log_test("英文 OCR 推理", True, elapsed=elapsed)
        
        return True
    except Exception as e:
        log_test("OCR Pipeline", False, str(e))
        return False

def test_table_recognition():
    """测试 5: 表格识别"""
    print("\n" + "="*60)
    print("测试 5: 表格识别 (Table Recognition)")
    print("="*60)
    
    try:
        from paddleocr import TableStructureRecognition
        
        start = time.time()
        table_rec = TableStructureRecognition(device='gpu')
        elapsed = time.time() - start
        log_test("TableStructureRecognition 初始化", True, elapsed=elapsed)
        
        # 创建测试图像
        test_img = np.random.randint(0, 255, (600, 800, 3), dtype=np.uint8)
        
        start = time.time()
        result = table_rec.predict(test_img)
        elapsed = time.time() - start
        log_test("表格识别推理", True, elapsed=elapsed)
        
        return True
    except Exception as e:
        log_test("表格识别", False, str(e))
        return False

def test_layout_analysis():
    """测试 6: 版面分析"""
    print("\n" + "="*60)
    print("测试 6: 版面分析 (Layout Analysis)")
    print("="*60)
    
    try:
        from paddleocr import LayoutDetection
        
        start = time.time()
        layout = LayoutDetection(device='gpu')
        elapsed = time.time() - start
        log_test("LayoutDetection 初始化", True, elapsed=elapsed)
        
        # 创建测试图像
        test_img = np.random.randint(0, 255, (800, 600, 3), dtype=np.uint8)
        
        start = time.time()
        result = layout.predict(test_img)
        elapsed = time.time() - start
        log_test("版面分析推理", True, elapsed=elapsed)
        
        return True
    except Exception as e:
        log_test("版面分析", False, str(e))
        return False

def test_formula_recognition():
    """测试 7: 公式识别"""
    print("\n" + "="*60)
    print("测试 7: 公式识别 (Formula Recognition)")
    print("="*60)
    
    try:
        from paddleocr import FormulaRecognition
        
        start = time.time()
        formula_rec = FormulaRecognition(device='gpu')
        elapsed = time.time() - start
        log_test("FormulaRecognition 初始化", True, elapsed=elapsed)
        
        # 创建测试图像
        test_img = np.random.randint(0, 255, (64, 256, 3), dtype=np.uint8)
        
        start = time.time()
        result = formula_rec.predict(test_img)
        elapsed = time.time() - start
        log_test("公式识别推理", True, elapsed=elapsed)
        
        return True
    except Exception as e:
        log_test("公式识别", False, str(e))
        return False

def test_seal_recognition():
    """测试 8: 印章识别"""
    print("\n" + "="*60)
    print("测试 8: 印章识别 (Seal Recognition)")
    print("="*60)
    
    try:
        from paddleocr import SealRecognition
        
        start = time.time()
        seal_rec = SealRecognition(device='gpu')
        elapsed = time.time() - start
        log_test("SealRecognition 初始化", True, elapsed=elapsed)
        
        # 创建测试图像
        test_img = np.random.randint(0, 255, (256, 256, 3), dtype=np.uint8)
        
        start = time.time()
        result = seal_rec.predict(test_img)
        elapsed = time.time() - start
        log_test("印章识别推理", True, elapsed=elapsed)
        
        return True
    except Exception as e:
        log_test("印章识别", False, str(e))
        return False

def test_gpu_memory():
    """测试 9: GPU 内存管理"""
    print("\n" + "="*60)
    print("测试 9: GPU 内存管理")
    print("="*60)
    
    try:
        import paddle
        
        # 获取 GPU 内存信息
        if paddle.device.is_compiled_with_cuda():
            # 清理缓存
            paddle.device.cuda.empty_cache()
            log_test("GPU 缓存清理", True)
            
            # 同步
            paddle.device.cuda.synchronize()
            log_test("GPU 同步", True)
            
            return True
        else:
            log_test("GPU 内存管理", False, "CUDA 不可用")
            return False
    except Exception as e:
        log_test("GPU 内存管理", False, str(e))
        return False

def test_real_image_ocr():
    """测试 10: 真实图片 OCR"""
    print("\n" + "="*60)
    print("测试 10: 真实图片 OCR")
    print("="*60)
    
    try:
        from paddleocr import PaddleOCR
        import cv2
        
        # 创建一个带文字的测试图片
        test_img = np.ones((200, 400, 3), dtype=np.uint8) * 255
        cv2.putText(test_img, "Hello PaddleOCR!", (50, 100), 
                   cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 0, 0), 2)
        test_img_path = "/tmp/test_generated.jpg"
        cv2.imwrite(test_img_path, test_img)
        log_test("生成测试图片", True, test_img_path)
        
        # OCR 识别
        ocr = PaddleOCR(lang='en', device='gpu')
        
        start = time.time()
        result = ocr.predict(test_img_path)
        elapsed = time.time() - start
        
        # 检查结果
        text_count = 0
        if result and len(result) > 0:
            for item in result:
                if 'rec_texts' in item:
                    text_count += len(item['rec_texts'])
        
        log_test("真实图片 OCR", text_count > 0, 
                 f"识别到 {text_count} 个文本区域", elapsed)
        
        return True
    except Exception as e:
        log_test("真实图片 OCR", False, str(e))
        return False

def print_summary():
    """打印测试总结"""
    print("\n" + "="*60)
    print("测试总结")
    print("="*60)
    
    passed = sum(1 for _, p, _ in test_results if p)
    total = len(test_results)
    
    print(f"\n通过: {passed}/{total} ({100*passed/total:.1f}%)")
    
    if passed < total:
        print("\n失败的测试:")
        for name, p, msg in test_results:
            if not p:
                print(f"  - {name}: {msg}")
    
    return passed == total

def main():
    """主函数"""
    print("="*60)
    print("PaddleOCR 功能测试 - Jetson AGX Orin SM87")
    print("="*60)
    print(f"测试时间: {time.strftime('%Y-%m-%d %H:%M:%S')}")
    
    # 设置环境变量，减少日志输出
    os.environ['DISABLE_MODEL_SOURCE_CHECK'] = 'True'
    
    # 运行测试
    all_passed = True
    
    # 基础环境测试
    if not test_environment():
        print("\n❌ 环境检查失败，终止测试")
        return False
    
    # 核心功能测试
    test_ocr_detection()
    test_ocr_recognition()
    test_ocr_pipeline()
    
    # 高级功能测试
    test_table_recognition()
    test_layout_analysis()
    test_formula_recognition()
    test_seal_recognition()
    
    # 系统测试
    test_gpu_memory()
    test_real_image_ocr()
    
    # 打印总结
    all_passed = print_summary()
    
    if all_passed:
        print("\n🎉 所有测试通过！PaddleOCR 安装正常。")
    else:
        print("\n⚠️ 部分测试失败，请检查上述错误。")
    
    return all_passed

if __name__ == "__main__":
    success = main()
    sys.exit(0 if success else 1)

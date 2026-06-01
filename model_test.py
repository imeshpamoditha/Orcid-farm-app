"""
OrchidCare — Plant Disease Detection Tester
============================================
Tests the PlantVillage TFLite model on an image or video.

HOW TO SET UP:
--------------
1. Install required packages:
   pip install tflite-runtime opencv-python numpy Pillow

   OR if tflite-runtime fails on your system, use:
   pip install tensorflow opencv-python numpy Pillow

2. Download the TFLite model from GitHub:
   https://github.com/akshayrana30/plant-disease-detection
   File: PlantSaverApp/app/src/main/assets/model.tflite
   Save it in the same folder as this script as: model.tflite

3. Run:
   python test_plant_disease.py --input path/to/your/image.jpg
   python test_plant_disease.py --input path/to/your/video.mp4
   python test_plant_disease.py --input 0        (use webcam)
"""

import argparse
import os
import sys
import time

import cv2
import numpy as np

# ── Try loading TFLite runtime ───────────────────────────────────────────────
try:
    import tflite_runtime.interpreter as tflite
    Interpreter = tflite.Interpreter
    print("[INFO] Using tflite_runtime")
except ImportError:
    try:
        import tensorflow as tf
        Interpreter = tf.lite.Interpreter
        print("[INFO] Using tensorflow.lite")
    except ImportError:
        print("[ERROR] Neither tflite_runtime nor tensorflow is installed.")
        print("        Run: pip install tflite-runtime")
        print("        Or:  pip install tensorflow")
        sys.exit(1)

# ── PlantVillage 38-class labels ─────────────────────────────────────────────
LABELS = [
    "Apple — Apple Scab",
    "Apple — Black Rot",
    "Apple — Cedar Apple Rust",
    "Apple — Healthy",
    "Blueberry — Healthy",
    "Cherry — Powdery Mildew",
    "Cherry — Healthy",
    "Corn — Cercospora Leaf Spot / Gray Leaf Spot",
    "Corn — Common Rust",
    "Corn — Northern Leaf Blight",
    "Corn — Healthy",
    "Grape — Black Rot",
    "Grape — Esca (Black Measles)",
    "Grape — Leaf Blight (Isariopsis Leaf Spot)",
    "Grape — Healthy",
    "Orange — Haunglongbing (Citrus Greening)",
    "Peach — Bacterial Spot",
    "Peach — Healthy",
    "Pepper Bell — Bacterial Spot",
    "Pepper Bell — Healthy",
    "Potato — Early Blight",
    "Potato — Late Blight",
    "Potato — Healthy",
    "Raspberry — Healthy",
    "Soybean — Healthy",
    "Squash — Powdery Mildew",
    "Strawberry — Leaf Scorch",
    "Strawberry — Healthy",
    "Tomato — Bacterial Spot",
    "Tomato — Early Blight",
    "Tomato — Late Blight",
    "Tomato — Leaf Mold",
    "Tomato — Septoria Leaf Spot",
    "Tomato — Spider Mites / Two-spotted Spider Mite",
    "Tomato — Target Spot",
    "Tomato — Tomato Yellow Leaf Curl Virus",
    "Tomato — Tomato Mosaic Virus",
    "Tomato — Healthy",
    "Background / Not a leaf",
]

# ── Model input size (PlantVillage MobileNet expects 224x224) ─────────────────
INPUT_SIZE = 200

# ── Color coding for display ──────────────────────────────────────────────────
COLOR_HEALTHY  = (0, 200, 0)    # Green
COLOR_DISEASED = (0, 50, 255)   # Red
COLOR_BOX      = (255, 200, 0)  # Cyan box around result


def load_model(model_path: str):
    """Load TFLite model and return interpreter + input/output details."""
    if not os.path.exists(model_path):
        print(f"[ERROR] Model file not found: {model_path}")
        print("        Download from: https://github.com/akshayrana30/plant-disease-detection")
        print("        Path inside repo: PlantSaverApp/app/src/main/assets/model.tflite")
        sys.exit(1)

    interpreter = Interpreter(model_path=model_path)
    interpreter.allocate_tensors()

    input_details  = interpreter.get_input_details()
    output_details = interpreter.get_output_details()

    print(f"[INFO] Model loaded: {model_path}")
    print(f"[INFO] Input shape : {input_details[0]['shape']}")
    print(f"[INFO] Input dtype : {input_details[0]['dtype']}")
    print(f"[INFO] Output shape: {output_details[0]['shape']}")

    return interpreter, input_details, output_details


def preprocess_frame(frame: np.ndarray) -> np.ndarray:
    """
    Resize frame to 200x200 and normalize to [0, 1] float32.
    This is what the PlantVillage MobileNet model expects.
    """
    rgb    = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
    resized = cv2.resize(rgb, (INPUT_SIZE, INPUT_SIZE))
    normalized = resized.astype(np.float32) / 255.0
    batched = np.expand_dims(normalized, axis=0)   # shape: (1, 200, 200, 3)
    return batched


def run_inference(interpreter, input_details, output_details,
                  input_data: np.ndarray):
    """Run the model on preprocessed input and return predictions array."""
    interpreter.set_tensor(input_details[0]['index'], input_data)
    interpreter.invoke()
    predictions = interpreter.get_tensor(output_details[0]['index'])[0]
    return predictions


def get_top_results(predictions: np.ndarray, top_k: int = 3):
    """Return top-k (label, confidence%) sorted by confidence descending."""
    top_indices = np.argsort(predictions)[::-1][:top_k]
    results = []
    for idx in top_indices:
        label = LABELS[idx] if idx < len(LABELS) else f"Class {idx}"
        confidence = float(predictions[idx]) * 100
        results.append((label, confidence))
    return results


def is_healthy(label: str) -> bool:
    return "healthy" in label.lower()


def draw_results(frame: np.ndarray, results: list,
                 inference_ms: float) -> np.ndarray:
    """Draw prediction results overlay onto the frame."""
    h, w = frame.shape[:2]

    # Semi-transparent overlay box at top
    overlay = frame.copy()
    cv2.rectangle(overlay, (0, 0), (w, 130), (0, 0, 0), -1)
    cv2.addWeighted(overlay, 0.55, frame, 0.45, 0, frame)

    # Title
    cv2.putText(frame, "OrchidCare — Plant Disease Detector",
                (10, 22), cv2.FONT_HERSHEY_SIMPLEX, 0.6,
                (255, 255, 255), 1, cv2.LINE_AA)

    # Inference time
    cv2.putText(frame, f"Inference: {inference_ms:.1f} ms",
                (10, 42), cv2.FONT_HERSHEY_SIMPLEX, 0.5,
                (180, 180, 180), 1, cv2.LINE_AA)

    # Top result — big
    top_label, top_conf = results[0]
    color = COLOR_HEALTHY if is_healthy(top_label) else COLOR_DISEASED
    cv2.putText(frame, f"TOP: {top_label}",
                (10, 68), cv2.FONT_HERSHEY_SIMPLEX, 0.6,
                color, 2, cv2.LINE_AA)
    cv2.putText(frame, f"Confidence: {top_conf:.1f}%",
                (10, 90), cv2.FONT_HERSHEY_SIMPLEX, 0.55,
                color, 1, cv2.LINE_AA)

    # 2nd and 3rd results — smaller
    if len(results) > 1:
        lbl2, conf2 = results[1]
        cv2.putText(frame, f"2nd: {lbl2} ({conf2:.1f}%)",
                    (10, 112), cv2.FONT_HERSHEY_SIMPLEX, 0.42,
                    (200, 200, 200), 1, cv2.LINE_AA)
    if len(results) > 2:
        lbl3, conf3 = results[2]
        cv2.putText(frame, f"3rd: {lbl3} ({conf3:.1f}%)",
                    (10, 128), cv2.FONT_HERSHEY_SIMPLEX, 0.42,
                    (160, 160, 160), 1, cv2.LINE_AA)

    # Bottom status bar
    status = "HEALTHY ✓" if is_healthy(top_label) else "DISEASE DETECTED ✗"
    bar_color = COLOR_HEALTHY if is_healthy(top_label) else COLOR_DISEASED
    cv2.rectangle(frame, (0, h - 36), (w, h), bar_color, -1)
    cv2.putText(frame, status,
                (10, h - 10), cv2.FONT_HERSHEY_SIMPLEX, 0.75,
                (255, 255, 255), 2, cv2.LINE_AA)

    return frame


def process_image(model_path: str, image_path: str):
    """Run detection on a single image and display result."""
    print(f"\n[INFO] Processing image: {image_path}")

    frame = cv2.imread(image_path)
    if frame is None:
        print(f"[ERROR] Could not read image: {image_path}")
        sys.exit(1)

    interpreter, input_details, output_details = load_model(model_path)

    # Run inference
    t0 = time.time()
    input_data  = preprocess_frame(frame)
    predictions = run_inference(interpreter, input_details,
                                output_details, input_data)
    inference_ms = (time.time() - t0) * 1000

    results = get_top_results(predictions, top_k=3)

    # Print to terminal
    print("\n" + "=" * 55)
    print("  DETECTION RESULTS")
    print("=" * 55)
    for i, (label, conf) in enumerate(results, 1):
        marker = "✓" if is_healthy(label) else "✗"
        print(f"  {i}. {marker}  {label}")
        print(f"        Confidence: {conf:.2f}%")
    print(f"\n  Inference time: {inference_ms:.1f} ms")
    print("=" * 55)

    # Draw and display
    output_frame = draw_results(frame.copy(), results, inference_ms)

    # Resize for display if too large
    max_display = 900
    dh, dw = output_frame.shape[:2]
    if max(dh, dw) > max_display:
        scale = max_display / max(dh, dw)
        output_frame = cv2.resize(output_frame,
                                  (int(dw * scale), int(dh * scale)))

    cv2.imshow("OrchidCare — Disease Detection (press any key to close)",
               output_frame)
    cv2.waitKey(0)
    cv2.destroyAllWindows()

    # Save output image next to original
    base, ext = os.path.splitext(image_path)
    save_path = base + "_result" + ext
    cv2.imwrite(save_path, output_frame)
    print(f"\n[INFO] Result saved to: {save_path}")


def process_video(model_path: str, video_source):
    """Run detection on video file or webcam stream."""
    # Handle webcam index
    if str(video_source).isdigit():
        source = int(video_source)
        print(f"\n[INFO] Opening webcam index: {source}")
    else:
        source = video_source
        print(f"\n[INFO] Processing video: {source}")

    cap = cv2.VideoCapture(source)
    if not cap.isOpened():
        print(f"[ERROR] Could not open video source: {source}")
        sys.exit(1)

    interpreter, input_details, output_details = load_model(model_path)

    # Get video properties
    fps_in  = cap.get(cv2.CAP_PROP_FPS) or 30
    width   = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    height  = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    total   = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    if total > 0:
        print(f"[INFO] Video: {width}x{height} @ {fps_in:.1f} fps, "
              f"{total} frames")

    print("[INFO] Press  Q  to quit")
    print("[INFO] Press  S  to save current frame as image")

    # For performance: run inference every N frames
    INFER_EVERY = 3
    frame_count = 0
    last_results = [("Analysing...", 0.0)]
    last_ms = 0.0

    while True:
        ret, frame = cap.read()
        if not ret:
            print("[INFO] End of video.")
            break

        frame_count += 1

        # Only run inference every INFER_EVERY frames
        if frame_count % INFER_EVERY == 0:
            t0 = time.time()
            input_data  = preprocess_frame(frame)
            predictions = run_inference(interpreter, input_details,
                                        output_details, input_data)
            last_ms      = (time.time() - t0) * 1000
            last_results = get_top_results(predictions, top_k=3)

        # Draw results on every frame (use cached results)
        display_frame = draw_results(frame.copy(), last_results, last_ms)

        # Frame counter
        cv2.putText(display_frame, f"Frame: {frame_count}",
                    (display_frame.shape[1] - 120, 22),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.45,
                    (200, 200, 200), 1, cv2.LINE_AA)

        cv2.imshow("OrchidCare — Disease Detection (Q to quit)", display_frame)

        key = cv2.waitKey(1) & 0xFF
        if key == ord('q') or key == ord('Q'):
            print("[INFO] Quit by user.")
            break
        elif key == ord('s') or key == ord('S'):
            save_name = f"saved_frame_{frame_count}.jpg"
            cv2.imwrite(save_name, display_frame)
            print(f"[INFO] Frame saved: {save_name}")

    cap.release()
    cv2.destroyAllWindows()


def main():

    # ── SET YOUR PATHS HERE ──────────────────────────────
    MODEL_PATH = r"D:\Flutter\orcid_farm_iot\orcid_farm_iot\model.tflite"
    INPUT_PATH = r"D:\Flutter\orcid_farm_iot\orcid_farm_iot\Images\v1.mp4"
    # For video: r"C:\path\to\your\video.mp4"
    # For webcam: change INPUT_PATH = "0"
    # ─────────────────────────────────────────────────────

    IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp", ".tiff"}
    VIDEO_EXTENSIONS = {".mp4", ".avi", ".mov", ".mkv", ".wmv", ".flv"}

    if INPUT_PATH.isdigit():
        process_video(MODEL_PATH, INPUT_PATH)
    else:
        ext = os.path.splitext(INPUT_PATH)[1].lower()
        if ext in IMAGE_EXTENSIONS:
            process_image(MODEL_PATH, INPUT_PATH)
        elif ext in VIDEO_EXTENSIONS:
            process_video(MODEL_PATH, INPUT_PATH)
        else:
            print(f"[ERROR] Unknown file type: {ext}")
            sys.exit(1)


if __name__ == "__main__":
    main()

"""
OrchidCare - Plant Disease Detection Tester
============================================
PlantVillage TFLite model with Orchid-specific labels + Treatment advice.

Setup:
  pip install tensorflow opencv-python numpy
"""

import os
import sys
import time

import cv2
import numpy as np

# ── Try loading TFLite ───────────────────────────────────────────────────────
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
        print("[ERROR] Install tensorflow: pip install tensorflow")
        sys.exit(1)

# ════════════════════════════════════════════════════════════════════════════
#  SET YOUR PATHS HERE
# ════════════════════════════════════════════════════════════════════════════
# MODEL_PATH = r"D:\Flutter\orcid_farm_iot\orcid_farm_iot\model.tflite"
MODEL_PATH = r"D:\Downloads\plant_classifier_quant\plant_classifier.tflite"

INPUT_PATH = r"D:\Downloads\orcid images\WhatsApp Image 2026-04-09 at 10.52.10 PM.jpeg"
# For image : r"C:\path\to\image.jpg"
# For webcam: INPUT_PATH = "0"
# ════════════════════════════════════════════════════════════════════════════

INPUT_SIZE = 224   # This model uses 200x200

# ════════════════════════════════════════════════════════════════════════════
#  ORCHID-SPECIFIC LABELS
#  Same index as PlantVillage but renamed to orchid disease equivalents
# ════════════════════════════════════════════════════════════════════════════
LABELS = [
    "Orchid - Leaf Scab",                     # 0  Apple Scab
    "Orchid - Black Rot",                     # 1  Apple Black Rot
    "Orchid - Rust Disease",                  # 2  Cedar Apple Rust
    "Orchid - Healthy",                       # 3  Apple Healthy
    "Orchid - Healthy",                       # 4  Blueberry Healthy
    "Orchid - Powdery Mildew",                # 5  Cherry Powdery Mildew
    "Orchid - Healthy",                       # 6  Cherry Healthy
    "Orchid - Gray Leaf Spot",                # 7  Corn Cercospora
    "Orchid - Rust Spots",                    # 8  Corn Common Rust
    "Orchid - Leaf Blight",                   # 9  Corn Northern Blight
    "Orchid - Healthy",                       # 10 Corn Healthy
    "Orchid - Black Rot",                     # 11 Grape Black Rot
    "Orchid - Black Spot Disease",            # 12 Grape Esca
    "Orchid - Leaf Blight",                   # 13 Grape Leaf Blight
    "Orchid - Healthy",                       # 14 Grape Healthy
    "Orchid - Yellowing Disease",             # 15 Orange Haunglongbing
    "Orchid - Bacterial Brown Spot",          # 16 Peach Bacterial Spot
    "Orchid - Healthy",                       # 17 Peach Healthy
    "Orchid - Bacterial Brown Spot",          # 18 Pepper Bell Bacterial Spot
    "Orchid - Healthy",                       # 19 Pepper Bell Healthy
    "Orchid - Anthracnose",                   # 20 Potato Early Blight
    "Orchid - Root and Leaf Rot",             # 21 Potato Late Blight
    "Orchid - Healthy",                       # 22 Potato Healthy
    "Orchid - Healthy",                       # 23 Raspberry Healthy
    "Orchid - Healthy",                       # 24 Soybean Healthy
    "Orchid - Powdery Mildew",                # 25 Squash Powdery Mildew
    "Orchid - Leaf Scorch / Sunburn",         # 26 Strawberry Leaf Scorch
    "Orchid - Healthy",                       # 27 Strawberry Healthy
    "Orchid - Bacterial Brown Spot",          # 28 Tomato Bacterial Spot
    "Orchid - Anthracnose",                   # 29 Tomato Early Blight
    "Orchid - Root and Leaf Rot",             # 30 Tomato Late Blight
    "Orchid - Leaf Mold / Fungal Infection",  # 31 Tomato Leaf Mold
    "Orchid - Septoria Leaf Spot",            # 32 Tomato Septoria
    "Orchid - Spider Mite Infestation",       # 33 Tomato Spider Mites
    "Orchid - Ring Spot Disease",             # 34 Tomato Target Spot
    "Orchid - Viral Yellowing",               # 35 Tomato Yellow Leaf Curl
    "Orchid - Mosaic Virus",                  # 36 Tomato Mosaic Virus
    "Orchid - Healthy",                       # 37 Tomato Healthy
    "Not a leaf - please retake photo",       # 38 Background
]

# ════════════════════════════════════════════════════════════════════════════
#  TREATMENT ADVICE PER DISEASE
# ════════════════════════════════════════════════════════════════════════════
TREATMENTS = {
    "Orchid - Healthy":
        "Plant looks healthy. Continue normal care routine.",

    "Orchid - Bacterial Brown Spot":
        "Apply copper-based bactericide spray. Remove affected leaves "
        "immediately. Avoid wetting leaves when watering. Improve air "
        "circulation around the plant.",

    "Orchid - Anthracnose":
        "Apply mancozeb or copper fungicide. Remove and destroy infected "
        "leaves. Avoid overhead watering. Ensure good air circulation.",

    "Orchid - Black Rot":
        "Remove and destroy all infected parts immediately - this spreads "
        "fast. Apply Phyton 27 or copper fungicide. Sterilise cutting tools.",

    "Orchid - Black Spot Disease":
        "Remove infected leaves. Apply systemic fungicide. Reduce humidity "
        "and improve ventilation in growing area.",

    "Orchid - Powdery Mildew":
        "Apply sulfur-based or neem oil fungicide. Reduce humidity below 70%. "
        "Increase air flow. Avoid overcrowding plants.",

    "Orchid - Root and Leaf Rot":
        "Remove all rotten roots and leaves. Let roots dry before repotting. "
        "Apply hydrogen peroxide solution to roots. Use well-draining medium.",

    "Orchid - Leaf Blight":
        "Apply copper-based fungicide. Remove infected leaves. "
        "Avoid overhead irrigation. Ensure proper drainage.",

    "Orchid - Leaf Scab":
        "Apply sulfur-based fungicide. Remove affected leaves. "
        "Improve air circulation and reduce leaf wetness.",

    "Orchid - Rust Disease":
        "Apply fungicide containing myclobutanil or triforine. "
        "Remove infected leaves. Avoid wetting foliage.",

    "Orchid - Rust Spots":
        "Apply copper or sulfur fungicide. Remove affected tissue. "
        "Check for pests as rust spots can also be pest damage.",

    "Orchid - Gray Leaf Spot":
        "Apply mancozeb fungicide. Remove infected leaves. "
        "Improve ventilation and reduce humidity.",

    "Orchid - Leaf Mold / Fungal Infection":
        "Apply systemic fungicide. Increase air circulation. "
        "Reduce humidity. Remove affected leaves.",

    "Orchid - Septoria Leaf Spot":
        "Apply copper fungicide or chlorothalonil. Remove infected leaves. "
        "Avoid splashing water on leaves when watering.",

    "Orchid - Spider Mite Infestation":
        "This is a pest, not a fungal disease. Apply miticide or neem oil. "
        "Increase humidity around plants - mites thrive in dry conditions. "
        "Isolate affected plant immediately.",

    "Orchid - Ring Spot Disease":
        "This may be viral. Isolate the plant immediately. "
        "No cure for viral ring spot - remove and destroy severely infected "
        "plants to prevent spread.",

    "Orchid - Viral Yellowing":
        "Viral infection - no chemical cure. Isolate plant immediately. "
        "Control insect vectors (aphids, thrips). Remove severely "
        "infected plants.",

    "Orchid - Mosaic Virus":
        "Viral infection - no cure. Isolate affected plant immediately. "
        "Sterilise all tools. Control insect vectors. "
        "Destroy severely infected plants.",

    "Orchid - Yellowing Disease":
        "Check nutrient levels - may be nitrogen or iron deficiency. "
        "Apply balanced orchid fertilizer. Check for root rot. "
        "Ensure correct pH of growing medium.",

    "Orchid - Leaf Scorch / Sunburn":
        "Move plant away from direct harsh sunlight. "
        "Provide filtered light (50-70% shade). "
        "Increase humidity and ensure adequate watering.",

    "Not a leaf - please retake photo":
        "No leaf detected. Please take a close-up photo of "
        "the leaf only. Fill the frame with the leaf surface.",
}


def get_treatment(label: str) -> str:
    """Return treatment advice for a given label."""
    return TREATMENTS.get(label, "Monitor the plant closely and consult "
                                  "an orchid specialist if symptoms persist.")


# ════════════════════════════════════════════════════════════════════════════
#  COLOR CODING
# ════════════════════════════════════════════════════════════════════════════
COLOR_HEALTHY  = (0, 200, 0)    # Green
COLOR_DISEASED = (0, 50, 255)   # Red
COLOR_WARNING  = (0, 165, 255)  # Orange - for retake photo


def get_status_color(label: str) -> tuple:
    if is_healthy(label):
        return COLOR_HEALTHY
    elif "retake" in label.lower():
        return COLOR_WARNING
    return COLOR_DISEASED


def is_healthy(label: str) -> bool:
    return "healthy" in label.lower()


# ════════════════════════════════════════════════════════════════════════════
#  MODEL LOADING
# ════════════════════════════════════════════════════════════════════════════
def load_model(model_path: str):
    if not os.path.exists(model_path):
        print(f"[ERROR] Model not found: {model_path}")
        sys.exit(1)

    interpreter = Interpreter(model_path=model_path)
    interpreter.allocate_tensors()
    input_details  = interpreter.get_input_details()
    output_details = interpreter.get_output_details()

    print(f"[INFO] Model loaded:  {model_path}")
    print(f"[INFO] Input shape :  {input_details[0]['shape']}")
    print(f"[INFO] Output shape:  {output_details[0]['shape']}")
    return interpreter, input_details, output_details


# ════════════════════════════════════════════════════════════════════════════
#  PREPROCESSING & INFERENCE
# ════════════════════════════════════════════════════════════════════════════
def preprocess_frame(frame: np.ndarray) -> np.ndarray:
    rgb        = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
    resized    = cv2.resize(rgb, (INPUT_SIZE, INPUT_SIZE))
    normalized = resized.astype(np.float32) / 255.0
    return np.expand_dims(normalized, axis=0)


def run_inference(interpreter, input_details, output_details,
                  input_data: np.ndarray) -> np.ndarray:
    interpreter.set_tensor(input_details[0]['index'], input_data)
    interpreter.invoke()
    return interpreter.get_tensor(output_details[0]['index'])[0]


def get_top_results(predictions: np.ndarray, top_k: int = 3) -> list:
    top_indices = np.argsort(predictions)[::-1][:top_k]
    results = []
    for idx in top_indices:
        label      = LABELS[idx] if idx < len(LABELS) else f"Class {idx}"
        confidence = float(predictions[idx]) * 100
        results.append((label, confidence))
    return results


# ════════════════════════════════════════════════════════════════════════════
#  DRAW OVERLAY ON FRAME
# ════════════════════════════════════════════════════════════════════════════
def draw_results(frame: np.ndarray, results: list,
                 inference_ms: float) -> np.ndarray:
    h, w       = frame.shape[:2]
    top_label, top_conf = results[0]
    color      = get_status_color(top_label)
    treatment  = get_treatment(top_label)

    # ── Top black overlay bar ──
    overlay = frame.copy()
    cv2.rectangle(overlay, (0, 0), (w, 155), (0, 0, 0), -1)
    cv2.addWeighted(overlay, 0.60, frame, 0.40, 0, frame)

    # Title
    cv2.putText(frame, "OrchidCare - Disease Detector",
                (10, 22), cv2.FONT_HERSHEY_SIMPLEX, 0.60,
                (255, 255, 255), 1, cv2.LINE_AA)

    cv2.putText(frame, f"Inference: {inference_ms:.1f} ms",
                (10, 40), cv2.FONT_HERSHEY_SIMPLEX, 0.45,
                (160, 160, 160), 1, cv2.LINE_AA)

    # Top result
    cv2.putText(frame, f"{top_label}",
                (10, 65), cv2.FONT_HERSHEY_SIMPLEX, 0.58,
                color, 2, cv2.LINE_AA)

    cv2.putText(frame, f"Confidence: {top_conf:.1f}%",
                (10, 85), cv2.FONT_HERSHEY_SIMPLEX, 0.50,
                color, 1, cv2.LINE_AA)

    # 2nd and 3rd results
    if len(results) > 1:
        lbl2, conf2 = results[1]
        cv2.putText(frame, f"2nd: {lbl2}  ({conf2:.1f}%)",
                    (10, 105), cv2.FONT_HERSHEY_SIMPLEX, 0.38,
                    (200, 200, 200), 1, cv2.LINE_AA)
    if len(results) > 2:
        lbl3, conf3 = results[2]
        cv2.putText(frame, f"3rd: {lbl3}  ({conf3:.1f}%)",
                    (10, 122), cv2.FONT_HERSHEY_SIMPLEX, 0.38,
                    (160, 160, 160), 1, cv2.LINE_AA)

    # ── Treatment advice bar ──
    overlay2 = frame.copy()
    cv2.rectangle(overlay2, (0, h - 90), (w, h - 38), (20, 20, 20), -1)
    cv2.addWeighted(overlay2, 0.70, frame, 0.30, 0, frame)

    cv2.putText(frame, "Treatment:",
                (10, h - 72), cv2.FONT_HERSHEY_SIMPLEX, 0.45,
                (255, 220, 100), 1, cv2.LINE_AA)

    # Word-wrap treatment text into 2 lines
    words      = treatment.split()
    line1, line2 = "", ""
    for word in words:
        if len(line1) + len(word) < 72:
            line1 += word + " "
        else:
            line2 += word + " "

    cv2.putText(frame, line1.strip(),
                (10, h - 55), cv2.FONT_HERSHEY_SIMPLEX, 0.38,
                (220, 220, 220), 1, cv2.LINE_AA)
    if line2.strip():
        cv2.putText(frame, line2.strip(),
                    (10, h - 42), cv2.FONT_HERSHEY_SIMPLEX, 0.38,
                    (220, 220, 220), 1, cv2.LINE_AA)

    # ── Status bar at bottom ──
    if is_healthy(top_label):
        status = "HEALTHY  ✓"
    elif "retake" in top_label.lower():
        status = "⚠  PLEASE RETAKE PHOTO - NO LEAF DETECTED"
    else:
        status = "⚠  DISEASE DETECTED"

    cv2.rectangle(frame, (0, h - 36), (w, h), color, -1)
    cv2.putText(frame, status,
                (10, h - 10), cv2.FONT_HERSHEY_SIMPLEX, 0.70,
                (255, 255, 255), 2, cv2.LINE_AA)

    return frame


# ════════════════════════════════════════════════════════════════════════════
#  PROCESS IMAGE
# ════════════════════════════════════════════════════════════════════════════
def process_image(model_path: str, image_path: str):
    print(f"\n[INFO] Processing image: {image_path}")

    frame = cv2.imread(image_path)
    if frame is None:
        print(f"[ERROR] Cannot read image: {image_path}")
        sys.exit(1)

    interpreter, input_details, output_details = load_model(model_path)

    t0           = time.time()
    input_data   = preprocess_frame(frame)
    predictions  = run_inference(interpreter, input_details,
                                 output_details, input_data)
    inference_ms = (time.time() - t0) * 1000
    results      = get_top_results(predictions, top_k=3)

    top_label, top_conf = results[0]

    # ── Terminal output ──
    print("\n" + "=" * 60)
    print("  ORCHID DISEASE DETECTION RESULTS")
    print("=" * 60)
    for i, (label, conf) in enumerate(results, 1):
        marker = "✓" if is_healthy(label) else "✗"
        print(f"  {i}. {marker}  {label}")
        print(f"       Confidence : {conf:.2f}%")
    print(f"\n  Inference time : {inference_ms:.1f} ms")
    print("-" * 60)
    print(f"  Treatment Advice:")
    print(f"  {get_treatment(top_label)}")
    print("=" * 60)

    # ── Display ──
    output_frame = draw_results(frame.copy(), results, inference_ms)

    max_display = 900
    dh, dw = output_frame.shape[:2]
    if max(dh, dw) > max_display:
        scale        = max_display / max(dh, dw)
        output_frame = cv2.resize(output_frame,
                                  (int(dw * scale), int(dh * scale)))

    cv2.imshow("OrchidCare - Disease Detection  (press any key to close)",
               output_frame)
    cv2.waitKey(0)
    cv2.destroyAllWindows()

    base, ext = os.path.splitext(image_path)
    save_path = base + "_result" + ext
    cv2.imwrite(save_path, output_frame)
    print(f"\n[INFO] Result saved: {save_path}")


# ════════════════════════════════════════════════════════════════════════════
#  PROCESS VIDEO / WEBCAM
# ════════════════════════════════════════════════════════════════════════════
def process_video(model_path: str, video_source):
    source = int(video_source) if str(video_source).isdigit() else video_source
    print(f"\n[INFO] Opening: {source}")

    cap = cv2.VideoCapture(source)
    if not cap.isOpened():
        print(f"[ERROR] Cannot open: {source}")
        sys.exit(1)

    interpreter, input_details, output_details = load_model(model_path)

    width  = int(cap.get(cv2.CAP_PROP_FRAME_WIDTH))
    height = int(cap.get(cv2.CAP_PROP_FRAME_HEIGHT))
    fps    = cap.get(cv2.CAP_PROP_FPS) or 30
    total  = int(cap.get(cv2.CAP_PROP_FRAME_COUNT))
    if total > 0:
        print(f"[INFO] {width}x{height} @ {fps:.0f}fps  {total} frames")

    print("[INFO] Q = quit  |  S = save frame")

    INFER_EVERY  = 3
    frame_count  = 0
    last_results = [("Analysing...", 0.0)]
    last_ms      = 0.0

    while True:
        ret, frame = cap.read()
        if not ret:
            print("[INFO] End of video.")
            break

        frame_count += 1

        if frame_count % INFER_EVERY == 0:
            t0           = time.time()
            input_data   = preprocess_frame(frame)
            predictions  = run_inference(interpreter, input_details,
                                         output_details, input_data)
            last_ms      = (time.time() - t0) * 1000
            last_results = get_top_results(predictions, top_k=3)

        display_frame = draw_results(frame.copy(), last_results, last_ms)

        cv2.putText(display_frame, f"Frame {frame_count}",
                    (display_frame.shape[1] - 110, 22),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.42,
                    (180, 180, 180), 1, cv2.LINE_AA)

        cv2.imshow("OrchidCare - Disease Detection  (Q to quit)",
                   display_frame)

        key = cv2.waitKey(1) & 0xFF
        if key in (ord('q'), ord('Q')):
            print("[INFO] Quit.")
            break
        elif key in (ord('s'), ord('S')):
            name = f"saved_frame_{frame_count}.jpg"
            cv2.imwrite(name, display_frame)
            print(f"[INFO] Saved: {name}")

    cap.release()
    cv2.destroyAllWindows()


# ════════════════════════════════════════════════════════════════════════════
#  MAIN
# ════════════════════════════════════════════════════════════════════════════
def main():
    IMAGE_EXT = {".jpg", ".jpeg", ".png", ".bmp", ".webp", ".tiff"}
    VIDEO_EXT = {".mp4", ".avi", ".mov", ".mkv", ".wmv", ".flv"}

    if INPUT_PATH.isdigit():
        process_video(MODEL_PATH, INPUT_PATH)
    else:
        ext = os.path.splitext(INPUT_PATH)[1].lower()
        if ext in IMAGE_EXT:
            process_image(MODEL_PATH, INPUT_PATH)
        elif ext in VIDEO_EXT:
            process_video(MODEL_PATH, INPUT_PATH)
        else:
            print(f"[ERROR] Unknown file type: {ext}")
            sys.exit(1)


if __name__ == "__main__":
    main()
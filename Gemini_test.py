"""
OrchidCare — Gemini API Disease Detection Tester
=================================================
Sends an orchid leaf image to Gemini API and gets
disease analysis + treatment advice back.

Setup:
  pip install google-genai pillow
"""

import os
import sys
from pathlib import Path

try:
    from google import genai
    from google.genai import types
    from PIL import Image
except ImportError:
    print("[ERROR] Run: pip install google-genai pillow")
    sys.exit(1)

# ════════════════════════════════════════════════════════════════════════════
#  SET THESE
# ════════════════════════════════════════════════════════════════════════════
GEMINI_API_KEY = "YOUR_GEMINI_API_KEY_HERE"   # ← paste your key here
IMAGE_PATH     = r"D:\Flutter\orcid_farm_iot\orcid_farm_iot\Images\6.jpeg"
# ════════════════════════════════════════════════════════════════════════════

# PROMPT = """
# You are an expert orchid plant pathologist with 20 years of experience 
# diagnosing orchid diseases and health issues.

# Carefully examine this orchid plant image and provide your analysis.

# Respond in this EXACT format and nothing else:

# STATUS: [write only HEALTHY or DISEASED or UNCERTAIN]

# ISSUES FOUND:
# [List each issue you see as a short bullet point. If healthy write "None detected."]

# SEVERITY: [write only MILD or MODERATE or SEVERE or NONE]

# TREATMENT:
# [For each issue, give one short sentence of what to do. Be specific and practical. If healthy write "Continue normal care routine."]

# ADDITIONAL NOTES:
# [One or two sentences of any other observations about the plant condition. Keep it simple.]

# Rules:
# - Be direct and simple — the reader is a farmer, not a scientist
# - Do not use technical Latin names — use plain English
# - Keep each point to one short sentence maximum
# - If the image does not show a clear leaf or plant, say so in ISSUES FOUND
# """

PROMPT = """
You are an expert orchid plant pathologist.

Carefully examine this orchid leaf image and look specifically for TIP ROT.

TIP ROT signs to look for:
- Brown or black discoloration starting at the leaf tip
- Dead or rotting tissue at the tip of the leaf
- Soft, mushy or dried out brown area at the leaf tip
- Dark rot spreading inward from the tip

Respond in this EXACT format and nothing else:

STATUS: [DISEASED or HEALTHY]

DISEASE: [write only "Tip Rot" if tip rot is detected, otherwise write "None"]

TREATMENT: [If tip rot detected write exactly: "Prune the rotted tip with sterilized scissors and apply cinnamon powder to the cut." If healthy write exactly: "Plant looks healthy. Continue normal care routine."]
"""

def load_image(image_path: str):
    path = Path(image_path)
    if not path.exists():
        print(f"[ERROR] Image not found: {image_path}")
        sys.exit(1)
    supported = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
    if path.suffix.lower() not in supported:
        print(f"[ERROR] Unsupported format: {path.suffix}")
        sys.exit(1)
    img = Image.open(image_path)
    print(f"[INFO] Image loaded: {path.name}  ({img.size[0]}x{img.size[1]})")
    return img


def analyse_image(image_path: str, api_key: str):
    # Configure new SDK
    client = genai.Client(api_key=api_key)

    img = load_image(image_path)

    print("[INFO] Sending image to Gemini API...")
    print("[INFO] Waiting for response...\n")

    response = client.models.generate_content(
        model="gemini-2.5-flash",
        contents=[PROMPT, img],
    )

    return response.text


def print_result(result: str, image_path: str):
    print("=" * 60)
    print("  ORCHIDCARE — GEMINI DISEASE ANALYSIS")
    print("=" * 60)
    print(f"  Image: {Path(image_path).name}")
    print("=" * 60)
    print()
    print(result)
    print()
    print("=" * 60)

    result_upper = result.upper()
    if "STATUS: HEALTHY" in result_upper:
        print("  SUCCESS  RESULT: PLANT IS HEALTHY")
    elif "STATUS: DISEASED" in result_upper:
        print("  ALERT    RESULT: DISEASE DETECTED")
    elif "STATUS: UNCERTAIN" in result_upper:
        print("  WARNING  RESULT: UNCERTAIN — RETAKE PHOTO")
    print("=" * 60)


def main():
    if GEMINI_API_KEY == "YOUR_GEMINI_API_KEY_HERE":
        print("[ERROR] Please set your Gemini API key in the script.")
        print("        Get a free key at: https://aistudio.google.com/app/apikey")
        sys.exit(1)

    print("\n" + "=" * 60)
    print("  OrchidCare — Gemini Disease Detection Test")
    print("=" * 60)
    print(f"  Model : gemini-2.0-flash")
    print(f"  Image : {IMAGE_PATH}")
    print("=" * 60 + "\n")

    try:
        result = analyse_image(IMAGE_PATH, GEMINI_API_KEY)
        print_result(result, IMAGE_PATH)

    except Exception as e:
        error_msg = str(e)
        if "API_KEY_INVALID" in error_msg or "invalid" in error_msg.lower():
            print("[ERROR] Invalid API key. Check your key and try again.")
        elif "quota" in error_msg.lower():
            print("[ERROR] API quota exceeded. Wait or upgrade your plan.")
        elif "SAFETY" in error_msg:
            print("[ERROR] Image blocked by safety filters. Try a clearer photo.")
        else:
            print(f"[ERROR] {error_msg}")
        sys.exit(1)


if __name__ == "__main__":
    main()
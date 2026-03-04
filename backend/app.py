from flask import Flask, request, jsonify
from flask_cors import CORS
from functools import wraps
import os, tempfile, time, re
import cv2
import easyocr
import numpy as np
from PIL import Image
import firebase_admin
from firebase_admin import credentials, auth

# ── Flask setup ───────────────────────────────────────────────────────────────
app = Flask(__name__)
CORS(app)

# ── Firebase Admin init ───────────────────────────────────────────────────────
FIREBASE_CRED_PATH = "firebase_service_account.json"
if not firebase_admin._apps:
    cred = credentials.Certificate(FIREBASE_CRED_PATH)
    firebase_admin.initialize_app(cred)

# ── EasyOCR reader — loaded ONCE at startup ────────────────────────────────────
# Loading here means the first request is instant instead of paying a 20-30s
# cold-start penalty inside the request handler.
print("[startup] Loading EasyOCR model...")
_t0 = time.time()
reader = easyocr.Reader(
    ["en"],
    gpu=False,
    model_storage_directory=os.path.join(
        os.path.dirname(__file__), "easyocr_models"
    ),
    download_enabled=True,
)
print(f"[startup] EasyOCR ready in {time.time() - _t0:.1f}s")

# ── Tuning constants ──────────────────────────────────────────────────────────
# Longest side of the image before OCR.
# 1024px captures every detail on a typical business card while reducing
# a 2160x3840 photo from ~8M pixels down to ~590k pixels (93% fewer).
MAX_LONG_SIDE = 1024

# If the first preprocessing pass already yields this many words we skip the
# remaining variants — no point spending extra CPU time.
EARLY_EXIT_WORDS = 6

# ── Auth decorator ────────────────────────────────────────────────────────────
def firebase_token_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        auth_header = request.headers.get("Authorization", "")
        if not auth_header.startswith("Bearer "):
            return jsonify({"error": "Missing or invalid Authorization header"}), 401
        token = auth_header[7:].strip()
        try:
            decoded = auth.verify_id_token(token)
            request.user = decoded
        except Exception as e:
            print(f"[auth] Token verification failed: {e}")
            return jsonify({"error": "Invalid Firebase token"}), 401
        return f(*args, **kwargs)
    return decorated

# ── Resize helper ─────────────────────────────────────────────────────────────
def _smart_resize(img_bgr):
    """
    Scale so the LONGEST dimension <= MAX_LONG_SIDE.
    Old code only capped WIDTH at 1600 — a portrait 2160x3840 image became
    1600x2844 (still 4.5M pixels).  Capping on longest side gives 576x1024
    (~590k pixels), which is 87% faster for EasyOCR.
    """
    h, w = img_bgr.shape[:2]
    long_side = max(h, w)
    if long_side <= MAX_LONG_SIDE:
        return img_bgr
    scale = MAX_LONG_SIDE / long_side
    new_w, new_h = int(w * scale), int(h * scale)
    resized = cv2.resize(img_bgr, (new_w, new_h), interpolation=cv2.INTER_AREA)
    print(f"[resize] {w}x{h} -> {new_w}x{new_h}  (scale={scale:.3f}, "
          f"pixels {w*h:,} -> {new_w*new_h:,})")
    return resized

# ── Preprocessing variants ────────────────────────────────────────────────────
def _build_variants(img_bgr):
    """
    3 variants ordered by effectiveness for business cards.
    - Reduced from 5 to 3: removed bilateral+otsu and plain gray.
      bilateral filter alone added ~2-4s per call with minimal accuracy gain.
    - Ordered so the two best variants come first for early-exit benefit.
    """
    gray = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)

    # 1. CLAHE grayscale — best all-round for business cards (handles glare,
    #    low contrast, glossy surfaces).  Fast to compute.
    clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
    v_clahe = clahe.apply(gray)

    # 2. Original colour — good when card text uses colour (logos, tinted text).
    v_color = img_bgr

    # 3. Adaptive threshold — emergency fallback for heavily uneven lighting.
    #    Only reached when both above variants yield < EARLY_EXIT_WORDS.
    v_adaptive = cv2.adaptiveThreshold(
        gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 11, 2
    )

    return [
        ("clahe_gray", v_clahe),
        ("color",      v_color),
        ("adaptive",   v_adaptive),
    ]

# ── OCR runner ─────────────────────────────────────────────────────────────────
def _run_ocr(img):
    """
    Run EasyOCR with greedy decoder.
    greedy vs beamsearch: ~2-4x faster on CPU with negligible accuracy loss
    on printed business-card text (high-confidence single glyphs).
    """
    results = reader.readtext(
        img,
        detail=0,
        paragraph=True,
        decoder="greedy",
        batch_size=1,
    )
    return "\n".join(r.strip() for r in results if r.strip())

def _best_ocr(variants):
    """
    Try variants in order; early-exit once EARLY_EXIT_WORDS is reached.
    Returns (text, word_count, variant_name).
    """
    best_text, best_words, best_name = "", 0, "none"
    for name, img in variants:
        t = time.time()
        try:
            text  = _run_ocr(np.array(img))
            words = len(text.split())
            print(f"  [{name}] words={words}  time={time.time()-t:.2f}s")
            if words > best_words:
                best_words, best_text, best_name = words, text, name
            if best_words >= EARLY_EXIT_WORDS:
                print(f"  [early_exit] '{name}' sufficient, skipping rest")
                break
        except Exception as exc:
            print(f"  [{name}] ERROR: {exc}")
    return best_text, best_words, best_name

# ── Business card structured parser ─────────────────────────────────────────
# Indian mobile: optional +91/0091/0 prefix, then 10-digit number starting 6-9
_PHONE_RE    = re.compile(r'(?:\+91[\s-]*|0091[\s-]*|0)?([6-9]\d{9})(?!\d)')
_EMAIL_RE    = re.compile(r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}')
_PINCODE_RE  = re.compile(r'\b[1-9]\d{5}\b')
_COMPANY_SUF = re.compile(
    r'\b(pvt|ltd|llp|inc|corp|co|group|enterprises|solutions|technologies|'
    r'services|agency|hospital|clinic|school|college|institute|foundation|trust|'
    r'center|centre|store|shop|care|mart)\b', re.I)
_ADDR_KW     = re.compile(
    r'\b(road|rd|street|st|market|bazaar|phase|sector|opp|opposite|near|'
    r'block|lane|avenue|marg|nagar|colony|vihar|enclave|park|chowk|circle|'
    r'cross|main|ring|highway|bypass|plot|flat|house|floor|building|bldg|'
    r'village|dist|district|tehsil|taluk|city|town|state|pin|p\.o)\b', re.I)
_PHONE_LABEL = re.compile(
    r'\b(m|mob|mobile|ph|phone|tel|fax|call|contact)\s*[:.\-]?\s*', re.I)


def _is_uppercase_line(line: str) -> bool:
    letters = [c for c in line if c.isalpha()]
    if not letters or len(line) < 6:
        return False
    upper_ratio = sum(1 for c in letters if c.isupper()) / len(letters)
    return upper_ratio >= 0.7


def _clean_phone(raw: str):
    """Return a validated 10-digit Indian mobile string, or None."""
    m = _PHONE_RE.search(raw)
    if not m:
        return None
    digits = m.group(1)
    return digits if len(digits) == 10 else None


def _parse_business_card(raw_text: str) -> dict:
    """Parse OCR text into structured fields for business cards."""
    text = re.sub(r'[^\x20-\x7E\n]', ' ', raw_text)
    text = re.sub(r'[ \t]{2,}', ' ', text)
    text = re.sub(r'\n{3,}', '\n\n', text).strip()

    lines = [l.strip() for l in text.splitlines() if l.strip()]

    email = None
    shop_name = None
    phones: list[str] = []
    addr_lines: list[str] = []
    other: list[str] = []

    # ── Pass 1: email + phones (dedupe, drop label prefixes) ────────────────
    remaining = []
    for line in lines:
        if email is None:
            em = _EMAIL_RE.search(line)
            if em:
                email = em.group(0)

        line_no_label = _PHONE_LABEL.sub(' ', line)
        found = []
        for tok in re.split(r'[\s,;/|]+', line_no_label):
            p = _clean_phone(tok)
            if p and p not in phones and p not in found:
                found.append(p)

        if found:
            phones.extend(found)
            residual = re.sub(_PHONE_RE, '', line).strip()
            if residual and not re.fullmatch(r'[\s,;:\-/|MmPpTtFf\.]+', residual):
                remaining.append(residual)
        else:
            remaining.append(line)

    # ── Pass 2: classify remaining lines ─────────────────────────────────────
    for line in remaining:
        if email and email in line:
            continue

        words = line.split()
        word_count = len(words)
        has_pin = bool(_PINCODE_RE.search(line))
        has_addr = bool(_ADDR_KW.search(line))
        has_digits = bool(re.search(r'\d', line))

        # shop name heuristic: uppercase-heavy line, length>5, not phone/email/address
        if shop_name is None and _is_uppercase_line(line) and not _PHONE_RE.search(line) and not _EMAIL_RE.search(line) and not has_addr:
            shop_name = line
            continue

        # address
        if has_pin or (has_addr and (has_digits or word_count >= 3)):
            addr_lines.append(line)
            continue

        # company suffix fallback
        if shop_name is None and _COMPANY_SUF.search(line):
            shop_name = line
            continue

        if len(line) > 2:
            other.append(line)

    # Deduplicate phones, keep order
    deduped = []
    for p in phones:
        if p not in deduped:
            deduped.append(p)

    return {
        "shop_name": shop_name,
        "phones": deduped,
        "email": email,
        "address": "\n".join(addr_lines) if addr_lines else None,
        "other_details": other,
        "raw_text": text,
    }


# ── OCR endpoint ──────────────────────────────────────────────────────────────
@app.route("/ocr", methods=["POST"])
@firebase_token_required
def ocr_image():
    req_start = time.time()

    if "image" not in request.files:
        return jsonify({"success": False, "error": "No image file provided"}), 400

    image_file = request.files["image"]
    suffix = os.path.splitext(image_file.filename or ".jpg")[1] or ".jpg"

    with tempfile.NamedTemporaryFile(delete=False, suffix=suffix) as tmp:
        image_path = tmp.name
        image_file.save(image_path)
    print(f"[ocr] saved upload -> {image_path}")

    try:
        # ── Decode ────────────────────────────────────────────────────────────
        img = cv2.imread(image_path)
        if img is None:
            try:
                pil = Image.open(image_path).convert("RGB")
                img = cv2.cvtColor(np.array(pil), cv2.COLOR_RGB2BGR)
            except Exception:
                pass
        if img is None:
            return jsonify({"success": False, "error": "Cannot decode image"}), 400

        orig_h, orig_w = img.shape[:2]
        print(f"[ocr] original: {orig_w}x{orig_h}  pixels={orig_w*orig_h:,}")

        # ── Smart resize ──────────────────────────────────────────────────────
        img = _smart_resize(img)

        # ── Preprocess + OCR ──────────────────────────────────────────────────
        variants = _build_variants(img)
        text, word_count, winning = _best_ocr(variants)

        parsed = _parse_business_card(text)

        total = time.time() - req_start
        print(
            f"[ocr] DONE  words={word_count}  variant={winning}  "
            f"total={total:.2f}s"
        )
        # Safe logging without assuming optional keys
        print(
            f"[parsed] shop={parsed.get('shop_name')}  "
            f"phones={parsed.get('phones')}"
        )

        return jsonify({
            "success":    True,
            "text":       text,
            "parsed":     parsed,
            "word_count": word_count,
            "variant":    winning,
            "time_s":     round(total, 2),
            "uid":        request.user.get("uid"),
        })

    except Exception as e:
        total = time.time() - req_start
        print(f"[ocr] ERROR after {total:.2f}s: {e}")
        return jsonify({"success": False, "error": str(e)}), 500

    finally:
        if os.path.exists(image_path):
            os.remove(image_path)

# ── Health check ──────────────────────────────────────────────────────────────
@app.route("/")
def home():
    return jsonify({"status": "ok", "service": "VisiScan OCR API"})

# ── Run ───────────────────────────────────────────────────────────────────────
if __name__ == "__main__":
    # threaded=False: EasyOCR is NOT thread-safe on CPU.
    # For concurrent requests use:  gunicorn -w 2 app:app
    app.run(host="0.0.0.0", port=5000, debug=False, threaded=False)

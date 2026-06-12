"""
test_cloudinary.py — Cloudinary upload sanity test.
Reads credentials from environment variables (never hardcode them!).
Usage:
  1. Set env vars: CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET
  2. Run: python test_cloudinary.py
"""
import hashlib, time, base64, requests, struct, zlib, os, sys

cloud_name = os.environ.get("CLOUDINARY_CLOUD_NAME", "")
api_key = os.environ.get("CLOUDINARY_API_KEY", "")
api_secret = os.environ.get("CLOUDINARY_API_SECRET", "")

if not cloud_name or not api_key or not api_secret:
    print("ERROR: Missing required environment variables:")
    print("  CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET")
    print("\nSet them before running this script:")
    print("  $env:CLOUDINARY_CLOUD_NAME='your_cloud'  # PowerShell")
    print("  export CLOUDINARY_CLOUD_NAME='your_cloud'  # Bash")
    sys.exit(1)

# Create a tiny test image (1x1 green PNG)
def create_test_png():
    raw = b'\x00\xff\x00\x00'
    def chunk(ctype, data):
        c = ctype + data
        return struct.pack('>I', len(data)) + c + struct.pack('>I', zlib.crc32(c) & 0xffffffff)
    return (b'\x89PNG\r\n\x1a\n' +
            chunk(b'IHDR', struct.pack('>IIBBBBB', 1, 1, 8, 2, 0, 0, 0)) +
            chunk(b'IDAT', zlib.compress(raw)) +
            chunk(b'IEND', b''))

test_image = create_test_png()
b64_data = base64.b64encode(test_image).decode("utf-8")
data_uri = f"data:image/png;base64,{b64_data}"

timestamp = str(int(time.time()))
public_id = "test_upload_v2"
folder = "waynoh/test"

# Generate signature
sign_params = {"folder": folder, "public_id": public_id, "timestamp": timestamp}
sorted_str = "&".join(f"{k}={v}" for k, v in sorted(sign_params.items()))
signature = hashlib.sha1((sorted_str + api_secret).encode("utf-8")).hexdigest()

print(f"Cloud: {cloud_name}")
print(f"Params: {sorted_str}")
print(f"Signature: {signature}")

url = f"https://api.cloudinary.com/v1_1/{cloud_name}/image/upload"
response = requests.post(url, data={
    "file": data_uri,
    "folder": folder,
    "public_id": public_id,
    "timestamp": timestamp,
    "api_key": api_key,
    "signature": signature,
}, timeout=30)

print(f"\nStatus: {response.status_code}")
print(f"Response: {response.text}")

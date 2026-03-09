import requests
from requests.auth import HTTPDigestAuth
import time
import os

# --- CONFIGURATION ---
CAMERA_IP = "192.168.1.50"  # Replace with your R6's IP
USERNAME = "admin"           # Your CCAPI username
PASSWORD = "password"        # Your CCAPI password
DOWNLOAD_DIR = "./photos"    # Where to save RAW files
POLL_INTERVAL = 5            # Seconds between checks

BASE_URL = f"http://{CAMERA_IP}:8080/ccapi/ver100"
AUTH = HTTPDigestAuth(USERNAME, PASSWORD)

# Create download directory if it doesn't exist
if not os.path.exists(DOWNLOAD_DIR):
    os.makedirs(DOWNLOAD_DIR)

# Track already downloaded files to avoid duplicates
downloaded_files = set()

def get_file_list():
    """Fetches the list of files from the default Canon storage directory."""
    try:
        # Step 1: Get the list of folders on the SD card
        # Adjust the path if you use Slot 2 or have a custom folder name
        url = f"{BASE_URL}/contents/sd/100CANON" 
        response = requests.get(url, auth=AUTH, timeout=10)
        response.raise_for_status()
        return response.json().get('url', [])
    except Exception as e:
        print(f"Connection error: {e}")
        return []

def download_file(file_url):
    """Downloads a single file from the camera."""
    file_name = file_url.split('/')[-1]
    local_path = os.path.join(DOWNLOAD_DIR, file_name)
    
    print(f"Downloading {file_name}...")
    try:
        with requests.get(file_url, auth=AUTH, stream=True) as r:
            r.raise_for_status()
            with open(local_path, 'wb') as f:
                for chunk in r.iter_content(chunk_size=8192):
                    f.write(chunk)
        print(f"Saved to {local_path}")
        return True
    except Exception as e:
        print(f"Failed to download {file_name}: {e}")
        return False

def main():
    print(f"Starting polling on {CAMERA_IP}...")
    while True:
        current_files = get_file_list()
        
        for file_url in current_files:
            if file_url not in downloaded_files:
                if download_file(file_url):
                    downloaded_files.add(file_url)
        
        time.sleep(POLL_INTERVAL)

if __name__ == "__main__":
    main()

import meilisearch
import sys
import os
from dotenv import load_dotenv

load_dotenv()

MEILI_URL = os.getenv("MEILISEARCH_URL")
MEILI_KEY = os.getenv("MEILISEARCH_API_KEY")

print(f"Testing Meilisearch at: {MEILI_URL}")

try:
    client = meilisearch.Client(MEILI_URL, MEILI_KEY)
    health = client.health()
    print(f"Connection Successful! Health: {health}")
    
    stats = client.get_all_stats()
    print(f"Server Stats: {stats}")
    
    indexes = client.get_indexes()
    print(f"Available Indexes: {[idx.uid for idx in indexes.get('results', [])]}")
    
except Exception as e:
    print(f"Connection Failed: {e}")
    sys.exit(1)

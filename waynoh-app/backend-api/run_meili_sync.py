import os
import sys

# Add backend directory to python path
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from services.meilisearch_service import init_meilisearch, sync_all_products, sync_all_stores

print("Initializing MeiliSearch connection...")
init_meilisearch()

print("\nStarting product sync...")
sync_all_products()

print("\nStarting store sync...")
sync_all_stores()

print("\nSync completed successfully!")

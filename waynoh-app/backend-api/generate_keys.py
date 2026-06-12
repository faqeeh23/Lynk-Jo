import urllib.request
import json
import sys

import os

MEILI_MASTER_KEY = os.getenv("MEILI_MASTER_KEY", "")
if not MEILI_MASTER_KEY:
    raise SystemExit("Set MEILI_MASTER_KEY environment variable before running this script.")

URL = 'http://127.0.0.1:7700/keys'
HEADERS = {
    'Authorization': f'Bearer {MEILI_MASTER_KEY}',
    'Content-Type': 'application/json'
}

def create_key(name, actions):
    data = json.dumps({
        'description': name,
        'actions': actions,
        'indexes': ['products', 'stores'],
        'expiresAt': None
    }).encode('utf-8')
    req = urllib.request.Request(URL, data=data, headers=HEADERS)
    try:
        res = urllib.request.urlopen(req)
        print(res.read().decode('utf-8'))
    except Exception as e:
        print(f"Failed to create {name}: {e}")

create_key('Backend Admin Key', ['*'])
create_key('Flutter Search Key', ['search'])

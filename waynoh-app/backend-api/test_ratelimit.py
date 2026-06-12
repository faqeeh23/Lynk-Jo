import sys
import httpx
import asyncio

async def check():
    url = sys.argv[1]
    async with httpx.AsyncClient() as client:
        # Send 100 requests quickly
        reqs = [
            client.get(url, headers={"Origin": "https://lynkjo.com", "Authorization": "Bearer invalid_token"})
            for _ in range(70)
        ]
        responses = await asyncio.gather(*reqs, return_exceptions=True)
        
        # Check the last one
        last = responses[-1]
        if isinstance(last, Exception):
            print("Exception:", last)
        else:
            print("Status:", last.status_code)
            print("Headers:", last.headers)
            print("Body limit 200:", last.text[:200].encode('utf-8', 'ignore'))

if __name__ == "__main__":
    asyncio.run(check())

import sys
import httpx
import asyncio

async def check():
    urls = [
        "https://api.lynkjo.com/admin/activity",
        "https://api.lynkjo.com/admin/activity/",
        "https://api.lynkjo.com/admin/stats",
        "https://api.lynkjo.com/admin/stats/",
        "https://api.lynkjo.com/stores?admin_mode=true&limit=200",
    ]
    async with httpx.AsyncClient(follow_redirects=False) as client:
        for url in urls:
            req = client.build_request("OPTIONS", url, headers={
                "Origin": "https://lynkjo.com",
                "Access-Control-Request-Method": "GET"
            })
            resp = await client.send(req)
            print(f"URL: {url}")
            print(f"  OPTIONS Status: {resp.status_code}")
            print(f"  OPTIONS CORS Header: {resp.headers.get('access-control-allow-origin')}")

if __name__ == "__main__":
    asyncio.run(check())

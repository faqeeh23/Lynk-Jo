import sys
import httpx
import asyncio

async def check():
    url = sys.argv[1]
    async with httpx.AsyncClient() as client:
        req = client.build_request("GET", url, headers={"Origin": "https://lynkjo.com"})
        resp = await client.send(req)
        print("Status:", resp.status_code)
        print("Headers:", resp.headers)
        print("Body:", resp.text)

if __name__ == "__main__":
    asyncio.run(check())

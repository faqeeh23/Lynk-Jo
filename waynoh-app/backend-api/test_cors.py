import sys
import httpx

async def check():
    url = sys.argv[1]
    async with httpx.AsyncClient() as client:
        try:
            req = client.build_request("OPTIONS", url, headers={
                "Origin": "https://lynkjo.com",
                "Access-Control-Request-Method": "GET"
            })
            resp = await client.send(req)
            print("OPTIONS status:", resp.status_code)
            print("OPTIONS headers:", resp.headers)
            
            req2 = client.build_request("GET", url, headers={
                "Origin": "https://lynkjo.com",
                "Authorization": "Bearer invalid_token"
            })
            resp2 = await client.send(req2)
            print("GET status:", resp2.status_code)
            print("GET headers:", resp2.headers)
            print("GET body:", resp2.text[:200])
        except Exception as e:
            print("Error connecting:", e)

if __name__ == "__main__":
    import asyncio
    asyncio.run(check())

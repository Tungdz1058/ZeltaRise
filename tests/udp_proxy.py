"""Giả lập mạng xấu: python3 udp_proxy.py <cổng nghe> <cổng game> <trễ ms một chiều> <dao động ms> <tỷ lệ mất gói>"""
import asyncio, random, sys
L, G, D, J, P = int(sys.argv[1]), int(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]), float(sys.argv[5])
class Up(asyncio.DatagramProtocol):
    def __init__(s, down, addr): s.down, s.addr = down, addr
    def datagram_received(s, d, a): lag(lambda: s.down.sendto(d, s.addr))
class Down(asyncio.DatagramProtocol):
    def __init__(s): s.m = {}; s.q = {}
    def connection_made(s, t): s.t = t
    def datagram_received(s, d, a):
        if a in s.m: up = s.m[a]; return lag(lambda: up.sendto(d))
        if a in s.q: return s.q[a].append(d)
        s.q[a] = [d]; asyncio.ensure_future(s.open(a))
    async def open(s, a):
        t, _ = await asyncio.get_running_loop().create_datagram_endpoint(lambda: Up(s.t, a), remote_addr=("127.0.0.1", G))
        s.m[a] = t
        for d in s.q.pop(a): t.sendto(d)
def lag(f):
    if random.random() >= P: asyncio.get_running_loop().call_later((D + random.uniform(-J, J)) / 1000, f)
async def main():
    await asyncio.get_running_loop().create_datagram_endpoint(Down, local_addr=("127.0.0.1", L)); await asyncio.Event().wait()
asyncio.run(main())

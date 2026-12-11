"""QA-only loopback STUN binding. Returns the source endpoint; never forwards data and accepts localhost only."""
import socket,struct
MAGIC=0x2112A442
with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as s:
 s.bind(("127.0.0.1",19002))
 while True:
  msg,addr=s.recvfrom(2048)
  if addr[0]!="127.0.0.1" or len(msg)<20:continue
  kind,sz,cookie,tx=struct.unpack("!HHI12s",msg[:20])
  if (kind,cookie)!=(1,MAGIC) or sz!=len(msg)-20:continue
  xoraddr=struct.unpack("!I",socket.inet_aton(addr[0]))[0]^MAGIC
  attr=struct.pack("!HHBBHI",0x20,8,0,1,addr[1]^(MAGIC>>16),xoraddr)
  s.sendto(struct.pack("!HHI12s",0x101,len(attr),MAGIC,tx)+attr,addr);print("binding",flush=True)

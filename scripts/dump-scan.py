import re
import sys

path = sys.argv[1]
data = open(path, "rb").read()
print("dump size", len(data))

for pat in (b"panicked at", b"thread '", b"RUST_BACKTRACE", b"assertion", b"victory-gpu/src", b"victory-gpu\\src"):
    print(pat.decode("utf-8", "replace"), "->", len(re.findall(re.escape(pat), data)), "hits")

for m in list(re.finditer(rb"panicked at[^\x00]{0,320}", data))[:8]:
    print("---", m.group(0).decode("utf-8", "replace"))
for m in list(re.finditer(rb"src[/\\][a-z_-]+[/\\]src[/\\][a-z_]+\.rs[^\x00]{0,120}", data))[:8]:
    print("src:", m.group(0).decode("utf-8", "replace"))
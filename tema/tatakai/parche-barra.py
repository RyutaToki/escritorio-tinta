import sys, re
# Uso: patch_scrollbar.py app.asar [opacidad]  -> carril de la barra con el mismo tinte que la ventana transparente
p = sys.argv[1]; op = sys.argv[2] if len(sys.argv) > 2 else ".68"
data = open(p, "rb").read()
pat = re.compile(rb"::-webkit-scrollbar-track\{(background-color:hsl\(var\(--background\)\)|background(?:-color)?:[^}]*)\}::-webkit-scrollbar-thumb\{")
ms = list(pat.finditer(data))
assert len(ms) == 1, f"esperaba 1 coincidencia, hay {len(ms)}"
m = ms[0]; slot = m.group(1); budget = len(b"background-color:hsl(var(--background))")
assert len(slot) == budget, "tamaño inesperado"
new = f"background:hsl(var(--background)/{op})".encode()
assert len(new) <= budget
new = new + b" " * (budget - len(new))
with open(p, "r+b") as f:
    f.seek(m.start(1)); f.write(new)
print("parcheado:", new.decode().strip())

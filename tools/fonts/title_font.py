"""La letra de los títulos: Almendra Bold sin sus números, que son antiguos y el 1 parece una I. Los pone la letra siguiente de "title_font".
La licencia OFL pide que una copia cambiada no se llame Almendra. Desde la carpeta del proyecto: python tools/fonts/title_font.py"""
import struct
SOURCE = 'tools/fonts/Almendra-Bold.ttf'
OUT = 'skins/tavern/fonts/TabernaTitle.ttf'
OLD, NEW = 'Almendra', 'TaberTit'
u16 = lambda b, o: struct.unpack_from('>H', b, o)[0]
u32 = lambda b, o: struct.unpack_from('>I', b, o)[0]

def read_cmap(t):
    """Carácter -> dibujo, de la tabla de Windows (3, 1), de formato 4."""
    o = next(u32(t, 8 + i * 8) for i in range(u16(t, 2)) if (u16(t, 4 + i * 8), u16(t, 6 + i * 8)) == (3, 1))
    assert u16(t, o) == 4
    n = u16(t, o + 6) // 2; result = {}
    for i in range(n):
        end, start, delta = (u16(t, o + 14 + k + 2 * i) for k in (0, 2 * n + 2, 4 * n + 2)); at = o + 16 + 6 * n + 2 * i; offset = u16(t, at)
        for c in range(start, end + 1):
            g = (c + delta) & 65535 if offset == 0 else u16(t, at + offset + 2 * (c - start))
            if offset and g: g = (g + delta) & 65535
            if g and c != 65535: result[c] = g
    return result

def write_cmap(chars):
    runs = []
    for c in sorted(chars):
        if runs and c == runs[-1][1] + 1 and chars[c] - c == runs[-1][2]: runs[-1][1] = c
        else: runs.append([c, c, chars[c] - c])
    runs.append([65535, 65535, 1]); n = len(runs); p = 1
    while p * 2 <= n: p *= 2
    row = lambda v: struct.pack('>%dH' % n, *(x & 65535 for x in v))
    body = row([r[1] for r in runs]) + b'\0\0' + row([r[0] for r in runs]) + row([r[2] for r in runs]) + row([0] * n)
    sub = struct.pack('>7H', 4, 14 + len(body), 0, n * 2, p * 2, p.bit_length() - 1, (n - p) * 2) + body
    return struct.pack('>4HI', 0, 1, 3, 1, 12) + sub

b = open(SOURCE, 'rb').read(); tables = {}
for i in range(u16(b, 4)):
    o = 12 + i * 16; tables[b[o:o + 4]] = b[u32(b, o + 8):u32(b, o + 8) + u32(b, o + 12)]
chars = read_cmap(tables[b'cmap']); digits = [c for c in chars if 48 <= c <= 57]; assert len(digits) == 10
for c in digits: del chars[c]
tables[b'cmap'] = write_cmap(chars)
for code in ('latin1', 'utf-16-be'): tables[b'name'] = tables[b'name'].replace(OLD.encode(code), NEW.encode(code))
tables.pop(b'DSIG', None)
pad = lambda t: t + b'\0' * (-len(t) % 4)
total = lambda t: sum(struct.unpack('>%dI' % (len(pad(t)) // 4), pad(t))) & 0xffffffff
tables[b'head'] = tables[b'head'][:8] + b'\0' * 4 + tables[b'head'][12:]
n = len(tables); p = 1
while p * 2 <= n: p *= 2
head = struct.pack('>I4H', 0x10000, n, p * 16, p.bit_length() - 1, (n - p) * 16); at = 12 + 16 * n; body = b''
for tag in sorted(tables): t = tables[tag]; head += tag + struct.pack('>3I', total(t), at + len(body), len(t)); body += pad(t)
font = bytearray(head + body); o = next(u32(font, 12 + i * 16 + 8) for i in range(n) if font[12 + i * 16:16 + i * 16] == b'head')
struct.pack_into('>I', font, o + 8, (0xB1B0AFBA - total(bytes(font))) & 0xffffffff)
open(OUT, 'wb').write(font); print(OUT, len(font) // 1024, 'KB,', len(chars), 'letras')

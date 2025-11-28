import sys
from pathlib import Path

def crc32_mpeg2(data: bytes) -> int:
    """
    CRC32-MPEG2 implementation (polynomial 0x04C11DB7, initial 0xFFFFFFFF, no XOR out)
    """
    crc = 0xFFFFFFFF
    for b in data:
        crc ^= b << 24
        for _ in range(8):
            if crc & 0x80000000:
                crc = ((crc << 1) & 0xFFFFFFFF) ^ 0x04C11DB7
            else:
                crc = (crc << 1) & 0xFFFFFFFF
    return crc

def main():
    if len(sys.argv) < 2:
        print("An input file with .bin extension must be provided. Exiting ...")
        return 1

    bin_file_path = Path(sys.argv[1])

    if bin_file_path.suffix != ".bin":
        print("The input file must have .bin extension. Exiting ...")
        return 1

    if not bin_file_path.exists():
        print(f"Could not locate file: {bin_file_path}. Exiting ...")
        return 1

    with open(bin_file_path, "rb") as f:
        data = f.read(252)  # Read up to 252 bytes

    if len(data) > 252:
        print("The input must be 252 Bytes in size at max. Exiting ...")
        return 1

    # Pad to 252 bytes if smaller
    if len(data) < 252:
        data += b'\x00' * (252 - len(data))

    crc_val = crc32_mpeg2(data)
    crc_bytes = crc_val.to_bytes(4, byteorder='little')

    # Write the CRC to a .c file
    c_file_path = bin_file_path.with_name("crc").with_suffix(".c")
    with open(c_file_path, "w") as f:
        f.write('__attribute__((section(".crc"))) unsigned char crc[4] = {')
        f.write(", ".join(f"0x{b:02x}" for b in crc_bytes))
        f.write("};\n")

    print(f"CRC written to {c_file_path}")
    return 0

if __name__ == "__main__":
    sys.exit(main())
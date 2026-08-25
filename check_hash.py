import bcrypt
hash_str = b"$2b$12$7hoRZfJrRKD2nIm2vHLs7OBETy.LWenXXMLKf99W8M4PUwO6KB7fu"
for p in [b"password", b"test", b"testuser", b"admin", b"12345678"]:
    try:
        if bcrypt.checkpw(p, hash_str):
            print("Password is:", p.decode())
            break
    except Exception as e:
        pass

"""Konteks GraphQL berisi sesi database dan pengguna saat ini.
Pengecekan token wajib memakai ulang alur di app/security.py: JWT, sesi `jti`,
status `is_active`, dan role yang dibaca dari database. Tidak ada jalur autentikasi
GraphQL tersendiri.
"""

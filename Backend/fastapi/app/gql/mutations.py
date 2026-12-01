"""Operasi tulis GraphQL yang memakai validasi dan service yang sama dengan REST.
Tidak ada logika bisnis baru di sini; resolver memanggil service/validator yang ada.
Otorisasi dicek per resolver dan operasi sensitif tetap ditangani jalur REST.
"""

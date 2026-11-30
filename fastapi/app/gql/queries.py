"""Operasi baca GraphQL untuk data akademik yang tersedia lewat REST.
Otorisasi dicek per resolver: siswa hanya datanya sendiri dan orang tua hanya anak tertaut.
Gunakan DataLoader untuk menghindari N+1 serta batasi kedalaman/kompleksitas kueri.
Registrasi, OTP, login, logout, webhook Midtrans, unggah/unduh berkas tetap di REST.
"""

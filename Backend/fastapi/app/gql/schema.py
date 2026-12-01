"""Titik gabung schema GraphQL; Query dan Mutation digabung menjadi satu schema Strawberry.
Otorisasi dicek per resolver: siswa hanya data sendiri, orang tua hanya anak yang tertaut.
Hindari N+1 dengan DataLoader, batasi kedalaman/kompleksitas kueri, dan tetap pisahkan
registrasi, OTP, login, logout, webhook Midtrans, serta unggah/unduh berkas di REST.
"""

import strawberry
from strawberry.extensions import QueryDepthLimiter

from .mutations import Mutation
from .queries import Query

MAX_QUERY_DEPTH = 8

schema = strawberry.Schema(
    query=Query,
    mutation=Mutation,
    extensions=[lambda: QueryDepthLimiter(max_depth=MAX_QUERY_DEPTH)],
)

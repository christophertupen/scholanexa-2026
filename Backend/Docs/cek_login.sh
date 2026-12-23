#!/usr/bin/env bash
# Pengecekan otomatis endpoint login ScholaNexa (FastAPI).
# Jalankan dari folder proyek (yang berisi docker-compose.yml):   bash cek_login.sh
# Skrip ini memerlukan data demo. Setelah reset data (DataAwalSeeder), jalankan
# dulu: php artisan db:seed --class=DatabaseSeeder
# Opsi:  BASE=https://localhost/api   (default)     RUN_LARAVEL=1  (ikut menjalankan php artisan test + pint)

BASE="${BASE:-https://localhost/api}"
DB_USER="${DB_USER:-scholanexa}"; DB_NAME="${DB_NAME:-scholanexa}"
TMP="$(mktemp)"; PASS=0; FAIL=0; INFO=0; MODIFIED=0

ok()   { echo "  [PASS] $1"; PASS=$((PASS+1)); }
bad()  { echo "  [FAIL] $1"; FAIL=$((FAIL+1)); }
info() { echo "  [INFO] $1"; INFO=$((INFO+1)); }
title(){ echo; echo "== $1"; }

# req METHOD PATH [TOKEN] [JSON]  -> mengisi CODE dan BODY
req() {
  local m="$1" p="$2" t="$3" d="$4"
  local args=(-s -k -m 20 -o "$TMP" -w "%{http_code}" -X "$m" "$BASE$p")
  [ -n "$t" ] && args+=(-H "Authorization: Bearer $t")
  [ -n "$d" ] && args+=(-H "Content-Type: application/json" -d "$d")
  CODE=$(curl "${args[@]}" 2>/dev/null); [ -z "$CODE" ] && CODE=000
  BODY=$(cat "$TMP")
}
# expect "label" kode1 [kode2 ...]
expect() {
  local label="$1"; shift
  for c in "$@"; do
    if [ "$CODE" = "$c" ]; then
      if [ -z "$BODY" ]; then
        bad "$label (HTTP $CODE, body kosong)"
        return
      fi
      ok "$label (HTTP $CODE)"
      return
    fi
  done
  bad "$label: diharapkan $*, didapat $CODE  -> ${BODY:0:160}"
}
login() { req POST /auth/login "" "{\"email\":\"$1\",\"password\":\"$2\"}"; }
tok()   { echo "$BODY" | grep -o '"access_token" *: *"[^"]*"' | head -1 | sed -E 's/.*: *"([^"]*)"/\1/'; }

DBX() { docker compose exec -T db psql -U "$DB_USER" -d "$DB_NAME" -tA -c "$1" 2>/dev/null; }
HAVE_DB=0; [ "$(DBX 'select 1' | tr -d '[:space:]')" = "1" ] && HAVE_DB=1
restore() { [ "$MODIFIED" = 1 ] && DBX "update users set is_active=true where email='guru1@scholanexa.test'" >/dev/null; rm -f "$TMP"; }
trap restore EXIT

echo "Menguji $BASE"

title "1. Layanan hidup"
req GET /docs;  expect "Swagger /api/docs terbuka" 200
if [ "$CODE" = 000 ]; then
  echo "  Server tidak terjangkau. Cek: docker compose ps  dan  docker compose logs fastapi"
  exit 1
fi
if [ "${CODE:0:1}" = "5" ]; then
  echo "  Server menjawab HTTP $CODE (error server)."
  echo "  Jalankan:  docker compose logs --tail=30 fastapi"
  exit 1
fi

title "2. Login berhasil"
login admin@admin.com password
expect "Login admin ditolak (admin hanya web)" 403
login guru1@scholanexa.test password; expect "Login guru1" 200; GURU_TOKEN="$(tok)"
[ -n "$GURU_TOKEN" ] && ok "Respons berisi access_token" || bad "access_token tidak ditemukan di respons"
echo "$BODY" | grep -qi '"password"' && bad "Respons membocorkan field password" || ok "Respons tidak memuat password"
echo "$BODY" | grep -qi 'special-use' && info "422 'special-use or reserved name': validator EmailStr menolak domain .test. Ganti tipe field email login menjadi str."
login siswa1@scholanexa.test password
[ "$CODE" = 200 ] && ok "Login siswa1 (HTTP 200)" || info "Login siswa1 HTTP $CODE (cek email_verified_at/is_active akun demo siswa)"

title "3. Login gagal"
login admin@admin.com salah;               expect "Password salah ditolak" 401; B1="$BODY"
login tidakada@gmail.com password;         expect "Email tidak terdaftar ditolak" 401; B2="$BODY"
echo "$B1" | grep -q "Email atau password salah" && ok "Password salah memakai pesan yang sesuai" || bad "Pesan password salah tidak sesuai: $B1"
echo "$B2" | grep -q "Maaf, akun Anda tidak terdaftar" && ok "Email tidak terdaftar memakai pesan yang sesuai" || bad "Pesan email tidak terdaftar tidak sesuai: $B2"
req POST /auth/login "" '{}';              expect "Body kosong -> validasi" 422
req POST /auth/login "" '{"email":"bukan-email","password":"x"}'; expect "Email tidak valid" 401 422

title "4. Token"
req GET /auth/me;                          expect "/me tanpa token ditolak" 401 403
req GET /auth/me "token.palsu.xyz";        expect "/me token palsu ditolak" 401 403
ME_TOKEN="${GURU_TOKEN}"
if [ -z "$ME_TOKEN" ]; then bad "Tidak ada token untuk menguji /me"; else
req GET /auth/me "$ME_TOKEN";              expect "/me token benar" 200
echo "$BODY" | grep -q 'guru1@scholanexa.test' && ok "/me mengembalikan data guru1" || bad "/me tidak mengembalikan guru1@scholanexa.test"
fi

title "5. Logout"
if [ -z "$GURU_TOKEN" ]; then
  login admin@admin.com password; GURU_TOKEN="$(tok)"
  info "Token guru kosong (login guru1 gagal), uji logout memakai token admin"
fi
if [ -z "$GURU_TOKEN" ]; then bad "Tidak ada token untuk menguji logout"; else
req POST /auth/logout "$GURU_TOKEN";       expect "Logout" 200
req GET /auth/me "$GURU_TOKEN"
if [ "$CODE" = 401 ] || [ "$CODE" = 403 ]; then ok "Token dicabut setelah logout (HTTP $CODE)"
else info "Token LAMA MASIH BERLAKU setelah logout (HTTP $CODE). Kelemahan JWT: perlu pencabutan token."; fi
fi

title "6. Akun nonaktif"
if [ "$HAVE_DB" = 1 ]; then
  login guru1@scholanexa.test password; OLD="$(tok)"
  if [ -z "$OLD" ]; then bad "Login guru1 gagal (HTTP $CODE), uji akun nonaktif dilewati"; else
  DBX "update users set is_active=false where email='guru1@scholanexa.test'" >/dev/null; MODIFIED=1
  login guru1@scholanexa.test password;  expect "Akun nonaktif tidak bisa login" 401 403
  req GET /auth/me "$OLD"
  if [ "$CODE" = 401 ] || [ "$CODE" = 403 ]; then ok "Token lama ditolak setelah akun dinonaktifkan (HTTP $CODE)"
  else info "Token lama MASIH diterima setelah akun dinonaktifkan (HTTP $CODE). Perlu cek is_active di setiap request."; fi
  DBX "update users set is_active=true where email='guru1@scholanexa.test'" >/dev/null; MODIFIED=0
  info "guru1 sudah diaktifkan kembali"
  fi
else info "Lewati: database tidak terjangkau lewat 'docker compose exec db' (jalankan dari folder proyek)"; fi

title "7. Hash password di database"
if [ "$HAVE_DB" = 1 ]; then
  Q="select count(*) from users where password not like '\$argon2id\$%'"
  N="$(DBX "$Q" | tr -d '[:space:]')"; T="$(DBX 'select count(*) from users' | tr -d '[:space:]')"
  [ "$N" = "0" ] && ok "Semua $T akun berhasil di-hash argon2id" || bad "$N dari $T akun BUKAN argon2id"
else info "Lewati (database tidak terjangkau)"; fi

if [ "${RUN_LARAVEL:-0}" = 1 ]; then
  title "8. Test Laravel & gaya kode"
  docker compose exec -T php php artisan test 2>&1 | tail -6
  docker compose exec -T php ./vendor/bin/pint --test 2>&1 | tail -3
fi

echo; echo "=============================="
echo " PASS: $PASS   FAIL: $FAIL   INFO: $INFO"
echo "=============================="
[ "$FAIL" = 0 ] && echo " Tidak ada kegagalan. Perhatikan baris [INFO] sebagai catatan perbaikan." || echo " Ada kegagalan: kirim seluruh keluaran skrip ini ke saya."
exit $FAIL

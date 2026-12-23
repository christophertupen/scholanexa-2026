#!/usr/bin/env bash
# Uji alur registrasi + OTP ScholaNexa secara otomatis (FastAPI + Mailpit + PostgreSQL).
# Jalankan dari folder proyek (yang berisi docker-compose.yml):   bash Docs/cek_registrasi.sh
# Opsi: BASE=https://localhost/api  MAILPIT=http://localhost:8025  SKIP_DB=1
# NIS siswa uji dibuat acak per run; bisa di-override lewat NIS1/NIS2
# (jangan override dengan NIS siswa nyata karena baris siswa uji dihapus saat bersih-bersih).
# Aman diulang: akun uji (email uji.*@gmail.com) + siswa uji dibersihkan di awal dan akhir.

BASE="${BASE:-https://localhost/api}"; MAILPIT="${MAILPIT:-http://localhost:8025}"
DB_USER="${DB_USER:-scholanexa}"; DB_NAME="${DB_NAME:-scholanexa}"
RUN="$(date +%s)"; NIS1="${NIS1:-99${RUN: -8}}"; NIS2="${NIS2:-98${RUN: -8}}"
E1="uji.a$RUN@gmail.com"; E2="uji.b$RUN@gmail.com"; E3="uji.c$RUN@gmail.com"; E4="uji.d$RUN@gmail.com"
TMP="$(mktemp)"; PASS=0; FAIL=0; INFO=0
ok(){ echo "  [PASS] $1"; PASS=$((PASS+1)); }; bad(){ echo "  [FAIL] $1"; FAIL=$((FAIL+1)); }
info(){ echo "  [INFO] $1"; INFO=$((INFO+1)); }; title(){ echo; echo "== $1"; }

req() { # METHOD PATH [TOKEN] [JSON] -> CODE, BODY
  local m="$1" p="$2" t="$3" d="$4"; local a=(-s -k -m 20 -o "$TMP" -w "%{http_code}" -X "$m" "$BASE$p")
  [ -n "$t" ] && a+=(-H "Authorization: Bearer $t"); [ -n "$d" ] && a+=(-H "Content-Type: application/json" -d "$d")
  CODE=$(curl "${a[@]}" 2>/dev/null); [ -z "$CODE" ] && CODE=000; BODY=$(cat "$TMP"); }
# post_retry: sama seperti req, tetapi bila kena pembatas laju (429) tunggu 62 dtk lalu coba sekali lagi
post_retry() { req "$@"; if [ "$CODE" = 429 ]; then info "Kena pembatas laju (429), menunggu 62 detik lalu mengulang..."; sleep 62; req "$@"; fi; }
expect() { local l="$1"; shift; for c in "$@"; do [ "$CODE" = "$c" ] && { ok "$l (HTTP $CODE)"; return; }; done; bad "$l: diharapkan $*, didapat $CODE -> ${BODY:0:140}"; }
reject() { if [ "$CODE" -ge 400 ] 2>/dev/null && [ "$CODE" -lt 500 ]; then ok "$1 (ditolak, HTTP $CODE)"; else bad "$1: seharusnya ditolak (4xx), didapat $CODE -> ${BODY:0:140}"; fi; }
jget() { echo "$BODY" | python3 -c 'import sys,json
try:
    d=json.load(sys.stdin)
    for k in sys.argv[1].split("."):
        d=d[int(k)] if isinstance(d,list) else d.get(k)
    print("" if d is None else d)
except Exception:
    print("")' "$1"; }
reg() { # role email nis password confirm [name]
  post_retry POST /auth/register "" "{\"role\":\"$1\",\"name\":\"${6:-Uji Otomatis}\",\"email\":\"$2\",\"password\":\"$4\",\"password_confirmation\":\"$5\",\"nis\":\"$3\",\"alamat\":\"Jl. Uji No. 1\",\"nomor_telepon\":\"081234567890\"}"; }
otp_for() { # alamat -> kode 4 digit terbaru dari Mailpit
  local addr="$1" i id code
  for i in $(seq 1 20); do
    id=$(curl -sG -m 5 "$MAILPIT/api/v1/search" --data-urlencode "query=to:$addr" 2>/dev/null | python3 -c 'import sys,json
try:
    m=json.load(sys.stdin).get("messages") or []; print(m[0]["ID"] if m else "")
except Exception: print("")')
    if [ -n "$id" ]; then
      code=$(curl -s -m 5 "$MAILPIT/api/v1/message/$id" | python3 -c 'import sys,json,re
try:
    d=json.load(sys.stdin); t=d.get("Text") or d.get("HTML") or ""
    m=re.search(r"(?<!\d)(\d{4})(?!\d)", t); print(m.group(1) if m else "")
except Exception: print("")')
      [ -n "$code" ] && { echo "$code"; return; }
    fi; sleep 1
  done; }
wrong_code() { [ "$1" = "1111" ] && echo 2222 || echo 1111; }
DBX() { [ "$SKIP_DB" = 1 ] && return 1; docker compose exec -T db psql -U "$DB_USER" -d "$DB_NAME" -tA -c "$1" 2>/dev/null; }
HAVE_DB=0; [ "$SKIP_DB" != 1 ] && [ "$(DBX 'select 1' | tr -d '[:space:]')" = "1" ] && HAVE_DB=1
cleanup() {
  [ "$HAVE_DB" = 1 ] || return 0
  DBX "delete from model_has_roles where model_type='App\\Models\\User' and model_id in (select id from users where email like 'uji.%@gmail.com')" >/dev/null
  DBX "delete from siswa_orang_tua where orang_tua_id in (select id from orang_tua where user_id in (select id from users where email like 'uji.%@gmail.com'))" >/dev/null
  DBX "delete from orang_tua where user_id in (select id from users where email like 'uji.%@gmail.com')" >/dev/null
  DBX "delete from email_otps where user_id in (select id from users where email like 'uji.%@gmail.com')" >/dev/null
  DBX "delete from api_sessions where user_id in (select id from users where email like 'uji.%@gmail.com')" >/dev/null
  DBX "update siswa set user_id=null where user_id in (select id from users where email like 'uji.%@gmail.com')" >/dev/null
  DBX "delete from users where email like 'uji.%@gmail.com'" >/dev/null
  DBX "delete from siswa_orang_tua where siswa_id in (select id from siswa where nis in ('$NIS1','$NIS2'))" >/dev/null
  DBX "delete from siswa where nis in ('$NIS1','$NIS2')" >/dev/null
}
mp_clean() { curl -s -m 5 "$MAILPIT/api/v1/messages?limit=500" 2>/dev/null | python3 -c 'import sys,json,subprocess
try:
    ids=[m["ID"] for m in json.load(sys.stdin).get("messages",[]) if any(t.get("Address","").startswith("uji.") for t in m.get("To",[]))]
    if ids:
        subprocess.run(["curl","-s","-m","5","-X","DELETE","-H","Content-Type: application/json","-d",json.dumps({"IDs":ids}),sys.argv[1]+"/api/v1/messages"],capture_output=True)
except Exception: pass' "$MAILPIT"; }
finish() { cleanup; mp_clean; rm -f "$TMP"; }
trap finish EXIT

echo "Menguji registrasi di $BASE (Mailpit: $MAILPIT)"

title "0. Prasyarat"
req GET /docs; [ "$CODE" = 200 ] && ok "API terjangkau (/api/docs 200)" || { bad "API tidak sehat (HTTP $CODE). Cek: docker compose logs --tail=30 fastapi"; exit 1; }
curl -s -m 5 "$MAILPIT/api/v1/messages?limit=1" >/dev/null 2>&1 && ok "Mailpit terjangkau" || { bad "Mailpit tidak terjangkau di $MAILPIT"; exit 1; }
if [ "$HAVE_DB" = 1 ]; then
  cleanup; mp_clean
  ok "Database terjangkau; NIS uji baru: $NIS1 dan $NIS2"
else info "Database tidak terjangkau/SKIP_DB: pengecekan isi database dilewati (hash OTP, status akun)"; fi

title "1. Registrasi siswa & OTP masuk"
reg siswa "$E1" "$NIS1" rahasia123 rahasia123 "Siswa Uji A"; expect "Registrasi siswa" 201
C1="$(otp_for "$E1")"; [ -n "$C1" ] && ok "Email OTP diterima di Mailpit (kode $C1)" || { bad "Email OTP tidak muncul di Mailpit untuk $E1"; exit 1; }
if [ "$HAVE_DB" = 1 ]; then
  [ "$(DBX "select is_active, email_verified_at is null from users where email='$E1'" | tr -d '[:space:]')" = "f|t" ] && ok "Akun baru nonaktif dan belum terverifikasi" || bad "Status akun baru salah (harus nonaktif + belum terverifikasi)"
  H="$(DBX "select code_hash from email_otps where user_id=(select id from users where email='$E1') order by id desc limit 1" | tr -d '[:space:]')"
  if [ -z "$H" ]; then bad "Baris OTP tidak ditemukan di email_otps"
  elif [ "$H" = "$C1" ] || echo "$H" | grep -Eq '^[0-9]{6}$'; then bad "code_hash berisi kode MENTAH (harus berupa hash)"; else ok "OTP tersimpan sebagai hash (${#H} karakter), bukan kode mentah"; fi
  T="$(DBX "select round(extract(epoch from (expires_at - coalesce(last_sent_at, created_at)))) from email_otps where user_id=(select id from users where email='$E1') order by id desc limit 1" | tr -d '[:space:]')"
  case "$T" in 29[5-9]|30[0-5]) ok "Masa berlaku OTP 5 menit ($T detik)";; "") info "Masa berlaku OTP tidak bisa dihitung";; *) bad "Masa berlaku OTP bukan 5 menit (terhitung $T detik)";; esac
  [ "$(DBX "select (user_id is not null and kelas_id is null and nama='Siswa Uji A' and alamat='Jl. Uji No. 1' and nomor_telepon='081234567890') from siswa where nis='$NIS1'" | tr -d '[:space:]')" = "t" ] && ok "Siswa baru tercatat dengan biodata dan kelas masih kosong" || bad "Baris siswa baru/biodatanya salah"
fi

title "2. Login sebelum verifikasi, lalu verifikasi OTP"
req POST /auth/login "" "{\"email\":\"$E1\",\"password\":\"rahasia123\"}"; expect "Login sebelum verifikasi ditolak" 401 403
req POST /auth/verify-otp "" "{\"email\":\"$E1\",\"code\":\"$C1\"}"; expect "Verifikasi OTP benar" 200
TOK="$(jget access_token)"; [ -z "$TOK" ] && TOK="$(jget data.token)"; [ -z "$TOK" ] && TOK="$(jget token)"
[ -n "$TOK" ] && ok "Token diterima setelah verifikasi" || bad "Token tidak ditemukan di respons verifikasi"
req GET /auth/me "$TOK"; expect "/me dengan token baru" 200
echo "$BODY" | grep -q "$NIS1" && ok "/me memuat NIS siswa ($NIS1)" || info "/me tidak memuat NIS (cek bentuk respons profil siswa)"
req POST /auth/verify-otp "" "{\"email\":\"$E1\",\"code\":\"$C1\"}"; reject "Kode yang sama tidak bisa dipakai dua kali"
if [ "$HAVE_DB" = 1 ]; then
  [ "$(DBX "select is_active, email_verified_at is not null from users where email='$E1'" | tr -d '[:space:]')" = "t|t" ] && ok "Akun aktif dan email_verified_at terisi" || bad "Akun belum aktif/terverifikasi setelah OTP benar"
  [ "$(DBX "select consumed_at is not null from email_otps where user_id=(select id from users where email='$E1') order by id desc limit 1" | tr -d '[:space:]')" = "t" ] && ok "OTP ditandai terpakai (consumed_at)" || bad "consumed_at tidak terisi"
fi
req POST /auth/login "" "{\"email\":\"$E1\",\"password\":\"rahasia123\"}"; expect "Login setelah verifikasi" 200

title "3. OTP salah 3 kali terkunci"
reg siswa "$E2" "$NIS2" rahasia123 rahasia123 "Siswa Uji B"; expect "Registrasi siswa kedua" 201
C2="$(otp_for "$E2")"; [ -z "$C2" ] && { bad "OTP kedua tidak diterima"; exit 1; }; W="$(wrong_code "$C2")"
for i in 1 2 3; do req POST /auth/verify-otp "" "{\"email\":\"$E2\",\"code\":\"$W\"}"; expect "Kode salah ke-$i" 422; done
req POST /auth/verify-otp "" "{\"email\":\"$E2\",\"code\":\"$C2\"}"; expect "Percobaan ke-4 terkunci walau kode BENAR" 429
[ "$HAVE_DB" = 1 ] && { A="$(DBX "select attempts from email_otps where user_id=(select id from users where email='$E2') order by id desc limit 1" | tr -d '[:space:]')"; [ "${A:-0}" -ge 3 ] 2>/dev/null && ok "attempts tersimpan di database ($A)" || bad "attempts tidak tersimpan (bernilai '$A')"; }

title "4. Kirim ulang OTP"
req POST /auth/resend-otp "" "{\"email\":\"$E2\"}"; expect "Kirim ulang langsung setelah register kena jeda" 429
req POST /auth/resend-otp "" "{\"email\":\"tidakada.$RUN@gmail.com\"}"; expect "Email tidak dikenal: respons tetap 200 (tidak membocorkan)" 200

title "5. Validasi registrasi"
reg guru "uji.e$RUN@gmail.com" "$NIS2" rahasia123 rahasia123;  expect "Role guru ditolak" 422
reg admin "uji.e$RUN@gmail.com" "$NIS2" rahasia123 rahasia123; expect "Role admin ditolak" 422
reg siswa "uji.e$RUN@gmail.com" "$NIS2" rahasia 123456789 ;    expect "Password != konfirmasi ditolak" 422
reg siswa "uji.e$RUN@gmail.com" "$NIS2" abc1234 abc1234;      expect "Password 7 karakter ditolak" 422
req POST /auth/register "" "{\"role\":\"siswa\",\"name\":\"Uji Otomatis\",\"email\":\"uji.e$RUN@gmail.com\",\"password\":\"rahasia123\",\"password_confirmation\":\"rahasia123\",\"nis\":\"7700001\",\"nomor_telepon\":\"081234567890\"}"; expect "Alamat siswa kosong ditolak" 422
req POST /auth/register "" "{\"role\":\"siswa\",\"name\":\"Uji Otomatis\",\"email\":\"uji.e$RUN@gmail.com\",\"password\":\"rahasia123\",\"password_confirmation\":\"rahasia123\",\"nis\":\"7700001\",\"alamat\":\"Jl. Uji\"}"; expect "Nomor telepon kosong ditolak" 422
reg orang_tua "uji.e$RUN@gmail.com" "0000000" rahasia123 rahasia123 "Ortu Uji"; expect "NIS anak belum terdaftar ditolak" 422
reg siswa "$E1" "$NIS2" rahasia123 rahasia123;                expect "Email yang sudah terverifikasi ditolak" 422
reg siswa "uji.e$RUN@gmail.com" "$NIS1" rahasia123 rahasia123; expect "NIS yang sudah punya akun terverifikasi ditolak" 422

title "6. Orang tua tertaut ke anak lewat NIS"
reg orang_tua "$E3" "$NIS1" rahasia123 rahasia123 "Ortu Uji"; expect "Registrasi orang tua" 201
C3="$(otp_for "$E3")"; [ -z "$C3" ] && { bad "OTP orang tua tidak diterima"; exit 1; }
req POST /auth/verify-otp "" "{\"email\":\"$E3\",\"code\":\"$C3\"}"; expect "Verifikasi OTP orang tua" 200
T3="$(jget access_token)"; [ -z "$T3" ] && T3="$(jget data.token)"; [ -z "$T3" ] && T3="$(jget token)"
req GET /auth/me "$T3"; expect "/me orang tua" 200
echo "$BODY" | grep -q "$NIS1" && ok "Daftar anak memuat NIS $NIS1" || bad "Daftar anak tidak memuat NIS $NIS1"
[ "$HAVE_DB" = 1 ] && { [ "$(DBX "select so.status||'|'||so.linked_via from siswa_orang_tua so join orang_tua o on o.id=so.orang_tua_id join users u on u.id=o.user_id where u.email='$E3'" | tr -d '[:space:]')" = "active|nis" ] && ok "Relasi siswa_orang_tua: active, linked_via nis" || bad "Relasi siswa_orang_tua salah/tidak ada"; }

title "7. Pendaftaran yang belum selesai boleh diulang"
reg siswa "$E4" "$NIS2" rahasia123 rahasia123 "Siswa Uji B ulang"; expect "Daftar ulang NIS $NIS2 dengan email baru" 201
C4="$(otp_for "$E4")"; [ -n "$C4" ] && { req POST /auth/verify-otp "" "{\"email\":\"$E4\",\"code\":\"$C4\"}"; expect "Verifikasi pendaftaran ulang" 200; } || bad "OTP pendaftaran ulang tidak diterima"
[ "$HAVE_DB" = 1 ] && { [ "$(DBX "select count(*) from users where email='$E2'" | tr -d '[:space:]')" = 0 ] && ok "Akun lama yang belum selesai dibersihkan" || bad "Akun lama ($E2) masih ada"; [ "$(DBX "select nama from siswa where nis='$NIS2'" | tr -d '[:space:]')" = "SiswaUjiBulang" ] && ok "Biodata siswa diperbarui oleh pendaftar baru" || info "Nama siswa hasil daftar ulang tidak terbaca"; }

echo; echo "=============================="
echo " PASS: $PASS   FAIL: $FAIL   INFO: $INFO"
echo "=============================="
[ "$FAIL" = 0 ] && echo " Alur registrasi dan OTP lulus." || echo " Ada kegagalan: kirim seluruh keluaran skrip ini ke saya."
exit "$FAIL"

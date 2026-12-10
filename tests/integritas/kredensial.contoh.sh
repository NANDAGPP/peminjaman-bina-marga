# Salin menjadi kredensial.local.sh (diabaikan Git), isi nilainya, lalu `source`.
export BASE_URL="http://localhost:8080"

# Super admin seed (ubah bila sudah diganti).
export ADMIN_USER="admin"
export ADMIN_PASS="admin123"

# Kredensial DB container uji (untuk docker exec; samakan dengan docker-compose / .env.docker).
export DB_NAME="sipina"
export DB_USER="sipina_usr"
export DB_PASS=""   # isi di berkas lokal, jangan di sini

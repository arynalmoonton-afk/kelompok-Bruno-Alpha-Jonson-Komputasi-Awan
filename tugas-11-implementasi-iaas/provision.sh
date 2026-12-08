
#!/bin/bash
# Tugas 11 - Script Otomasi Perusahaan
# Skenario: Backup otomatis terjadwal menggunakan Cron dan Rsync

set -euo pipefail

LOG_FILE="/opt/provision/provision.log"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log "Provisioning dimulai - simulasi VM baru menyala"

# TODO 1: Implementasi skenario backup otomatis

SOURCE_DIR="/opt/provision/data"
BACKUP_DIR="/opt/provision/backup"
CRON_FILE="/etc/cron.d/foodgo-backup"

# Membuat direktori sumber dan tujuan backup
mkdir -p "$SOURCE_DIR" "$BACKUP_DIR"

# Membuat data contoh jika folder sumber masih kosong
if [ -z "$(find "$SOURCE_DIR" -mindepth 1 -maxdepth 1 -print -quit)" ]; then
    echo "Data transaksi FoodGo" > "$SOURCE_DIR/transaksi.txt"
    echo "Data pelanggan FoodGo" > "$SOURCE_DIR/pelanggan.txt"
    log "Data contoh berhasil dibuat"
fi

# Melakukan backup pertama saat container dinyalakan
log "Memulai backup pertama"

rsync -av "$SOURCE_DIR/" "$BACKUP_DIR/" | tee -a "$LOG_FILE"

log "Backup pertama berhasil diselesaikan"

# Membuat jadwal backup otomatis setiap satu menit
echo "* * * * * root /usr/bin/rsync -av /opt/provision/data/ /opt/provision/backup/ >> /opt/provision/provision.log 2>&1" > "$CRON_FILE"

chmod 0644 "$CRON_FILE"

log "Jadwal backup otomatis berhasil dibuat"
log "Backup berikutnya dijalankan setiap satu menit"

# Menjalankan layanan Cron
cron

log "Layanan Cron berhasil dijalankan"
log "Provisioning selesai"

# Menjaga container tetap hidup agar proses otomasi dapat diamati
tail -f /dev/null

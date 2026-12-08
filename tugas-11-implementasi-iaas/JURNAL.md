# Jurnal Proses — Tugas 11

## Pembagian Tugas Kelompok
| Nama Anggota | NIM | Peran & Kontribusi |
| :--- | :--- | :--- |
| Melvin Crisna Martin Adoe | 103072400146 | Menyusun `Dockerfile` (base image penuh `ubuntu:22.04` & instalasi paket `cron`, `rsync`, `curl`) dan melakukan proses *build* image |
| Arynal Haq Syafi'i| 103072400155 | Menulis skrip otomasi `provision.sh` (konfigurasi direktori, sinkronisasi `rsync`, dan penjadwalan `cron`) |
| I Wayan Adnyana Kusuma Wijaya | 103072400040 | Melakukan pengujian runtime container, memverifikasi backup otomatis, serta mengumpulkan screenshot & log di folder `bukti/` |
| Revaldi Ramadhan Nugraha | 103072400059 | Menyusun analisis IaaS dan perbandingan Docker vs VM pada `README.md` serta merapikan dokumentasi `JURNAL.md` |

## Pemilihan skenario otomasi
- **Skenario dipilih & alasan:** Kelompok kami memilih skenario **Backup Otomatis Terjadwal** menggunakan `cron` dan `rsync` pada image penuh `ubuntu:22.04`. Alasannya, backup data transaksi dan pelanggan secara berkala merupakan kebutuhan paling krusial dan umum pada server perusahaan (`FoodGo`), serta penggunaan `rsync` sangat efisien karena hanya menyalin file yang baru ditambahkan atau mengalami perubahan (*incremental sync*) sehingga hemat resource dan bandwidth.

## Penjelasan Fungsi Tiap Bagian `provision.sh` & Eksperimen Penghapusan Baris

| Bagian / Baris Kode | Fungsi Utama | Apa yang Terjadi Jika Baris Dihapus? |
| :--- | :--- | :--- |
| `#!/bin/bash` & `set -euo pipefail` | Menentukan interpreter Bash dan menghentikan eksekusi skrip otomatis jika terjadi error atau variabel kosong. | Tanpa `set -euo pipefail`, jika salah satu perintah gagal (misal direktori gagal dibuat), skrip tetap lanjut berjalan hingga selesai sehingga error tersembunyi sulit dilacak. |
| `mkdir -p "$SOURCE_DIR" "$BACKUP_DIR"` | Membuat direktori sumber (`/opt/provision/data`) dan direktori tujuan (`/opt/provision/backup`) secara otomatis saat container menyala. | Perintah `rsync` akan gagal (*exit code* error) karena direktori tujuan `/opt/provision/backup/` tidak ditemukan di dalam sistem. |
| `rsync -av "$SOURCE_DIR/" "$BACKUP_DIR/"` | Melakukan sinkronisasi/backup pertama secara langsung saat container baru pertama kali dinyalakan. | Backup awal tidak langsung berjalan saat container menyala; file baru akan tersalin setelah menunggu siklus jadwal `cron` pada menit berikutnya. |
| `echo "* * * * * root ..." > "$CRON_FILE"` & `chmod 0644 "$CRON_FILE"` | Menuliskan jadwal backup otomatis setiap 1 menit ke `/etc/cron.d/foodgo-backup` dengan hak akses `0644` (syarat wajib agar dibaca daemon cron). | Jika baris ini dihapus atau hak akses bukan `0644`, backup terjadwal setiap menit **tidak akan pernah berjalan**; backup hanya terjadi satu kali saat startup. |
| `cron` | Menjalankan layanan/daemon `cron` di latar belakang karena container Docker tidak menjalankan *init system* `systemd` secara default. | Jadwal yang sudah dibuat di `/etc/cron.d/foodgo-backup` tidak akan pernah dieksekusi meskipun container menyala lama karena mesin penjadwalnya mati. |
| `tail -f /dev/null` | Menahan proses utama container (PID 1) agar tetap aktif terus-menerus sehingga container tidak langsung mati setelah skrip selesai dijalankan. | Container akan langsung berhenti (*Exited*) dalam hitungan milidetik setelah `provision.sh` selesai dieksekusi, sehingga simulasi VM dan layanan `cron` langsung mati. |

## Kendala saat build/run
- **Placeholder pada Dockerfile awal:** Saat pertama kali menjalankan `docker build`, muncul error `E: Unable to locate package __ISI_PACKAGE_YANG_DIBUTUHKAN__` karena bagian `TODO` di `Dockerfile` belum diisi. Solusi: menggantinya dengan daftar paket `cron rsync curl` lalu menjalankan ulang `docker build`.
- **Format Line Ending CRLF (Windows):** Karena file dikerjakan menggunakan VS Code di Windows, format baris bawaan berbentuk CRLF yang rawan membuat skrip Bash gagal berjalan di Linux. Solusi: mengubah format *line ending* `provision.sh` menjadi **LF**.
- **Daemon Cron Tidak Otomatis Aktif:** Berbeda dengan VM Linux penuh yang menggunakan `systemd`, layanan `cron` di dalam container Docker tidak menyala otomatis sehingga harus dipanggil secara eksplisit di dalam skrip `provision.sh`.

## Bukti otomasi berjalan
- **Ringkasan hasil (detail lengkap di folder `bukti/`):**
  1. Saat container `vm-foodgo` pertama kali dijalankan (`docker run`), `provision.sh` otomatis mengeksekusi backup awal dan menyalin `pelanggan.txt` serta `transaksi.txt` ke `/opt/provision/backup/`.
  2. Ketika dilakukan pengujian dengan membuat file baru `laporan_baru.txt` di folder `/opt/provision/data/`, pada menit berikutnya (`15:17:01`) jadwal `cron` otomatis menjalankan `rsync` sehingga file `laporan_baru.txt` muncul di folder `/opt/provision/backup/` dan aktivitasnya tercatat di `/opt/provision/provision.log`.
  3. Seluruh bukti screenshot proses *build*, *provisioning* awal, pengujian `cron` otomatis, serta salinan file `provision.log` telah disimpan di dalam folder `bukti/`.

## Log Penggunaan AI (Level 2)

> Wajib diisi sesuai kebijakan Level 2 di [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Tulis "Tidak memakai AI" pada baris pertama jika memang tidak dipakai. Hanya untuk brainstorming ide/outline — bukan untuk kode/analisis/teks akhir.

| Tanggal | Tool AI | Prompt yang diberikan | Ringkasan saran/ide AI | Bagaimana diolah jadi tulisan/kode sendiri |
|---|---|---|---|---|
| 8 Desember 2026 | Gemini | Diskusi pemilihan skenario otomasi internal server & pengecekan error saat build Docker di VS Code Windows | Menyarankan skenario backup otomatis terjadwal dengan `cron` + `rsync`, mengingatkan perubahan *line ending* CRLF ke LF di VS Code, serta memberi kerangka perbandingan container vs VM. | Kelompok mengimplementasikan sendiri skrip `provision.sh` dan `Dockerfile`, melakukan pengujian langsung di terminal hingga memperoleh bukti log `laporan_baru.txt`, lalu menyusun analisis `README.md` dan `JURNAL.md` sesuai hasil uji coba kelompok. |

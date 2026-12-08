# Tugas 11 (Pekan 11) — Implementasi IaaS

**Materi terkait:** Infrastructure as a Service (IaaS).

## Studi Kasus

Sebuah perusahaan butuh **server Linux kustom** untuk menjalankan script otomasi internal (mis. backup rutin, pembersihan log, health check) dengan **biaya minimal**.

## Kenapa Docker, Bukan AWS/Azure Free Tier?

Materi IaaS biasanya diajarkan dengan provisioning VM sungguhan di AWS EC2/Azure Free Tier. Di kelas ini, kita **sengaja mengganti dengan Docker container** sebagai simulasi VM, supaya:
- Tidak ada risiko tidak sengaja kena biaya (VM cloud tetap bisa menagih walau "free tier" jika lupa dimatikan, kena data transfer, dsb).
- Tidak perlu kartu kredit/verifikasi identitas untuk daftar akun cloud.
- Semua bisa dikerjakan offline di laptop, kapan saja, tanpa kuota internet besar.

**Konsekuensi yang harus kalian sadari dan analisis** (bagian penting dari penilaian tugas ini): container Docker **bukan virtualisasi penuh** seperti VM sungguhan — container berbagi kernel dengan host, sedangkan VM (baik on-premise via VirtualBox maupun di cloud) punya kernel sendiri yang terisolasi penuh lewat hypervisor. Ini akan kalian bahas di bagian analisis.

## Tugas Kelompok

1. Buat `Dockerfile` yang mensimulasikan "VM Linux kustom" — mulai dari base image OS penuh (bukan `-slim`/`-alpine`), lalu install tools yang dibutuhkan skrip otomasi kalian (mis. `cron`, `rsync`, `curl`).
2. Tulis `provision.sh` — script Bash otomasi **perusahaan** yang benar-benar berguna, pilih salah satu skenario (atau buat versi kalian sendiri, jelaskan di README):
   - **Backup otomatis**: mem-backup sebuah folder ke folder lain terjadwal (pakai `cron`).
   - **Log rotation & cleanup**: menghapus/mengompres log lebih dari N hari.
   - **Health check**: mengecek periodik apakah sebuah service (mis. port tertentu) masih hidup, dan mencatat ke file log jika mati.
3. `Dockerfile` harus meng-copy `provision.sh` ke dalam image dan menjalankannya sebagai bagian dari startup container (simulasi: begitu "VM" menyala, otomasi langsung aktif — seperti *user data script* di EC2).
4. Buktikan otomasi benar-benar berjalan di dalam container (mis. tunjukkan file backup baru muncul, atau log rotation terjadi, atau health check mendeteksi service mati) — screenshot/log di `bukti/`.

## Cara Menjalankan

```bash
docker build -t foodgo-custom-vm .
docker run --rm -it foodgo-custom-vm
```

## Analisis yang Wajib Ditulis di `README.md`

1. Jelaskan mengapa skenario ini termasuk **IaaS** (bukan PaaS/SaaS) — kaitkan dengan siapa yang bertanggung jawab mengelola apa (OS, runtime, aplikasi) di model IaaS.
2. Jelaskan **perbedaan Docker container vs VM sungguhan** (isolasi kernel, overhead, use case mana yang lebih cocok untuk container vs VM) — dan kapan simulasi Docker ini **tidak cukup** merepresentasikan IaaS asli (mis. jika perusahaan butuh kernel Linux custom atau OS berbeda dari host).
3. Estimasi kasar: jika ini benar-benar di-deploy ke VM cloud (mis. AWS EC2 t2.micro Free Tier), instance seperti apa yang dibutuhkan dan berapa biayanya jika keluar dari batas free tier?

## Jawaban Analisis

* **Skenario Otomasi yang Dipilih:**
  Kelompok kami memilih skenario **Backup Otomatis Terjadwal** menggunakan `cron` dan `rsync` pada container `ubuntu:22.04`. Saat container menyala (`ENTRYPOINT ["./provision.sh"]`), skrip `provision.sh` otomatis menyiapkan folder `/opt/provision/data/` dan `/opt/provision/backup/`, membuat data contoh (`transaksi.txt` dan `pelanggan.txt`), menjalankan backup pertama, serta mendaftarkan jadwal cron di `/etc/cron.d/foodgo-backup` untuk menyinkronkan file baru secara otomatis setiap 1 menit dengan log aktivitas di `/opt/provision/provision.log`.

1. **Mengapa Skenario Ini Termasuk IaaS (Bukan PaaS/SaaS)?**
   * Berdasarkan *Shared Responsibility Model*, skenario ini termasuk **IaaS** karena penyedia cloud (host) hanya menyediakan infrastruktur fisik, jaringan, dan lapisan virtualisasi dasar, sementara pengguna/perusahaan bertanggung jawab penuh mengelola sistem operasi (*guest OS* Ubuntu 22.04), instalasi paket sistem (`cron`, `rsync`, `curl`), konfigurasi daemon tingkat root (`/etc/cron.d/`), hingga skrip otomasi dan data bisnis di dalamnya.
   * Berbeda dengan **PaaS** (di mana pengguna hanya mengurus kode aplikasi tanpa akses konfigurasi OS atau penjadwalan daemon seperti `cron`) maupun **SaaS** (di mana pengguna hanya memakai aplikasi siap pakai tanpa mengelola server maupun OS sama sekali).

2. **Perbedaan Docker Container vs VM Sungguhan & Keterbatasan Simulasi**
   * **Isolasi Kernel:** Docker container berbagi **kernel yang sama** dengan host OS melalui Docker Engine (isolasi tingkat proses via *namespaces* dan *cgroups*), sedangkan VM sungguhan memiliki **kernel OS sendiri** yang terisolasi penuh secara perangkat keras lewat *Hypervisor* (KVM, Xen, Hyper-V).
   * **Overhead & Use Case:** Container jauh lebih ringan (ukuran MB) dan booting dalam hitungan detik sehingga cocok untuk *microservices*, *CI/CD*, dan deployment cepat. Sebaliknya, VM memiliki overhead lebih besar (ukuran GB, booting lebih lama) tetapi lebih cocok untuk lingkungan *multi-tenant* dengan kebutuhan isolasi keamanan ketat atau aplikasi *legacy*.
   * **Kapan Simulasi Docker Tidak Cukup:** Simulasi Docker tidak cukup merepresentasikan IaaS asli apabila perusahaan membutuhkan **modul/parameter kernel kustom** (seperti konfigurasi firewall `iptables`/`nftables` tingkat lanjut, VPN kernel-level seperti WireGuard, atau tuning `sysctl`), menjalankan **sistem operasi berbeda** dari host (misalnya workload Windows di atas host Linux), atau membutuhkan **init system penuh (`systemd`)** untuk manajemen *background service* secara native.

3. **Estimasi Kebutuhan & Biaya Deployment di VM Cloud (AWS EC2)**
   * **Spesifikasi Instance:** Instance **AWS EC2 `t2.micro`** atau **`t3.micro`** (1 vCPU, 1 GB RAM) dengan storage **EBS General Purpose SSD (`gp3`) 8 GB – 20 GB** dan OS Ubuntu Server 22.04 LTS. Spesifikasi ini sudah memadai karena proses `cron` dan `rsync` hanya berjalan sesaat dan memakan resource CPU/RAM yang sangat kecil.
   * **Estimasi Biaya:**
     * **Dalam Batas Free Tier (12 bulan pertama):** Gratis hingga **750 jam/bulan** (cukup untuk 1 instance menyala 24/7 selama sebulan penuh) dan gratis penyimpanan EBS hingga 30 GB.
     * **Jika Keluar dari Batas Free Tier (On-Demand Region Asia Pacific / Jakarta `ap-southeast-3` atau Singapura `ap-southeast-1`):** Biaya komputasi `t3.micro` berkisar **$0.0104 – $0.0132/jam** (~$7.60 – $9.60 USD/bulan untuk 730 jam) ditambah storage EBS `gp3` 20 GB sekitar **$1.60 – $1.90 USD/bulan**, sehingga total estimasi biayanya sekitar **$9.20 – $11.50 USD/bulan** (atau sekitar **Rp150.000 – Rp185.000/bulan**).

## Struktur Submission

```
tugas-11-implementasi-iaas/
├── README.md      # Analisis IaaS + perbedaan Docker vs VM
├── JURNAL.md
├── Dockerfile
├── provision.sh
└── bukti/          # Bukti otomasi berjalan (log, screenshot)
```

## Rubrik Penilaian (Tugas 11)

| Komponen | Bobot | Kriteria |
|---|---|---|
| `Dockerfile` valid & ter-build | 20% | Image berhasil dibangun dari base OS penuh |
| Script otomasi benar-benar berfungsi | 35% | Bukti nyata (log/screenshot) otomasi berjalan sesuai skenario dipilih |
| Analisis IaaS & keterbatasan simulasi Docker | 30% | Paham perbedaan container vs VM, bukan sekadar definisi |
| Proses & kontribusi kelompok | 15% | `JURNAL.md`, commit history |

## Batasan Penggunaan AI (Level 2)

Kebijakan **Level 2 (AI Assisted Idea Generation & Structuring)** berlaku — lihat [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Boleh bertanya opsi skenario otomasi apa saja yang umum dipakai; **tidak boleh** meminta AI menuliskan isi `provision.sh` atau `Dockerfile` secara lengkap. Catat pemakaian AI di "Log Penggunaan AI" pada `JURNAL.md`.

- `JURNAL.md` wajib menjelaskan fungsi tiap bagian `provision.sh` yang kalian tulis, termasuk apa yang terjadi jika salah satu baris dihapus (coba sendiri dan catat hasilnya).

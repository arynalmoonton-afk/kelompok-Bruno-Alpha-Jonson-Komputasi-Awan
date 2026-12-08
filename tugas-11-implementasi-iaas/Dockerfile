
# Simulasi "VM Linux kustom" - pakai base image OS penuh, BUKAN slim/alpine,
# supaya mendekati pengalaman provisioning VM (banyak tool tersedia).
FROM ubuntu:22.04

# TODO 1: install tool yang dibutuhkan script otomasi kalian.
# Skenario: backup otomatis menggunakan cron dan rsync.
RUN apt-get update && apt-get install -y cron rsync curl && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/provision

COPY provision.sh .
RUN chmod +x provision.sh

# TODO 2: jalankan provision.sh saat container start.
# (Simulasi user-data script yang berjalan otomatis saat VM cloud pertama kali menyala).
ENTRYPOINT ["./provision.sh"]

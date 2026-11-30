# Tugas 9 (Pekan 9) — Cloud Delivery & Deployment Model

**Materi terkait:** Karakteristik esensial cloud computing (NIST SP 800-145), Deployment Model (Public/Private/Hybrid/Community), Service Model (IaaS/PaaS/SaaS).

> Bagian 2 mata kuliah ini murni **analisis & desain di atas kertas** — tidak ada biaya cloud sama sekali, karena tugas berhenti di tahap rekomendasi, bukan implementasi nyata (implementasi baru mulai Tugas 11).

## Studi Kasus

Pemerintah ingin membangun **Sistem Data Kependudukan** (nama, NIK, alamat, data biometrik) yang:
- Sangat **rahasia** (data pribadi warga negara, diatur UU Perlindungan Data Pribadi).
- Diakses oleh **ribuan instansi** (dukcapil daerah, kepolisian, bank untuk verifikasi KYC) dengan pola akses yang **tidak rata** (lonjakan saat musim pemilu/pendaftaran sekolah).
- Butuh **skalabilitas** agar tidak downtime saat lonjakan akses, tapi **tidak boleh** datanya berada di infrastruktur yang tidak terkendali penuh oleh negara.

## Tugas Kelompok

1. **Rekomendasikan Deployment Model** (Public / Private / Hybrid / Community Cloud) yang paling tepat untuk sistem ini. Jelaskan alasannya berdasarkan **karakteristik NIST** (on-demand self-service, broad network access, resource pooling, rapid elasticity, measured service) dikaitkan dengan kebutuhan kerahasiaan vs skalabilitas.
2. **Rekomendasikan Service Model** (IaaS / PaaS / SaaS) yang tepat untuk komponen-komponen berbeda dari sistem ini (boleh berbeda service model untuk komponen berbeda, mis. database inti vs portal publik untuk pengecekan status).
3. Jelaskan **minimal 2 risiko spesifik** dari pilihan kalian dan mitigasinya (mis. jika Hybrid Cloud dipilih: risiko sinkronisasi data antara private & public segment).
4. Bandingkan singkat dengan **satu alternatif yang kalian tolak** — kenapa alternatif itu kurang tepat (mis. kenapa Public Cloud murni ditolak, atau kenapa Private Cloud murni dianggap kurang skalabel).

---

## Jawaban & Analisis Kelompok

### 1. Rekomendasi Deployment Model: Hybrid Cloud

Deployment model yang paling tepat untuk Sistem Data Kependudukan adalah **Hybrid Cloud**, yang menggabungkan **Private Cloud (Government Cloud / Pusat Data Nasional)** sebagai tulang punggung penyimpanan data inti dengan **Public Cloud** sebagai lapisan terluar (*edge/public-facing layer*).

Secara arsitektural, data pribadi strategis warga (NIK, Kartu Keluarga, alamat, sidik jari, iris mata, dan pengenalan wajah) disimpan dan diproses **100% di dalam Private Cloud milik negara** demi memenuhi mandat **UU No. 27 Tahun 2022 tentang Perlindungan Data Pribadi (UU PDP)** dan **PP No. 71 Tahun 2019 (PSTE)**. Sementara itu, komponen non-sensitif yang langsung berhadapan dengan trafik masif masyarakat (portal pengecekan status layanan, CDN, WAF, dan *load balancer*) ditempatkan di **Public Cloud**.

```mermaid
flowchart LR
    U1[Masyarakat<br/>Cek Status / PPDB / DPT] -->|HTTPS / TLS 1.3| PUB[Public Cloud<br/>CDN, WAF, Portal Publik & Helpdesk<br/>SaaS + Auto-Scaling]
    U2[Instansi Terverifikasi<br/>Dukcapil, Polri, Bank e-KYC, KPU] -->|Dedicated VPN / mTLS| API[Private Cloud - Negara<br/>API Gateway & Middleware Verifikasi<br/>PaaS]
    PUB -->|Zero Trust Tunnel<br/>Hanya Query Non-Sensitif| API
    API -->|Internal Encrypted Network| DB[(Private Cloud - Negara<br/>Core Database SIAK & Biometrik<br/>IaaS + HSM)]
```

#### Pemetaan Berdasarkan 5 Karakteristik Esensial NIST SP 800-145

* **On-Demand Self-Service:** Menjelang momen puncak seperti pemutakhiran Daftar Pemilih Tetap (DPT) Pemilu atau pendaftaran sekolah (PPDB), tim teknis Kemendagri/Kominfo dapat memprovisikan *node* komputasi dan kapasitas *bandwidth* tambahan di segmen Public Cloud maupun *cluster* aplikasi secara otomatis dalam hitungan menit, tanpa terhambat siklus pengadaan *hardware* fisik APBN yang memakan waktu berbulan-bulan.
* **Broad Network Access:** Ribuan instansi dengan karakteristik perangkat yang beragam—mulai dari Dukcapil tingkat kabupaten/kota, sistem *e-KYC* perbankan, hingga terminal kepolisian—dapat mengakses layanan verifikasi identitas secara seragam melalui antarmuka API terstandar dan jalur terenkripsi (HTTPS/mTLS/VPN).
* **Resource Pooling:** Pada segmen **Private Cloud**, kapasitas komputasi dan penyimpanan negara dikonsolidasikan di Pusat Data Nasional (PDN) lalu dibagi secara logis (*isolated multi-tenancy*) untuk instansi pemerintah, sehingga jauh lebih efisien dan seragam keamanannya dibanding setiap daerah mengelola *server* lokal sendiri. Di sisi lain, segmen **Public Cloud** menyediakan *pool* sumber daya global untuk menyerap trafik publik yang fluktuatif.
* **Rapid Elasticity:** Menjawab inti dilema *kerahasiaan vs skalabilitas*. Beban akses kependudukan bersifat *bursty* (landai di hari biasa, lalu melonjak berkali-kali lipat saat PPDB, pembukaan CPNS, atau Pemilu). Dengan *Hybrid Cloud*, segmen Public Cloud dapat melakukan *auto-scaling* (*scale-out* otomatis) untuk menyerap lonjakan trafik di gerbang terdepan agar sistem tidak *downtime*, lalu *scale-in* kembali setelah musim puncak usai—tanpa pernah memindahkan data NIK dan biometrik keluar dari kendali fisik negara.
* **Measured Service:** Setiap permintaan verifikasi (*API hit*) dari pihak eksternal seperti bank untuk kebutuhan *e-KYC* atau *fintech* dapat dicatat, diukur kuotanya, dan diaudit secara granular (*audit trail*). Selain mendukung transparansi biaya PNBP/kuota akses, pencatatan ini krusial untuk mendeteksi anomali seperti upaya *scraping* NIK massal oleh kredensial instansi yang bocor.

---

### 2. Rekomendasi Service Model per Komponen Sistem

Pendekatan *single service model* tidak cocok untuk sistem berskala nasional dengan tingkat sensitivitas data yang berbeda-beda. Pemetaan *service model* dibagi per komponen sebagai berikut:

| Komponen Sistem | Service Model | Segmen Deployment | Alasan Pemilihan & Batasan Tanggung Jawab |
| :--- | :--- | :--- | :--- |
| **Database Inti SIAK & Repositori Biometrik** *(NIK, KK, sidik jari, iris, foto wajah)* | **IaaS** *(Infrastructure as a Service)* | Private Cloud (PDN) | Membutuhkan kontrol penuh hingga level sistem operasi, konfigurasi *kernel*, isolasi jaringan internal, serta enkripsi *at-rest* dengan kunci (*HSM/BYOK*) yang dikelola 100% oleh negara/BSSN. Tidak boleh ada lapisan abstraksi pihak ketiga yang berpotensi mengakses *raw data* warga. |
| **API Gateway, Middleware & Engine Verifikasi e-KYC** *(Integrasi Dukcapil, Polri, Bank, KPU)* | **PaaS** *(Platform as a Service)* | Private Cloud / Hybrid Bridge | Tim pengembang pemerintah dapat fokus pada logika verifikasi, *rate limiting*, autentikasi *mTLS*, dan integrasi antar-instansi tanpa terbebani pemeliharaan OS, *patching* *runtime*, atau konfigurasi *auto-scaling* kontainer secara manual saat trafik melonjak. |
| **Portal Informasi Publik, Antrean Online & Helpdesk Pengaduan** *(Cek status KTP-el, aduan warga)* | **SaaS** *(Software as a Service)* | Public Cloud | Tidak menyimpan data biometrik maupun *database* kependudukan inti. Menggunakan SaaS (misalnya sistem *ticketing* pengaduan dan portal statis berbasis CDN) mempercepat peluncuran layanan publik, meminimalkan beban pemeliharaan tim IT pemerintah, dan secara alami tahan terhadap lonjakan trafik serta serangan DDoS. |

---

### 3. Analisis Risiko Spesifik Kependudukan & Mitigasinya

#### Risiko 1: Kebocoran Data Biometrik & *Scraping* NIK pada Jalur Integrasi *Cross-Segment* (Private ↔ Public)
* **Konteks Risiko:** Karena sistem menghubungkan ribuan instansi (termasuk perbankan untuk *e-KYC*) melalui jembatan *Hybrid*, celah pada API di segmen publik atau penyalahgunaan kredensial mitra berisiko memicu pencurian data NIK massal atau penyadapan *template* biometrik saat transit. Kebocoran data biometrik bersifat fatal dan permanen karena warga tidak bisa "mengganti" sidik jari atau iris mata seperti mengganti *password*.
* **Mitigasi:**
  1. **Prinsip *Data Minimization* & *Zero-Raw Exposure*:** Data mentah (terutama *template* biometrik dan detail KK) tidak pernah dikirim keluar dari Private Cloud. Untuk kebutuhan *e-KYC* bank atau verifikasi polisi, *engine* di Private Cloud cukup menerima input lalu mengembalikan respons *boolean* (`Match` / `Not Match`) atau skor kecocokan (*confidence score*) berupa token terenkripsi.
  2. **Jalur Privat & Arsitektur *Zero Trust*:** Menghubungkan segmen Public dan Private melalui jalur terdedikasi (*Direct Connect* / MPLS / IPsec VPN) dengan enkripsi *end-to-end* (TLS 1.3 + *mutual TLS*). Setiap permintaan wajib melewati *identity verification* ketat dan dibatasi kuota aksesnya per detik (*throttling*) untuk mencegah *scraping*.

#### Risiko 2: *Cascading Bottleneck* pada Database Inti & Inkonsistensi Sinkronisasi saat *Peak Event* Nasional
* **Konteks Risiko:** Saat musim PPDB atau verifikasi DPT Pemilu, segmen Public Cloud memang mampu melakukan *auto-scaling* untuk menerima jutaan pengguna. Namun, jika seluruh permintaan tersebut diteruskan langsung ke *database* inti SIAK di Private Cloud, akan terjadi *bottleneck* yang melumpuhkan layanan verifikasi vital (seperti kepolisian dan perbankan). Sebaliknya, jika data di-*cache* terlalu lama di luar Private Cloud, perubahan data kependudukan (misalnya warga pindah domisili atau meninggal dunia) bisa terlambat tersinkronisasi sehingga memicu kesalahan data pemilih atau zonasi sekolah.
* **Mitigasi:**
  1. **Pemisahan *Read/Write* & *Read-Replica* Regional:** Menerapkan *database read-replica* di beberapa zona Private Cloud nasional khusus untuk kueri verifikasi (*read-heavy*), sehingga transaksi pembaruan data (*write*) dari Dukcapil daerah tidak terganggu.
  2. ***Priority Queuing* & *Short-Lived Hash Cache*:** Menggunakan *message queue* dengan prioritas lalu lintas (*Quality of Service*): akses layanan kritis (KPU/Polri/Dukcapil) mendapat jalur prioritas dibanding pengecekan status portal publik. Untuk pengecekan status non-sensitif di segmen publik, gunakan *cache* berumur pendek (*TTL* singkat) yang hanya menyimpan *hash* terenkripsi tanpa data pribadi mentah.

---

### 4. Perbandingan dengan Alternatif yang Ditolak: Public Cloud Murni

Alternatif yang ditolak dalam desain ini adalah **Public Cloud Murni** (menempatkan seluruh komponen, termasuk *database* NIK, KK, dan biometrik warga, pada infrastruktur penyedia *cloud* komersial publik).

| Dimensi Evaluasi | Hybrid Cloud (Dipilih) | Public Cloud Murni (Ditolak) |
| :--- | :--- | :--- |
| **Kedaulatan Data & Kepatuhan UU PDP** | Data inti 100% berada di pusat data fisik milik dan kendali penuh negara. | Lapisan fisik dan *hypervisor* dikendalikan vendor komersial (*shared responsibility*), melanggar syarat kendali penuh negara. |
| **Skalabilitas saat Pemilu / PPDB** | Sangat baik; lapisan publik *auto-scale* sambil melindungi inti sistem. | Sangat baik; elastisitas penuh di seluruh lapisan. |
| **Risiko *Multi-Tenancy* Fisik** | Rendah untuk data inti (terisolasi khusus instansi pemerintah). | Tinggi; berbagi perangkat keras fisik dengan *tenant* komersial lain memperluas risiko *side-channel attack* dan kebocoran konfigurasi. |
| **Risiko *Vendor Lock-in* & Geopolitik** | Rendah; data strategis independen sehingga vendor publik mudah diganti. | Sangat tinggi; infrastruktur kritis negara bergantung pada kebijakan, perubahan tarif, atau yurisdiksi hukum negara asal vendor. |

**Alasan Penolakan:** Meskipun Public Cloud murni menawarkan *rapid elasticity* tertinggi dan biaya awal (*CapEx*) paling rendah, model ini **gugur pada syarat fundamental studi kasus**. Data kependudukan dan biometrik merupakan aset strategis negara yang menyangkut keamanan nasional dan hak privasi warga; menyerahkan kendali infrastruktur fisiknya kepada entitas komersial publik menimbulkan risiko kedaulatan data yang tidak dapat ditoleransi.

*(Catatan singkat: **Private Cloud Murni** juga tidak dipilih sebagai solusi tunggal karena untuk menahan lonjakan akses musiman seperti Pemilu atau PPDB, negara harus membeli kapasitas perangkat keras berlebih / over-provisioning yang sebagian besar akan menganggur di hari biasa sehingga sangat tidak efisien secara anggaran).*

---

### Skenario Tandingan (*Counter-Scenario*)

> **Pertanyaan Skenario:** *"Bagaimana jika banyak instansi Dukcapil di daerah (terutama wilayah 3T) tidak memiliki infrastruktur Private Cloud sendiri dan sering mengalami koneksi internet yang tidak stabil saat musim PPDB atau pemutakhiran data Pemilu?"*

**Jawaban & Solusi Arsitektural:**
1. **Daerah Tidak Perlu Membangun Private Cloud Sendiri:** Dalam desain *Hybrid Cloud* ini, segmen *Private Cloud* bersifat **terpusat secara nasional (Government Cloud / PDN)** dengan beberapa zona ketersediaan regional (misalnya Barat, Tengah, Timur), bukan dibangun oleh masing-masing Pemda. Dengan memanfaatkan karakteristik *Broad Network Access* dan *Resource Pooling*, Dukcapil daerah cukup berperan sebagai *client/tenant* yang mengakses layanan terpusat. Hal ini justru menghilangkan kesenjangan anggaran serta mencegah lemahnya standar keamanan siber di tingkat daerah.
2. **Penanganan Konektivitas Tidak Stabil di Wilayah 3T (*Offline-First Edge Node*):** Untuk mengantisipasi putusnya koneksi WAN menuju PDN pusat saat jam sibuk, kantor Dukcapil di wilayah 3T dibekali perangkat *Edge Node* lokal berkapasitas ringan dengan penyimpanan terenkripsi (*hardware-encrypted cache*). Saat koneksi ke pusat terputus, operasional pencatatan atau verifikasi darurat tetap berjalan secara lokal (*store-and-forward*), lalu secara otomatis melakukan *batch synchronization* terenkripsi ke Private Cloud pusat begitu jaringan pulih. Dengan demikian, layanan warga di daerah 3T tetap berjalan tanpa mengharuskan daerah mengelola infrastruktur *cloud* yang kompleks.

## Struktur Submission

```
tugas-09-cloud-delivery-deployment/
├── README.md      # Analisis lengkap (isi dengan poin 1-4 di atas)
├── JURNAL.md
└── bukti/          # (opsional) diagram pendukung
```

## Rubrik Penilaian (Tugas 9)

| Komponen | Bobot | Kriteria |
|---|---|---|
| Ketepatan rekomendasi deployment model | 30% | Argumen berbasis karakteristik NIST, bukan sekadar "private cloud lebih aman" tanpa detail |
| Ketepatan rekomendasi service model | 25% | Pemetaan komponen sistem ke IaaS/PaaS/SaaS masuk akal |
| Analisis risiko & mitigasi | 25% | Risiko spesifik ke konteks data kependudukan (bukan risiko generik) |
| Perbandingan dengan alternatif yang ditolak | 20% | Argumen penolakan jelas dan berdasar |

## Batasan Penggunaan AI (Level 2)

Kebijakan **Level 2 (AI Assisted Idea Generation & Structuring)** berlaku — lihat [`../RUBRIK-UMUM.md`](../RUBRIK-UMUM.md). Boleh bertanya ke AI gambaran umum karakteristik NIST/deployment model untuk brainstorming; **tidak boleh** meminta AI menuliskan rekomendasi/analisis akhir yang tinggal ditempel ke `README.md`. Catat pemakaian AI di "Log Penggunaan AI" pada `JURNAL.md`.

- Jawaban yang terasa seperti "template" (bisa dipakai untuk sistem cloud apa saja tanpa menyebut spesifik kependudukan/data pribadi/regulasi) akan dinilai rendah pada komponen ketepatan rekomendasi.
- `README.md` wajib membahas minimal satu skenario tandingan yang kalian buat sendiri (mis. "bagaimana jika instansi daerah tidak punya infrastruktur private cloud sendiri?") beserta jawabannya.

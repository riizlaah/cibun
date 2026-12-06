# Cibun

Gamitech Gamejam 2026, game dari tim Bubadibako



## Premis
Pemain mengendalikan seekor cicak yang bernama cibun harus bertahan melewati berbagai fase kehidupannya, mulai dari cicak muda hingga menjadi cicak dewasa yang siap berkembang biak. Sepanjang perjalanan, pemain menjelajahi lingkungan pepohonan, mencari makanan, dan menghadapi predator serta rintangan alam. Untuk menyelamatkan diri, cicak memiliki kemampuan melepaskan bagian tubuh tertentu sebagai mekanisme pertahanan. Namun, bagian tubuh yang telah dikorbankan tidak dapat digunakan kembali selama permainan. Setiap pengorbanan membuat cicak kehilangan kemampuan tertentu sehingga tantangan berikutnya dapat menjadi lebih sulit. Pemain harus menentukan kapan harus berkorban dan kapan lebih baik menghindar.

## Overview
Genre: 2D Survival Adventure/Light Puzzle
Perspective: top-down

## Stage
1. Hatchling; Cicak baru menetas, ukurannya kecil dan rentan; Fokusnya untuk tutorial gerak, memahami makanan, ancaman dasar, serta sacrifice
2. Juvenile; Cicak mulai menjelajahi area yg lebih luas, predator lebih beragam; 
3. Adult; Cicak menghadapi tantangan terakhir sebelum mencapai fase dewasa.

## Core Loop
1. Explore; Menjelajahi lingkungan pepohonan, mencari makanan;
2. Preadator; Menghadapi predator dan rintangan yang mengancam;
3. Sacrifice/Escape; Mengorbankan bagian tubuh (salah satu dari 4 kaki atau ekor) atau mencari cara lain;
4. Survive & Grow; Bertahan dengan kemampuan yg ada, mencari makanan dan melanjutkan perjalanan;
5. Reach Adulthood; Menyelesaikan tantangan akhir dan mencapai fase dewasa, endingnya bertemu dengan pasangannya.

## Detail Mekanik
1. Sacrifice:
    Bagian tubuh yang dikorbankan hilang secara permanen sampai permainan selesai, tidak ada regenerasi (kecuali item tertentu yang akan dibahas setelah ini).
    Hanya bisa mengorbankan 4 kaki dan 1 ekor. Jika mengorbankan ekor, perhatian predator, khususnya kucing langsung teralihkan ke ekor, tidak ada dampak langsung kecuali kehilangan umpan utama.
    Namun, jika mengorbankan kaki, maka kecepatan berkurang 1/4 dari kecepatan aslinya.
2. Food & Regrowth Resource:
    Ada 2 jenis makanan yang bisa didapat, yaitu makanan biasa dan makanan pemulih. Makanan biasa hanya bisa meningkatkan progres pertumbuhan untuk membuka fase selanjutnya. Sementara, makanan pemulih hanya bisa memulihkan satu bagian tertentu (memulihkan bagian yang terakhir hilang)

## Kontrol
Cibun terus bergerak maju tanpa perlu kontrol tambahan, jadi pemain hanya bisa menggerakkannya ke kiri/kanan
- Bergerak kiri/kanan: W/S atau up/down arrow
- Dash: Shift; Berlari (2x kecepatan saat ini) dengan cooldown 4 detik
- Interact untuk mengambil makanan: E
- Sacrifice: Q; Urutan: dari belakang (ekor, kaki kiri belakang, kaki kanan belakang, kaki kiri depan, kaki kanan depan)
- Pause: Esc

## Predator Design
1. Kucing; Aktif setelah mendeteksi cicak bergerak melewatinya
2. Burung; Menyerang dari udara
3. Ular; Melakukan serangan mendadak dari samping
Fairness: Setiap predator harus memiliki aksi persiapan/pre-attack seperti indikator bahaya. Misalnya, kucing akan bangun dan berjalan mendekat; Burung akan menampilkan bayangan serangan yang semakin lama semakin gelap; Ular akan membuat daun/ranting/area di sekitarnya bergetar sampai akan menyerang.

## Reports
- attack burung kurang terasa
- size obstacle kurang bervariasi
- ukuran cibun per stage tidak berubah, seharusnya semakin besar (scale node rig maks = 1)
- tubuh ular tidak meliuk-liuk (kaku), seharusnya meliuk-liuk

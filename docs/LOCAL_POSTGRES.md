# Yerel PostgreSQL ortamı

## Kurulan ortam

- Sürüm: PostgreSQL **17.12**, Windows x64; psql 17.12.
- Dağıtım: PostgreSQL'in [resmi Windows sayfasının](https://www.postgresql.org/download/windows/) yönlendirdiği [EDB ZIP dağıtımı](https://www.enterprisedb.com/download-postgresql-binaries).
- İndirilen dosya: `postgresql-17.12-2-windows-x64-binaries.zip` (386262342 bayt).
- Yerelde hesaplanan SHA-256: `520C8C6F19ABB3B31FA83EC5E486E2F769EEDD7593D94E60A7CDA8A5BFB4DF91`. Bu, indirme kaydıdır; satıcının yayımladığı bir checksum ile karşılaştırılmadı.
- Çalıştırıcılar: `C:\cmpe351proje\.local\postgresql17\pgsql\bin`.
- Veri klasörü: `C:\cmpe351proje\.local\pgdata17`.
- Günlük: `C:\cmpe351proje\.local\postgresql.log`.
- Bağlantı: **127.0.0.1**, port **54329**, veritabanı **cmpe351**, kullanıcı **cmpe351_owner**.
- Rastgele üretilen parola `.local/pgpass.conf` dosyasında; kimlik doğrulama SCRAM-SHA-256. Parola terminal çıktısına veya depoya yazılmadı.

Yalnızca sunucu/komut satırı bileşenleri çıkarıldı; pgAdmin ve StackBuilder kurulmadı. Windows servisi, otomatik başlatma ve sistem PATH değişikliği yapılmadı. Bilgisayar yeniden açıldığında aşağıdaki başlatma komutu gerekir. `.local/` Git dışında tutulur; çalışma verisi ve parola içerdiği için paylaşılmamalıdır.

`cmpe351_owner` bu izole geliştirme kümesinin bootstrap superuser hesabıdır. Finalde gereken yedi NOLOGIN rol ve iki kısıtlı demo kullanıcı henüz oluşturulmadı; bu hesap least-privilege demosu için kullanılmayacak.

## PowerShell ile kullanma

Proje klasöründe açılan PowerShell'de şu değişkenleri bir kez tanımla:

```powershell
$pgBin = Join-Path $PWD '.local\postgresql17\pgsql\bin'
$pgData = Join-Path $PWD '.local\pgdata17'
$pgLog = Join-Path $PWD '.local\postgresql.log'
$env:PGPASSFILE = Join-Path $PWD '.local\pgpass.conf'
$env:PGCLIENTENCODING = 'UTF8'
```

Durum kontrolü:

```powershell
& "$pgBin\pg_ctl.exe" -D $pgData status
```

Sunucu kapalıysa başlat. Başka bir kümede `initdb` çalıştırma veya bu veri klasörünü sıfırlama:

```powershell
& "$pgBin\pg_ctl.exe" -D $pgData -l $pgLog -w start
```

Proje veritabanına bağlan:

```powershell
& "$pgBin\psql.exe" -X -h 127.0.0.1 -p 54329 -U cmpe351_owner -w -d cmpe351
```

psql içinden çıkış: `\q`. Parola görünmeden pgpass dosyasından okunur. `-w`, dosya bulunamazsa etkileşimli parola istemek yerine hata verir.

Normalizasyon kontrolünü tekrar çalıştır:

```powershell
& "$pgBin\psql.exe" -X -h 127.0.0.1 -p 54329 -U cmpe351_owner -w -d cmpe351 -v ON_ERROR_STOP=1 -f sql/normalization_check.sql
if ($LASTEXITCODE -ne 0) { throw 'Normalizasyon kontrolü başarısız' }
```

Beklenen sonuç: `PASS: atomic and telephone reconstructions match in both directions`, ardından `ROLLBACK`. Gerçek çalıştırma çıktısı [normalization-output.txt](normalization-output.txt) dosyasındadır.

Sunucuyu temiz biçimde durdur:

```powershell
& "$pgBin\pg_ctl.exe" -D $pgData -m fast -w stop
```

Bu komut yalnızca proje kümesini durdurur; verileri silmez. Dosya Gezgini'nden çalışan veri klasörünü silme/taşıma.

## Codex yürütme ortamına ilişkin not

Bu oturumda sandbox içinden localhost TCP bağlantısı engellendi; bağlantı ve kalıcı arka plan başlatma işlemleri onaylı yükseltilmiş komutlarla yürütüldü. Kullanıcının normal PowerShell oturumunda aynı sandbox kısıtı bulunmaz. Arka planda `Start-Process` kullanılırsa `-WindowStyle Hidden` seçilir; `-Wait` bütün süreç ağacını bekleyebildiği için pg_ctl için kullanılmaz. Gerekirse dönen Process nesnesinin `WaitForExit()` metodu ile yalnızca pg_ctl'nin çıkışı beklenir.

/*
  ACME E-Commerce (P071) - Skrypt DDL (MS SQL Server >= 2008)
  16 znormalizowanych encji zgodnych z diagramem ERD
*/

IF DB_ID(N'ACME_Shop') IS NULL
BEGIN
    CREATE DATABASE ACME_Shop;
END;
GO

USE ACME_Shop;
GO

/* 
   Bezpieczne usunięcie tabel (kolejność odwrotna do zależności FK)
*/
IF OBJECT_ID(N'dbo.Zwrot', N'U') IS NOT NULL DROP TABLE dbo.Zwrot;
IF OBJECT_ID(N'dbo.Przesylka', N'U') IS NOT NULL DROP TABLE dbo.Przesylka;
IF OBJECT_ID(N'dbo.Platnosc', N'U') IS NOT NULL DROP TABLE dbo.Platnosc;
IF OBJECT_ID(N'dbo.Pozycja_Zamowienia', N'U') IS NOT NULL DROP TABLE dbo.Pozycja_Zamowienia;
IF OBJECT_ID(N'dbo.Zamowienie', N'U') IS NOT NULL DROP TABLE dbo.Zamowienie;
IF OBJECT_ID(N'dbo.Historia_Cen', N'U') IS NOT NULL DROP TABLE dbo.Historia_Cen;
IF OBJECT_ID(N'dbo.Wariant_Produktu', N'U') IS NOT NULL DROP TABLE dbo.Wariant_Produktu;
IF OBJECT_ID(N'dbo.Opinia', N'U') IS NOT NULL DROP TABLE dbo.Opinia;
IF OBJECT_ID(N'dbo.Zdjecie_Produktu', N'U') IS NOT NULL DROP TABLE dbo.Zdjecie_Produktu;
IF OBJECT_ID(N'dbo.Produkt', N'U') IS NOT NULL DROP TABLE dbo.Produkt;
IF OBJECT_ID(N'dbo.Kategoria', N'U') IS NOT NULL DROP TABLE dbo.Kategoria;
IF OBJECT_ID(N'dbo.Adres', N'U') IS NOT NULL DROP TABLE dbo.Adres;
IF OBJECT_ID(N'dbo.Archiwum_Koszyka', N'U') IS NOT NULL DROP TABLE dbo.Archiwum_Koszyka;
IF OBJECT_ID(N'dbo.Logi_Audytowe', N'U') IS NOT NULL DROP TABLE dbo.Logi_Audytowe;
IF OBJECT_ID(N'dbo.Uzytkownik', N'U') IS NOT NULL DROP TABLE dbo.Uzytkownik;
IF OBJECT_ID(N'dbo.Rola', N'U') IS NOT NULL DROP TABLE dbo.Rola;
GO

/* 
   1. Rola (RBAC)
 */
CREATE TABLE dbo.Rola (
    id    INT           IDENTITY(1,1) NOT NULL,
    nazwa NVARCHAR(50)  NOT NULL,

    CONSTRAINT PK_Rola       PRIMARY KEY (id),
    CONSTRAINT UQ_Rola_Nazwa UNIQUE (nazwa),
    CONSTRAINT CK_Rola_Nazwa CHECK (LEN(LTRIM(RTRIM(nazwa))) > 0)
);
GO

/* 
   2. Uzytkownik
 */
CREATE TABLE dbo.Uzytkownik (
    id         INT            IDENTITY(1,1) NOT NULL,
    Rola_id    INT            NOT NULL,
    email      NVARCHAR(255)  NOT NULL,
    haslo_hash NVARCHAR(255)  NOT NULL,
    utworzono  DATETIME2(0)   NOT NULL CONSTRAINT DF_Uzytkownik_Utworzono DEFAULT (GETDATE()),

    CONSTRAINT PK_Uzytkownik       PRIMARY KEY (id),
    CONSTRAINT UQ_Uzytkownik_Email UNIQUE (email),
    CONSTRAINT CK_Uzytkownik_Email CHECK (email LIKE N'%_@__%.__%'),
    CONSTRAINT FK_Uzytkownik_Rola  FOREIGN KEY (Rola_id) REFERENCES dbo.Rola (id)
);
GO

CREATE INDEX IX_Uzytkownik_Rola_id ON dbo.Uzytkownik (Rola_id);
GO

/* 
   3. Logi_Audytowe (append-only)
 */
CREATE TABLE dbo.Logi_Audytowe (
    id              INT            IDENTITY(1,1) NOT NULL,
    Uzytkownik_id   INT            NULL,
    akcja           NVARCHAR(50)   NOT NULL,
    tabela_docelowa NVARCHAR(50)   NOT NULL,
    stary_stan      NVARCHAR(MAX)  NULL,
    nowy_stan       NVARCHAR(MAX)  NULL,
    data_akcji      DATETIME2(0)   NOT NULL CONSTRAINT DF_Logi_Audytowe_DataAkcji DEFAULT (GETDATE()),

    CONSTRAINT PK_Logi_Audytowe            PRIMARY KEY (id),
    CONSTRAINT CK_Logi_Audytowe_Akcja      CHECK (akcja IN (N'INSERT', N'UPDATE', N'DELETE', N'STATUS_CHANGE', N'PRICE_CHANGE')),
    CONSTRAINT FK_Logi_Audytowe_Uzytkownik FOREIGN KEY (Uzytkownik_id) REFERENCES dbo.Uzytkownik (id)
);
GO

CREATE INDEX IX_Logi_Audytowe_Uzytkownik_id ON dbo.Logi_Audytowe (Uzytkownik_id);
GO

/* 
   4. Archiwum_Koszyka (zrzut porzuconych / zamkniętych koszyków z Redisa)
 */
CREATE TABLE dbo.Archiwum_Koszyka (
    id            INT            IDENTITY(1,1) NOT NULL,
    Uzytkownik_id INT            NOT NULL,
    redis_payload NVARCHAR(MAX)  NOT NULL,
    data_zapisu   DATETIME2(0)   NOT NULL CONSTRAINT DF_Archiwum_Koszyka_DataZapisu DEFAULT (GETDATE()),

    CONSTRAINT PK_Archiwum_Koszyka            PRIMARY KEY (id),
    CONSTRAINT CK_Archiwum_Koszyka_Payload    CHECK (LEN(redis_payload) > 0),
    CONSTRAINT FK_Archiwum_Koszyka_Uzytkownik FOREIGN KEY (Uzytkownik_id) REFERENCES dbo.Uzytkownik (id)
);
GO

CREATE INDEX IX_Archiwum_Koszyka_Uzytkownik_id ON dbo.Archiwum_Koszyka (Uzytkownik_id);
GO

/* 
   5. Adres
 */
CREATE TABLE dbo.Adres (
    id            INT            IDENTITY(1,1) NOT NULL,
    Uzytkownik_id INT            NOT NULL,
    miasto        NVARCHAR(100)  NOT NULL,
    ulica         NVARCHAR(150)  NOT NULL,
    kod_pocztowy  NVARCHAR(10)   NOT NULL,

    CONSTRAINT PK_Adres              PRIMARY KEY (id),
    CONSTRAINT CK_Adres_KodPocztowy  CHECK (kod_pocztowy LIKE N'[0-9][0-9]-[0-9][0-9][0-9]'),
    CONSTRAINT FK_Adres_Uzytkownik   FOREIGN KEY (Uzytkownik_id) REFERENCES dbo.Uzytkownik (id)
);
GO

CREATE INDEX IX_Adres_Uzytkownik_id ON dbo.Adres (Uzytkownik_id);
GO

/* 
   6. Kategoria
 */
CREATE TABLE dbo.Kategoria (
    id    INT            IDENTITY(1,1) NOT NULL,
    nazwa NVARCHAR(150)  NOT NULL,

    CONSTRAINT PK_Kategoria       PRIMARY KEY (id),
    CONSTRAINT UQ_Kategoria_Nazwa UNIQUE (nazwa),
    CONSTRAINT CK_Kategoria_Nazwa CHECK (LEN(LTRIM(RTRIM(nazwa))) > 0)
);
GO

/* 
   7. Produkt
 */
CREATE TABLE dbo.Produkt (
    id           INT            IDENTITY(1,1) NOT NULL,
    Kategoria_id INT            NOT NULL,
    nazwa        NVARCHAR(255)  NOT NULL,
    opis         NVARCHAR(MAX)  NULL,

    CONSTRAINT PK_Produkt           PRIMARY KEY (id),
    CONSTRAINT CK_Produkt_Nazwa     CHECK (LEN(LTRIM(RTRIM(nazwa))) > 0),
    CONSTRAINT FK_Produkt_Kategoria FOREIGN KEY (Kategoria_id) REFERENCES dbo.Kategoria (id)
);
GO

CREATE INDEX IX_Produkt_Kategoria_id ON dbo.Produkt (Kategoria_id);
GO

/* 
   8. Zdjecie_Produktu
 */
CREATE TABLE dbo.Zdjecie_Produktu (
    id         INT            IDENTITY(1,1) NOT NULL,
    Produkt_id INT            NOT NULL,
    url_plik   NVARCHAR(255)  NOT NULL,

    CONSTRAINT PK_Zdjecie_Produktu         PRIMARY KEY (id),
    CONSTRAINT CK_Zdjecie_Produktu_Url     CHECK (url_plik LIKE N'http%' OR url_plik LIKE N'/%'),
    CONSTRAINT FK_Zdjecie_Produktu_Produkt FOREIGN KEY (Produkt_id) REFERENCES dbo.Produkt (id) ON DELETE CASCADE
);
GO

CREATE INDEX IX_Zdjecie_Produktu_Produkt_id ON dbo.Zdjecie_Produktu (Produkt_id);
GO

/* 
   9. Opinia
 */
CREATE TABLE dbo.Opinia (
    id            INT            IDENTITY(1,1) NOT NULL,
    Produkt_id    INT            NOT NULL,
    Uzytkownik_id INT            NOT NULL,
    ocena         INT            NOT NULL,
    tresc         NVARCHAR(MAX)  NULL,

    CONSTRAINT PK_Opinia            PRIMARY KEY (id),
    CONSTRAINT CK_Opinia_Ocena      CHECK (ocena BETWEEN 1 AND 5),
    CONSTRAINT FK_Opinia_Produkt    FOREIGN KEY (Produkt_id) REFERENCES dbo.Produkt (id) ON DELETE CASCADE,
    CONSTRAINT FK_Opinia_Uzytkownik FOREIGN KEY (Uzytkownik_id) REFERENCES dbo.Uzytkownik (id)
);
GO

CREATE INDEX IX_Opinia_Produkt_id    ON dbo.Opinia (Produkt_id);
CREATE INDEX IX_Opinia_Uzytkownik_id ON dbo.Opinia (Uzytkownik_id);
GO

/* 
   10. Wariant_Produktu (SKU, rozmiar, kolor, cena, magazyn)
 */
CREATE TABLE dbo.Wariant_Produktu (
    id              INT            IDENTITY(1,1) NOT NULL,
    Produkt_id      INT            NOT NULL,
    sku             NVARCHAR(50)   NOT NULL,
    rozmiar         NVARCHAR(20)   NOT NULL CONSTRAINT DF_Wariant_Rozmiar DEFAULT (N'ONE SIZE'),
    kolor           NVARCHAR(50)   NOT NULL CONSTRAINT DF_Wariant_Kolor DEFAULT (N'Czarny'),
    cena_aktualna   DECIMAL(10,2)  NOT NULL,
    stan_magazynowy INT            NOT NULL CONSTRAINT DF_Wariant_Stan DEFAULT (0),

    CONSTRAINT PK_Wariant_Produktu         PRIMARY KEY (id),
    CONSTRAINT UQ_Wariant_Produktu_Sku     UNIQUE (sku),
    CONSTRAINT CK_Wariant_Produktu_Cena    CHECK (cena_aktualna > 0),
    CONSTRAINT CK_Wariant_Produktu_Stan    CHECK (stan_magazynowy >= 0),
    CONSTRAINT FK_Wariant_Produktu_Produkt FOREIGN KEY (Produkt_id) REFERENCES dbo.Produkt (id) ON DELETE CASCADE
);
GO

CREATE INDEX IX_Wariant_Produktu_Produkt_id ON dbo.Wariant_Produktu (Produkt_id);
GO

/* 
   11. Historia_Cen (audyt zmian cen)
 */
CREATE TABLE dbo.Historia_Cen (
    id          INT            IDENTITY(1,1) NOT NULL,
    Wariant_id  INT            NOT NULL,
    cena_stara  DECIMAL(10,2)  NOT NULL,
    cena_nowa   DECIMAL(10,2)  NOT NULL,
    data_zmiany DATETIME2(0)   NOT NULL CONSTRAINT DF_Historia_Cen_DataZmiany DEFAULT (GETDATE()),

    CONSTRAINT PK_Historia_Cen          PRIMARY KEY (id),
    CONSTRAINT CK_Historia_Cen_Stara    CHECK (cena_stara > 0),
    CONSTRAINT CK_Historia_Cen_Nowa     CHECK (cena_nowa > 0),
    CONSTRAINT FK_Historia_Cen_Wariant  FOREIGN KEY (Wariant_id) REFERENCES dbo.Wariant_Produktu (id)
);
GO

CREATE INDEX IX_Historia_Cen_Wariant_id ON dbo.Historia_Cen (Wariant_id);
GO

/* 
   12. Zamowienie
 */
CREATE TABLE dbo.Zamowienie (
    id             INT            IDENTITY(1,1) NOT NULL,
    Uzytkownik_id  INT            NOT NULL,
    Adres_id       INT            NOT NULL,
    data_zlozenia  DATETIME2(0)   NOT NULL CONSTRAINT DF_Zamowienie_DataZlozenia DEFAULT (GETDATE()),
    status         NVARCHAR(50)   NOT NULL CONSTRAINT DF_Zamowienie_Status DEFAULT (N'Oczekuje_na_platnosc'),
    suma_calkowita DECIMAL(10,2)  NOT NULL CONSTRAINT DF_Zamowienie_Suma DEFAULT (0.00),

    CONSTRAINT PK_Zamowienie            PRIMARY KEY (id),
    CONSTRAINT CK_Zamowienie_Status     CHECK (status IN (N'Oczekuje_na_platnosc', N'Oplacone', N'W_realizacji', N'Wyslane', N'Dostarczone', N'Anulowane', N'Zwrocone')),
    CONSTRAINT CK_Zamowienie_Suma       CHECK (suma_calkowita >= 0),
    CONSTRAINT FK_Zamowienie_Uzytkownik FOREIGN KEY (Uzytkownik_id) REFERENCES dbo.Uzytkownik (id),
    CONSTRAINT FK_Zamowienie_Adres      FOREIGN KEY (Adres_id) REFERENCES dbo.Adres (id)
);
GO

CREATE INDEX IX_Zamowienie_Uzytkownik_id ON dbo.Zamowienie (Uzytkownik_id);
CREATE INDEX IX_Zamowienie_Adres_id      ON dbo.Zamowienie (Adres_id);
GO

/* 
   13. Pozycja_Zamowienia (snapshot ceny zakupu)
 */
CREATE TABLE dbo.Pozycja_Zamowienia (
    id            INT            IDENTITY(1,1) NOT NULL,
    Zamowienie_id INT            NOT NULL,
    Wariant_id    INT            NOT NULL,
    ilosc         INT            NOT NULL,
    cena_zakupu   DECIMAL(10,2)  NOT NULL,

    CONSTRAINT PK_Pozycja_Zamowienia            PRIMARY KEY (id),
    CONSTRAINT CK_Pozycja_Zamowienia_Ilosc      CHECK (ilosc > 0),
    CONSTRAINT CK_Pozycja_Zamowienia_Cena       CHECK (cena_zakupu > 0),
    CONSTRAINT UQ_Pozycja_Zamowienia_Wariant    UNIQUE (Zamowienie_id, Wariant_id),
    CONSTRAINT FK_Pozycja_Zamowienia_Zamowienie FOREIGN KEY (Zamowienie_id) REFERENCES dbo.Zamowienie (id) ON DELETE CASCADE,
    CONSTRAINT FK_Pozycja_Zamowienia_Wariant    FOREIGN KEY (Wariant_id) REFERENCES dbo.Wariant_Produktu (id)
);
GO

CREATE INDEX IX_Pozycja_Zamowienia_Zamowienie_id ON dbo.Pozycja_Zamowienia (Zamowienie_id);
CREATE INDEX IX_Pozycja_Zamowienia_Wariant_id    ON dbo.Pozycja_Zamowienia (Wariant_id);
GO

/* 
   14. Platnosc
 */
CREATE TABLE dbo.Platnosc (
    id               INT            IDENTITY(1,1) NOT NULL,
    Zamowienie_id    INT            NOT NULL,
    status_platnosci NVARCHAR(50)   NOT NULL CONSTRAINT DF_Platnosc_Status DEFAULT (N'Oczekujaca'),
    kwota            DECIMAL(10,2)  NOT NULL,

    CONSTRAINT PK_Platnosc            PRIMARY KEY (id),
    CONSTRAINT CK_Platnosc_Status     CHECK (status_platnosci IN (N'Oczekujaca', N'Zatwierdzona', N'Odrzucona', N'Zwrocona')),
    CONSTRAINT CK_Platnosc_Kwota      CHECK (kwota > 0),
    CONSTRAINT FK_Platnosc_Zamowienie FOREIGN KEY (Zamowienie_id) REFERENCES dbo.Zamowienie (id)
);
GO

CREATE INDEX IX_Platnosc_Zamowienie_id ON dbo.Platnosc (Zamowienie_id);
GO

/* 
   15. Przesylka
 */
CREATE TABLE dbo.Przesylka (
    id            INT            IDENTITY(1,1) NOT NULL,
    Zamowienie_id INT            NOT NULL,
    nr_listu      NVARCHAR(100)  NOT NULL,
    kurier        NVARCHAR(50)   NOT NULL,

    CONSTRAINT PK_Przesylka            PRIMARY KEY (id),
    CONSTRAINT UQ_Przesylka_NrListu    UNIQUE (nr_listu),
    CONSTRAINT CK_Przesylka_Kurier     CHECK (kurier IN (N'InPost', N'DPD', N'DHL', N'Odbior_Osobisty')),
    CONSTRAINT FK_Przesylka_Zamowienie FOREIGN KEY (Zamowienie_id) REFERENCES dbo.Zamowienie (id)
);
GO

CREATE INDEX IX_Przesylka_Zamowienie_id ON dbo.Przesylka (Zamowienie_id);
GO

/* 
   16. Zwrot (RMA)
 */
CREATE TABLE dbo.Zwrot (
    id            INT            IDENTITY(1,1) NOT NULL,
    Zamowienie_id INT            NOT NULL,
    status        NVARCHAR(50)   NOT NULL CONSTRAINT DF_Zwrot_Status DEFAULT (N'Zgloszony'),
    powod         NVARCHAR(MAX)  NOT NULL,

    CONSTRAINT PK_Zwrot            PRIMARY KEY (id),
    CONSTRAINT CK_Zwrot_Status     CHECK (status IN (N'Zgloszony', N'W_weryfikacji', N'Zaakceptowany', N'Odrzucony')),
    CONSTRAINT CK_Zwrot_Powod      CHECK (LEN(LTRIM(RTRIM(powod))) >= 3),
    CONSTRAINT FK_Zwrot_Zamowienie FOREIGN KEY (Zamowienie_id) REFERENCES dbo.Zamowienie (id)
);
GO

CREATE INDEX IX_Zwrot_Zamowienie_id ON dbo.Zwrot (Zamowienie_id);
GO

USE ACME_Shop;
GO

SET NOCOUNT ON;

-- 1. Rola
INSERT INTO dbo.Rola (nazwa)
VALUES (N'Klient'), (N'Admin'), (N'Wlasciciel'), (N'Obsluga_Magazynu');

-- 2. Kategoria
INSERT INTO dbo.Kategoria (nazwa)
VALUES (N'Bluzy'), (N'T-shirty'), (N'Spodnie'), (N'Kurtki'), (N'Buty'), (N'Akcesoria');

-- 3. Uzytkownik
INSERT INTO dbo.Uzytkownik (Rola_id, email, haslo_hash, utworzono)
VALUES
    (1, N'klient@acme.test',     N'PBKDF2$v1$demo_klient_hash',     DATEADD(DAY, -320, GETDATE())),
    (2, N'admin@acme.test',      N'PBKDF2$v1$demo_admin_hash',      DATEADD(DAY, -350, GETDATE())),
    (3, N'wlasciciel@acme.test', N'PBKDF2$v1$demo_wlasciciel_hash', DATEADD(DAY, -365, GETDATE())),
    (4, N'magazyn@acme.test',    N'PBKDF2$v1$demo_magazyn_hash',    DATEADD(DAY, -300, GETDATE()));

DECLARE @i INT = 5;
WHILE @i <= 220
BEGIN
    INSERT INTO dbo.Uzytkownik (Rola_id, email, haslo_hash, utworzono)
    VALUES (
        CASE WHEN @i % 50 = 0 THEN 2 WHEN @i % 45 = 0 THEN 4 ELSE 1 END,
        N'klient' + CAST(@i AS NVARCHAR(10)) + N'@acme-store.pl',
        N'PBKDF2$v1$hash_' + RIGHT(N'0000' + CAST(@i AS NVARCHAR(10)), 4),
        DATEADD(DAY, -(@i % 340) - 1, GETDATE())
    );
    SET @i = @i + 1;
END;

-- 4. Adres
SET @i = 1;
WHILE @i <= 250
BEGIN
    INSERT INTO dbo.Adres (Uzytkownik_id, miasto, ulica, kod_pocztowy)
    VALUES (
        ((@i - 1) % 220) + 1,
        CASE (@i % 8)
            WHEN 0 THEN N'Warszawa'
            WHEN 1 THEN N'Kraków'
            WHEN 2 THEN N'Gdańsk'
            WHEN 3 THEN N'Wrocław'
            WHEN 4 THEN N'Poznań'
            WHEN 5 THEN N'Łódź'
            WHEN 6 THEN N'Katowice'
            ELSE N'Szczecin'
        END,
        CASE (@i % 6)
            WHEN 0 THEN N'ul. Marszałkowska '
            WHEN 1 THEN N'ul. Długa '
            WHEN 2 THEN N'ul. Kwiatowa '
            WHEN 3 THEN N'ul. Słoneczna '
            WHEN 4 THEN N'al. Niepodległości '
            ELSE N'ul. Lipowa '
        END + CAST((@i % 120) + 1 AS NVARCHAR(5)) + N'/' + CAST((@i % 25) + 1 AS NVARCHAR(5)),
        RIGHT(N'00' + CAST((@i % 90) + 10 AS NVARCHAR(2)), 2) + N'-' + RIGHT(N'000' + CAST((@i * 7) % 999 AS NVARCHAR(3)), 3)
    );
    SET @i = @i + 1;
END;

-- 5. Archiwum_Koszyka
SET @i = 1;
WHILE @i <= 210
BEGIN
    INSERT INTO dbo.Archiwum_Koszyka (Uzytkownik_id, redis_payload, data_zapisu)
    VALUES (
        ((@i - 1) % 220) + 1,
        N'{"status":"abandoned","items":[{"sku":"ACME-BLU-00' + CAST((@i % 5) + 1 AS NVARCHAR(2)) + N'","quantity":' + CAST((@i % 3) + 1 AS NVARCHAR(2)) + N'}]}',
        DATEADD(HOUR, -(@i * 5), GETDATE())
    );
    SET @i = @i + 1;
END;

-- 6. Produkt
INSERT INTO dbo.Produkt (Kategoria_id, nazwa, opis)
VALUES
    (1, N'Bluza Heavyweight Hoodie',      N'Gruba bawełna 480 gsm, krój boxy oversize i podwójny kaptur.'),
    (1, N'Crewneck Essential Melange',    N'Klasyczna bluza bez kaptura z miękkiej dzianiny pętelkowej.'),
    (1, N'Full-Zip Hoodie Washed',        N'Rozpinana bluza z efektem sprania i metalowym zamkiem YKK.'),
    (1, N'Half-Zip Sweatshirt Ecru',      N'Bluza ze stójką i krótkim zamkiem w neutralnym odcieniu ecru.'),
    (1, N'Oversize Hoodie Forest',        N'Luźna bluza z obniżoną linią ramion i haftowanym logo ACME.'),
    (2, N'T-shirt Heavy Boxy 280g',       N'Mięsisty biały T-shirt o pudełkowym kroju z grubym ściągaczem.'),
    (2, N'T-shirt Acid Wash Charcoal',    N'Koszulka poddana procesowi pigment dye dla efektu vintage.'),
    (2, N'T-shirt ACME Studio Backprint', N'Bawełniana koszulka z minimalistyczną grafiką na plecach.'),
    (2, N'Longsleeve Essential Sand',     N'Koszulka z długim rękawem ze 100% bawełny organicznej.'),
    (2, N'T-shirt Relaxed Striped',       N'Luźna koszulka w drobne granatowo-białe pasy.'),
    (3, N'Baggy Denim Jeans Raw',         N'Szerokie jeansy z surowego denimu 14 oz o prostym wykończeniu.'),
    (3, N'Spodnie Cargo Ripstop',         N'Wytrzymałe bojówki z tkaniny ripstop ze ściągaczami przy kostkach.'),
    (3, N'Wide-Leg Sweatpants',           N'Spodnie dresowe z szeroką nogawką z ciężkiej bawełny 460 gsm.'),
    (3, N'Carpenter Duck Canvas',         N'Roboczy fason z grubego płótna bawełnianego i podwójnymi kolanami.'),
    (3, N'Relaxed Pleated Trousers',      N'Luźne spodnie z zakładkami łączące streetwear ze smart casualem.'),
    (4, N'Puffer Jacket Matte Black',     N'Lekka kurtka puchowa z matowego nylonu odpornego na wiatr i deszcz.'),
    (4, N'Workwear Detroit Jacket',       N'Kurtka z grubego płótna z kontrastowym sztruksowym kołnierzem.'),
    (4, N'Technical 3L Shell Jacket',     N'Wodoodporna kurtka membranowa z klejonymi szwami.'),
    (4, N'MA-1 Flight Bomber',            N'Klasyczna bomberka z lekkim ociepleniem i kieszenią na rękawie.'),
    (4, N'Sherpa Fleece Vest',            N'Ciepły bezrękawnik z polaru typu sherpa z kieszenią na piersi.'),
    (5, N'ACME Runner 90s Suede',         N'Sneakersy z zamszu i przewiewnej siateczki na amortyzowanej podeszwie.'),
    (5, N'Court Low Leather',             N'Minimalistyczne skórzane trampki w stylu vintage tennis.'),
    (5, N'Trail Trek All-Weather',        N'Buty z agresywnym bieżnikiem i systemem szybkiego sznurowania.'),
    (5, N'Suede Cork Mule',               N'Wsuwane chodaki z naturalnego zamszu na korkowej wkładce.'),
    (5, N'Chunky Leather Derby',          N'Półbuty ze skóry licowej na masywnej podeszwie typu commando.'),
    (6, N'Fisherman Beanie Merino',       N'Krótka czapka z wywijanym brzegiem ze 100% wełny merino.'),
    (6, N'Heavy Canvas Tote Bag',         N'Pojemna torba z grubego płótna 500 gsm z kieszenią na laptopa.'),
    (6, N'6-Panel Washed Cap',            N'Bawełniana czapka z daszkiem i haftem ACME na froncie.'),
    (6, N'Full-Grain Leather Belt',       N'Skórzany pasek o szerokości 32 mm z matową stalową klamrą.'),
    (6, N'Ribbed Crew Socks (3-pack)',    N'Trójpak grubych prążkowanych skarpet z bawełny czesanej.');

SET @i = 31;
WHILE @i <= 210
BEGIN
    INSERT INTO dbo.Produkt (Kategoria_id, nazwa, opis)
    VALUES (
        ((@i - 1) % 6) + 1,
        CASE ((@i - 1) % 6) + 1
            WHEN 1 THEN N'Bluza ACME Core Edition #'
            WHEN 2 THEN N'T-shirt ACME Studio #'
            WHEN 3 THEN N'Spodnie ACME Utility #'
            WHEN 4 THEN N'Kurtka ACME Outer #'
            WHEN 5 THEN N'Buty ACME Street #'
            ELSE N'Akcesorium ACME Daily #'
        END + CAST(@i AS NVARCHAR(10)),
        N'Kolekcja sezonowa ACME INC. - wysokiej jakości materiały i dopracowany krój (model #' + CAST(@i AS NVARCHAR(10)) + N').'
    );
    SET @i = @i + 1;
END;

-- 7. Zdjecie_Produktu
SET @i = 1;
WHILE @i <= 240
BEGIN
    INSERT INTO dbo.Zdjecie_Produktu (Produkt_id, url_plik)
    VALUES (
        ((@i - 1) % 210) + 1,
        N'https://placehold.co/600x750/18181b/f4f4f5?text=ACME+Product+' + CAST(((@i - 1) % 210) + 1 AS NVARCHAR(10))
    );
    SET @i = @i + 1;
END;

-- 8. Wariant_Produktu
SET @i = 1;
WHILE @i <= 300
BEGIN
    DECLARE @ProdId INT = ((@i - 1) % 210) + 1;
    DECLARE @KatId INT = (SELECT Kategoria_id FROM dbo.Produkt WHERE id = @ProdId);
    DECLARE @VariantNo INT = (@i - 1) / 210;
    DECLARE @Prefix NVARCHAR(10) = CASE @KatId
        WHEN 1 THEN N'BLU'
        WHEN 2 THEN N'TSH'
        WHEN 3 THEN N'SPO'
        WHEN 4 THEN N'KUR'
        WHEN 5 THEN N'BUT'
        ELSE N'AKC'
    END;

    INSERT INTO dbo.Wariant_Produktu (Produkt_id, sku, rozmiar, kolor, cena_aktualna, stan_magazynowy)
    VALUES (
        @ProdId,
        N'ACME-' + @Prefix + N'-' + RIGHT(N'000' + CAST(@i AS NVARCHAR(4)), 3),
        CASE @KatId
            WHEN 5 THEN CAST(40 + ((@ProdId + @VariantNo * 2) % 5) AS NVARCHAR(10))
            WHEN 6 THEN N'ONE SIZE'
            ELSE CASE ((@ProdId + @VariantNo * 2) % 4) WHEN 0 THEN N'S' WHEN 1 THEN N'M' WHEN 2 THEN N'L' ELSE N'XL' END
        END,
        CASE ((@ProdId + @VariantNo) % 5)
            WHEN 0 THEN N'Czarny'
            WHEN 1 THEN N'Szary melanż'
            WHEN 2 THEN N'Ecru'
            WHEN 3 THEN N'Granatowy'
            ELSE N'Oliwkowy'
        END,
        CAST(79.99 + ((@i * 23) % 520) AS DECIMAL(10,2)),
        CASE WHEN @i % 35 = 0 THEN 8 ELSE 80 + (@i % 70) END
    );
    SET @i = @i + 1;
END;

-- 9. Historia_Cen
SET @i = 1;
WHILE @i <= 220
BEGIN
    DECLARE @CenaStara DECIMAL(10,2) = CAST(119.99 + ((@i * 19) % 450) AS DECIMAL(10,2));
    DECLARE @CenaNowa  DECIMAL(10,2) = CAST(@CenaStara - 20.00 AS DECIMAL(10,2));

    INSERT INTO dbo.Historia_Cen (Wariant_id, cena_stara, cena_nowa, data_zmiany)
    VALUES (
        ((@i - 1) % 300) + 1,
        @CenaStara,
        @CenaNowa,
        DATEADD(DAY, -(@i % 180) - 1, GETDATE())
    );
    SET @i = @i + 1;
END;

-- 10. Opinia
SET @i = 1;
WHILE @i <= 250
BEGIN
    INSERT INTO dbo.Opinia (Produkt_id, Uzytkownik_id, ocena, tresc)
    VALUES (
        ((@i - 1) % 210) + 1,
        ((@i * 3) % 220) + 1,
        ((@i % 5) + 1),
        CASE (@i % 5)
            WHEN 0 THEN N'Świetna jakość materiału, rozmiarówka zgodna z tabelą.'
            WHEN 1 THEN N'Bardzo szybka wysyłka i solidne wykonanie, polecam!'
            WHEN 2 THEN N'Krój dokładnie taki jak na zdjęciach, noszę codziennie.'
            WHEN 3 THEN N'Dobra relacja ceny do jakości, gruby materiał.'
            ELSE N'Ładny kolor i przyjemna bawełna, na pewno wrócę po więcej.'
        END
    );
    SET @i = @i + 1;
END;

-- 11. Zamowienie
SET @i = 1;
WHILE @i <= 240
BEGIN
    DECLARE @Uid INT = ((@i - 1) % 220) + 1;
    DECLARE @Aid INT = (SELECT TOP 1 id FROM dbo.Adres WHERE Uzytkownik_id = @Uid ORDER BY id);

    INSERT INTO dbo.Zamowienie (Uzytkownik_id, Adres_id, data_zlozenia, status, suma_calkowita)
    VALUES (
        @Uid,
        @Aid,
        DATEADD(DAY, -(@i % 280) - 1, GETDATE()),
        CASE (@i % 6)
            WHEN 0 THEN N'Dostarczone'
            WHEN 1 THEN N'Wyslane'
            WHEN 2 THEN N'Oplacone'
            WHEN 3 THEN N'W_realizacji'
            WHEN 4 THEN N'Oczekuje_na_platnosc'
            ELSE N'Anulowane'
        END,
        0.00
    );
    SET @i = @i + 1;
END;

-- 12. Pozycja_Zamowienia
SET @i = 1;
WHILE @i <= 240
BEGIN
    DECLARE @War1 INT = ((@i - 1) % 300) + 1;
    DECLARE @War2 INT = ((@i + 49) % 300) + 1;
    DECLARE @Cena1 DECIMAL(10,2) = (SELECT cena_aktualna FROM dbo.Wariant_Produktu WHERE id = @War1);
    DECLARE @Cena2 DECIMAL(10,2) = (SELECT cena_aktualna FROM dbo.Wariant_Produktu WHERE id = @War2);

    INSERT INTO dbo.Pozycja_Zamowienia (Zamowienie_id, Wariant_id, ilosc, cena_zakupu)
    VALUES
        (@i, @War1, (@i % 3) + 1, @Cena1),
        (@i, @War2, 1,            @Cena2);

    SET @i = @i + 1;
END;

-- Przeliczenie sumy całkowitej zamówień
UPDATE z
SET z.suma_calkowita = ISNULL((
    SELECT SUM(pz.ilosc * pz.cena_zakupu)
    FROM dbo.Pozycja_Zamowienia pz
    WHERE pz.Zamowienie_id = z.id
), 0.00)
FROM dbo.Zamowienie z;

-- 13. Platnosc
INSERT INTO dbo.Platnosc (Zamowienie_id, status_platnosci, kwota)
SELECT
    z.id,
    CASE z.status
        WHEN N'Oczekuje_na_platnosc' THEN N'Oczekujaca'
        WHEN N'Anulowane'            THEN N'Odrzucona'
        WHEN N'Zwrocone'             THEN N'Zwrocona'
        ELSE N'Zatwierdzona'
    END,
    z.suma_calkowita
FROM dbo.Zamowienie z;

-- 14. Przesylka
SET @i = 1;
WHILE @i <= 210
BEGIN
    INSERT INTO dbo.Przesylka (Zamowienie_id, nr_listu, kurier)
    VALUES (
        @i,
        N'PL-2026-' + RIGHT(N'000000' + CAST(@i * 137 AS NVARCHAR(6)), 6),
        CASE (@i % 4)
            WHEN 0 THEN N'InPost'
            WHEN 1 THEN N'DPD'
            WHEN 2 THEN N'DHL'
            ELSE N'Odbior_Osobisty'
        END
    );
    SET @i = @i + 1;
END;

-- 15. Zwrot
SET @i = 1;
WHILE @i <= 205
BEGIN
    INSERT INTO dbo.Zwrot (Zamowienie_id, status, powod)
    VALUES (
        @i,
        CASE (@i % 4)
            WHEN 0 THEN N'Zgloszony'
            WHEN 1 THEN N'W_weryfikacji'
            WHEN 2 THEN N'Zaakceptowany'
            ELSE N'Odrzucony'
        END,
        CASE (@i % 4)
            WHEN 0 THEN N'Nietrafiony rozmiar - prośba o wymianę lub zwrot.'
            WHEN 1 THEN N'Kolor nieznacznie różni się od oczekiwanego.'
            WHEN 2 THEN N'Rezygnacja w ramach 30-dniowego prawa zwrotu.'
            ELSE N'Drobne uszkodzenie opakowania w transporcie.'
        END
    );
    SET @i = @i + 1;
END;

-- 16. Logi_Audytowe
SET @i = 1;
WHILE @i <= 220
BEGIN
    INSERT INTO dbo.Logi_Audytowe (Uzytkownik_id, akcja, tabela_docelowa, stary_stan, nowy_stan, data_akcji)
    VALUES (
        CASE WHEN @i % 2 = 0 THEN 2 ELSE ((@i - 1) % 220) + 1 END,
        CASE (@i % 4)
            WHEN 0 THEN N'STATUS_CHANGE'
            WHEN 1 THEN N'PRICE_CHANGE'
            WHEN 2 THEN N'UPDATE'
            ELSE N'INSERT'
        END,
        CASE (@i % 4)
            WHEN 0 THEN N'Zamowienie'
            WHEN 1 THEN N'Wariant_Produktu'
            WHEN 2 THEN N'Zwrot'
            ELSE N'Produkt'
        END,
        N'StanPoprzedni=' + CAST(@i AS NVARCHAR(10)),
        N'StanNowy=' + CAST(@i + 1 AS NVARCHAR(10)),
        DATEADD(HOUR, -(@i * 3), GETDATE())
    );
    SET @i = @i + 1;
END;
GO

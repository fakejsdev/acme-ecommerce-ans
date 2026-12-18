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
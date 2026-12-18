USE ACME_Shop;
GO

-- Czyszczenie istniejących obiektów
IF OBJECT_ID(N'dbo.vw_RaportSprzedazyKategorii', N'V') IS NOT NULL DROP VIEW dbo.vw_RaportSprzedazyKategorii;
IF OBJECT_ID(N'dbo.vw_KlienciVIP', N'V') IS NOT NULL DROP VIEW dbo.vw_KlienciVIP;
IF OBJECT_ID(N'dbo.fn_ObliczRabatKlienta', N'FN') IS NOT NULL DROP FUNCTION dbo.fn_ObliczRabatKlienta;
IF OBJECT_ID(N'dbo.fn_ProduktyNiskiStan', N'IF') IS NOT NULL DROP FUNCTION dbo.fn_ProduktyNiskiStan;
IF OBJECT_ID(N'dbo.sp_ZlozZamowienie', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_ZlozZamowienie;
IF OBJECT_ID(N'dbo.sp_RozpatrzZwrotRMA', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_RozpatrzZwrotRMA;
IF OBJECT_ID(N'dbo.tr_Wariant_HistoriaCen', N'TR') IS NOT NULL DROP TRIGGER dbo.tr_Wariant_HistoriaCen;
IF OBJECT_ID(N'dbo.tr_PozycjaZamowienia_MagazynISuma', N'TR') IS NOT NULL DROP TRIGGER dbo.tr_PozycjaZamowienia_MagazynISuma;
IF OBJECT_ID(N'dbo.tr_Zamowienie_AudytStatusu', N'TR') IS NOT NULL DROP TRIGGER dbo.tr_Zamowienie_AudytStatusu;
IF OBJECT_ID(N'dbo.tr_Zwrot_PrzywrocMagazyn', N'TR') IS NOT NULL DROP TRIGGER dbo.tr_Zwrot_PrzywrocMagazyn;
GO

-- 1. Widok: raport sprzedaży kategorii
CREATE VIEW dbo.vw_RaportSprzedazyKategorii
AS
SELECT
    k.id AS kategoria_id,
    k.nazwa AS kategoria,
    COUNT(DISTINCT p.id) AS liczba_produktow,
    ISNULL(SUM(CASE WHEN z.id IS NOT NULL THEN pz.ilosc ELSE 0 END), 0) AS sprzedane_sztuki,
    ISNULL(SUM(CASE WHEN z.id IS NOT NULL THEN pz.ilosc * pz.cena_zakupu ELSE 0.00 END), 0.00) AS przychod_brutto,
    CAST(
        CASE
            WHEN (
                SELECT ISNULL(SUM(pz2.ilosc * pz2.cena_zakupu), 0)
                FROM dbo.Pozycja_Zamowienia pz2
                INNER JOIN dbo.Zamowienie z2 ON z2.id = pz2.Zamowienie_id
                WHERE z2.status NOT IN (N'Anulowane', N'Zwrocone')
            ) = 0 THEN 0
            ELSE ISNULL(SUM(CASE WHEN z.id IS NOT NULL THEN pz.ilosc * pz.cena_zakupu ELSE 0.00 END), 0) * 100.0 / (
                SELECT SUM(pz2.ilosc * pz2.cena_zakupu)
                FROM dbo.Pozycja_Zamowienia pz2
                INNER JOIN dbo.Zamowienie z2 ON z2.id = pz2.Zamowienie_id
                WHERE z2.status NOT IN (N'Anulowane', N'Zwrocone')
            )
        END
    AS DECIMAL(5,2)) AS udzial_procentowy,
    (
        SELECT CAST(AVG(CAST(o.ocena AS DECIMAL(4,2))) AS DECIMAL(3,2))
        FROM dbo.Opinia o
        INNER JOIN dbo.Produkt p2 ON p2.id = o.Produkt_id
        WHERE p2.Kategoria_id = k.id
    ) AS srednia_ocena_kategorii
FROM dbo.Kategoria k
LEFT JOIN dbo.Produkt p ON p.Kategoria_id = k.id
LEFT JOIN dbo.Wariant_Produktu wp ON wp.Produkt_id = p.id
LEFT JOIN dbo.Pozycja_Zamowienia pz ON pz.Wariant_id = wp.id
LEFT JOIN dbo.Zamowienie z ON z.id = pz.Zamowienie_id AND z.status NOT IN (N'Anulowane', N'Zwrocone')
GROUP BY k.id, k.nazwa;
GO

-- 2. Widok: klienci VIP (wydatki powyżej średniej)
CREATE VIEW dbo.vw_KlienciVIP
AS
SELECT
    u.id AS uzytkownik_id,
    u.email,
    r.nazwa AS rola,
    COUNT(DISTINCT z.id) AS liczba_zamowien,
    SUM(z.suma_calkowita) AS laczne_wydatki,
    CAST(AVG(z.suma_calkowita) AS DECIMAL(10,2)) AS srednia_wartosc_zamowienia,
    (
        SELECT COUNT(*)
        FROM dbo.Zwrot zw
        INNER JOIN dbo.Zamowienie z2 ON z2.id = zw.Zamowienie_id
        WHERE z2.Uzytkownik_id = u.id
    ) AS liczba_zwrotow
FROM dbo.Uzytkownik u
INNER JOIN dbo.Rola r ON r.id = u.Rola_id
INNER JOIN dbo.Zamowienie z ON z.Uzytkownik_id = u.id
WHERE z.status IN (N'Oplacone', N'W_realizacji', N'Wyslane', N'Dostarczone')
GROUP BY u.id, u.email, r.nazwa
HAVING SUM(z.suma_calkowita) > (
    SELECT ISNULL(AVG(suma_klienta), 0)
    FROM (
        SELECT SUM(z3.suma_calkowita) AS suma_klienta
        FROM dbo.Zamowienie z3
        WHERE z3.status IN (N'Oplacone', N'W_realizacji', N'Wyslane', N'Dostarczone')
        GROUP BY z3.Uzytkownik_id
    ) AS podsumowanie
);
GO

-- 3. Funkcja skalarna: rabat lojalnościowy klienta (ostatnie 365 dni)
CREATE FUNCTION dbo.fn_ObliczRabatKlienta (@UzytkownikId INT)
RETURNS DECIMAL(4,2)
AS
BEGIN
    DECLARE @SumaWydatkow DECIMAL(10,2);
    DECLARE @LiczbaZwrotow INT;
    DECLARE @Rabat DECIMAL(4,2) = 0.00;

    SELECT @SumaWydatkow = ISNULL(SUM(z.suma_calkowita), 0)
    FROM dbo.Zamowienie z
    WHERE z.Uzytkownik_id = @UzytkownikId
      AND z.status IN (N'Oplacone', N'W_realizacji', N'Wyslane', N'Dostarczone')
      AND z.data_zlozenia >= DATEADD(DAY, -365, GETDATE());

    SELECT @LiczbaZwrotow = COUNT(*)
    FROM dbo.Zwrot zw
    INNER JOIN dbo.Zamowienie z ON z.id = zw.Zamowienie_id
    WHERE z.Uzytkownik_id = @UzytkownikId
      AND zw.status = N'Zaakceptowany'
      AND z.data_zlozenia >= DATEADD(DAY, -365, GETDATE());

    IF @SumaWydatkow >= 3000.00
        SET @Rabat = 0.15;
    ELSE IF @SumaWydatkow >= 1500.00
        SET @Rabat = 0.10;
    ELSE IF @SumaWydatkow >= 500.00
        SET @Rabat = 0.05;

    -- Obniżenie progu rabatowego przy częstych zwrotach (>= 3 w roku)
    IF @LiczbaZwrotow >= 3 AND @Rabat >= 0.05
        SET @Rabat = @Rabat - 0.05;

    RETURN @Rabat;
END;
GO

-- 4. Funkcja tabelaryczna: produkty z niskim stanem magazynowym
CREATE FUNCTION dbo.fn_ProduktyNiskiStan (@ProgMagazynowy INT)
RETURNS TABLE
AS
RETURN
(
    SELECT
        wp.id AS wariant_id,
        wp.sku,
        p.nazwa AS produkt,
        k.nazwa AS kategoria,
        wp.rozmiar,
        wp.kolor,
        wp.stan_magazynowy,
        ISNULL(sprzedaz.sprzedane_30d, 0) AS sprzedane_ostatnie_30d,
        CASE
            WHEN ISNULL(sprzedaz.sprzedane_30d, 0) * 2 > @ProgMagazynowy
                THEN ISNULL(sprzedaz.sprzedane_30d, 0) * 2 - wp.stan_magazynowy
            ELSE (@ProgMagazynowy * 2) - wp.stan_magazynowy
        END AS sugerowane_domowienie
    FROM dbo.Wariant_Produktu wp
    INNER JOIN dbo.Produkt p ON p.id = wp.Produkt_id
    INNER JOIN dbo.Kategoria k ON k.id = p.Kategoria_id
    OUTER APPLY (
        SELECT SUM(pz.ilosc) AS sprzedane_30d
        FROM dbo.Pozycja_Zamowienia pz
        INNER JOIN dbo.Zamowienie z ON z.id = pz.Zamowienie_id
        WHERE pz.Wariant_id = wp.id
          AND z.status NOT IN (N'Anulowane', N'Zwrocone')
          AND z.data_zlozenia >= DATEADD(DAY, -30, GETDATE())
    ) AS sprzedaz
    WHERE wp.stan_magazynowy <= @ProgMagazynowy
);
GO

-- 5. Procedura: złożenie zamówienia z blokadą stanu i rabatem
CREATE PROCEDURE dbo.sp_ZlozZamowienie
    @UzytkownikId     INT,
    @AdresId          INT,
    @WariantId        INT,
    @Ilosc            INT,
    @Kurier           NVARCHAR(50) = N'InPost',
    @NoweZamowienieId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CenaAktualna DECIMAL(10,2);
    DECLARE @StanMagazynowy INT;
    DECLARE @Rabat DECIMAL(4,2);
    DECLARE @CenaPoRabacie DECIMAL(10,2);
    DECLARE @KwotaCalkowita DECIMAL(10,2);

    IF @Ilosc <= 0
    BEGIN
        RAISERROR(N'Ilość musi być większa od zera.', 16, 1);
        RETURN;
    END;

    IF NOT EXISTS (SELECT 1 FROM dbo.Adres WHERE id = @AdresId AND Uzytkownik_id = @UzytkownikId)
    BEGIN
        RAISERROR(N'Podany adres nie należy do tego użytkownika.', 16, 1);
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Blokada wiersza wariantu (ochrona przed race condition)
        SELECT
            @CenaAktualna = cena_aktualna,
            @StanMagazynowy = stan_magazynowy
        FROM dbo.Wariant_Produktu WITH (UPDLOCK, ROWLOCK)
        WHERE id = @WariantId;

        IF @CenaAktualna IS NULL
        BEGIN
            RAISERROR(N'Nie znaleziono wariantu produktu.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        IF @StanMagazynowy < @Ilosc
        BEGIN
            RAISERROR(N'Niewystarczający stan magazynowy dla wybranego wariantu.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END;

        SET @Rabat = dbo.fn_ObliczRabatKlienta(@UzytkownikId);
        SET @CenaPoRabacie = ROUND(@CenaAktualna * (1.00 - @Rabat), 2);
        SET @KwotaCalkowita = @CenaPoRabacie * @Ilosc;

        INSERT INTO dbo.Zamowienie (Uzytkownik_id, Adres_id, status, suma_calkowita)
        VALUES (@UzytkownikId, @AdresId, N'Oczekuje_na_platnosc', 0.00);

        SET @NoweZamowienieId = SCOPE_IDENTITY();

        -- Trigger tr_PozycjaZamowienia_MagazynISuma odejmie stan i wyliczy sumę
        INSERT INTO dbo.Pozycja_Zamowienia (Zamowienie_id, Wariant_id, ilosc, cena_zakupu)
        VALUES (@NoweZamowienieId, @WariantId, @Ilosc, @CenaPoRabacie);

        INSERT INTO dbo.Platnosc (Zamowienie_id, status_platnosci, kwota)
        VALUES (@NoweZamowienieId, N'Oczekujaca', @KwotaCalkowita);

        INSERT INTO dbo.Przesylka (Zamowienie_id, nr_listu, kurier)
        VALUES (
            @NoweZamowienieId,
            N'ACME-' + CAST(YEAR(GETDATE()) AS NVARCHAR(4)) + N'-' + RIGHT(N'000000' + CAST(@NoweZamowienieId AS NVARCHAR(6)), 6),
            @Kurier
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrSev INT = ERROR_SEVERITY();
        DECLARE @ErrState INT = ERROR_STATE();
        RAISERROR(@ErrMsg, @ErrSev, @ErrState);
    END CATCH;
END;
GO

-- 6. Procedura: rozpatrzenie zwrotu RMA z kontrolą roli i audytem
CREATE PROCEDURE dbo.sp_RozpatrzZwrotRMA
    @ZwrotId         INT,
    @AdministratorId INT,
    @NowyStatus      NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @RolaNazwa NVARCHAR(50);
    DECLARE @ZamowienieId INT;
    DECLARE @StaryStatus NVARCHAR(50);

    IF @NowyStatus NOT IN (N'W_weryfikacji', N'Zaakceptowany', N'Odrzucony')
    BEGIN
        RAISERROR(N'Nieprawidłowy docelowy status zwrotu RMA.', 16, 1);
        RETURN;
    END;

    SELECT @RolaNazwa = r.nazwa
    FROM dbo.Uzytkownik u
    INNER JOIN dbo.Rola r ON r.id = u.Rola_id
    WHERE u.id = @AdministratorId;

    IF @RolaNazwa NOT IN (N'Admin', N'Wlasciciel')
    BEGIN
        RAISERROR(N'Brak uprawnień (RBAC) do rozpatrywania zwrotów RMA.', 16, 1);
        RETURN;
    END;

    SELECT @ZamowienieId = Zamowienie_id, @StaryStatus = status
    FROM dbo.Zwrot
    WHERE id = @ZwrotId;

    IF @ZamowienieId IS NULL
    BEGIN
        RAISERROR(N'Nie znaleziono zgłoszenia RMA.', 16, 1);
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.Zwrot
        SET status = @NowyStatus
        WHERE id = @ZwrotId;

        IF @NowyStatus = N'Zaakceptowany'
        BEGIN
            UPDATE dbo.Platnosc
            SET status_platnosci = N'Zwrocona'
            WHERE Zamowienie_id = @ZamowienieId
              AND status_platnosci = N'Zatwierdzona';
        END;

        INSERT INTO dbo.Logi_Audytowe (Uzytkownik_id, akcja, tabela_docelowa, stary_stan, nowy_stan)
        VALUES (
            @AdministratorId,
            N'STATUS_CHANGE',
            N'Zwrot',
            N'ZwrotId=' + CAST(@ZwrotId AS NVARCHAR(20)) + N';Status=' + @StaryStatus,
            N'ZwrotId=' + CAST(@ZwrotId AS NVARCHAR(20)) + N';Status=' + @NowyStatus
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrSev INT = ERROR_SEVERITY();
        DECLARE @ErrState INT = ERROR_STATE();
        RAISERROR(@ErrMsg, @ErrSev, @ErrState);
    END CATCH;
END;
GO

-- 7. Trigger: historia cen przy aktualizacji ceny wariantu
CREATE TRIGGER dbo.tr_Wariant_HistoriaCen
ON dbo.Wariant_Produktu
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(cena_aktualna)
        RETURN;

    INSERT INTO dbo.Historia_Cen (Wariant_id, cena_stara, cena_nowa)
    SELECT
        i.id,
        d.cena_aktualna,
        i.cena_aktualna
    FROM inserted i
    INNER JOIN deleted d ON d.id = i.id
    WHERE i.cena_aktualna <> d.cena_aktualna;

    INSERT INTO dbo.Logi_Audytowe (Uzytkownik_id, akcja, tabela_docelowa, stary_stan, nowy_stan)
    SELECT
        NULL,
        N'PRICE_CHANGE',
        N'Wariant_Produktu',
        N'SKU=' + d.sku + N';Cena=' + CAST(d.cena_aktualna AS NVARCHAR(20)),
        N'SKU=' + i.sku + N';Cena=' + CAST(i.cena_aktualna AS NVARCHAR(20))
    FROM inserted i
    INNER JOIN deleted d ON d.id = i.id
    WHERE i.cena_aktualna <> d.cena_aktualna;
END;
GO

-- 8. Trigger: aktualizacja magazynu i sumy zamówienia po dodaniu pozycji
CREATE TRIGGER dbo.tr_PozycjaZamowienia_MagazynISuma
ON dbo.Pozycja_Zamowienia
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Sprawdzenie czy dla każdego wariantu wystarczy sztuk w magazynie
    IF EXISTS (
        SELECT 1
        FROM dbo.Wariant_Produktu wp
        INNER JOIN (
            SELECT Wariant_id, SUM(ilosc) AS suma_ilosci
            FROM inserted
            GROUP BY Wariant_id
        ) agg ON agg.Wariant_id = wp.id
        WHERE wp.stan_magazynowy < agg.suma_ilosci
    )
    BEGIN
        RAISERROR(N'Brak wystarczającej liczby sztuk w magazynie (rollback transakcji).', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    -- Zdjęcie sztuk ze stanu magazynowego
    UPDATE wp
    SET wp.stan_magazynowy = wp.stan_magazynowy - agg.suma_ilosci
    FROM dbo.Wariant_Produktu wp
    INNER JOIN (
        SELECT Wariant_id, SUM(ilosc) AS suma_ilosci
        FROM inserted
        GROUP BY Wariant_id
    ) agg ON agg.Wariant_id = wp.id;

    -- Przeliczenie sumy całkowitej dla zmodyfikowanych zamówień
    UPDATE z
    SET z.suma_calkowita = ISNULL((
        SELECT SUM(pz.ilosc * pz.cena_zakupu)
        FROM dbo.Pozycja_Zamowienia pz
        WHERE pz.Zamowienie_id = z.id
    ), 0.00)
    FROM dbo.Zamowienie z
    WHERE z.id IN (SELECT DISTINCT Zamowienie_id FROM inserted);
END;
GO

-- 9. Trigger: audyt zmiany statusu zamówienia
CREATE TRIGGER dbo.tr_Zamowienie_AudytStatusu
ON dbo.Zamowienie
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(status)
        RETURN;

    INSERT INTO dbo.Logi_Audytowe (Uzytkownik_id, akcja, tabela_docelowa, stary_stan, nowy_stan)
    SELECT
        i.Uzytkownik_id,
        N'STATUS_CHANGE',
        N'Zamowienie',
        N'ZamowienieId=' + CAST(d.id AS NVARCHAR(20)) + N';Status=' + d.status,
        N'ZamowienieId=' + CAST(i.id AS NVARCHAR(20)) + N';Status=' + i.status
    FROM inserted i
    INNER JOIN deleted d ON d.id = i.id
    WHERE i.status <> d.status;
END;
GO

-- 10. Trigger: przywrócenie stanu magazynowego po akceptacji zwrotu
CREATE TRIGGER dbo.tr_Zwrot_PrzywrocMagazyn
ON dbo.Zwrot
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(status)
        RETURN;

    -- Zwracamy towar tylko dla zwrotów, które właśnie przeszły na 'Zaakceptowany'
    UPDATE wp
    SET wp.stan_magazynowy = wp.stan_magazynowy + zwrocone.laczna_ilosc
    FROM dbo.Wariant_Produktu wp
    INNER JOIN (
        SELECT pz.Wariant_id, SUM(pz.ilosc) AS laczna_ilosc
        FROM inserted i
        INNER JOIN deleted d ON d.id = i.id
        INNER JOIN dbo.Pozycja_Zamowienia pz ON pz.Zamowienie_id = i.Zamowienie_id
        WHERE i.status = N'Zaakceptowany'
          AND d.status <> N'Zaakceptowany'
        GROUP BY pz.Wariant_id
    ) zwrocone ON zwrocone.Wariant_id = wp.id;

    UPDATE z
    SET z.status = N'Zwrocone'
    FROM dbo.Zamowienie z
    INNER JOIN inserted i ON i.Zamowienie_id = z.id
    INNER JOIN deleted d ON d.id = i.id
    WHERE i.status = N'Zaakceptowany'
      AND d.status <> N'Zaakceptowany'
      AND z.status <> N'Zwrocone';
END;
GO

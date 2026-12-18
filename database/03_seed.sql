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

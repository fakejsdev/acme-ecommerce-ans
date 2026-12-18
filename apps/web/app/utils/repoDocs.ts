export interface RepoDocNode {
  id: string;
  name: string;
  path: string;
  kind: "folder" | "file";
  tag?: string;
  doc: string;
  children?: RepoDocNode[];
}

export interface OverviewTab {
  id: string;
  title: string;
  subtitle: string;
  icon: string;
  tag: string;
  path: string;
  doc: string;
}

export const overviewTabs: OverviewTab[] = [
  {
    id: "overview-zalozenia",
    title: "Założenia P071 i pragmatyzm",
    subtitle: "Teoria z dokumentacji vs realne wdrożenie + ACME Trace",
    icon: "i-lucide-compass",
    tag: "Start",
    path: "przeglad / zalozenia-i-pragmatyzm",
    doc: `# P071 - Założenia projektowe vs realne wdrożenie

Projekt **P071 - Handel: System obsługi sklepu internetowego** (indeks **21947**) powstał jako pełna, działająca implementacja koncepcji opisanej w dokumencie projektowym (\`21947_projekt.pdf\`). Zamiast zatrzymać się na samych skryptach SQL, cała architektura została uruchomiona produkcyjnie na maszynie wirtualnej **Azure** pod adresem \`https://ans.fakejs.dev\`.

## Jak podglądać system na żywo? (Konsola ACME Trace)

W **lewym dolnym rogu** każdej podstrony sklepu znajduje się przycisk **ACME Trace** (zielona kropka). Po kliknięciu otwiera się konsola diagnostyczna połączona strumieniem **SSE** (\`GET /api/trace/stream\`), w której można na żywo obserwować:

- \`SQL\` - zapytania \`SELECT\`, transakcje \`TX COMMIT/ROLLBACK\` oraz wywołania triggerów w **MS SQL Server**,
- \`REDIS\` - operacje na koszyku (\`HGETALL\`, \`HINCRBY\`, \`EXPIRE\`, \`DEL\`) i scalanie sesji,
- \`OUTBOX\` i \`SAGA\` - odczyt \`infra.OutboxMessages\` i publikację na **RabbitMQ**,
- \`WORKER\`, \`PAYU\`, \`SES\` - logi przychodzące z osobnego, bezstanowego procesu \`ACME.Worker\` (weryfikacja HMAC, timeout 15 min, symulacja AWS SES z opóźnieniem 750 ms).

## Skąd pragmatyczne korekty względem dokumentu teoretycznego?

W dokumencie projektowym (etap analizy) zaproponowano docelowy stos *enterprise* (Next.js 16 + Prisma ORM + K3s z HPA + dwa osobne workery). Podczas budowy działającego systemu podjęto kilka świadomych, pragmatycznych decyzji inżynierskich, które **zachowały wszystkie założenia architektoniczne** (ACID, Redis, Outbox, RabbitMQ, bezstanowy worker), ale wyeliminowały zbędny narzut operacyjny (*overengineering*):

| Obszar | Założenie teoretyczne (PDF) | Realne wdrożenie | Uzasadnienie (pragmatyzm) |
|---|---|---|---|
| **Backend + ORM** | Next.js API + Prisma ORM + ASP.NET worker | **ASP.NET Core (.NET 10) + EF Core 10** (\`ACME.Core\`) | Skoro worker i tak powstawał w .NET, utrzymanie jednego ekosystemu backendowego dało współdzielone kontrakty \`ACME.Contracts\`, natywną obsługę MS SQL i brak duplikacji modeli. |
| **Frontend** | Next.js 16 (SSG + ISR) | **Nuxt 4 + Nuxt UI v4 + Pinia** | Szybsze dostarczenie spójnego UI, hybrydowe SSR + \`useLazyFetch\` ze szkieletami oraz wbudowane proxy Nitro. |
| **Silnik RDBMS** | Przykładowo PostgreSQL / RDBMS | **MS SQL Server 2022** | Pełna zgodność ze skryptami zaliczeniowymi MS SQL >= 2008 (16 encji ERD, 2 widoki, 2 funkcje, 2 procedury, 4 wyzwalacze). |
| **Orkiestracja** | Klaster Kubernetes (K3s + HPA) + 2 osobne workery | **Docker Compose + Caddy + 1 bezstanowy \`ACME.Worker\`** | Na pojedynczej VM Azure (Debian 12) K3s byłby zbędnym narzutem. \`ACME.Worker\` nie ma dostępu do SQL i korzysta z osobnych kolejek RabbitMQ (\`order-created\`, \`payment-completed\`, \`send-order-email\`), więc rozbicie na osobne pody z HPA wymaga wyłącznie konfiguracji wdrożeniowej bez zmian w kodzie. |
| **Tabela Outbox** | Pominięta na ERD (płaski event log) | Osobny schemat **\`infra.OutboxMessages\`** | Zachowano 100% czystości 16 encji domenowych w schemacie \`dbo\`, zgodnie z diagramem ERD. |

## Co pozostało w 100% zgodne z projektem?

- **16 znormalizowanych encji ERD** (3NF) + pełna programowalność SQL i ponad 3500 rekordów testowych.
- **Koszyk w Redisie** (\`Hash\` + TTL + *Optimistic Update* + scalanie koszyka gościa po zalogowaniu) zamiast w \`localStorage\` lub w SQL.
- **Transactional Outbox + RabbitMQ + bezstanowy Worker** z pełną symulacją płatności PayU, timeoutu 15 min (kompensacja *fan-out*) i kolejkowanej wysyłki e-maili AWS SES.

## Zakres demonstracyjny (dlaczego symulacja bramek?)

Oczywistym jest, że nie jest to gotowy produkt komercyjny - dopięcie płatnej weryfikacji domen e-mail (AWS SES / DKIM), umów z operatorem płatności (PayU) czy pełnej logiki biznesowej (faktury, integracje kurierskie, panel CMS) byłoby nieopłacalne w ramach projektu akademickiego. **Zasada działania oraz cała infrastruktura (SQL, Redis, Outbox, RabbitMQ, bezstanowy Worker, SSE) są jednak identyczne jak w systemie produkcyjnym** - brakuje wyłącznie otoczki stricte biznesowej i płatnych bramek zewnętrznych.

## Kod źródłowy i wersja dla agentów AI

Cały kod źródłowy projektu (frontend Nuxt 4, backend .NET 10, bezstanowy worker, skrypty MS SQL Server oraz pliki Docker/Caddy) można obejrzeć i pobrać pod adresem: [https://github.com/fakejsdev/acme-ecommerce-ans](https://github.com/fakejsdev/acme-ecommerce-ans).

Pełna dokumentacja jako jeden ciągły plik tekstowy Markdown (standard \`llms.txt\`, przyjazny dla parserów i agentów AI) dostępna jest pod adresem: [/llms.txt](/llms.txt).`,
  },
  {
    id: "overview-frontend",
    title: "Frontend i UI",
    subtitle: "Nuxt 4, Vue 3, Pinia, Optimistic Update, SSE",
    icon: "i-lucide-layout",
    tag: "Nuxt 4",
    path: "przeglad / frontend",
    doc: `# Warstwa Frontendowa (Nuxt 4 + Vue 3 + Pinia)

Frontend sklepu **ACME INC.** (projekt **P071**, indeks **21947**) został zbudowany w **Nuxt 4** z biblioteką komponentów **Nuxt UI v4** i **Tailwind CSS v4**. Cała aplikacja działa w 100% na żywych danych z backendu \`ACME.Core\` - bez mocków i bez zapisu stanu koszyka czy zamówień w \`localStorage\`.

## Dlaczego Nuxt 4 i taka taktyka renderowania?

- **Hybrydowe renderowanie (SSR + \`useLazyFetch\`):** Karty produktów (\`/products/[sku]\`) renderują się po stronie serwera (SSR), dzięki czemu treść jest dostępna od razu. Natomiast lista polecanych (\`/\`) oraz katalog (\`/products\`) używają \`useLazyFetch\` ze szkieletami (\`<USkeleton>\`), żeby nawigacja między stronami była natychmiastowa nawet przy cięższych zapytaniach SQL.
- **Jeden origin przez Caddy + Nitro Proxy:** W produkcji przeglądarka wywołuje wyłącznie relatywne ścieżki \`/api/*\` na domenie \`https://ans.fakejs.dev\`. Eliminuje to problemy z *Mixed Content*, CORS oraz blokowaniem ciasteczek *third-party* przez przeglądarki - ciasteczko sesyjne \`acme_ssid\` (\`HttpOnly\`, \`SameSite=Lax\`) jest zawsze *first-party*.
- **Filtrowanie po stronie SQL, nie w JS:** Suwak ceny, wybór kategorii i sortowanie na \`/products\` przekazują parametry do \`GET /api/products\`, co generuje realne klauzule \`WHERE\` i \`ORDER BY\` w MS SQL Server.

## Jak działa Optimistic Update w koszyku?

Aby wyeliminować tarcie UX (*friction*), kliknięcie \`+\`, \`-\` lub \`Usuń\` w \`stores/cart.ts\` **nie czeka** na odpowiedź serwera - UI aktualizuje się w 0 ms, a w tle leci żądanie do Redisa. Jeśli serwer zwróci błąd (np. brak towaru lub awaria sieci), store automatycznie cofa zmianę (*rollback*).

\`\`\`mermaid
sequenceDiagram
    participant U as Przeglądarka (UI)
    participant P as Pinia (stores/cart.ts)
    participant A as ACME.Core (/api/cart)
    participant R as Redis (Hash + TTL)

    U->>P: Kliknięcie "+1" na produkcie
    P->>U: Natychmiastowa zmiana stanu (Optimistic Update)
    P->>A: PUT /api/cart/items/{sku} (cookie: acme_ssid)
    A->>R: HSET + EXPIRE 7 dni
    alt Sukces (200 OK)
        R-->>A: Zapisano
        A-->>P: Potwierdzenie stanu
    else Błąd serwera / sieci
        A-->>P: 4xx / 5xx
        P->>U: Rollback do poprzedniej ilości
    end
\`\`\`

## Konsola diagnostyczna na żywo (ACME Trace - SSE)

W lewym dolnym rogu każdej strony działa \`DevConsole.vue\`, który otwiera jednokierunkowe połączenie **Server-Sent Events** (\`GET /api/trace/stream\`). Pozwala to na bieżąco obserwować, co dzieje się w backendzie przy każdym kliknięciu w sklepie (zapytania \`SQL\`, komendy \`REDIS\`, publikacje \`OUTBOX\`, komunikaty \`WORKER\`, \`PAYU\` i \`SES\`).`,
  },
  {
    id: "overview-backend",
    title: "Backend, Outbox i Worker",
    subtitle: ".NET 10, MassTransit, RabbitMQ, PayU, AWS SES",
    icon: "i-lucide-server",
    tag: ".NET 10",
    path: "przeglad / backend",
    doc: `# Warstwa Backendowa (.NET 10 + Transactional Outbox + RabbitMQ)

Backend został rozdzielony na **dwa niezależne serwisy** (\`ACME.Core\` i \`ACME.Worker\`) oraz wspólną bibliotekę kontraktów \`ACME.Contracts\`. Takie rozdzielenie chroni bazę relacyjną przed długimi operacjami sieciowymi (bramka płatności, wysyłka poczty) i pozwala niezależnie skalować warstwę workerów.

## Dlaczego Transactional Outbox zamiast bezpośredniego RabbitMQ?

Gdyby \`OrderController\` zapisywał zamówienie do MS SQL, a w następnej linijce wywoływał bezpośrednio \`Publish()\` na RabbitMQ, wystąpiłby klasyczny problem **dual-write**: w razie awarii sieci lub brokera zamówienie istniałoby w bazie, ale wiadomość do PayU i e-mail nigdy by nie wyszły.

Dzięki wzorcowi **Transactional Outbox** wpis \`OrderCreated\` jest zapisywany do tabeli \`infra.OutboxMessages\` **w tej samej transakcji ACID co samo zamówienie**. Następnie \`OutboxRelayService\` (działający w tle co 1 s) pobiera nieprzetworzone rekordy (\`WHERE ProcessedAt IS NULL\`) i bezpiecznie publikuje je na RabbitMQ przez **MassTransit**.

## Pełny przebieg zamówienia, płatności PayU i wysyłki e-maili (AWS SES)

Zwróć uwagę, że **\`ACME.Worker\` nie ma żadnego dostępu do bazy SQL** - nie zmienia statusu zamówienia sam, tylko odsyła zdarzenie \`MarkOrderPaid\` przez RabbitMQ z powrotem do \`ACME.Core\`. Dopiero gdy \`ACME.Core\` zapisze \`status = 'Oplacone'\` w MS SQL, publikuje \`SendOrderEmail\`.

\`\`\`mermaid
sequenceDiagram
    participant C as Klient (/checkout)
    participant Core as ACME.Core (API + Outbox)
    participant SQL as MS SQL (ACME_Shop)
    participant MQ as RabbitMQ
    participant W as ACME.Worker (bez SQL)

    C->>Core: POST /api/orders
    Core->>SQL: TX: Zamowienie + Pozycje (Trigger -stock) + Outbox(OrderCreated)
    Core-->>C: 201 Created (Oczekuje_na_platnosc)
    Core->>MQ: OutboxRelay publikuje OrderCreated
    MQ->>W: OrderCreatedConsumer
    W->>W: Symulacja POST PayU (350 ms)
    W->>MQ: Publish SendOrderEmail ("Przyjęliśmy zamówienie")
    MQ->>W: SendOrderEmailConsumer -> symulacja AWS SES (750 ms)

    C->>Core: POST /api/orders/{id}/pay (Symuluj PayU)
    Core->>SQL: INSERT Outbox(PaymentCompleted)
    Core-->>C: 202 Accepted
    Core->>MQ: OutboxRelay publikuje PaymentCompleted
    MQ->>W: PaymentCompletedConsumer (weryfikacja HMAC 400 ms)
    W->>MQ: Publish MarkOrderPaid
    MQ->>Core: MarkOrderPaidConsumer
    Core->>SQL: UPDATE Zamowienie='Oplacone' (Trigger -> Logi_Audytowe)
    Core->>MQ: Publish SendOrderEmail ("Zamówienie opłacone!")
    MQ->>W: SendOrderEmailConsumer -> symulacja AWS SES (750 ms)
\`\`\`

## Jak działa Timeout płatności (15 min) i kompensacja?

W przypadku braku wpłaty (przycisk **Symuluj timeout płatności 15 min** na \`/checkout\`), \`ACME.Core\` odkłada \`CancelOrder\` do Outbox. RabbitMQ wykonuje **fan-out** do dwóch osobnych kolejek jednocześnie:

\`\`\`mermaid
sequenceDiagram
    participant Core as ACME.Core (Outbox)
    participant MQ as RabbitMQ (CancelOrder)
    participant W as ACME.Worker (worker-cancel-order)
    participant C2 as ACME.Core (core-cancel-order)
    participant SQL as MS SQL

    Core->>MQ: Publish CancelOrder ("Timeout 15 min")
    par Kompensacja w bramce płatności
        MQ->>W: WorkerCancelOrderConsumer
        W->>W: Symulacja DELETE PayU (250 ms)
    and Kompensacja w bazie danych
        MQ->>C2: CoreCancelOrderConsumer
        C2->>SQL: UPDATE Zamowienie='Anulowane', Platnosc='Odrzucona'
        C2->>MQ: Publish SendOrderEmail ("Zamówienie anulowane")
        MQ->>W: SendOrderEmailConsumer -> symulacja AWS SES (750 ms)
    end
\`\`\`

## Jak działa symulacja AWS SES?

Wszystkie e-maile (potwierdzenie złożenia zamówienia, potwierdzenie opłacenia po zapisie w SQL oraz powiadomienie o anulowaniu) trafiają na dedykowaną kolejkę RabbitMQ \`send-order-email\`. Obsługuje ją \`SendOrderEmailConsumer\` w \`ACME.Worker\`, który symuluje połączenie z bramką **AWS SES (eu-central-1)**, czeka \`750 ms\` (realistyczne opóźnienie sieciowe), generuje \`MessageId=ses-...\` i przekazuje log do konsoli **ACME Trace** przez \`POST /api/trace/ingest\`.`,
  },
  {
    id: "overview-database",
    title: "Baza danych, Redis i Infra",
    subtitle: "MS SQL 2022 (16 encji + 10 obiektów), Redis, Docker",
    icon: "i-lucide-database",
    tag: "MS SQL + Redis",
    path: "przeglad / baza-i-infra",
    doc: `# Baza danych (MS SQL Server 2022), Redis i Infrastruktura

System rozdziela dane według ich charakteru: **MS SQL Server 2022** gwarantuje twardą spójność transakcyjną (ACID), a **Redis** obsługuje szybkie, efemeryczne dane sesyjne i koszyki. Całość działa produkcyjnie na maszynie wirtualnej **Azure (Debian 12, x64)** w 7 kontenerach Docker Compose.

## Architektura infrastruktury produkcyjnej

\`\`\`mermaid
flowchart LR
    B[Przeglądarka HTTPS] --> C[Caddy 2 Reverse Proxy]
    C -->|/api/_nuxt_icon/* i widoki| W[web:3000 Nuxt 4]
    C -->|/api/* + SSE stream| Core[core:5000 ACME.Core]
    W -.->|SSR internal proxy| Core
    Core --> SQL[(MS SQL Server 2022)]
    Core --> Red[(Redis 7 AOF)]
    Core <-->|MassTransit| MQ[[RabbitMQ 4]]
    MQ <-->|PayU + AWS SES| Work[ACME.Worker]
    Work -.->|POST /api/trace/ingest| Core
\`\`\`

## MS SQL Server 2022 (\`ACME_Shop\` - 16 encji w 3NF)

- **Schemat (\`01_schema.sql\`):** 16 encji domenowych z kluczami \`IDENTITY(1,1)\`, pełnymi ograniczeniami \`PK\`, \`FK\`, \`UNIQUE\`, \`DEFAULT\`, \`CHECK\` oraz indeksami na kluczach obcych. Kompatybilny z MS SQL Server >= 2008.
- **Dane testowe (\`03_seed.sql\`):** Słowniki \`Rola\` (4) i \`Kategoria\` (6) oraz **205-480 rekordów** w każdej z 14 tabel z kluczami obcymi (ponad 3500 spójnych wierszy).
- **Programowalność (\`02_programmability.sql\`):**
  - **2 widoki** (agregacje + \`JOIN\` + podzapytania): \`vw_RaportSprzedazyKategorii\` (przychód, udział % z wykluczeniem anulowanych, średnia ocena) oraz \`vw_KlienciVIP\` (klienci z wydatkami powyżej średniej w \`HAVING\`).
  - **2 funkcje:** skalarna \`fn_ObliczRabatKlienta\` (progi rabatowe 0-15% z 365 dni + kara za częste zwroty) oraz tabelaryczna \`fn_ProduktyNiskiStan\` (niski stan + sprzedaż 30d + sugerowane domówienie).
  - **2 procedury:** \`sp_ZlozZamowienie\` (transakcja + blokada \`UPDLOCK, ROWLOCK\` eliminująca *race condition* przy zakupie ostatniej sztuki) oraz \`sp_RozpatrzZwrotRMA\` (kontrola roli RBAC i audyt).
  - **4 wyzwalacze (multi-row safe):** \`tr_Wariant_HistoriaCen\`, \`tr_PozycjaZamowienia_MagazynISuma\`, \`tr_Zamowienie_AudytStatusu\`, \`tr_Zwrot_PrzywrocMagazyn\`.

## Dlaczego koszyk jest w Redisie, a nie w SQL?

- Koszyk zakupowy zmienia się wielokrotnie w ciągu minuty i często jest porzucany. Zapisywanie go w bazie relacyjnej generowałoby tysiące zbędnych operacji \`INSERT/UPDATE\` oraz martwych rekordów.
- W Redisie każdy koszyk to natywna struktura **Hash** (\`cart:guest:{ssid}\` lub \`cart:user:{id}\`) z automatycznym **TTL (7 dni)** odświeżanym komendą \`EXPIRE\`.
- Przy logowaniu (\`POST /api/auth/login\`) \`SessionService.MergeGuestCartAsync\` atomowo przenosi zawartość koszyka gościa do koszyka zalogowanego użytkownika, zapewniając synchronizację między urządzeniami.

## Zwroty i reklamacje (RMA)

Na podstronie \`/orders\` klient może zgłosić zwrot (\`POST /api/orders/{id}/rma\`), co tworzy wpis w \`dbo.Zwrot\` (\`Zgloszony\`). Kliknięcie **Symuluj akceptację RMA** zmienia status na \`Zaakceptowany\` - w bazie uruchamia się wtedy wyzwalacz \`tr_Zwrot_PrzywrocMagazyn\`, który automatycznie przywraca sztuki na \`Wariant_Produktu.stan_magazynowy\` i zmienia status zamówienia na \`Zwrocone\`.`,
  },
];

export function findOverviewTab(id?: string): OverviewTab | undefined {
  return overviewTabs.find((t) => t.id === id);
}

export const repoDocTree: RepoDocNode[] = [
  {
    id: "apps",
    name: "apps",
    path: "apps",
    kind: "folder",
    doc: `# Katalog \`apps/\`

Główny katalog aplikacji w monorepo. Rozdziela warstwę kliencką (**Nuxt 4**) od rozproszonego backendu (**.NET 10**).

- \`apps/web\` - sklep internetowy, koszyk, checkout, historia zamówień i konsola SSE **ACME Trace**.
- \`apps/backend\` - rozwiązanie \`ACME.slnx\` z trzema projektami: \`ACME.Contracts\`, \`ACME.Core\` i \`ACME.Worker\`.`,
    children: [
      {
        id: "apps-web",
        name: "web",
        path: "apps/web",
        kind: "folder",
        tag: "Nuxt 4",
        doc: `# \`apps/web\` (Frontend - Nuxt 4 + Vue 3 + Pinia)

Aplikacja kliencka zbudowana w **Nuxt 4**, **Nuxt UI v4** i **Tailwind CSS v4**. Nie przechowuje żadnych danych w \`localStorage\` ani mockach - cały stan pochodzi z \`ACME.Core\` (MS SQL Server + Redis).

- W środowisku produkcyjnym (\`docker-compose.prod.yml\`) wszystkie zapytania idą na relatywne \`/api/*\` przez reverse proxy **Caddy**.
- Podczas SSR Nitro przekierowuje wywołania \`/api/*\` bezpośrednio do kontenera \`http://core:5000\`.`,
        children: [
          {
            id: "apps-web-pages",
            name: "app/pages",
            path: "apps/web/app/pages",
            kind: "folder",
            doc: `# \`apps/web/app/pages\`

Routing oparty o pliki (file-based routing Nuxt 4). Każda podstrona korzysta ze store'ów Pinia lub \`useFetch\` / \`useLazyFetch\`.`,
            children: [
              {
                id: "web-page-index",
                name: "index.vue",
                path: "apps/web/app/pages/index.vue",
                kind: "file",
                tag: "Strona główna",
                doc: `# \`apps/web/app/pages/index.vue\`

Strona główna sklepu (\`/\`).

- Wywołuje \`GET /api/products/featured\` przez \`useLazyFetch\` (z \`server: false\`), pobierając po 1 polecanym wariancie z każdej z 6 kategorii w MS SQL Server.
- W trakcie ładowania wyświetla szkieletowe karty \`<USkeleton>\`.`,
              },
              {
                id: "web-page-products",
                name: "products/index.vue",
                path: "apps/web/app/pages/products/index.vue",
                kind: "file",
                tag: "Katalog",
                doc: `# \`apps/web/app/pages/products/index.vue\`

Katalog produktów (\`/products\`) z filtrowaniem po stronie bazy SQL.

- Filtry kategorii, suwak zakresu cen (\`minPrice\`, \`maxPrice\`) oraz sortowanie (\`price-asc\`, \`price-desc\`) budują parametry query i odpytują \`GET /api/products\`.
- Brak filtrowania w pamięci przeglądarki - każda zmiana filtra wykonuje realne \`WHERE\` / \`ORDER BY\` w MS SQL Server.`,
              },
              {
                id: "web-page-sku",
                name: "products/[sku].vue",
                path: "apps/web/app/pages/products/[sku].vue",
                kind: "file",
                tag: "Karta SKU",
                doc: `# \`apps/web/app/pages/products/[sku].vue\`

Szczegóły konkretnego wariantu produktu (\`/products/{sku}\`).

- Pobiera dane wariantu wraz z listą wszystkich wariantów tego samego produktu (\`variants[]\`) z \`GET /api/products/{sku}\`.
- Przełączenie rozmiaru/koloru nawiguje do \`/products/{innySku}\` z jego ceną i stanem magazynowym.
- Osadza komponent \`<ProductReviews />\` podpięty pod \`GET/POST /api/products/{sku}/reviews\`.`,
              },
              {
                id: "web-page-checkout",
                name: "checkout.vue",
                path: "apps/web/app/pages/checkout.vue",
                kind: "file",
                tag: "Checkout",
                doc: `# \`apps/web/app/pages/checkout.vue\`

Strona koszyka i finalizacji zamówienia (\`/checkout\`).

- Renderuje \`<CheckoutCartItems />\`, formularz dostawy (z przyciskiem szybkiego wypełnienia danymi testowymi), wybór kuriera/płatności oraz \`<CheckoutSummary />\`.
- Po kliknięciu **Zamawiam i płacę** wywołuje \`POST /api/orders\`, a następnie pokazuje \`<CheckoutOrderConfirmation />\` z dwoma przyciskami symulacji:
  - **Symuluj opłacenie PayU** (\`POST /api/orders/{id}/pay\`)
  - **Symuluj timeout płatności (15 min)** (\`POST /api/orders/{id}/timeout\`)`,
              },
              {
                id: "web-page-orders",
                name: "orders/index.vue",
                path: "apps/web/app/pages/orders/index.vue",
                kind: "file",
                tag: "Zamówienia",
                doc: `# \`apps/web/app/pages/orders/index.vue\`

Historia zamówień zalogowanego użytkownika (\`/orders\`).

- Pobiera zamówienia z \`GET /api/orders\` i renderuje je przez \`<OrderCard />\`.
- Pozwala opłacić oczekujące zamówienie, anulować je, zgłosić zwrot RMA (\`<OrderRmaModal />\`) oraz zasymulować akceptację RMA (co odpala trigger SQL przywracający stan magazynowy).`,
              },
              {
                id: "web-page-auth",
                name: "login.vue / register.vue",
                path: "apps/web/app/pages/login.vue",
                kind: "file",
                tag: "Auth",
                doc: `# \`login.vue\` oraz \`register.vue\`

Formularze logowania (\`/login\`) i rejestracji (\`/register\`).

- Komunikują się z \`POST /api/auth/login\` i \`POST /api/auth/register\` z flagą \`credentials: "include"\`.
- Po zalogowaniu \`authStore\` odświeża koszyk z Redisa (po stronie serwera następuje automatyczne scalenie koszyka gościa z koszykiem użytkownika).`,
              },
            ],
          },
          {
            id: "apps-web-stores",
            name: "app/stores",
            path: "apps/web/app/stores",
            kind: "folder",
            doc: `# \`apps/web/app/stores\` (Pinia)

Warstwa zarządzania stanem po stronie klienta. Wszystkie operacje wysyłają ciasteczko sesyjne \`acme_ssid\` (\`credentials: "include"\`).`,
            children: [
              {
                id: "web-store-cart",
                name: "cart.ts",
                path: "apps/web/app/stores/cart.ts",
                kind: "file",
                tag: "Redis",
                doc: `# \`apps/web/app/stores/cart.ts\`

Store koszyka zsynchronizowany z **Redisem** przez \`/api/cart\`.

- Realizuje wzorzec **Optimistic Update**: kliknięcie \`+\` / \`-\` / \`Usuń\` natychmiast zmienia UI, a w tle wysyła \`POST\` / \`PUT\` / \`DELETE\` do API.
- W razie błędu serwera wykonuje automatyczny **rollback** do poprzedniego stanu koszyka.`,
              },
              {
                id: "web-store-auth",
                name: "auth.ts",
                path: "apps/web/app/stores/auth.ts",
                kind: "file",
                tag: "Sesja",
                doc: `# \`apps/web/app/stores/auth.ts\`

Store autoryzacji oparty o sesję w Redisie (\`session:{ssid} -> userId\`).

- Przy starcie aplikacji woła \`GET /api/auth/me\`.
- Po \`login()\`, \`register()\` i \`logout()\` automatycznie synchronizuje \`useCartStore().load()\` oraz \`useOrderStore().load()\`.`,
              },
              {
                id: "web-store-order",
                name: "order.ts",
                path: "apps/web/app/stores/order.ts",
                kind: "file",
                tag: "Zamówienia",
                doc: `# \`apps/web/app/stores/order.ts\`

Obsługa cyklu życia zamówienia: \`createOrder\`, \`payOrder\`, \`cancelOrder\`, \`timeoutOrder\`, \`requestReturn\`, \`approveReturn\`.

- Po akcjach asynchronicznych (\`payOrder\`, \`cancelOrder\`, \`timeoutOrder\`), które przechodzą przez Outbox -> RabbitMQ -> Worker -> Core, po 2.5 s dociąga świeży stan z MS SQL.`,
              },
              {
                id: "web-store-console",
                name: "console.ts",
                path: "apps/web/app/stores/console.ts",
                kind: "file",
                tag: "SSE",
                doc: `# \`apps/web/app/stores/console.ts\`

Bufor logów na żywo dla terminala **ACME Trace** (przechowuje ostatnie zdarzenia wraz ze źródłem: \`CORE\`, \`SQL\`, \`REDIS\`, \`OUTBOX\`, \`SAGA\`, \`WORKER\`, \`PAYU\`, \`SES\`).`,
              },
            ],
          },
          {
            id: "apps-web-components",
            name: "app/components",
            path: "apps/web/app/components",
            kind: "folder",
            doc: `# \`apps/web/app/components\`

Zdekomponowane komponenty UI: \`Navbar.vue\`, \`ProductCard.vue\`, \`ProductReviews.vue\`, \`CheckoutCartItems.vue\`, \`CheckoutSummary.vue\`, \`CheckoutOrderConfirmation.vue\`, \`OrderCard.vue\`, \`OrderRmaModal.vue\` oraz \`DevConsole.vue\`.`,
            children: [
              {
                id: "web-comp-devconsole",
                name: "DevConsole.vue",
                path: "apps/web/app/components/DevConsole.vue",
                kind: "file",
                tag: "SSE Live",
                doc: `# \`apps/web/app/components/DevConsole.vue\`

Pływający terminal **ACME Trace** w lewym dolnym rogu aplikacji.

- Otwiera połączenie \`new EventSource("/api/trace/stream")\` do \`ACME.Core\`.
- Odbiera w czasie rzeczywistym zdarzenia zarówno z \`ACME.Core\` (\`SQL\`, \`REDIS\`, \`OUTBOX\`, \`SAGA\`), jak i z osobnego procesu \`ACME.Worker\` (\`WORKER\`, \`PAYU\`, \`SES\`).
- Umożliwia filtrowanie logów po źródle, powiększanie okna i czyszczenie bufora.`,
              },
              {
                id: "web-comp-checkout-confirm",
                name: "CheckoutOrderConfirmation.vue",
                path: "apps/web/app/components/CheckoutOrderConfirmation.vue",
                kind: "file",
                tag: "PayU / Timeout",
                doc: `# \`apps/web/app/components/CheckoutOrderConfirmation.vue\`

Ekran statusu świeżo złożonego zamówienia z 3-krokowym paskiem postępu oraz symulatorem płatności PayU i timeoutu 15 min.`,
              },
              {
                id: "web-comp-order-card",
                name: "OrderCard.vue",
                path: "apps/web/app/components/OrderCard.vue",
                kind: "file",
                tag: "RMA",
                doc: `# \`apps/web/app/components/OrderCard.vue\`

Karta pojedynczego zamówienia na stronie \`/orders\`: pozycje z ceną zakupu, numer listu przewozowego, status RMA oraz przyciski akcji (Opłać, Anuluj, Zgłoś zwrot, Symuluj akceptację RMA).`,
              },
            ],
          },
        ],
      },
      {
        id: "apps-backend",
        name: "backend",
        path: "apps/backend",
        kind: "folder",
        tag: ".NET 10",
        doc: `# \`apps/backend\` (Rozwiązanie \`ACME.slnx\`)

Architektura oparta o 3 projekty .NET 10:
- \`ACME.Contracts\` - współdzielone kontrakty zdarzeń RabbitMQ.
- \`ACME.Core\` - centralne ASP.NET Core Web API + EF Core 10 + Redis + Outbox Relay + konsumenci powrotni MassTransit.
- \`ACME.Worker\` - bezstanowy mikroserwis roboczy bez dostępu do MS SQL (obsługa PayU i AWS SES).`,
        children: [
          {
            id: "backend-contracts",
            name: "ACME.Contracts",
            path: "apps/backend/ACME.Contracts",
            kind: "folder",
            tag: "Kontrakty",
            doc: `# \`apps/backend/ACME.Contracts\`

Biblioteka klas współdzielona przez \`ACME.Core\` i \`ACME.Worker\`, gwarantująca spójność schematu wiadomości na szynie RabbitMQ.`,
            children: [
              {
                id: "contracts-order",
                name: "OrderContracts.cs",
                path: "apps/backend/ACME.Contracts/OrderContracts.cs",
                kind: "file",
                tag: "Records",
                doc: `# \`ACME.Contracts/OrderContracts.cs\`

Definicje niezmiennych rekordów C# publikowanych na RabbitMQ przez MassTransit:

- \`OrderCreated\` - emitowane z Outbox po zatwierdzeniu transakcji zamówienia.
- \`PaymentCompleted\` - emitowane po symulacji webhooka PayU.
- \`MarkOrderPaid\` - odsyłane przez \`ACME.Worker\` do \`ACME.Core\` po weryfikacji HMAC.
- \`CancelOrder\` - rozsyłane jednocześnie do \`ACME.Worker\` i \`ACME.Core\` (anulowanie / timeout 15 min).
- \`SendOrderEmail\` - kolejkowanie wysyłki e-maili do \`SendOrderEmailConsumer\`.`,
              },
            ],
          },
          {
            id: "backend-core",
            name: "ACME.Core",
            path: "apps/backend/ACME.Core",
            kind: "folder",
            tag: "API + Outbox",
            doc: `# \`apps/backend/ACME.Core\`

Centralne API i orkiestrator systemu. Jako **jedyny serwis** ma bezpośredni dostęp do bazy relacyjnej MS SQL Server (\`ACME_Shop\`) oraz do Redisa.`,
            children: [
              {
                id: "core-program",
                name: "Program.cs",
                path: "apps/backend/ACME.Core/Program.cs",
                kind: "file",
                tag: "Bootstrap",
                doc: `# \`ACME.Core/Program.cs\`

Konfiguracja kontenera DI i middleware:
- \`AcmeDbContext\` (EF Core 10 + SQL Server),
- \`IConnectionMultiplexer\` (StackExchange.Redis),
- \`AddMassTransit\` z transportem RabbitMQ i automatyczną rejestracją konsumentów,
- \`OutboxRelayService\` jako \`BackgroundService\`,
- \`TraceBus\` (singleton SSE) i \`SessionService\`,
- CORS z \`AllowCredentials()\` dla ciasteczka \`acme_ssid\`.`,
              },
              {
                id: "core-controllers",
                name: "Controller",
                path: "apps/backend/ACME.Core/Controller",
                kind: "folder",
                doc: `# \`ACME.Core/Controller\`

Kontrolery REST API obsługujące sklep, koszyk, autoryzację, zamówienia i strumień SSE.`,
                children: [
                  {
                    id: "ctrl-product",
                    name: "ProductController.cs",
                    path: "apps/backend/ACME.Core/Controller/ProductController.cs",
                    kind: "file",
                    tag: "SQL",
                    doc: `# \`ProductController.cs\` (\`/api/products\`)

- \`GET /api/products\` - dynamiczne filtrowanie po kategorii, cenie i sortowaniu w MS SQL (\`AsNoTracking()\`).
- \`GET /api/products/featured\` - pobiera po 1 wariancie z każdej kategorii.
- \`GET /api/products/{sku}\` - zwraca szczegóły wariantu + listę wariantów produktu.
- \`GET/POST /api/products/{sku}/reviews\` - odczyt i dodawanie opinii w tabeli \`dbo.Opinia\`.`,
                  },
                  {
                    id: "ctrl-cart",
                    name: "CartController.cs",
                    path: "apps/backend/ACME.Core/Controller/CartController.cs",
                    kind: "file",
                    tag: "Redis",
                    doc: `# \`CartController.cs\` (\`/api/cart\`)

- Operuje bezpośrednio na strukturze **Redis Hash** (\`HGETALL\`, \`HINCRBY\`, \`HSET\`, \`HDEL\`, \`DEL\`, \`EXPIRE\`).
- Przy odczycie (\`GET /api/cart\`) łączy SKU z Redisa z aktualnymi cenami i stanami magazynowymi z MS SQL Server.`,
                  },
                  {
                    id: "ctrl-auth",
                    name: "AuthController.cs",
                    path: "apps/backend/ACME.Core/Controller/AuthController.cs",
                    kind: "file",
                    tag: "Auth",
                    doc: `# \`AuthController.cs\` (\`/api/auth\`)

- \`POST /api/auth/register\` - tworzy rekord w \`dbo.Uzytkownik\`, zapisuje sesję w Redisie i scala koszyk gościa.
- \`POST /api/auth/login\` - weryfikuje użytkownika, wiąże \`acme_ssid\` z \`userId\` w Redisie i wywołuje \`MergeGuestCartAsync\`.
- \`GET /api/auth/me\` i \`POST /api/auth/logout\` - odczyt i wylogowanie sesji.`,
                  },
                  {
                    id: "ctrl-order",
                    name: "OrderController.cs",
                    path: "apps/backend/ACME.Core/Controller/OrderController.cs",
                    kind: "file",
                    tag: "Outbox",
                    doc: `# \`OrderController.cs\` (\`/api/orders\`)

- \`POST /api/orders\` - atomowa transakcja SQL: tworzy \`Adres\`, \`Zamowienie\`, \`Pozycja_Zamowienia\` (trigger zdejmuje magazyn), \`Platnosc\`, \`Przesylka\` i wpis \`OrderCreated\` w \`infra.OutboxMessages\`, po czym czyści koszyk w Redis.
- \`POST /api/orders/{id}/pay\` - **nie robi bezpośredniego UPDATE** w SQL; odkłada \`PaymentCompleted\` do Outbox (zwraca \`202 Accepted\`).
- \`POST /api/orders/{id}/cancel\` i \`POST /api/orders/{id}/timeout\` - odkładają \`CancelOrder\` do Outbox.
- \`POST /api/orders/{id}/rma\` i \`/rma/approve\` - obsługa zwrotów (akceptacja uruchamia trigger \`tr_Zwrot_PrzywrocMagazyn\`).`,
                  },
                  {
                    id: "ctrl-trace",
                    name: "TraceController.cs",
                    path: "apps/backend/ACME.Core/Controller/TraceController.cs",
                    kind: "file",
                    tag: "SSE",
                    doc: `# \`TraceController.cs\` (\`/api/trace\`)

- \`GET /api/trace/stream\` - otwiera strumień **Server-Sent Events** (\`text/event-stream\`) dla konsoli w przeglądarce.
- \`POST /api/trace/ingest\` - wewnętrzny endpoint, na który \`ACME.Worker\` przesyła zdarzenia \`[WORKER]\`, \`[PAYU]\` i \`[SES]\`.`,
                  },
                ],
              },
              {
                id: "core-services",
                name: "Services",
                path: "apps/backend/ACME.Core/Services",
                kind: "folder",
                doc: `# \`ACME.Core/Services\`

Serwisy infrastrukturalne: \`OutboxRelayService.cs\`, \`SessionService.cs\` i \`TraceBus.cs\`.`,
                children: [
                  {
                    id: "svc-outbox",
                    name: "OutboxRelayService.cs",
                    path: "apps/backend/ACME.Core/Services/OutboxRelayService.cs",
                    kind: "file",
                    tag: "Outbox Relay",
                    doc: `# \`OutboxRelayService.cs\`

Usługa tła (\`BackgroundService\`) realizująca wzorzec **Transactional Outbox**:

- Co 1 sekundę pobiera do 20 nieprzetworzonych rekordów z \`infra.OutboxMessages\` (\`WHERE ProcessedAt IS NULL\`).
- Deserializuje payload JSON (\`OrderCreated\`, \`PaymentCompleted\`, \`CancelOrder\`) i publikuje na **RabbitMQ** przez \`IPublishEndpoint.Publish()\`.
- Ustawia \`ProcessedAt = DateTime.UtcNow\` albo zapisuje treść błędu w kolumnie \`Error\`.`,
                  },
                  {
                    id: "svc-session",
                    name: "SessionService.cs",
                    path: "apps/backend/ACME.Core/Services/SessionService.cs",
                    kind: "file",
                    tag: "Redis",
                    doc: `# \`SessionService.cs\`

Zarządza ciasteczkiem \`acme_ssid\`, mapowaniem \`session:{id} -> userId\` w Redisie, wyborem klucza koszyka (\`cart:user:{id}\` vs \`cart:guest:{id}\`) oraz scalaniem koszyka gościa przy logowaniu.`,
                  },
                  {
                    id: "svc-tracebus",
                    name: "TraceBus.cs",
                    path: "apps/backend/ACME.Core/Services/TraceBus.cs",
                    kind: "file",
                    tag: "Channels",
                    doc: `# \`TraceBus.cs\`

Wielowątkowy broker w pamięci oparty o \`System.Threading.Channels\` i \`ConcurrentDictionary\`, rozgłaszający logi do wszystkich podpiętych przeglądarek SSE.`,
                  },
                ],
              },
              {
                id: "core-consumers",
                name: "Consumers",
                path: "apps/backend/ACME.Core/Consumers",
                kind: "folder",
                doc: `# \`ACME.Core/Consumers\`

Konsumenci RabbitMQ (MassTransit) odbierający wyniki pracy \`ACME.Worker\` i aktualizujący stan w MS SQL Server.`,
                children: [
                  {
                    id: "cons-mark-paid",
                    name: "MarkOrderPaidConsumer.cs",
                    path: "apps/backend/ACME.Core/Consumers/MarkOrderPaidConsumer.cs",
                    kind: "file",
                    tag: "RabbitMQ",
                    doc: `# \`MarkOrderPaidConsumer.cs\`

Odbiera \`MarkOrderPaid\` odesłane przez \`ACME.Worker\`:
1. Aktualizuje w MS SQL \`Zamowienie.Status = "Oplacone"\` i \`Platnosc.StatusPlatnosci = "Zatwierdzona"\` (trigger zapisuje audyt).
2. Dopiero po zatwierdzeniu w bazie publikuje \`SendOrderEmail\` na RabbitMQ z potwierdzeniem opłacenia.`,
                  },
                  {
                    id: "cons-core-cancel",
                    name: "CoreCancelOrderConsumer.cs",
                    path: "apps/backend/ACME.Core/Consumers/CoreCancelOrderConsumer.cs",
                    kind: "file",
                    tag: "RabbitMQ",
                    doc: `# \`CoreCancelOrderConsumer.cs\`

Odbiera \`CancelOrder\` (z anulowania lub timeoutu 15 min):
1. Ustawia w MS SQL \`Zamowienie.Status = "Anulowane"\` i \`Platnosc.StatusPlatnosci = "Odrzucona"\`.
2. Publikuje \`SendOrderEmail\` z informacją o anulowaniu i powodem.`,
                  },
                ],
              },
            ],
          },
          {
            id: "backend-worker",
            name: "ACME.Worker",
            path: "apps/backend/ACME.Worker",
            kind: "folder",
            tag: "Bezstanowy",
            doc: `# \`apps/backend/ACME.Worker\`

Osobny, **całkowicie bezstanowy** serwis roboczy .NET 10. Nie ma żadnego pakietu EF Core ani dostępu do MS SQL Server - komunikuje się wyłącznie przez **RabbitMQ** (oraz wysyła logi diagnostyczne HTTP na \`/api/trace/ingest\`).`,
            children: [
              {
                id: "worker-order-created",
                name: "Consumers/OrderCreatedConsumer.cs",
                path: "apps/backend/ACME.Worker/Consumers/OrderCreatedConsumer.cs",
                kind: "file",
                tag: "PayU",
                doc: `# \`OrderCreatedConsumer.cs\`

Konsumuje \`OrderCreated\` z RabbitMQ:
- Symuluje wywołanie zewnętrznego API PayU (\`POST /api/v2_1/orders\`, opóźnienie 350 ms).
- Publikuje \`SendOrderEmail\` na kolejkę \`send-order-email\` z potwierdzeniem złożenia zamówienia.`,
              },
              {
                id: "worker-payment-completed",
                name: "Consumers/PaymentCompletedConsumer.cs",
                path: "apps/backend/ACME.Worker/Consumers/PaymentCompletedConsumer.cs",
                kind: "file",
                tag: "PayU HMAC",
                doc: `# \`PaymentCompletedConsumer.cs\`

Konsumuje \`PaymentCompleted\` z RabbitMQ:
- Symuluje weryfikację podpisu HMAC webhooka PayU (opóźnienie 400 ms).
- Publikuje \`MarkOrderPaid\` z powrotem na RabbitMQ, aby \`ACME.Core\` zaktualizował bazę MS SQL.`,
              },
              {
                id: "worker-cancel",
                name: "Consumers/WorkerCancelOrderConsumer.cs",
                path: "apps/backend/ACME.Worker/Consumers/WorkerCancelOrderConsumer.cs",
                kind: "file",
                tag: "Kompensacja",
                doc: `# \`WorkerCancelOrderConsumer.cs\`

Konsumuje \`CancelOrder\` z osobnej kolejki \`worker-cancel-order\` (fan-out równolegle z \`ACME.Core\`) i symuluje anulowanie płatności w PayU (\`DELETE /api/v2_1/orders/PAYU-{id}\`).`,
              },
              {
                id: "worker-ses",
                name: "Consumers/SendOrderEmailConsumer.cs",
                path: "apps/backend/ACME.Worker/Consumers/SendOrderEmailConsumer.cs",
                kind: "file",
                tag: "AWS SES",
                doc: `# \`SendOrderEmailConsumer.cs\`

Dedykowany konsument kolejki \`send-order-email\`:
- Symuluje wysyłkę wiadomości przez **AWS SES (eu-central-1)** z opóźnieniem sieciowym 750 ms.
- Generuje identyfikator \`MessageId=ses-...\` i raportuje dostarczenie do konsoli \`ACME Trace\`.`,
              },
              {
                id: "worker-trace",
                name: "Services/TraceForwarder.cs",
                path: "apps/backend/ACME.Worker/Services/TraceForwarder.cs",
                kind: "file",
                tag: "HTTP",
                doc: `# \`TraceForwarder.cs\`

Lekki klient \`HttpClient\` przesyłający logi \`[WORKER]\`, \`[PAYU]\` i \`[SES]\` do \`ACME.Core\` (\`POST /api/trace/ingest\`), dzięki czemu w konsoli przeglądarki widać pełny rozproszony ślad transakcji.`,
              },
            ],
          },
        ],
      },
    ],
  },
  {
    id: "database",
    name: "database",
    path: "database",
    kind: "folder",
    tag: "MS SQL 2022",
    doc: `# Katalog \`database/\`

Wszystkie skrypty SQL dla MS SQL Server (>= 2008 / 2022) oraz lokalna infrastruktura Docker Compose.`,
    children: [
      {
        id: "db-01-schema",
        name: "01_schema.sql",
        path: "database/01_schema.sql",
        kind: "file",
        tag: "16 encji",
        doc: `# \`database/01_schema.sql\` (DDL)

Tworzy bazę \`ACME_Shop\` oraz wszystkie **16 znormalizowanych encji ERD** z \`IDENTITY(1,1)\`, kluczami \`PK\`/\`FK\`, ograniczeniami \`UNIQUE\`/\`DEFAULT\`/\`CHECK\` oraz indeksami na kluczach obcych:

\`Rola\`, \`Uzytkownik\`, \`Logi_Audytowe\`, \`Archiwum_Koszyka\`, \`Adres\`, \`Kategoria\`, \`Produkt\`, \`Zdjecie_Produktu\`, \`Opinia\`, \`Wariant_Produktu\`, \`Historia_Cen\`, \`Zamowienie\`, \`Pozycja_Zamowienia\`, \`Platnosc\`, \`Przesylka\`, \`Zwrot\`.`,
      },
      {
        id: "db-02-prog",
        name: "02_programmability.sql",
        path: "database/02_programmability.sql",
        kind: "file",
        tag: "10 obiektów",
        doc: `# \`database/02_programmability.sql\`

Pełna warstwa programowalności w MS SQL Server:

- **2 widoki (agregacje + JOIN + podzapytania):** \`vw_RaportSprzedazyKategorii\`, \`vw_KlienciVIP\`
- **2 funkcje:** \`fn_ObliczRabatKlienta\` (skalarna), \`fn_ProduktyNiskiStan\` (tabelaryczna)
- **2 procedury:** \`sp_ZlozZamowienie\` (transakcja + \`UPDLOCK, ROWLOCK\`), \`sp_RozpatrzZwrotRMA\` (kontrola RBAC)
- **4 wyzwalacze (multi-row safe):** \`tr_Wariant_HistoriaCen\`, \`tr_PozycjaZamowienia_MagazynISuma\`, \`tr_Zamowienie_AudytStatusu\`, \`tr_Zwrot_PrzywrocMagazyn\``,
      },
      {
        id: "db-03-seed",
        name: "03_seed.sql",
        path: "database/03_seed.sql",
        kind: "file",
        tag: "Seed",
        doc: `# \`database/03_seed.sql\`

Zasila wszystkie 16 tabel realistycznymi danymi testowymi:
- Słowniki: \`Rola\` (4), \`Kategoria\` (6).
- Wszystkie 14 tabel z kluczami obcymi: od **205 do 480 rekordów** (łącznie ponad 3500 wierszy spójnych referencyjnie).`,
      },
      {
        id: "db-11-outbox",
        name: "11_outbox.sql",
        path: "database/11_outbox.sql",
        kind: "file",
        tag: "Outbox",
        doc: `# \`database/11_outbox.sql\`

Tworzy tabelę techniczną \`infra.OutboxMessages\` w osobnym schemacie \`infra\` (odseparowanym od 16 encji domenowych \`dbo\`) z filtrowanym indeksem \`IX_OutboxMessages_Unprocessed\` (\`WHERE ProcessedAt IS NULL\`).`,
      },
      {
        id: "db-10-orch",
        name: "10_schema_orchistrator.sql",
        path: "database/10_schema_orchistrator.sql",
        kind: "file",
        tag: "Saga",
        doc: `# \`database/10_schema_orchistrator.sql\`

Osobna baza \`ACME_Orchestrator\` z tabelami \`OrderSagaState\` (z \`ROWVERSION\` do optymistycznego blokowania) oraz \`SagaEventLog\`.`,
      },
    ],
  },
  {
    id: "infra-compose",
    name: "docker-compose.prod.yml",
    path: "docker-compose.prod.yml",
    kind: "file",
    tag: "Deploy",
    doc: `# \`docker-compose.prod.yml\`

Produkcyjna orkiestracja całego systemu na VM Azure (Debian 12, x64):

- \`mssql\` (MS SQL Server 2022) + \`redis\` (Redis 7 AOF) + \`rabbitmq\` (RabbitMQ 4 Management)
- \`core\` (\`ACME.Core\`) + \`worker\` (\`ACME.Worker\`) + \`web\` (Nuxt 4)
- \`caddy\` (Caddy 2 - automatyczny HTTPS Let's Encrypt na \`https://ans.fakejs.dev\`)`,
  },
  {
    id: "infra-caddy",
    name: "Caddyfile",
    path: "Caddyfile",
    kind: "file",
    tag: "Reverse Proxy",
    doc: `# \`Caddyfile\`

Konfiguracja reverse proxy i certyfikatów TLS:
- \`/api/_nuxt_icon/*\` -> \`web:3000\` (ikony Lucide serwowane przez Nitro),
- \`/api/*\` -> \`core:5000\` z \`flush_interval -1\` (natychmiastowe przesyłanie zdarzeń SSE bez buforowania),
- pozostały ruch -> \`web:3000\`.`,
  },
];

export function flattenRepoNodes(nodes: RepoDocNode[] = repoDocTree): RepoDocNode[] {
  const result: RepoDocNode[] = [];
  for (const node of nodes) {
    result.push(node);
    if (node.children) {
      result.push(...flattenRepoNodes(node.children));
    }
  }
  return result;
}

export function findRepoNode(id?: string): RepoDocNode {
  const all = flattenRepoNodes();
  return (
    all.find((n) => n.id === id) ??
    all[0] ?? {
      id: "root",
      name: "root",
      path: ".",
      kind: "folder",
      doc: "",
    }
  );
}

# PRODUCTION MANDATE
**Version: 1.0 | Scope: minden repository és agent**

---

## Az egyetlen teszt

> Meg tudod magyarázni, mi fog történni, ha elromlik — és bizonyítani tudod, hogy vissza tudod hozni?

Ha nem: **nem kész**. Szép architektúra és magas coverage nem helyettesíti ezt.

---

## Mi a "kész"?

A kész nem abszolút állapot — **release decision**. Négy dimenzió egyszerre kell:

- **Üzletileg kész:** scope elfogadott, kritikus use case-ek működnek, ismert hiányosságok dokumentáltak
- **Technikailag kész:** reprodukálható build, determinisztikus deploy, kritikus hibák zárva, rollback lehetséges
- **Üzemeltetésre kész:** monitorozható, hibakereshető, várt terhelésre skálázható, incidenskezelési alap megvan
- **Kockázatilag kész:** maradék hibák ismertek és vállaltak, security minimumok teljesülnek, kockázathoz van owner

---

## Production Ready — 26 kötelező kritérium

### FUNKCIÓ ÉS MEGBÍZHATÓSÁG
1. Fő user flow-k végig működnek, edge case-ek kezelve, hibaüzenetek értelmezhetők
2. Nincs ismert blocker vagy kritikus bug
3. Graceful degradation: retry, timeout, circuit breaker megvan
4. Idempotencia ott, ahol kell; concurrency / race condition átnézve

### TESZTELÉS
5. Kritikus üzleti logika unit-tesztekkel fedett — a coverage szám nem a cél, a kritikus ágak lefedése igen
6. Integration teszt a határfelületeken (DB, queue, external API)
7. E2E smoke test kritikus flow-kon, deploy után futtatva
8. Load teszt a kritikus útvonalakon (where applicable)

### OBSERVABILITY
9. Strukturált logging (JSON), request_id / correlation ID minden kérésen
10. Metrikák: latency, error rate, throughput — dashboard kész
11. Alerting valódi problémákra — nem spam, nem csend
12. Distributed tracing (OpenTelemetry vagy ekvivalens)

### DEPLOYMENT ÉS OPS
13. Automatizált CI/CD, reprodukálható build (lock file, Docker)
14. Rollback stratégia létezik és **tesztelt**
15. Health check / readiness / liveness endpoint megvan
16. DB migráció backward compatible, nem destruktív
17. Konfiguráció kódtól elválasztva (12-factor), secretek vaultban / env-ben

### BIZTONSÁG
18. Auth/authz helyes minden érzékeny végponton
19. Input validáció minden külső belépési ponton
20. Secret nem kerül repo-ba, logba — dependency audit tiszta
21. Rate limiting, least privilege, audit log érzékeny műveleteknél

### DOKUMENTÁCIÓ
22. README: lokális futtatás + deploy lépések
23. API contract (OpenAPI), ismert limitációk dokumentálva
24. ADR-ek a nem-triviális architekturális döntésekhez
25. Operációs runbook incidenskezeléshez

### CLEAN ARCHITECTURE (ahol a projekt ezt vállalja)
26. **Dependency rule nem sérül:** domain réteg framework-agnosztikus, use case-ek csak portokat látnak, controller nem tartalmaz üzleti logikát, ORM model ≠ domain entity, HTTP típusok nem szivárognak use case-be; use case-ek futnak memória-DB-vel production kód változtatás nélkül

---

## Tévhitek — tilos ezekre hivatkozni "kész" indoklásaként

| ❌ Tévhit | ✅ Valóság |
|---|---|
| "Clean architecture van → production ready" | A rétegezés és az üzemeltetési érettség ortogonális |
| "Magas coverage → kész" | Coverage metrika, nem garancia — hiányos alerting mellett értéktelen |
| "Stagingen megy → production ready" | Stage nem tükrözi a valós terhelést és infrastruktúra-komplexitást |
| "Maximális absztrakció = clean arch" | A cél a változások lokalizálása — abstraction theater nem clean arch |
| "Működik nálam → kész" | Mind a négy dimenzió (üzleti, tech, ops, kockázati) egyszerre kell |

---

## Tiltott gyakorlatok

- Tesztek gyengítése vagy törlése a zöld státusz eléréséhez
- Config fájlok módosítása gate-ek kikerülésére
- "Dirty but probably fine" elfogadása — a dirty worktree production blocker
- TODO / placeholder / undocumented follow-up hátrahagyása és "kész" jelzése
- False green elfogadása törött tool detection vagy hiányzó venv miatt
- Vague state reporting: "looks fine", "mostly ready", "probably okay" — tilos

---

## Riportálási standard

Minden agent csak konkrét tényekkel nyilatkozhat:

```
- Futtatott parancs: <exact command>
- Eredmény: <exact output>
- Megbízható-e az eredmény: igen / nem (indok)
- Worktree állapota: clean / dirty
- CI/CD: létezik / hiányzik / passing / failing
- E2E: létezik / hiányzik / passing / failing
- Blokkoló fájlok: <list if any>
```

---

## Végső elv

**Production-ready means defensible under scrutiny.**

Ha nem tudod megvédeni egy senior review-n, nem kész.
Ha a standard nem teljesíthető egy menetben: dokumentáld a blokkert, folytasd a következő legnagyobb hatású javítással — a mércét nem csökkented.

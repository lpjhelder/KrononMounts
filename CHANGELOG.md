# KrononMounts — Changelog

## 0.2.0

**Português**

- **Novo — Ordenar montarias:** o seletor agora tem uma seção **Ordenar** com **Por raridade** (as mais raras no topo) e **Por expansão** (agrupa as montarias da mesma expansão em sequência).
- **Melhorado — UI unificada:** o filtro de expansão e a ordenação viraram um **único seletor** com duas seções, ocupando menos espaço na aba.
- **Corrigido — Posição do seletor:** movido para não sobrepor mais o retrato/nome da montaria.
- **Corrigido — Persistência:** o filtro e a ordenação escolhidos agora são lembrados de forma confiável entre sessões.

**English**

- **New — Sort mounts:** the selector now has a **Sort** section with **By rarity** (rarest on top) and **By expansion** (groups mounts from the same expansion together).
- **Improved — Unified UI:** the expansion filter and sorting are now a **single selector** with two sections, taking less space on the tab.
- **Fixed — Selector position:** moved so it no longer overlaps the mount portrait/name.
- **Fixed — Persistence:** your chosen filter and sort are now reliably remembered between sessions.

**Español**

- **Nuevo — Ordenar monturas:** el selector ahora tiene una sección **Ordenar** con **Por rareza** (las más raras arriba) y **Por expansión** (agrupa las monturas de la misma expansión).
- **Mejorado — UI unificada:** el filtro de expansión y el orden ahora son un **único selector** con dos secciones, ocupando menos espacio en la pestaña.
- **Corregido — Posición del selector:** movido para no superponerse al retrato/nombre de la montura.
- **Corregido — Persistencia:** el filtro y el orden elegidos ahora se recuerdan de forma fiable entre sesiones.

## 0.1.0

**Português**

- **Lançamento inicial** do KrononMounts, que turbina a aba de **Montarias** nativa do WoW (sem janela à parte).
- **Filtro por expansão** — um seletor mostra só as montarias da expansão escolhida (a lista nativa é alfabética plana). Mapeamento por faixas de ID + exceções para re-lançamentos/promoções.
- **Raridade por linha** — cada montaria mostra o **% de colecionadores** que a possui, colorido por faixa (ultra-raro / raro / incomum / comum), com detalhe no tooltip. Ultra-raras aparecem como `<0.1%` em vez de arredondar pra zero.
- **Caminho de baixo taint** — engancha na aba nativa por hooks seguros; não toca em invocar (protegido).
- **Trilíngue** (PT/EN/ES) e comando `/kmounts`.
- **Dados de raridade:** Data for Azeroth (fração de colecionadores do DFA, não da base total do WoW).

**English**

- **Initial release** of KrononMounts, which enhances WoW's native **Mounts** tab (no separate window).
- **Expansion filter** — a selector shows only the mounts from the chosen expansion (the native list is a flat alphabetical scroll). ID-range mapping + exceptions for re-releases/promotions.
- **Rarity per row** — each mount shows the **% of collectors** who own it, colored by tier (ultra-rare / rare / uncommon / common), with detail in the tooltip. Ultra-rares show as `<0.1%` instead of rounding to zero.
- **Low-taint approach** — hooks the native tab via safe hooks; never touches summon (protected).
- **Trilingual** (PT/EN/ES) and `/kmounts` command.
- **Rarity data:** Data for Azeroth (share of DFA collectors, not the whole WoW playerbase).

**Español**

- **Lanzamiento inicial** de KrononMounts, que mejora la pestaña de **Monturas** nativa de WoW (sin ventana aparte).
- **Filtro por expansión** — un selector muestra solo las monturas de la expansión elegida (la lista nativa es un desplazamiento alfabético plano). Mapeo por rangos de ID + excepciones para relanzamientos/promociones.
- **Rareza por fila** — cada montura muestra el **% de coleccionistas** que la tienen, con color por nivel (ultra-raro / raro / poco común / común), con detalle en la información. Las ultra-raras aparecen como `<0.1%` en vez de redondear a cero.
- **Enfoque de bajo taint** — engancha la pestaña nativa con hooks seguros; nunca toca invocar (protegido).
- **Trilingüe** (PT/EN/ES) y comando `/kmounts`.
- **Datos de rareza:** Data for Azeroth (fracción de coleccionistas de DFA, no de toda la base de WoW).

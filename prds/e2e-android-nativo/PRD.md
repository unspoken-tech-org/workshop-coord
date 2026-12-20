# PRD — E2E com Funções Nativas Android

- **Plane Module:** `e2e-android-nativo`
- **Canonical path:** `workshop-coord/prds/e2e-android-nativo/PRD.md`
- **Affected repositories:** `workshop_rest_api`, `flutter-workshop-front`, `workshop-e2e-stack`
- **Project Defaults:**
  - *Execution mode:* `Module` (`feature/e2e-android-nativo`, inicialmente derivado de `feature/a1-leitura-etiqueta` enquanto `a1-leitura-etiqueta` conclui QA)
  - *Target platforms:* `Android (local AVD + optional physical device via --device)`
  - *Autonomy / Gates:* `Auto through sub-PRs (pause on human-gate only)`
  - *Compatibility:* Additive test-only hooks; zero runtime change in production/release builds
- **Status:** Approved
- **Baseline versions:** `workshop_rest_api` v2.3.0 (+17 commits) — main HEAD `0cad600ae7679a1320de5cd7f7411285d045f6fd` (2026-12-18); `flutter-workshop-front` v2.8.0 (+25 commits) — main HEAD `fe082b1fd90d029e114a7355440fad06beebd434` (2026-12-18); `workshop-e2e-stack` sem tag — main HEAD `a6d5a58a25370aace9a322b9fd58d22a65c1c53a` (2026-12-18)

---

## 1. Goal and Context
Os testes Patrol atuais rodam em Linux desktop com fakes acoplados (`FakeLabelCamera`, `FakeLabelImageProcessor`, `GrantedCameraPermissionGate`) e janela fixa > 800dp. Bugs específicos de *platform channels* e ciclo de vida Android (ex.: `UnmodifiableUint8ListView` retornado pelo `flutter_image_compress` e desmontagem no breakpoint de `800dp` ao rotacionar para paisagem) escaparam para o QA em aparelho físico.

Este módulo cria uma suíte **Patrol Android nativa** de execução **local** (AVD com KVM e suporte opcional a aparelho físico via `--device <serial>`) integrada à stack existente do `workshop-e2e-stack`.

## 2. Business Rules, Contracts, and Edge Cases
- **Patrol Android:** configurar `PatrolJUnitRunner`, `ANDROIDX_TEST_ORCHESTRATOR` e `MainActivityTest` em `flutter-workshop-front/android/`.
- **Granularização dos fakes (somente `!kReleaseMode`):** desacoplar `WORKSHOP_FAKE_LABEL_CAMERA` em flags independentes (`WORKSHOP_FAKE_LABEL_CAMERA`, `WORKSHOP_FAKE_LABEL_PROCESSOR`, `WORKSHOP_FAKE_CAMERA_PERMISSION`) em `AppConfig` e `LabelScanSetup.create`, mantendo 100% de retrocompatibilidade com o Patrol Linux. No perfil Android nativo, todas rodam desligadas (câmera, compressão e permissão reais).
- **Override de fixture na API (somente `FakeLabelExtractor`):** como `flutter_image_compress` real re-codifica o JPEG/WebP e remove o comentário COM (`WORKSHOP_LABEL_FIXTURE:<KEY>`), o `FakeLabelExtractor` passa a aceitar um override explícito de fixture (propriedade/env e/ou header de teste aceito apenas quando o extractor fake está ativo) para cobrir `FULL`, `BLURRY`, `EMPTY`, `PARTIAL` e `LOW_CONFIDENCE` com compressão real.
- **Rede local:** usar `adb reverse` (`tcp:8086` proxy + `tcp:7070` S3) com `BASE_URL=http://127.0.0.1:8086`, respeitando `_localHttpHosts` do `AppConfig`.
- **Database / Migration & Compatibility checklist:**
  - Flyway migration required? `no`
  - Existing production data impact? `none`
  - Backwards-compatible with Frontend `n-1`? `yes`
- **Invariants / Do not break:**
  - Patrol Linux (`scripts/patrol/run.sh linux`), `check-ids.sh` e `impacted.sh` não podem regredir.
  - Builds release Android (`-P appEnv=prd|qa`) e `android-debug.yml` não podem incluir código fake nem quebrar assinatura.
  - Nenhuma alteração de comportamento em produção (`ChatCompletionsLabelExtractor` inalterado).

### Edge Cases & Permissions
| Scenario | Expected Behavior | Feedback / Verification |
| :--- | :--- | :--- |
| Permissão de câmera negada (temporária) | Exibe explicação e permite nova tentativa | Diálogo/estado UI + recuperação ao conceder |
| Permissão de câmera negada permanentemente | Exibe ação para abrir Configurações | Botão de Configurações visível + recuperação |
| Buffer nativo imutável (`flutter_image_compress`) | `_discard` não lança `UnsupportedError`; fluxo preenche campos | Zero exceções no `logcat`; campos preenchidos |
| Rotação retrato → paisagem cruzando `800dp` | `DeviceStepSection` preserva estado e rascunho via `GlobalKey` | Estado e campos preservados ao voltar |
| Falha no teste Android | Captura automática de `logcat` e `screencap` + teardown de `adb reverse` | Artefatos gravados em `build/patrol/` |

## 3. UI / Layout and Visual Flow
- **Visual change type:** `Targeted tweak (mockup exempt)` — nenhuma alteração visual de tela; apenas infraestrutura de testes e flags internas.

## 4. Out of Scope
- Workflow de CI no GitHub Actions para emulador Android (Fase 2, após estabilização local).
- Fluxos dependentes de apps externos ou hardware físico específico (`share_plus`, `url_launcher`/WhatsApp, `openInstaller`, torch/foco físico, OCR com LLM real).

## 5. Global Acceptance Criteria
- [ ] Orquestrador local Android (`workshop-e2e-stack`) sobe AVD `Medium_Phone_API_36.1` (`-no-window`, `virtualscene`) ou conecta em `--device <serial>`, aplica `adb reverse` (`:8086` e `:7070`), repassa override de fixture e captura `logcat` + `screencap` em falha.
- [ ] Runner `scripts/patrol/run_android.sh` (ou `run.sh android`) executa a suíte `patrol_test_android/` cobrindo os 5 fluxos nativos: (1) leitura de etiqueta ponta a ponta real com todas as fixtures (`FULL`/`BLURRY`/`EMPTY`/`PARTIAL`/`LOW_CONFIDENCE`), (2) rotação real cruzando `800dp`, (3) permissão de câmera negada/permanente + recuperação, (4) foto da OS com compressão real + S3 local, (5) QR scanner + lifecycle (background/retomada).
- [ ] Patrol Linux existente e `flutter test` continuam 100% verdes.
- [ ] Execução local no AVD (e smoke opcional no S23 físico) aprovada (`human-gate`).

## 6. Decision Log
| Date / Phase | Decision | Rationale |
| :--- | :--- | :--- |
| `2026-12-18 / Spec` | Fase 1 apenas local (sem CI GitHub Actions) | Máquina local tem KVM + 16 cores + 30 GB RAM; estabilizar antes de pagar minutos de runner |
| `2026-12-18 / Spec` | Override de fixture no `FakeLabelExtractor` para cobrir todas as fixtures | Compressão real do `flutter_image_compress` remove comentário COM da imagem |
| `2026-12-18 / Spec` | Suporte opcional a `--device <serial>` | Permite rodar os mesmos testes nativos no S23 físico via USB quando desejado |
| `2026-12-18 / Spec` | Módulo próprio `e2e-android-nativo` derivado de `feature/a1-leitura-etiqueta` | Mantém `a1-leitura-etiqueta` isolado enquanto conclui QA real, sem bloquear o início do MVP |

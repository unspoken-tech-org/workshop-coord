# PRD — Atualização Silenciosa do App Android (sessão `PackageInstaller`)

- **Plane Module:** `android-atualizacao-silenciosa`
- **Canonical path:** `workshop-coord/prds/android-atualizacao-silenciosa/PRD.md`
- **Affected repositories:** `flutter-workshop-front` *(somente Android nativo + Dart; sem mudança de API)*
- **Project Defaults (override only if different):**
  - *Execution mode:* `Module` (`feature/android-atualizacao-silenciosa`), **começando por um spike go/no-go**
  - *Target platforms:* `Android` *(sem alteração em Desktop/Web/Linux)*
  - *Autonomy / Gates:* `Auto through sub-PRs + local manual Android validation (pause on human-gate only)`
  - *Compatibility:* fluxo de atualização atual preservado como fallback; Android 7+ (`minSdk 24`)
- **Status:** Approved *(2026-12-20; revisado após o segundo review e a releitura do Morphe)*
- **Baseline versions:** `flutter-workshop-front` v2.9.0 (+3 commits) — main HEAD `f0335047ec96b3c4012e181c8faf907f53f6e2b5` (2026-12-20)

---

## 1. Goal and Context

Hoje o updater Android (`AppUpdateChannel.openInstaller`) entrega o APK ao instalador do sistema via `Intent.ACTION_VIEW` + `FileProvider`. A cada nova versão o Google Play Protect pede a verificação de segurança do app antes de atualizar.

O Android 12+ permite que um app **atualize a si mesmo sem ação do usuário**: sessão do `PackageInstaller` com `setRequireUserAction(USER_ACTION_NOT_REQUIRED)` + permissão normal `UPDATE_PACKAGES_WITHOUT_USER_ACTION`. O objetivo é usar esse caminho no Android 12+ e manter o fluxo atual como fallback.

**Premissa não comprovada (motivo do spike):** o Morphe Manager usa a sessão silenciosa só para atualizar *outros* apps; a auto-atualização dele usa a tela do instalador do sistema (`ACTION_INSTALL_PACKAGE`). Ele chegou a se auto-atualizar pela sessão silenciosa (set/2026) e voltou atrás porque o processo morre e a sessão nunca reporta o resultado. O verificador do Play Protect roda em toda instalação, inclusive por sessão, e pode exigir ação ou derrubar a sessão. Por isso o primeiro Work Item é um **spike no aparelho real**: se a sessão silenciosa não evitar a verificação, o Module é cancelado e seguimos pelo caminho sem código (registro do app/chave no Android Developer Verification, revisão do Play Protect ou distribuição pelo Play).

**Comportamento conhecido:** ao instalar a própria atualização, o Android **encerra o processo do app e não o reabre**. O usuário precisa ser avisado antes.

**Transição de versão:** o ganho vale a partir da build que já contém a mudança. A primeira atualização a partir de uma release anterior ainda usa o instalador antigo.

## 2. Business Rules, Contracts, and Edge Cases

- **Escopo do pacote:** somente auto-atualização do `com.eletroluk.workshop` (e variantes `.qa`/`.e2e`, cada uma atualizando a si mesma).
- **AndroidManifest:** manter `REQUEST_INSTALL_PACKAGES`; adicionar `android.permission.UPDATE_PACKAGES_WITHOUT_USER_ACTION`; **não** usar `ENFORCE_UPDATE_OWNERSHIP`/`setRequestUpdateOwnership`.
- **Contrato do MethodChannel `com.eletroluk.workshop/app_update`:**
  - manter `canInstallPackages`, `keepScreenOn` e **`openInstaller(path)` sem mudança** (vira o fallback);
  - adicionar `installSilently(path)` → `String`: `"installed"` (sessão concluiu com `STATUS_SUCCESS`; normalmente nunca chega ao Dart porque o processo morre) ou `"needsFallback"` (API < 31, `STATUS_PENDING_USER_ACTION`, falha/abandono da sessão, sessão sumiu sem status, ou qualquer exceção nativa);
  - único erro: `invalid_path` (arquivo inexistente ou, após `canonicalPath`, fora de `cacheDir/app_update`). Não há `requestId` nem `cancelInstall`.
- **Sessão nativa (API 31+), em `AppUpdateChannel`:**
  - antes de criar a sessão, abandonar todas as `packageInstaller.mySessions` que sobraram (processo morto no meio de uma tentativa anterior);
  - `SessionParams(MODE_FULL_INSTALL)` com `setAppPackageName(packageName)`, `setSize(apk.length())`, `setRequireUserAction(USER_ACTION_NOT_REQUIRED)` e `setPackageSource(PACKAGE_SOURCE_LOCAL_FILE)` em API 33+;
  - escrever `base.apk` (`openWrite` + cópia + `fsync`) em thread de I/O; commit com `PendingIntent` de broadcast explícito (`setPackage(packageName)`, `FLAG_UPDATE_CURRENT | FLAG_MUTABLE`);
  - receiver registrado no `applicationContext` com `ContextCompat.registerReceiver(..., RECEIVER_NOT_EXPORTED)` e removido em todos os caminhos; `MethodChannel.Result` respondido uma única vez, na main thread;
  - `STATUS_PENDING_USER_ACTION` → abandonar a sessão e responder `"needsFallback"` (não abrir o `EXTRA_INTENT`);
  - watchdog: se a sessão sumir (`getSessionInfo == null`) sem broadcast, responder `"needsFallback"` após ~5 s de tolerância;
  - `targetSdk` 36 (Flutter 3.47.9) atende aos pisos por versão do Android; não alterar `minSdk`/`targetSdk`.
- **Fluxo Dart (`AndroidUpdatePlatform`, `UpdateService`):**
  - `AndroidUpdatePlatform` ganha `installSilently(path)` → `enum SilentInstallResult { installed, needsFallback }`; `openInstaller` continua; o fake acompanha;
  - `UpdateInstallStage` ganha `installing` (Android) e mantém `launching` (Windows e fallback Android);
  - `_installOnAndroid`: permissão → download → SHA-256 → `waitUntilForeground` → `installing` → `installSilently`; em `needsFallback` → `launching` → `waitUntilForeground` → `openInstaller` (fluxo atual, mesma mensagem de erro);
  - **a decisão de fallback fica no Dart** (testável com o fake); o nativo não observa ciclo de vida;
  - `downloadAndInstall`/`onSilentInstall` passam a devolver `Future<UpdateInstallOutcome?>` com `enum UpdateInstallOutcome { installed, fallbackOpened }` (Windows devolve `null`);
  - a partir de `installing` a tentativa **não é cancelável** (`canCancelInstall` falso nesse estágio); cancelamento em `downloading`/`verifying` continua como hoje;
  - o APK só pode ser apagado depois de decidido o fallback (o `openInstaller` precisa dele);
  - no início do app (Android), apagar o conteúdo de `app_update` deixado por uma atualização concluída.
- **UI (`UpdateDialog`):**
  - label de `installing`: `"Instalando atualização... O app será fechado; abra-o novamente."`;
  - em `installing`, bloquear "Depois", X, voltar do sistema e toque fora (`isLoading` + `PopScope.canPop = false`);
  - outcome `installed` (processo ainda vivo): manter o diálogo em `installing` até o Android encerrar o app; sem SnackBar;
  - outcome `fallbackOpened`: volta ao estado inicial, como hoje.
- **Database / Migration & Compatibility checklist:**
  - Flyway migration required? `no`
  - Existing production data impact? `none`
  - Backwards-compatible with Frontend `n-1`? `yes` *(builds anteriores continuam no fluxo antigo)*
- **Invariants / Do not break:**
  - Download, SHA-256, pedido de `REQUEST_INSTALL_PACKAGES`, canais `stable`/`rc`/`rcQa`, feed GitHub e updater Windows/Linux inalterados.
  - Nenhum dado de login/armazenamento é apagado; assinatura continua sendo a chave de release.
  - Play Protect não é desativado, burlado nem o usuário é instruído a desligá-lo.

### Edge Cases & Permissions

| Scenario | Expected Behavior | UI Feedback / Result |
| :--- | :--- | :--- |
| Android 12+ elegível | Sessão silenciosa instala; Android encerra o app | Aviso "O app será fechado; abra-o novamente." antes; app não reabre sozinho |
| Android 7–11 (API < 31) | `installSilently` → `needsFallback`; Dart abre o instalador atual | `launching` "Iniciando instalador..."; confirmação/Play Protect podem aparecer |
| `PENDING_USER_ACTION` (throttling, targetSdk, OEM) | Sessão abandonada; fallback no Dart | Igual ao fallback |
| Sessão morta/recusada (OEM/Play Protect), erro nativo, sessão some sem status | Sessão abandonada se existir; fallback | Igual ao fallback; se `openInstaller` falhar, erro atual + "Abrir no Navegador" |
| App em segundo plano quando o fallback é necessário | Dart aguarda `waitUntilForeground` antes de `openInstaller` | Sem Activity lançada do background |
| Processo morre no meio da escrita da sessão | Próxima tentativa abandona `mySessions` órfãs | Sem sessão acumulada |
| Primeira atualização saindo de release antiga | Updater antigo abre o instalador do sistema | Play Protect pode aparecer (esperado) |
| Permissão "instalar apps desconhecidos" negada | Fluxo atual | Callout "Permitir e Atualizar" |
| Hash inválido/download interrompido | Apaga APK, não cria sessão | Erro atual + "Abrir no Navegador" |
| Fechar durante download/verificação | Cancela e apaga o APK parcial | Diálogo fecha |
| Fechar durante `installing` | Bloqueado | Nenhuma ação de fechar disponível |
| Caminho inválido/fora de `app_update` | Rejeitado antes da sessão | `invalid_path` → erro atual |
| Toque duplo | Serialização atual de `_androidInstall` mantida | Uma tentativa |
| Conflito de assinatura | Sessão falha → fallback; o instalador do sistema mostra o conflito | Dados preservados |

## 3. UI / Layout and Visual Flow

- **Visual change type:** `Targeted tweak (mockup exempt)` — sem tela/modal nova; só label de estágio e bloqueio de fechamento no `UpdateDialog`.
- **Existing app reference (target branch):** `lib/widgets/shared/update_dialog.dart` e `test/visual/scenarios/modal_scenarios.dart` (`androidUpdateScenario`).
- **Visual delta:**
  - *Unchanged:* layout, card de versões, notas, botões, callouts, tema e fluxos de permissão/erro.
  - *Changed / added:* estágio `installing` com o aviso de fechamento; fechamento bloqueado nesse estágio.
- **Reused real components:** `WsDialog`, `WsDialogAction`, `WsDialogCallout`, `LinearProgressIndicator`.
- **New DS components (if any):** `none`.
- **Desktop vs Mobile:** somente Android; Windows mantém `"Iniciando instalador..."`.
- **Visual states:** `downloading` → `verifying` → `installing` (fechamento bloqueado) → app encerrado; ou `installing` → `launching` (fallback) → estado inicial.

## 4. Out of Scope

- Desativar, contornar ou instruir o usuário a desligar o Play Protect.
- Root, Shizuku, device owner ou instalação privilegiada; atualizar outros apps; `ENFORCE_UPDATE_OWNERSHIP`; "Install as Play Store".
- Reabrir o app após a atualização, ou notificação "Atualização concluída, toque para abrir" (`MY_PACKAGE_REPLACED` + `POST_NOTIFICATIONS`) → Intake.
- Atualização automática em segundo plano, agendamento ou mudança do feed/check de releases.
- Abrir o `EXTRA_INTENT` da sessão em `PENDING_USER_ACTION` (o fallback é sempre `openInstaller`).
- Alterar download, SHA-256, canais, updater Windows ou distribuição pela Play Store.
- E2E Patrol do instalador real/Play Protect (exige aparelho com Google Play Services); validação manual (`human-gate`).

## 5. Global Acceptance Criteria

- [ ] **Spike (go/no-go, `human-gate`):** em aparelho real com Play Protect ativo, atualização N → N+1 (mesma chave de assinatura) pela sessão silenciosa **sem** a verificação do Play Protect e sem o instalador do sistema; resultado registrado no Plane. *No-go cancela o Module.*
- [ ] Manifest declara `UPDATE_PACKAGES_WITHOUT_USER_ACTION`; nenhuma permissão perigosa nova.
- [ ] `AppUpdateChannel.installSilently` conforme §2 (limpeza de `mySessions`, `RECEIVER_NOT_EXPORTED`, watchdog, `invalid_path`, resposta única); `openInstaller` inalterado.
- [ ] Dart: `installSilently` + fallback para `openInstaller` decidido no `UpdateService`, estágio `installing` não cancelável, `UpdateInstallOutcome`, limpeza de `app_update` no início; permissão, download, SHA-256, erros e "Abrir no Navegador" preservados.
- [ ] UI: label de `installing` com aviso de fechamento e fechamento bloqueado nesse estágio; Windows inalterado.
- [ ] Testes unitários/widget: `installed`, `needsFallback` → `openInstaller`, fallback aguardando primeiro plano, falha do fallback, cancelamento só antes de `installing`, labels e bloqueio de fechamento; fake atualizado; `flutter test` e `bash scripts/check-local.sh --fix` verdes.
- [ ] Validação manual (`human-gate`): duas builds da feature assinadas com a chave de release (tags `-qa`): sem Play Protect nem instalador; aviso exibido; login preservado; fallback em emulador API 30; permissão negada, cancelamento no download e hash inválido. Observação: o Android limita updates silenciosos seguidos (~30 s); espaçar as repetições.
- [ ] New E2E flows required: `none` *(suíte Patrol existente verde)*.

## 6. Decision Log

| Date / Phase | Decision | Rationale |
| :--- | :--- | :--- |
| `2026-12-20 / Spec` | Sessão `PackageInstaller` com `USER_ACTION_NOT_REQUIRED` no Android 12+ | Único caminho oficial sem a tela do instalador do sistema |
| `2026-12-20 / Review` | Spike go/no-go no aparelho real antes de implementar | O Morphe não se auto-atualiza assim; o verificador do Play Protect roda em toda instalação, e o ganho não está comprovado |
| `2026-12-20 / Review` | Nativo expõe só `installSilently`; fallback decidido no Dart com `openInstaller` atual | Sem ciclo de vida no Kotlin; decisões cobertas por testes Dart (não há testes JVM no Android) |
| `2026-12-20 / Review` | Sem `requestId`/`cancelInstall`; `installing` não cancelável; abandonar `mySessions` órfãs no início | Sessão não pode ser abandonada após o commit; a cópia leva segundos; cobre processo morto no meio |
| `2026-12-20 / Review` | Avisar no estágio que o app será fechado; notificação "toque para abrir" fica para Intake | O Android encerra o processo e não reabre; aviso mínimo sem nova permissão |
| `2026-12-20 / Spec` | Sem `ENFORCE_UPDATE_OWNERSHIP`/"Install as Play Store" | `isSelfUpdate` já basta |
| `2026-12-20 / Spec` | Módulo restrito a `flutter-workshop-front` | Sem mudança de API, banco ou outros repositórios |

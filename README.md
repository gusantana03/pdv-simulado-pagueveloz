# PDV Simulado — Mini POS Offline-First

Desafio técnico PagueVeloz · Flutter + Android (Java) · Platform Channels

---

## Sumário

- [Como rodar](#como-rodar)
- [Como testar](#como-testar)
- [Arquitetura](#arquitetura)
- [Decisões técnicas e trade-offs](#decisões-técnicas-e-trade-offs)

---

## Como rodar

### Pré-requisitos

- Flutter 3.x+ (`flutter --version`)
- Android SDK 24+ / emulador rodando (`flutter devices`)
- Java 17 (já configurado em `build.gradle.kts`)

### Instalar dependências

```bash
flutter pub get
```

### Rodar no emulador

```bash
flutter run -d emulator-5554 --no-devtools --no-enable-impeller
```

> Mudanças em arquivos Java exigem restart completo (`r` no terminal não basta — use `R` ou pare e rode novamente).

### Build APK de debug

```bash
flutter build apk --debug
# APK gerado em: build/app/outputs/flutter-apk/app-debug.apk
```

> O APK (~156 MB) excede o limite de 100 MB do GitHub e por isso não está incluído no repositório. Gere-o localmente com o comando acima.

---

## Como testar

### Testes Flutter/Dart

```bash
# Todos os testes
flutter test

# Com relatório de cobertura
flutter test --coverage

# Um arquivo específico
flutter test test/integration/payment_pipeline_test.dart
```

### Testes Java/JUnit

```bash
cd android
./gradlew test
```

#### Resultados (9 testes, todos passando)

| Classe | Testes |
|--------|--------|
| `PaymentServiceTest` | `APPROVED`, `DECLINED`, `TIMEOUT`, `RANDOM`, outcome sem forceOutcome |
| `PrintServiceTest` | payload válido retorna `OK`, sem `lines` retorna `ERROR` |
| `ConnectivityServiceTest` | simulado online retorna `ONLINE`, simulado offline retorna `OFFLINE` |

### Cobertura

```bash
flutter test --coverage
# Relatório em: coverage/lcov.info
# Para HTML (requer lcov instalado):
# genhtml coverage/lcov.info -o coverage/html && open coverage/html/index.html
```

#### Resultados (69 testes, todos passando)

| Camada | Linhas cobertas | Cobertura |
|--------|----------------|-----------|
| `domain/entities` | 99 / 108 | **92%** |
| `domain/usecases` | 108 / 150 | **72%** |
| `data/` (DAOs + repositórios) | 96 / 129 | **74%** |
| `state/` (BLoCs) | 141 / 164 | **86%** |
| **Camadas-alvo (total)** | **444 / 551** | **81%** |
| `platform/` | 0 / 27 | — (Platform Channel, testado via mocks) |
| `presentation/` | 53 / 784 | — (UI, testada via widget test) |
| **Global** | **523 / 1405** | **37%** |

> A cobertura global é puxada para baixo pela camada de apresentação (screens ~7%), que exige testes de widget completos para subir. As camadas de domínio, dados e estado — alvo do requisito de ≥ 70% — ficaram em **81%**.

---

## Arquitetura

```
lib/
  core/           # Utilitários transversais (logger, formatters)
  domain/         # Entidades, Enums, Repositórios abstratos, UseCases
  data/           # DAOs SQLite, implementações concretas dos repositórios
  platform/       # Adaptadores Dart para Platform Channels
  state/          # BLoCs (catalog, cart, order, sync, dashboard)
  presentation/   # Screens e Widgets Flutter

android/app/src/main/java/com/company/smartpos/
  MainActivity.java
  terminal/
    TerminalChannelHandler.java
    PaymentService.java
    PrintService.java
    ConnectivityService.java
    RefundService.java
```

### Fluxo de pagamento

```
Catálogo → Carrinho → [Pagar com Cartão]
                             │
                    requestCardPayment()
                    (Platform Channel)
                             │
              ┌──────────────┼──────────────┐
           APPROVED       DECLINED        TIMEOUT
              │               │               │
            PAID           FAILED          PENDING
           + print                        + SyncTask
                                              │
                                       SyncBloc timer
                                       (15s interval)
                                              │
                                    ReprocessPendingUseCase
                                    (backoff: attempt × 5s)
                                              │
                                   checkConnectivity → ONLINE
                                              │
                                    requestCardPayment()
                                              │
                                     APPROVED → PAID
                                     DECLINED → FAILED
```

### Platform Channel

Canal: `com.company.smartpos/terminal`

| Método | Input | Output |
|--------|-------|--------|
| `checkConnectivity` | `{}` | `{ "network": "ONLINE\|OFFLINE" }` |
| `requestCardPayment` | `{ orderId, amountCents, timeoutMs, forceOutcome? }` | `{ "status": "APPROVED\|DECLINED\|TIMEOUT\|ERROR", "authCode"?, "message"? }` |
| `printReceipt` | `{ orderId, lines: [...] }` | `{ "status": "OK\|ERROR", "message"? }` |
| `requestRefund` | `{ orderId, amountCents }` | `{ "status": "APPROVED\|DECLINED\|ERROR", "refundAuthCode"?, "message"? }` |

`forceOutcome` permite forçar o resultado para testes: `APPROVED`, `DECLINED`, `TIMEOUT`, `RANDOM`.

### Fluxo de estorno

Pedidos com status `PAID` podem ser estornados a partir da tela de pagamento:

```
[Estornar pedido]
       │
  requestRefund()
  (Platform Channel)
       │
  ┌────┴────┐
APPROVED  DECLINED
   │          │
REFUNDED    PAID (inalterado — operador pode tentar novamente)
+ print
```

O estorno não tem TIMEOUT: o `RefundService` simula uma operação local de terminal com alta taxa de aprovação e retorno síncrono (APPROVED ou DECLINED). O `refundAuthCode` e a data do estorno são gravados no pedido; um comprovante de estorno é impresso via `printReceipt`.

---

## Decisões técnicas e trade-offs

### BLoC sobre Riverpod

Escolhemos `flutter_bloc` por ser explicitamente citado no desafio e por tornar o fluxo de eventos/estados auditável — ideal para um POS onde rastrear transições de estado é crítico.

### Repositório + DAO sobre ORM

Cada entidade tem um DAO puro (SQL manual) e um repositório que implementa a interface do domínio. Isso mantém o domínio completamente desacoplado do SQLite e facilita troca de banco ou mocking em testes.

### Timer no BLoC sobre Isolate

O desafio sugere "Isolate + Timer (simples)". Optamos por `Timer.periodic` dentro do `SyncBloc` (main isolate) porque os Platform Channels do Flutter só podem ser chamados da main isolate. Um Isolate real não teria acesso ao `MethodChannel`, tornando impossível chamar `requestCardPayment` de dentro dele. A abordagem com Timer é funcionalmente equivalente para este escopo.

### Backoff linear por tarefa, não por ciclo

O timer dispara a cada 15 segundos, mas cada `SyncTask` individual só é reprocessada quando `now >= lastAttemptAt + (attempt × 5s)`. Isso permite múltiplas tarefas com diferentes tempos de espera coexistindo na mesma fila.

### Thread separada para `requestCardPayment` (Java)

O `PaymentService.authorize()` chama `Thread.sleep(timeoutMs)` para simular timeout. Se executado na main thread do Android (onde `onMethodCall` roda por padrão), causaria ANR após ~5s. A solução foi mover a autorização para um `new Thread()` e postar o resultado de volta via `Handler(Looper.getMainLooper())`.

### Idempotência via `orderId`

O `orderId` (UUID gerado no `PlaceOrderUseCase`) é usado como chave lógica em todas as chamadas de `requestCardPayment`. Reprocessar o mesmo pedido nunca cria um novo — o Java recebe o mesmo `orderId` e o retorno APPROVED atualiza o pedido existente.

### Logs estruturados via `dart:developer`

Os eventos de pagamento e reprocessamento emitem JSON via `dart.developer.log()`, visíveis no DevTools ou logcat:

```json
{
  "ts": "2026-01-06T17:00:00.000Z",
  "event": "payment_request",
  "orderId": "abc-123",
  "amountCents": 1100,
  "attempt": 1,
  "outcome": "TIMEOUT",
  "latencyMs": 15042
}
```

# Reino Goblin — diagnóstico remoto privado / staging

**STATUS: protótipo local; não implantado.** Nenhum banco ou Worker foi criado.
Não usar os projetos Pix Notify, Aluga Energia, Nexo ou quaisquer bancos de restaurantes.

## Escolha da infraestrutura

- Supabase conectado: organização Free, dois projetos ativos sem relação com o
  jogo, um projeto pausado. Não restaurar, misturar nem criar recurso cobrado.
- Cloudflare: conta conectada, seis bancos D1 existentes e oito Workers,
  principalmente serviço de restaurante e Pix. D1 listado soma cerca de 1 MiB
  de armazenamento. O conector não tem Billing Read: as consultas de assinatura
  e uso devolvem 403. “default_usage_model: standard” não prova plano Free.
  A cota diária compartilhada efetivamente disponível ainda não está confirmada.
- Preferência se plano/cota forem confirmados: banco **novo dedicado**
  `reino-goblin-diagnostics` e Worker novo, sem vínculo a outros bancos.
  O usuário não autorizou nenhuma despesa. Se não há margem comprovada, não
  implantar. Se a cota for compartilhada com pedidos/Pix, proteger estes primeiro.
- Documentação oficial:
  - https://developers.cloudflare.com/d1/platform/pricing/
  - https://developers.cloudflare.com/workers/platform/pricing/
  - https://developers.cloudflare.com/d1/sql-api/sql-statements/
  - https://developers.cloudflare.com/d1/worker-api/prepared-statements/
  D1 Free, segundo a documentação consultada: 10 bancos, 5 milhões de linhas
  lidas/dia, 100 mil escritas/dia, 5 GB total. Cotas são por conta.
  Não confundir esses valores com a disponibilidade real desta conta.

## Cliente/contrato

- Opt-in independente em cada PC, padrão desligado. O log local existente
  permanece; envio remoto é tentativa de fundo, sem bloquear o jogo.
- HTTPS **POST** `/v1/ingest` sem query/userinfo, sem redirecionamento.
  `Authorization: Bearer v1.<nonce 64 hex>.<assinatura HMAC 64 hex>`.
  Token opaco e revogável por instalação, **não** é uma chave global.
- Envelope schema 1: `install_id` e `batch_id` de 32 hex aleatórios,
  `game_version`, `os`, `os_version`, `device_model` (somente modelo físico),
  `cpu`, `cpu_threads`, `gpu`, `ram_mb`, `rendering_method`, `samples`.
  A whitelist completa e enums estão no `worker.mjs` e na fixture.
- Samples incluem timestamp UTC, summary/spike, modo solo/host/guest/connecting,
  UI, p50/p95/max frames, física p95, spikes, draw calls, chunks, mesh, fila,
  drops, mobs, players, água, fase governada e fase ms.
- Não enviar nome de pessoa/jogador/PC, conta, IP, MAC, serial, UUID de hardware,
  coordenadas, mundo/semente, arquivo, caminho, chat, CSV inteiro, log cru,
  conteúdo de inventário, token na URL, nomes de restaurantes ou dados de pedidos.
  Identificador de instalação é aleatório e independente da identidade LAN.
  A infraestrutura de transporte naturalmente observa o IP de conexão, mas
  o Worker não o lê, guarda ou retorna; observability do Worker desligado.
- Limites: 16 KiB corpo, 1–12 samples/batch, 60s mínimo no servidor, 120s normal
  no cliente; 300 batches/instalação/dia, 1.000 globais/dia UTC; até 8 instalações
  ativas. Timestamp online só últimos 10 minutos e até 2 minutos de avanço.
  Cliente mantém buffer limitado e descarta online o que envelhecer; o CSV local
  não é apagado. Retry do mesmo batch ID em falhas transitórias, backoff 429/503;
  401 desativa envio/token local. 202 aceito, 200 idempotente, 400 inválido,
  413 grande, 415 conteúdo não JSON, 429 limitado, 503 indisponível.
- Cada accepted batch é uma linha JSON estritamente validada. Contadores e
  inserção atômicos no SQLite, replays não duplicam. A assinatura rejeita
  requisições forjadas antes de consultar o D1. Mesmo HMAC válido deve ter hash
  correspondente e instalação não revogada.
- Retenção de dados: 7 dias desde recebimento. Cron diário 03:15 UTC; apaga
  até 2.000 batches por execução (limite global diário 1.000), mais cotas
  antigas e instalações previamente revogadas sem dados. Pode haver até cerca
  de 24h de janela de limpeza; configurar/validar Cron antes de ativar.
- Máximo teórico de armazenamento de payloads ~115 MB (16KiB × 1000/dia × 7)
  mais metadados/índices. Típico 3 PCs × 4h × 30 batches/h = 360 batches/dia.
  Limite conservador de aproximadamente 4 escritas por lote (dados, índice,
  instalação e contador), mais 2 por exclusão na retenção; métricas reais D1
  podem variar e devem ser monitoradas. Cota Worker e D1 compartilhada: mesmo
  endpoint dedicado não garante isolamento de billing/limites. Ataque volumétrico
  ainda consome requisições Worker, embora token inválido não consulte DB.

## Ativação exclusivamente após aprovação de plano/cota

1. Confirmar plano atual para Workers e D1 e uso diário dos apps ativos;
   acesso Billing Read ou inspeção pelo titular. Não habilitar planos/add-ons
   pagos. Se não existir espaço seguro, manter só diagnóstico local.
2. Criar **somente** novo banco dedicado e aplicar `schema.sql`. Verificar
   esquema, integridade/constraints, cron, binding D1 e limites. Nunca usar
   ID de banco existente. Copiar `wrangler.example.toml` para configuração
   de staging/deploy aprovada e preencher ID desse banco novo.
3. Em computador autorizado, criar pasta privada nova fora do repositório:
   `node provision.mjs key /CAMINHO/privado/chave-diagnostico`.
   O utilitário gera segredo HMAC de 256 bits em arquivo 0600, sem imprimi-lo.
   Inserir o valor **somente** no segredo Worker `DIAGNOSTICS_SIGNING_KEY` por
   canal seguro. Não colocar em [vars], GitHub, chat, jogo/ZIP ou logs.
4. Implantar Worker isolado com observability desativado, Cron configurado,
   HTTPS public ingress somente POST. Testar GET/HEAD, token inválido, quotas,
   retenção e acesso D1 via conector antes de autorizar pares reais. Sem CORS
   público; cliente Godot é aplicativo nativo.
5. Para cada PC onde Cleber optou por envio, executar offline:
   `node provision.mjs pair /CAMINHO/privado/par-pc /CAMINHO/privado/chave-diagnostico/signing.key https://HOST/v1/ingest [install_id_32_hex]`.
   Aplicar `enrollment.sql` pelo conector SQL autorizado do novo D1; contém
   apenas ID e SHA-256 do token, não o token. Entregar `pairing.json` (token
   de uso exclusivo desse PC) por canal local autorizado e privado; nunca
   anexar ao repositório ou enviar em texto aberto. O jogo deve manter a
   credencial local oculta na interface; acesso de gravação somente ao usuário.
   O token é upload-only, não permite leitura. Após provisionar, apagar
   cópias intermediárias desnecessárias e proteger o segredo.
6. Ativar no jogo somente depois de confirmar conexão de aquele PC
   (opt-in explícito). Desativar e revogar individualmente quando solicitado:
   `UPDATE installs SET revoked_at=unixepoch() WHERE install_id=?`
   com parâmetro autenticado. Revogar não apaga outras instalações. Para
   remover imediatamente os dados desse PC, usuário deve pedir explicitamente:
   `DELETE FROM batches WHERE install_id=?` em transação autorizada.
   Se segredo global vazar, pausar ingestão e rotacioná-lo; reinscrever pares.

### Consulta privada por conector D1, nunca por rota pública
```sql
SELECT received_at, version, install_id,
       json_extract(hardware_json,'$.device_model') AS modelo,
       json_extract(hardware_json,'$.gpu') AS gpu,
       json_extract(s.value,'$.timestamp_utc') AS timestamp_utc,
       json_extract(s.value,'$.mode') AS modo,
       json_extract(s.value,'$.ui') AS tela,
       json_extract(s.value,'$.frame_max_ms') AS frame_max_ms,
       json_extract(s.value,'$.frame_p95_ms') AS frame_p95_ms,
       json_extract(s.value,'$.phase') AS etapa,
       json_extract(s.value,'$.phase_ms') AS etapa_ms
FROM batches AS b, json_each(b.samples_json) AS s
WHERE b.received_at >= unixepoch()-3600
ORDER BY frame_max_ms DESC LIMIT 30;
```

O conector usa a conta privada autorizada; nenhuma chave D1 está no jogo.
Não ler todo banco por rotina: filtrar por última hora/instalação e limitar.
Em caso de falha ou crescimento, revogar/pausar telemetria sem interferir no jogo
ou nos apps de entrega/Pix.

## Testes locais

`node --test test_worker.mjs` (Node 24, SQLite real em memória; adaptador
D1 simulado, sem conta remota). Valida entrada HTTP upload-only, HMAC antes
da DB, revogação e separação de instalações, payload/size/timestamp/schema,
concorrência/idempotência e quotas, limpeza, erro genérico e contrato cliente.
Não prova implantação real Cloudflare, cota/billing da conta, Cron em produção
nem conectividade por aparelhos físicos. A implantação não foi autorizada
nesta etapa.

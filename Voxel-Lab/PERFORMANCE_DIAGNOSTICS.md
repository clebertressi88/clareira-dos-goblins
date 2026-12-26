# Diagnóstico local de desempenho

## Como usar

1. Salve e atualize o jogo de todos os computadores para a mesma versão que inclua este recurso.
2. Abra o menu com **Esc** e clique em **Diagnóstico: desligado** para ligar. O botão muda para **Diagnóstico: ligado**.
3. Jogue normalmente (inclusive LAN e baús). Não é preciso fotografar a tela quando o FPS cair.
4. Para encerrar a captura, volte ao menu e clique novamente no botão. Ao fechar o jogo, o intervalo parcial também é salvo.
5. Os arquivos são **performance.csv** e **performance.previous.csv**, na pasta de dados do jogo. No Windows, normalmente:
   `%APPDATA%\Godot\app_userdata\Clareira - Laboratorio Voxel\`.
   Passe o mouse sobre o botão para ver o ID completo e o caminho exato. Clique em **Arquivos de diagnóstico** para abrir a pasta e copiar o ID e os caminhos dos dois CSVs. Envie o arquivo apenas se quiser que ele seja analisado.

Cada perfil local do jogo recebe um ID aleatório de 32 dígitos hexadecimais no primeiro uso. Ele é salvo em `diagnostic_installation.id`, separado do perfil LAN, e permanece igual após fechar, reabrir ou atualizar. Duas instalações com pastas de dados independentes recebem IDs diferentes; uma cópia do mesmo perfil preserva seu ID. O ID e um caminho são exibidos no menu. Nenhum serial, MAC, nome do computador, identificação de conta ou ID do sistema é consultado.

O recurso começa desligado em cada processo do jogo, não exige rede nem instala serviços. Ao trocar de mundo no mesmo processo, mantém o diagnóstico ligado. Também pode ser ativado no lançamento com o argumento `--perf-log`.

## O que registra

- Somente quando o diagnóstico é ligado: modelo do aparelho informado pela API do sistema (ou indicação de indisponibilidade), CPU, threads disponíveis, adaptador gráfico, RAM física em MiB (zero quando indisponível), sistema/versão, método de renderização e versão do jogo. O ambiente headless não informa GPU. Cada linha contém também ID local e data/hora UTC. Essas colunas são anexadas às anteriores; os CSVs antigos continuam legíveis pelo cabeçalho próprio. Não há envio online nesta versão.
- Um resumo por segundo, com intervalo real entre callbacks de quadro, FPS, p50/p95/máximo de frame, número de frames com 50 ms ou mais e até 24 eventos individuais por segundo. A contagem e o máximo englobam todos os eventos, mesmo além da lista. O evento tem deslocamento dentro do intervalo, duração, estado de UI/modo/movimento anterior e posterior.
- p50/p95/máximo do tempo de execução do script de física (não o delta simulado); também um retrato de tempo de processamento/física do motor.
- Contagem de chamadas de desenho, objetos, primitivas, setores, fila de setores, gotas de itens, gotas visíveis, mobs, jogadores, água, culturas, baús animados e fornalhas; janela focada.
- Para cada fase instrumentada: quantidade de chamadas, soma e pico em ms. Fases: streaming e fatias, malha completa e finalização/colisão, água, HUD, inventário, armazenamento, mobs/goblin, drops, loop LAN, física dos mobs LAN, drops LAN e salvamento local/LAN.
- As fases podem ser aninhadas (por exemplo, construção de malha dentro de streaming, salvamento dentro do loop LAN). **Não somar todas** para estimar um frame. Tempo total da tarefa de malha pode envolver várias fatias; `mesh_commit_max_ms` isola o trecho síncrono final.
- CSV de tamanho limitado: dois arquivos de até ~512 KiB cada, rotacionados localmente. Sem nome, endereço IP, coordenadas, semente, chat, comandos, inventário ou conteúdo do mundo. Nenhuma transmissão automática.
- Até 2.048 tempos amostrais por intervalo (contagem de frames e máximo continuam completos) e anel de quatro resumos recentes. A gravação acontece no intervalo de um segundo, não em cada frame lento; flush no máximo a cada cinco amostras e ao terminar.

## Critérios de interpretação

- 60 FPS: cerca de 16,7 ms/frame; 14 FPS equivale a ~71 ms, 10 FPS a 100 ms. Média boa não exclui travadas isoladas.
- Se o máximo da física/loop LAN é baixo, mas os frames e draw calls sobem com baú/inventário: investigar interface e renderização. GPU/driver e modo de tela também são hipóteses; não medir GPU pelo tempo do script.
- Se `mesh_commit`, `stream_slice` ou `stream` têm picos juntos com os frames: verificar geração/finalização de malha, colisão trimesh e orçamento por frame. Se `water`, `drops`, `mobs` ou `lan_save` têm picos: verificar respectivamente água, entidades, AI ou gravação do host.
- Comparar o CSV do anfitrião e de cada convidado; se só o host sofre, examinar o trabalho adicional de autoridade. Se todos sofrem simultaneamente, confrontar estado do mundo e mensagens LAN; se só uma máquina, investigar recursos/driver/temperatura locais.

## Auditoria da versão 0.1.85

Foi conferida a fonte da branch antiga 0.1.85. O HUD exibia FPS, draw calls e último tempo de malha, mas não guardava histórico de picos. O relato de 124 chamadas de desenho com o baú fechado versus 871 aberto (~7x), com 60 para 54 FPS, aponta custo de UI; não comprova que ele sozinho cause 10–14 FPS. O sistema cria/reconstrói setores (inclusive abertura/fechamento de tampas de baús), calcula malhas por fatias mas finaliza geometria e colisão no thread principal. No LAN o host ainda processa entidades, água, drops, atualizações de pose e persiste JSON a cada cinco segundos. São hipóteses que o CSV permite separar, não diagnósticos definitivos do hardware.

## Verificação em laboratório

Godot em modo headless (sem renderização gráfica real; draw calls igual a zero), testando o fluxo real solo e ENet com três jogadores:
- O teste introduziu atraso de 85 ms junto de duas reconstruções de setor e abriu baú. O CSV registrou um frame de ~178 ms, duas tarefas de malha (máximo ~43 ms), finalização/colisão ~2,3 ms e UI de baú ~3,3 ms, naquele ambiente.
- Host e convidado registraram três jogadores. O save real do host apareceu em ~6,6 ms durante o teste. Não extrapolar esses tempos para o notebook do usuário.
- Microbenchmark sintético de três chamadas de registro (frame, física e fase): cerca de 1,2 µs por iteração, sem gravação em disco no laço, na máquina de laboratório.
- Testes automatizados `res://test_performance_identity.gd` (identidade, perfis distintos, metadados/opt-out/rotação) e `res://test_performance_log.gd`: opt-in, percentis, contagem dos spikes, privacidade, rotação, menu, baú, rebuild e LAN.

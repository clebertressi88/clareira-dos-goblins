# Gravidade da areia — candidato independente .85

**Não publicado.** Patch sobre snapshot da integração .84, sem modificar geração de terreno/perfis/nomes de arquivos de save/itens/estoque. O responsável da release decide a versão/protocólo final depois de integrar as demais mudanças. Este patch sobe o protocolo candidato de 19 para 20 porque o movimento de areia tem um RPC confiável novo.

## Regra de jogo

- Se a areia tem uma célula de ar/água livre abaixo, ela desce verticalmente até o primeiro apoio; em pilha, assenta de baixo para cima. Só o host LAN (ou solo local) decide. A transação define origem AIR e destino SAND simultaneamente, sem invocar quebra, drop, coleta ou estoque. Um pacote confiável contém as duas posições; o convidado não envia pedidos de gravidade.
- Antes da transação, todos os voxels do caminho vertical passam na validação de corpo dos jogadores (inclui poses recentes e movimento estimado de participantes remotos) e criaturas. Se houver alguém na trajetória, a areia espera e tenta novamente; não enterra nem empurra ninguém. Cultivos/mudas na célula de destino também são protegidos. Estruturas ou outros blocos não são destruídos pela queda.
- A água natural não é removida: o sólido desloca temporariamente o líquido, e uma retirada posterior volta a abrir a fonte conforme as regras atuais. Se o destino for exatamente uma fonte personalizada criada por balde, a queda espera em vez de destruir essa fonte. Não há mudança nas regras/durabilidade dos baldes.
- Visual: cubo de areia com a textura existente, animado até destino. A malha do bloco final fica temporariamente oculta, mas tem uma colisão AABB separada enquanto o cubo cai (a física e a célula lógica final já existem). Ao terminar, a malha real substitui o cubo e o collider temporário. Visual não é item, não tem coleta, e não aplica dano. Se o setor sai de memória ou o bloco é minerado, a animação termina sem alterar a lógica.
- O checkpoint nunca contém uma metade de transação, um item flutuante ou a animação. Durante uma pilha longa, os movimentos já confirmados são salvos e a parte ainda no lugar original é redescoberta de modo determinístico a partir das edições AIR/SAND após reiniciar. Não introduz um novo campo de save; mundos anteriores continuam legíveis. Se a capacidade de edições ou o salvamento do host falha, a areia espera.

## Orçamento e limites

Fila de colunas deduplicada por setor (até 20.000 colunas, de acordo com o limite de edições do host), varredura de recuperação de 24 edições por tick, máximo 1 movimentação/reconstrução por 100 ms e máximo 1 revelação visual de malha por frame. No máximo oito cubos/colliders transitórios. Só colunas em setores realmente ativos avançam: os chunks já carregados e vizinhança imediata dos participantes LAN. Não gera malha remota exclusivamente por gravidade. A recuperação de uma edição distante permanece indexada até a região ficar ativa.

Benchmark headless local: seis blocos em três setores carregados. Antes de reduzir o orçamento a um movimento/revelação, picos de 112,9 ms / 83,2 ms. Após a redução, 51,3 ms / 29,2 ms na execução medida, todos seis blocos assentados e fila/visuais vazios. São picos de reconstrução CPU no laboratório, não FPS nem benchmark de GPU ou notebook Windows. Ainda pode haver pico ao reconstruir as duas malhas limítrofes ou água. Uma eventual otimização maior deve dividir reconstrução de chunks em fatias e preservar colisão antes da publicação.

## Validação isolada

- `test_sand_gravity.gd -- initial` e `-- resume` no mesmo perfil de dados temporário: pilha, guarda de corpo, raycast no collider temporário, save a meio da animação, recuperação do restante após reinício, fonte natural reaparecendo, fonte de balde preservada, cultivos e estoque.
- `test_lan_sand_gravity.gd`: host `-- --lan-host-vilas 127.0.0.1 initial`; espere `SAND LAN HOST READY`; dois convidados com perfis separados `-- --lan-join 127.0.0.1 initial guard` e `-- --lan-join 127.0.0.1 initial other`. Repetir `resume` nos mesmos três perfis. Confere corrida no suporte (somente um drop de terra), guarda remota, assentamento atômico recebido pelos dois, save durante efeito visual, água e ausência de drops/estoque de areia, reinício do host e reconexão.
- `test_sand_budget.gd`: seis blocos em três setores; mede picos de processamento e revela limite de nós/estado.
- Regressões `test_bucket_solo.gd` e `test_voxel.gd` passaram também depois da mudança para orçamento menor.

Todos os testes devem ser executados em dados temporários (XDG_DATA_HOME ou APPDATA isolados), sem acessar mundos reais. Este patch não altera o atualizador, marca da versão, publicação ou compilação da .84/.83.

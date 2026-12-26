# Reino Goblin — identidade visual

Marca vetorial original deste projeto Voxel-Lab. O emblema do goblin com
coroa facetada e silhueta de orelhas tem contraste de luminosidade e
contornos legíveis mesmo sem distinguir cores.

- `reino-goblin.svg` — matriz vetorial editável.
- `reino-goblin.png` — ícone geral 512 × 512, fundo transparente.
- `reino-goblin.ico` — seis resoluções exatas: 16, 32, 48, 64, 128 e 256 px.

O nome do executável, diretório de saves, ZIP e manifesto do atualizador
continuam iguais. Apenas o projeto Voxel-Lab recebe estes recursos, não a
Clareira dos Goblins original. O PNG também é a origem do ícone geral para
eventuais exportações em outras plataformas; não foi criado um novo perfil
Android.

Godot 4.5+ modifica os recursos PE nativamente, sem rcedit:
https://godotengine.org/article/dev-snapshot-godot-4-5-beta-1/

Antes do export, testar os assets e o parser com
`godot --headless --path Voxel-Lab --script res://test_brand_icon.gd`.
Após exportar o EXE Windows, ler os recursos sem executar o binário:
`godot --headless --path Voxel-Lab --script res://verify_windows_icon.gd -- caminho/do/Clareira-Voxel-Lab.exe`.
O teste compara pixels decodificados de todos os seis tamanhos do grupo
de ícones padrão do executável. Só gerar o ZIP/hash após o marcador
`WINDOWS ICON PE OK`.

Atalhos sem IconLocation personalizada herdarão o ícone do executável.
Um atalho com imagem fixada manualmente não é reescrito pelo jogo;
o Windows também pode conservar o ícone antigo em cache temporariamente.

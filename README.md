# rx6h

Camada própria sobre o dArkOS (imagem RG351MP, repositório christianhaitian/dArkOS) para o GameConsole RX6H
(RK3326, 1 GB, tela 640x480). Tudo é empacotado em `.deb` com nome `rx-*`; os pacotes do dArkOS não são alterados.

## Pacotes

| Pacote | O que instala |
|---|---|
| `rx-update` | Atualizador (`/usr/local/bin/rx-update`), atalho **Opções › Atualizar-Sistema**, chave pública e o serviço `rx-ganchos` |
| `rx-tema` | Tema **XMB** em `/usr/bin/emulationstation/themes/` e a animação de boot (`rx6h-bootanim`) |
| `rx-desempenho` | Perfil de CPU padrão por sistema: `performance` nos pesados, `ondemand` nos de 8 bits; nunca sobrescreve escolha feita no menu |
| `rx-filtros` | Grade de LCD (`zfast-lcd`) nos portáteis e linhas de TV (`zfast-crt`) nos de mesa, por núcleo e pasta; liga/desliga em **Opções › Filtros-de-Tela**; filtro salvo pelo usuário nunca é tocado |
| `rx-continuar` | Save automático do RetroArch ao sair/abrir e EmulationStation abrindo em "Jogados recentemente"; aplicado uma vez só |

## Estrutura

| Pasta | O que é |
|---|---|
| `pacotes/<nome>/` | Fonte de cada pacote (`DEBIAN/control` + arquivos na posição final) |
| `ferramentas/gerar-atualizacao.sh` | Gera e assina `dist/rx-<versão>.rxu` com todos os pacotes |
| `ferramentas/instalar-no-cartao.sh` | Instala um `.rxu` direto na ROOTFS do cartão, pelo PC (primeira instalação ou recuperação) |
| `testes/testar-rx-update.sh` | Testa tudo numa raiz falsa com o dpkg real (via fakeroot) |
| `pc/` | Coisas do PC, como a regra do modem que vira só leitor de SD |

## Atualizar o aparelho

- **Pela internet:** Opções › Atualizar-Sistema › Buscar na internet. Baixa `rx-ultima.rxu` da última Release deste repositório.
- **Pelo cartão:** copie o `.rxu` para a pasta `update/` da partição EASYROMS (dá pelo celular) e use Instalar do cartão.
- **Pelo terminal:** `rx-update baixar`, `rx-update aplicar`, `rx-update status`, `rx-update voltar`.

## Regras do .rxu

- `manifesto` (`formato=1`, `versao=AAAA.MM.DD[.N]`), `SHA256SUMS` (manifesto + pacotes), `SHA256SUMS.sig` e `pacotes/*.deb`.
- A assinatura é conferida com a chave instalada no aparelho; a chave privada fica fora do repositório (`~/.rx6h-chave`).
- Só aceita pacotes `rx-*`, e só versão mais nova (a não ser com `--forcar`).
- Se o `dpkg` falhar no meio, volta sozinho aos pacotes anteriores (guardados em `/var/lib/rx-update/cache`).
- Ajustes que mexem em configurações (`/usr/share/rx-update/ganchos.d`) rodam com o EmulationStation parado: no boot e ao sair do menu.
- ROMs, saves e capas nunca entram num pacote.

## Publicar uma versão

```bash
ferramentas/gerar-atualizacao.sh 2026.12.10.2
cp dist/rx-2026.12.10.2.rxu dist/rx-ultima.rxu
gh release create v2026.12.10.2 dist/rx-2026.12.10.2.rxu dist/rx-ultima.rxu
```

## Pendente

- Confirmar no aparelho que o EmulationStation lista o tema da pasta dele; depois apagar a cópia antiga em `/roms/themes/es-theme-xmb`.
- Confirmar que as chaves `<sistema>.governor` são as que o menu do EmulationStation usa.
- Confirmar no aparelho que `StartupSystem=recent` abre na lista de jogados recentemente.

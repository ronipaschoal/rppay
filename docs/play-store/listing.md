# Ficha da loja (Google Play) — rascunho

Textos para colar no Play Console (**Crescer → Presença na loja → Ficha principal da loja**), em português (Brasil).

## Dados do app

| Campo | Valor |
| --- | --- |
| Nome do app (até 30) | `RP Pay` |
| ID do aplicativo | `br.com.ronipaschoal.rppay` (flavor `prod`) |
| Tipo | App |
| Gratuito ou pago | Gratuito (sem compras no app, sem anúncios) |
| Categoria sugerida | **Finanças** (alternativa: **Educação**, se a revisão estranhar um app de finanças de demonstração) |
| Tags sugeridas | Finanças pessoais, Carteira digital |
| E-mail de contato | `contato@ronipaschoal.com.br` |
| Site | `https://rppay.ronipaschoal.com.br` |
| Política de privacidade | `https://rppay.ronipaschoal.com.br/privacy.html` |
| Exclusão de conta (URL) | `https://rppay.ronipaschoal.com.br/delete-account.html` |

## Descrição curta (até 80 caracteres)

```text
Banco digital de demonstração: depósito e Pix simulados, sem dinheiro real
```

(74 caracteres. Alternativa mais curta: `App de portfólio que simula um banco digital. Nenhum dinheiro real.` — 67.)

## Descrição completa (até 4000 caracteres)

```text
RP Pay é um app de DEMONSTRAÇÃO, criado como projeto de portfólio para estudo de Flutter. Ele simula a experiência de um banco digital, mas NENHUM DINHEIRO REAL É MOVIMENTADO: não há conta bancária de verdade, cartão, cobrança ou integração com bancos.

O "Pix (simulado)" do app NÃO tem integração com o Pix real do Banco Central. Ele só imita o fluxo de envio: o valor sai do saldo fictício da sua conta de demonstração e ninguém recebe nada.

O que você pode testar:

• Cadastro e login com e-mail e senha
• Saldo fictício (toda conta começa com R$ 0,00), com opção de esconder o valor
• Depósito simulado: adiciona saldo de mentira à sua conta de demonstração
• Pix (simulado) por chave (CPF, CNPJ, e-mail, celular ou chave aleatória), com validação da chave e confirmação pela senha da conta
• Comprovante de cada operação e extrato com as mais recentes primeiro
• Menus e itens do menu lateral carregados de uma API própria, que mudam sem atualizar o app
• Funciona com o último menu salvo mesmo sem internet

Privacidade:

• Coletamos apenas nome, e-mail e senha (guardada só como hash) para a conta, as transações simuladas e o endereço IP de forma temporária para limitar tentativas de login.
• Nada é vendido nem compartilhado com terceiros. Sem anúncios e sem analytics.
• Você pode excluir sua conta e todos os seus dados a qualquer momento, no próprio app (Menu → Excluir conta).

Sobre o projeto:

O RP Pay é um laboratório pessoal de arquitetura (Feature-First, Cubit/BLoC, princípios SOLID), testes automatizados e uso de inteligência artificial no desenvolvimento. O código-fonte é aberto no GitHub (github.com/ronipaschoal/rppay).

Este app não é um banco, não é instituição de pagamento e não tem relação com o Banco Central do Brasil ou com o Pix. Não informe dados bancários reais.

Dúvidas ou exclusão de dados: contato@ronipaschoal.com.br
```

(cerca de 1.860 caracteres)

## Recursos gráficos

| Item | Tamanho | Onde |
| --- | --- | --- |
| Ícone | 512×512 PNG (32 bits) | gerar de `assets/icon/icon.png`: `sips -z 512 512 assets/icon/icon.png --out docs/play-store/icon-512.png` |
| Imagem de destaque | 1024×500 PNG/JPG | a criar (logo + "App de demonstração") |
| Capturas de tela (celular) | 2 a 8, 1080×1920 | [`screenshots/`](screenshots/) |

## Notas para a revisão (App access)

O app exige login. Em **Conteúdo do app → Acesso ao app**, informe uma conta de teste criada por você (ver [checklist](checklist.md)), por exemplo:

```text
Usuário: <e-mail da conta de teste>
Senha: <senha da conta de teste>
Instruções: app de demonstração, sem dinheiro real. Use "Depositar" na tela inicial para criar saldo fictício e "Pix (simulado)" para testar o envio (qualquer chave válida, ex.: e-mail fulano@example.com). Exclusão de conta: Menu → Excluir conta.
```

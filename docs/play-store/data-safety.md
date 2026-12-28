# Segurança dos dados (Data safety) — respostas sugeridas

Baseadas no que o app e a [`rppay_api`](https://github.com/ronipaschoal/rppay_api) realmente fazem (Play Console → **Conteúdo do app → Segurança dos dados**). Revise se o app mudar.

## Visão geral

| Pergunta | Resposta |
| --- | --- |
| O app coleta ou compartilha algum dos tipos de dados obrigatórios? | **Sim** |
| Todos os dados coletados são criptografados em trânsito? | **Sim** (só HTTPS: `api.rppay.ronipaschoal.com.br`, com HSTS) |
| Você oferece uma forma de os usuários pedirem a exclusão dos dados? | **Sim** — no app (Menu → Excluir conta, `DELETE /auth/me`) e por e-mail; URL: `https://rppay.ronipaschoal.com.br/delete-account.html` |
| Compartilhamento com terceiros | **Nenhum** (sem SDKs de analytics, anúncios ou crash reporting) |

## Tipos de dados coletados

| Categoria → tipo | Coletado | Compartilhado | Opcional? | Finalidade | Observação |
| --- | --- | --- | --- | --- | --- |
| Informações pessoais → **Nome** | Sim | Não | Obrigatório | Funcionalidade do app, Gerenciamento da conta | Nome do cadastro, mostrado no menu |
| Informações pessoais → **Endereço de e-mail** | Sim | Não | Obrigatório | Funcionalidade do app, Gerenciamento da conta | Login |
| Informações financeiras → **Outras informações financeiras** | Sim | Não | Obrigatório | Funcionalidade do app | Saldo e transações **simuladas** (depósitos e Pix fictícios: valor, chave Pix digitada, descrição). Nenhum dado bancário ou de cartão real |
| Identificadores do dispositivo ou outros IDs → **Outros IDs** | Não* | — | — | — | *O IP é usado só para limitar tentativas de login/cadastro (antiabuso), em contadores que expiram em até 1 hora e não ficam ligados à conta. Pela definição do Google, dados processados de forma temporária para segurança/prevenção de fraude podem ser declarados como **não coletados**; se preferir ser conservador, marque "Outros IDs" com finalidade "Prevenção de fraudes, segurança e conformidade" |

Não coletados: localização, contatos, fotos/vídeos, arquivos, áudio, mensagens, calendário, histórico de navegação, informações de pagamento reais (cartão, conta bancária), saúde, IDs de publicidade, diagnósticos/crash logs, atividade no app para analytics.

## Para cada tipo coletado

* **Os dados são processados de forma temporária?** Não (ficam até a conta ser excluída).
* **Obrigatório ou opcional?** Obrigatório (sem conta o app não funciona).
* **Por que são coletados?** Funcionalidade do app; Gerenciamento da conta. **Não** marcar publicidade, analytics nem personalização.

## Senha

A senha **não** é um tipo de dado da lista do Google. Ela é enviada por HTTPS e guardada só como hash bcrypt; o token de sessão fica no armazenamento seguro do aparelho (Keystore do Android via `flutter_secure_storage`) e no servidor só como SHA-256.

## Segurança

* Criptografia em trânsito: **Sim**.
* Exclusão de dados: **Sim** — imediata e definitiva pelo app; por e-mail em até 7 dias.
* Revisão de segurança independente (MASA): **Não** (não é necessária).

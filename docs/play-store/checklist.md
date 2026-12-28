# Checklist de publicação no Google Play

Passos manuais (fora do código). Marque conforme for fazendo.

## 1. Conta de desenvolvedor

- [ ] Criar a conta no [Play Console](https://play.google.com/console) (taxa única de US$ 25), tipo **pessoal**.
- [ ] Verificar identidade (documento) e o e-mail de contato `contato@ronipaschoal.com.br` (criar a caixa/alias e vinculá-la à conta Google antes).
- [ ] Verificar o acesso a um aparelho Android real (o Console pede).

## 2. Antes do primeiro envio

- [ ] Fazer merge das PRs da API (`DELETE /auth/me`) e do app em `dev` → `main`, para a API de produção ter a exclusão de conta e o site publicar `privacy.html` e `delete-account.html`.
- [ ] Conferir no navegador: <https://rppay.ronipaschoal.com.br/privacy.html> e <https://rppay.ronipaschoal.com.br/delete-account.html>.
- [ ] No [admin](https://admin.rppay.ronipaschoal.com.br), renomear os itens de Pix vindos da API para "Pix (simulado)" (ver lista no PR do app) e publicar.
- [ ] Gerar a chave de upload (`keytool`, ver README → "Google Play release"), guardar backup da chave e das senhas.
- [ ] Criar os secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` no repositório `rppay` e rodar o workflow (manual ou push na `main`); baixar o artefato `rppay-prod-release-aab`.
- [ ] Ou gerar localmente com `android/key.properties`: `flutter build appbundle --release --flavor prod`.
- [ ] A cada novo envio, aumentar o número de build em `pubspec.yaml` (`version: 1.0.0+1` → `1.0.1+2`).

## 3. Criar o app no Console

- [ ] **Criar app**: nome "RP Pay", idioma padrão português (Brasil), App, Gratuito; aceitar as declarações.
- [ ] Ativar **Assinatura de apps do Google Play** (Play App Signing) no primeiro upload; a chave gerada vira só a chave de upload.

## 4. Conteúdo do app (Política → Conteúdo do app)

- [ ] **Política de privacidade**: `https://rppay.ronipaschoal.com.br/privacy.html`.
- [ ] **Acesso ao app**: "Todas ou algumas funcionalidades são restritas" → informar credenciais de teste. **Criar você mesmo uma conta de revisão** no app de produção (ex.: `revisao.rppay@...` com uma senha forte só para isso), fazer um depósito simulado para ela ter saldo, e colar e-mail/senha + instruções (texto pronto em [listing.md](listing.md#notas-para-a-revisão-app-access)). Não reutilize a sua conta pessoal.
- [ ] **Anúncios**: não contém anúncios.
- [ ] **Classificação de conteúdo**: preencher o questionário IARC (categoria "Utilitários/Produtividade/Outro"; sem violência, sem conteúdo gerado por usuários público, sem compras). Esperado: Livre.
- [ ] **Público-alvo**: 18+ (ou 13+); o app não é direcionado a crianças.
- [ ] **Segurança dos dados**: respostas em [data-safety.md](data-safety.md).
- [ ] **Exclusão de conta**: informar `https://rppay.ronipaschoal.com.br/delete-account.html` e que a exclusão também é feita no app.
- [ ] **Recursos financeiros** (Financial features): declarar que o app **não oferece** serviços financeiros reais. Se o formulário exigir escolher algo, marcar a opção mais próxima de "Outro"/"Nenhum" e explicar: "App de demonstração (portfólio). Saldo, depósito e Pix são simulados; nenhum dinheiro real é movimentado e não há integração com bancos ou com o Pix do Banco Central." Não marcar empréstimos, pagamentos reais, carteira digital real nem criptomoedas.
- [ ] **App governamental**: não. **Notícias**: não. **COVID**: não. **Saúde**: não.
- [ ] **Permissões sensíveis**: nenhuma (só `INTERNET`).

## 5. Ficha da loja

- [ ] Descrição curta e completa, categoria, contato: [listing.md](listing.md).
- [ ] Ícone 512×512, imagem de destaque 1024×500, 2–8 capturas de tela de celular ([screenshots/](screenshots/)).
- [ ] Revisar que todos os textos e imagens dizem "Pix (simulado)" e "demonstração", e que nada imita a marca de um banco real ou do Banco Central.

## 6. Teste fechado obrigatório (contas pessoais novas)

Contas pessoais criadas depois de 13/11/2023 só podem pedir **Produção** depois de um teste fechado com **pelo menos 12 testadores inscritos por 14 dias seguidos**.

- [ ] Criar a faixa **Teste fechado**, enviar o AAB e uma lista de e-mails (Google Groups ou lista no Console) com 12+ pessoas.
- [ ] Mandar o link de inscrição; cada testador precisa aceitar e instalar pela Play Store (e de preferência usar o app algumas vezes).
- [ ] Manter os 12+ inscritos por 14 dias; corrigir o que aparecer e subir novas versões (build maior).
- [ ] Depois dos 14 dias, **Solicitar acesso à produção** e responder o questionário sobre o teste.
- [ ] Enviar para **Produção** (lançamento gradual opcional) e aguardar a revisão (pode levar dias).

## 7. Depois da publicação

- [ ] Responder e-mails de exclusão de conta enviados para `contato@ronipaschoal.com.br` em até 7 dias (a exclusão por e-mail é manual: hoje não há tela no admin; apagar o usuário em `app_users` faz cascata para sessões, conta e extrato).
- [ ] Manter o `targetSdk` em dia (o Google sobe a exigência todo ano, em agosto; o Flutter 3.44 já usa 36).

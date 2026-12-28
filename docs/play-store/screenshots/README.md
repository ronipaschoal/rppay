# Capturas de tela (celular, 1080×1920)

Geradas do build web (`flutter build web --release`) no Chrome headless com viewport de 360×640 a 3× (1080×1920), contra uma `rppay_api` local com uma conta de demonstração (dados fictícios). Os menus da API já aparecem com os nomes recomendados ("Pix (simulado)", "Área Pix (simulado)").

| Arquivo | Tela |
| --- | --- |
| `01-login.png` | Login, com o aviso de demonstração e o link da política de privacidade |
| `02-home.png` | Início: saldo fictício, aviso de demonstração e ações rápidas |
| `03-pix-area.png` | Área Pix (simulado), com o aviso de que não é o Pix real |
| `04-drawer.png` | Menu lateral com "Política de privacidade" e "Excluir conta" |
| `05-pix-confirm.png` | Confirmação do Pix (simulado) com a senha |
| `06-delete-account.png` | Excluir conta |
| `07-deposit.png` | Depósito simulado |
| `08-receipt.png` | Comprovante do Pix (simulado) |

Para refazer: rode a API local (`php -S 127.0.0.1:8000 -t api api/index.php`, com `http://127.0.0.1:8080` em `app_origins`), gere o build web com `--dart-define=API_BASE_URL=http://127.0.0.1:8000`, sirva `build/web` em `http://127.0.0.1:8080` e capture com o DevTools do Chrome (modo dispositivo 360×640, DPR 3 → "Capture screenshot"), ou num aparelho/emulador Android com o build `prod` (resolução 1080×1920 ou maior, mesma proporção 9:16).

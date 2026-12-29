# AlertZone

Aplicação **Flutter (Web e Android)** para mapeamento colaborativo de ocorrências de segurança em Fortaleza-CE, integrada ao **Firebase** (Authentication, Cloud Firestore e Storage) e **Google Maps Platform**.

- **Produção (GitHub Pages):** https://alertzone.rafaelleonan.com.br

## Stack principal

- **Flutter 3.38+ / Dart 3.10+** (`go_router`, `google_maps_flutter`, `geolocator`, `geocoding`, `shared_preferences`)
- **Firebase** (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `google_sign_in`)
- **ViaCEP** + **Google Geocoding API** para preenchimento de endereço e geocodificação

## Configuração de ambiente (`--dart-define`)

Copie o arquivo de exemplo e preencha sua chave (nunca commite `.env` com segredos):

```bash
cp .env.example .env
```

### Executar localmente (Web)

```bash
flutter pub get
flutter run -d chrome \
  --dart-define=APP_BASE_URL=http://localhost:8080 \
  --dart-define=GEOCODING_API_KEY=SEU_TOKEN_AQUI
```

Ou usando `--dart-define-from-file=.env`:

```bash
flutter run -d chrome --dart-define-from-file=.env
```

### Build Web (Produção)

```bash
flutter build web --release --base-href / \
  --dart-define=APP_BASE_URL=https://alertzone.rafaelleonan.com.br \
  --dart-define=GEOCODING_API_KEY=SEU_TOKEN_AQUI
```

## Deploy e Releases

- **Web (GitHub Pages):** [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) publica automaticamente em `https://alertzone.rafaelleonan.com.br` a cada push na `main` (ou via `workflow_dispatch`), garantindo `CNAME`, `.nojekyll` e fallback SPA `404.html`.
- **Android APK (Release Artifact):** [`.github/workflows/android-apk.yml`](.github/workflows/android-apk.yml) gera o `.apk` release em tags `v*` ou via `workflow_dispatch`, publica como *artifact* e anexa automaticamente à *GitHub Release* em tags `v*`.

### Configurações externas obrigatórias
- **GitHub Secrets:**
  - `GEOCODING_KEY` (usado no Web e Android)
  - `GOOGLE_SERVICES_JSON_BASE64` (obrigatório para o workflow Android, já que `android/app/google-services.json` fica no `.gitignore` — gere com `base64 -i android/app/google-services.json | tr -d '\n'`)
- **GitHub Pages:** `Source: GitHub Actions` + domínio customizado `alertzone.rafaelleonan.com.br`
- **Firebase Auth:** adicionar `alertzone.rafaelleonan.com.br` em *Authorized domains* (e cadastrar o SHA-1 da chave Android no app `com.rafaelleonan.alertzone` para Google Sign-In no APK)
- **Google Cloud Console:** restringir a chave Google Maps JS (em `web/index.html`) por *HTTP Referrer* para `https://alertzone.rafaelleonan.com.br/*` (para o Android, prefira uma API key separada restrita por *Android apps*: pacote `com.rafaelleonan.alertzone` + SHA-1)

## Transparência de uso de IA

- **Classificação:** Apoio Parcial de IA (Evolução/Refatoração/Docs)
- **Detalhes:** Concepção, interface, integração Firebase/Maps e regras de domínio desenvolvidos originalmente pelo autor; revisão técnica, migração de domínio, ajustes de compatibilidade Web, CI/CD e documentação realizados com apoio de IA sob supervisão do autor.

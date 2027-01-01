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
  --dart-define=FIREBASE_AUTH_DOMAIN=alertzone.rafaelleonan.com.br \
  --dart-define=GEOCODING_API_KEY=SEU_TOKEN_AQUI
```

> **Sobre `FIREBASE_AUTH_DOMAIN`:** se não for informado (ou vazio), o app usa o fallback seguro `alertzone-01.firebaseapp.com` (sem embutir nenhum `client_secret`). Use `--dart-define=FIREBASE_AUTH_DOMAIN=alertzone.rafaelleonan.com.br` (ou o equivalente `vidafinanceira.rafaelleonan.com.br` no projeto Vida Financeira) apenas quando o domínio customizado servir/encaminhar o endpoint `/__/auth/handler`.

- **Política de Privacidade pública (HTML):** `https://alertzone.rafaelleonan.com.br/privacidade.html` (e rota pública in-app `/privacidade`).

## Deploy e Releases

- **Web (GitHub Pages):** [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml) publica automaticamente em `https://alertzone.rafaelleonan.com.br` a cada push na `main` (ou via `workflow_dispatch`), garantindo `CNAME`, `.nojekyll` e fallback SPA `404.html`.
- **Android APK (Release Artifact):** [`.github/workflows/android-apk.yml`](.github/workflows/android-apk.yml) gera o `.apk` release em tags `v*` ou via `workflow_dispatch`, publica como *artifact* e anexa automaticamente à *GitHub Release* em tags `v*`.

### Configurações externas obrigatórias (Google Cloud Console & Firebase)

- **GitHub Secrets:**
  - `GEOCODING_KEY`: usado em `--dart-define=GEOCODING_API_KEY` (Web e Android).
  - `MAPS_WEB_API_KEY` *(obrigatório no deploy Web)*: injetada pelo `deploy.yml` no placeholder `__MAPS_WEB_API_KEY__` de `build/web/index.html`.
  - `MAPS_ANDROID_API_KEY` *(obrigatório no build Android)*: injetada pelo `android-apk.yml` (ou via `android/local.properties` localmente) no placeholder `${MAPS_ANDROID_API_KEY}` de `AndroidManifest.xml`.
  - Assinatura de release Android (`android-apk.yml` — quando ausentes, faz fallback para `debug`):
    - `ANDROID_KEYSTORE_BASE64`: conteúdo da keystore `.jks` codificado em base64 (`base64 -i release.jks | tr -d '\n'`).
    - `ANDROID_KEY_ALIAS`: alias da chave na keystore.
    - `ANDROID_KEY_STORE_PASSWORD`: senha da keystore.
    - `ANDROID_KEY_PASSWORD`: senha da chave privada.
- **GitHub Pages:** `Source: GitHub Actions` + domínio customizado `alertzone.rafaelleonan.com.br` + *Enforce HTTPS*.
- **Firebase Auth:**
  - Adicionar `alertzone.rafaelleonan.com.br` em **Authentication → Settings → Authorized domains**.
  - Cadastrar o **SHA-1** (e SHA-256) da chave Android no app `com.rafaelleonan.alertzone` (**Project Settings → Your apps → Android**) para o Google Sign-In funcionar no APK.
- **Google Maps Platform (Web vs Android):**
  > **Importante:** uma API Key no Google Cloud só aceita **um** tipo de restrição de aplicação (ou *Websites/HTTP referrers* **ou** *Android apps*). Se a mesma chave for restringida para Web, o mapa no APK Android falhará; se restringida para Android, o mapa Web (`https://alertzone.rafaelleonan.com.br`) retornará `RefererNotAllowedMapError`.
  - **Chave Web (`MAPS_WEB_API_KEY` / `web/index.html`):**
    - APIs habilitadas: *Maps JavaScript API*, *Places API*, *Geocoding API*.
    - Application restrictions → *Websites*: incluir `https://alertzone.rafaelleonan.com.br/*`, `https://alertzone.rafaelleonan.com.br` e `http://localhost:*/*` (dev).
  - **Chave Android (`android/app/src/main/AndroidManifest.xml`):**
    - APIs habilitadas: *Maps SDK for Android*.
    - Application restrictions → *Android apps*:
      - **Package name:** `com.rafaelleonan.alertzone`
      - **SHA-1 fingerprint:** obtenha localmente com:
        ```bash
        # Opção 1 — via Gradle (exibe debug e release)
        cd android && ./gradlew signingReport

        # Opção 2 — keystore debug padrão do Android SDK
        keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android

        # Opção 3 — keystore de release (quando configurada)
        keytool -list -v -keystore /caminho/para/release.jks -alias SEU_ALIAS
        ```

## Transparência de uso de IA

- **Classificação:** Apoio Parcial de IA (Evolução/Refatoração/Docs)
- **Detalhes:** Concepção, interface, integração Firebase/Maps e regras de domínio desenvolvidos originalmente pelo autor; revisão técnica, migração de domínio, ajustes de compatibilidade Web, CI/CD e documentação realizados com apoio de IA sob supervisão do autor.

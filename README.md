# BuckMe para Android

Cliente Flutter independente do frontend web. Esta versão de desenvolvimento permite entrar com uma conta existente, consultar saldos e extrato e encerrar a sessão. No Android, o JWT e a URL da API são armazenados com criptografia do Android Keystore, permitindo retomar a sessão após fechar o app. O logout e a expiração do token removem a sessão salva.

## Rede doméstica

Com o computador e o celular no mesmo Wi-Fi, a partir da raiz do projeto:

```bash
BUCKME_LAN_IP=192.168.1.70 docker compose -f docker-compose.yml -f compose.mobile.yml up -d backend
```

Substitua `192.168.1.70` pelo IP local do computador. Para confirmar a conexão pelo navegador do celular, abra `http://192.168.1.70:8089/api/health`. O endereço da API pode ser editado pelo ícone de rede no cabeçalho do login. O PostgreSQL é acessado apenas pelo backend.

O APK de depuração aceita HTTP para IPs privados, destinado a testes com as contas de demonstração no Wi-Fi doméstico. Para acesso fora da rede ou uso com dados reais, use HTTPS. O app padrão sem a configuração móvel do Compose continua com a API vinculada apenas a localhost.

## Compilar e instalar

Com Flutter, o SDK Android e o Java configurados:

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define=BUCKME_API_URL=http://192.168.1.70:8089
```

O APK fica em `build/app/outputs/flutter-apk/app-debug.apk`. Transfira o arquivo ao Android e abra-o para instalar. Se preferir USB com a depuração autorizada, execute `adb install -r build/app/outputs/flutter-apk/app-debug.apk`. Use a URL mostrada na tela ou ajuste-a se o IP do computador mudar.

## Distribuir pelo GitHub Releases

O workflow **Release Android APK** valida o app, gera um APK assinado e publica
`buckme-android.apk` ao receber uma tag `v*`. Antes de enviar a tag, ajuste
`version` em `pubspec.yaml` e incremente o número após `+` para permitir que o
Android instale a atualização.

Em **Settings → Secrets and variables → Actions → Secrets**, cadastre:

| Secret | Valor |
| --- | --- |
| `BUCKME_API_URL` | Origem HTTPS da API no Render, sem `/api`. |
| `ANDROID_KEYSTORE_BASE64` | Arquivo PKCS#12 da chave de release codificado em Base64. |
| `ANDROID_KEYSTORE_PASSWORD` | Senha da chave e do arquivo PKCS#12. |

Use o alias `buckme-release`. Guarde um backup seguro da chave e da senha. Use
a mesma chave nos próximos APKs para que instalem por cima das versões
anteriores. A URL é uma configuração pública do app instalado. Não coloque
credenciais da API no build.

Para gerar um APK assinado localmente, mantenha `android/key.properties`
com `storeFile`, `storePassword`, `keyAlias` e `keyPassword`. Informe a origem
de produção no build:

```bash
flutter build apk --release --dart-define="BUCKME_API_URL=$BUCKME_API_URL"
```

O APK fica em `build/app/outputs/flutter-apk/app-release.apk`.

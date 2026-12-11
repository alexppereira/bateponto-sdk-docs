# BatePonto SDK no iOS

**Guia de integração · Flutter · 0.2.5**
Ao tocar em **Abrir BatePonto**, o usuário entra no módulo em tela cheia. O login acontece dentro do BatePonto. O X fecha a tela e devolve o controle ao Flutter, preservando a sessão. Siga as cinco etapas abaixo para reproduzir essa integração no seu aplicativo.

## 1. Prepare o pacote para iPhone

Use um Mac com Xcode, CocoaPods, um projeto Flutter com target iOS 16.0 ou superior e um iPhone ARM64 habilitado para desenvolvimento. Solicite à equipe de integração o arquivo `bateponto-sdk-ios-0.2.5-iphoneos.zip` e o checksum da mesma entrega. Os binários são distribuídos separadamente deste site.

Na raiz do aplicativo Flutter, com o ZIP nessa pasta, confira o SHA-256 e extraia o conteúdo:

```sh
shasum -a 256 bateponto-sdk-ios-0.2.5-iphoneos.zip
unzip bateponto-sdk-ios-0.2.5-iphoneos.zip -d vendor/bateponto-ios
```

Compare a saída com o checksum fornecido antes de continuar. A pasta extraída deve conter `BatePontoSDK.podspec`, `batepontobrownfield.xcframework` e `hermesvm.xcframework`. Mantenha os três juntos. O pacote inclui o componente de reconhecimento facial. Não é necessário importar o Luxand manualmente. Para rodar em simulador, solicite o pacote específico dessa plataforma.

## 2. Configure CocoaPods e Firebase

No `ios/Podfile`, ajuste a plataforma e acrescente o pod ao **target Runner já existente**. Mantenha os hooks do Flutter, os outros pods e a chamada a `flutter_install_all_ios_pods` que já existe no target. No Xcode, alinhe também o deployment target do Runner.

```ruby
platform :ios, '16.0'

target 'Runner' do
  use_frameworks!
  use_modular_headers!
  pod 'BatePontoSDK', :path => '../vendor/bateponto-ios'
  # Preserve aqui a configuração Flutter existente.
end
```

A integração validada usa frameworks dinâmicos e resolve pelo CocoaPods **Firebase/RemoteConfig 10.24.0** e **GoogleDataTransport 9.4.1**. Se o app já usa Firebase ou FlutterFire, confira se os plugins aceitam essas versões. Mantenha a inicialização e o projeto Firebase padrão do seu app. O SDK reserva o nome `BatePontoSDK` para sua instância de Remote Config. Não crie uma instância com esse nome no hospedeiro. Vinculação estática e Swift Package Manager não foram homologados.

```sh
flutter pub get
(cd ios && pod install)
open ios/Runner.xcworkspace
```

## 3. Declare as permissões no Runner

O iOS consulta o `Info.plist` do aplicativo hospedeiro. Configure `ios/Runner/Info.plist` antes de testar os fluxos. Uma descrição ausente pode encerrar o processo quando uma API protegida é chamada. Revise as chaves usadas pelo exemplo e escreva textos que expliquem o uso real no seu app.

| Recurso | Chaves de descrição no Info.plist |
| --- | --- |
| Câmera e autenticação por Face ID do sistema | `NSCameraUsageDescription` e `NSFaceIDUsageDescription` |
| Localização | `NSLocationWhenInUseUsageDescription` e `NSLocationAlwaysAndWhenInUseUsageDescription` |
| Leitura e gravação de mídia | `NSPhotoLibraryUsageDescription` e `NSPhotoLibraryAddUsageDescription` |
| Microfone para justificativas de áudio | `NSMicrophoneUsageDescription` |
| Solicitação de autorização de rastreamento (ATT) | `NSUserTrackingUsageDescription` |

O reconhecimento facial do BatePonto usa a câmera. Face ID é um recurso separado do iOS. Declarar uma descrição no plist não concede a permissão. Teste também com a permissão negada.

## 4. Conecte o botão e o retorno de contexto

Use o [exemplo Swift do AppDelegate](exemplos/ios/AppDelegate.swift) e o [exemplo Dart da tela Flutter](exemplos/ios/main.dart). Ambos mostram o mesmo contrato. Incorpore a ponte ao ciclo de vida existente do seu app. O exemplo Swift pressupõe um `FlutterAppDelegate` cujo controlador raiz é um `FlutterViewController`. Se o app usa cenas ou um engine próprio, registre os canais no mensageiro do engine ativo e apresente a tela a partir do controlador visível. Essa variante requer teste no hospedeiro.

- **Abrir.** O Dart invoca `open` no MethodChannel `com.pontotel.bateponto/sdk`. No Swift, valide `ReactNativeHostManager.canUseEmbeddedFirebase()`, inicialize `ReactNativeHostManager.shared` e apresente `ReactNativeViewController` dentro de um `UINavigationController`. O exemplo adiciona o X que chama `dismiss`. A chamada Dart retorna após solicitar a apresentação, sem aguardar login ou fechamento.
- **Receber contexto.** Assine o EventChannel `com.pontotel.bateponto/context` antes de abrir. A ponte repassa a notificação nativa `com.pontotel.bateponto.context`. Leia os mapas opcionais `user`, `company` e `collector`, com `id` e `name` quando disponíveis. A interface deve aceitar contexto ausente ou incompleto e cancelar a assinatura em `dispose`.
- **Proteger dados.** O botão não recebe senha, token nem licença facial. O BatePonto obtém a autorização pelo Bifrost após o login. Evite registrar o conteúdo dos eventos em logs ou analytics do hospedeiro.

## 5. Compile e valide no seu app

No Xcode, abra o workspace, selecione o Runner, configure a assinatura de desenvolvimento e escolha o iPhone. Para compilar em Release pela linha de comando, execute `flutter build ios --release` na raiz do projeto.

1. Abra o SDK, feche pelo X e abra novamente. Confirme que o app volta à tela correta e que fechar não faz logout.
2. Faça login com uma conta de homologação. Verifique o contexto esperado, a câmera, o reconhecimento facial e a recuperação após negar uma permissão.
3. Se o app já usa Firebase, confira que o projeto padrão continua o mesmo e teste os recursos do hospedeiro, incluindo push se utilizado.

Na candidata 0.2.5, a abertura e o retorno ao Flutter com Firebase próprio foram verificados no simulador com pacote específico e em iPhone XR com iOS 18.7.12. Login do zero, biometria e entrega de push não foram repetidos nessa revisão.

### Se a integração falhar

- **CocoaPods não encontra o SDK.** Confira o caminho relativo ao Podfile e se a pasta contém o podspec e os dois XCFrameworks.
- **CocoaPods informa versões incompatíveis.** Compare o Podfile.lock e as restrições dos plugins com as versões da etapa 2. Alinhe as dependências antes de compilar.
- **Build de simulador rejeita o framework.** Confira a plataforma do ZIP. O pacote iphoneos destina-se ao aparelho físico.
- **O botão não abre o módulo.** Em caso de `MissingPluginException`, confira o nome do canal e o registro no engine ativo. Para `firebase_configuration`, verifique se há colisão com o nome reservado. Para `unavailable`, aguarde o encerramento de outra tela modal.
- **Atualização do SDK.** Extraia o novo pacote em uma pasta limpa, ajuste o caminho do pod, execute `pod update BatePontoSDK` em `ios/` e revise o Podfile.lock. O SDK acompanha uma nova compilação e distribuição do seu aplicativo.

[Referência Android](index.html) · [Guia rápido Android](guia-rapido.html)

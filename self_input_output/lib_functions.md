# self_input_output аппын функцууд

Түрийвч дээр «Төлбөр нэмэх» дарахад `_PayViewState._submit()` хүлээгдэж буй төлбөр үүсгэдэг. Харин тэр төлбөрийн «Төлөх» товч `_WalletScreenState._pay(p)`-г дуудсанаар зарлага бүртгэгдэнэ. Доорх гарын авлагаар ийм үйлдэл бүрийг дэлгэцийн товчноос нь хадгалж буй өгөгдөл хүртэл дагаж уншиж болно.

| Хайж буй зүйл | Унших хэсэг |
| --- | --- |
| Функц дуудах бичиглэл, `await`, callback, төлбөрийн жишээ | [Дуудлагын жишээ](#usage) |
| `main`, Firebase эхлүүлэх, дэлгэц сонгох, үндсэн табууд | [Апп эхлэх ба дэлгэц солих](#startup) |
| Нэвтрэх, бүртгүүлэх, нууц үг харах, гарах | [Нэвтрэлт ба профайлын дэлгэцүүд](#auth-ui) |
| Нэр, үлдэгдэл, орлого, зарлага, гүйлгээний түүх | [Нүүр хуудас](#home-ui) |
| Төлбөр төлөх, карт хадгалах, данс холбох, огноо сонгох | [Түрийвчийн дэлгэц](#wallet-ui) |
| Auth, профайл, гүйлгээ, хүлээгдэж буй төлбөр, картын үйлчилгээ | [Firebase үйлчилгээ](#services) |
| `fromDoc`, `fromMap`, `toMap`, дүн, огноо хэлбэржүүлэх | [Өгөгдлийн загвар ба хэлбэржүүлэлт](#models) |
| Урсгал, callback, багц бичилтийн бэлэн API болон тест | [Flutter, Firebase ба тест](#api) |

<a id="usage"></a>

## Дуудлагын жишээ

**Параметрийг хэрхэн дамжуулах вэ?** `PendingPaymentService(uid)` нь нэг байрлалын аргумент авна. `auth.signIn(email: email, password: password)` нь хоёр нэрлэсэн аргумент авна. Зарлал дахь `{…}` нэрээр дамжуулахыг, `required` тухайн аргументыг заавал өгөхийг илэрхийлнэ. `VoidCallback?` шиг `?` тэмдэгтэй төрөл `null` утга авч болно. `required VoidCallback? onPay` гэвэл `onPay: null` гэж ч гэсэн нэрийг нь бичнэ.

| Бичиглэл | Энэ аппад юу илэрхийлэх вэ? |
| --- | --- |
| `final text = formatMoney(2500);` | Шууд буцсан `String` утга нь `'2,500'`. |
| `final user = AuthService().currentUser;` | Getter-ийг хаалтгүй уншина. `User?` нь хэрэглэгч эсвэл `null`. |
| `await _auth.signIn(email: email, password: password);` | `async` функц дотор нэг удаагийн ажлыг хүлээнэ. `Future<void>`-ээс үр дүнгийн объект авахгүй. Амжилттай дуусмагц дараагийн мөр рүү орно, алдаа гарвал `catch`-аар барьж болно. |
| `final stream = TransactionService(uid).watchTransactions();` | `Stream<List<TransactionItem>>` нь өөрчлөлт бүрээр бүтэн жагсаалт дамжуулна. Дэлгэц `StreamBuilder`-ээр сонсоно. |
| `onTap: _submit` ба `onPay: () => _pay(p)` | Эхнийхэд параметргүй функцийг дамжуулна. Хоёр дахь нь тухайн мөрийн `p`-г дараа дуудах функцтэй холбодог. Хоёулаа хэрэглэгч дарах үед ажиллана. |

`void` нь дуудагчид хэрэглэх үр дүнгийн утга өгөхгүй гэсэн үг. Виджетийн `Key? key` нь Flutter модыг шинэчлэхдээ аль виджетийг хадгалж үргэлжлүүлэн ашиглахаа танихад хэрэгтэй сонголттой түлхүүр.

`build(BuildContext context)`-ийн `context` нь виджетийн модон дахь тухайн байршил. Flutter үүнийг өөрөө өгдөг. Иймээс дэлгэц ашиглахдаа `const LoginScreen()` гэж үүсгэнэ. Flutter `createState()`-аар төлөв үүсгэж, `build(context)`-ийг хэрэгтэй үед ажиллуулна. `initState()` нь тухайн төлөвт анх нэг удаа, `dispose()` нь төлөвийг бүрмөсөн устгахад ажиллана. Доорх зарлалуудад байгуулагчийн параметрийг эх код дахь талбарынх нь төрлөөр дэлгэрүүлсэн. `const` эсвэл `factory` байгуулагчийн дуудлагын үр дүн нь тухайн классын объект.

### Нэг төлбөрийн замыг дагах нь

Туршилтын хэрэглэгч 1,000 нэгжийн үлдэгдэлтэй, 25 нэгжийн Spotify төлбөр нэмнэ гэж үзье.

| Үйлдэл | Кодод дамжих дуудлага | Харагдах үр дүн |
| --- | --- | --- |
| Төлбөрийн төрлөөс Spotify-г сонгож, дүн ба огноо оруулаад «Төлбөр нэмэх» дарна | `_PayViewState._submit()` → `WalletService.addPending(p)` → `PendingPaymentService.addPending(p)` | `pending_payments`-д шинэ баримт үүснэ. Үлдэгдэл 1,000 хэвээр. |
| «Хүлээгдэж буй гүйлгээ» таб нээгдэнэ | `watchPending()` → `PendingPayment.fromDoc(doc)` → `_PendingRow(payment: p, …)` | Мөрөнд Firestore-ийн бодит `p.id` ирнэ. |
| Тэр мөрийн «Төлөх» товчийг дарна | `_WalletScreenState._pay(p)` → `PendingPaymentService.pay(p)` | Нэг transaction дотор 25 нэгжийн зарлага бичиж, хүлээгдэж буй баримтыг устгана. |
| Жагсаалтууд шинэчлэгдэнэ | `watchTransactions()` болон `watchPending()` | Түүхэнд зарлага харагдаж, үлдэгдэл 975 болно. Төлсөн мөр хүлээгдэж буй жагсаалтаас алга болно. |

Доорх нь төлбөр нэмэхийг өөр `async` callback дотор ашиглах богино жишээ. Файлын эхэнд доорх `import` мөрүүдийг, функцийн биед үлдсэн хэсгийг бичнэ. Аппын `_PayViewState._submit()` энэ өгөгдлийг хэрэглэгчийн оруулсан талбаруудаас авдаг.

```dart
import 'package:self_input_output/models/pending_payment.dart';
import 'package:self_input_output/services/auth_service.dart';
import 'package:self_input_output/services/wallet_service.dart';
```

```dart
final user = AuthService().currentUser;
if (user == null) return;

final dueDate = DateTime.now().add(const Duration(days: 7));
final payment = PendingPayment(
  id: '',
  title: 'Spotify',
  amount: 25,
  dueDate: dueDate,
  iconKey: 'music',
);
await WalletService(user.uid).addPending(payment);
```

Шинээр нэмэхэд `id: ''` өгч болно. Төлөх үед `watchPending()`-ийн жагсаалтаас ирсэн объектыг `pay(p)`-д өгнө. `p.id` нь Firestore-оос яг аль төлбөрийг хасахыг заадаг.

«Мөр» гэсэн холбоосоор тухайн зарлалыг эх файлаас нь олно. `_`-ээр эхэлсэн нэр Dart library дотроо харагдана. Энэ төсөлд тийм функцийг ашиглах жишээг тухайн `.dart` файлынх нь дотор уншаарай.

<a id="startup"></a>

## Апп эхлэх ба дэлгэц солих

Эхний дэлгэц гурван секунд харагдаад нэвтрэлтийн төлөв шалгана. Нэвтэрсэн хэрэглэгч үндсэн дөрвөн таб руу орно.

### Аппын эхлэх цэг

[lib/main.dart](lib/main.dart)

**`void main() async`** · [10-р мөр](lib/main.dart#L10)

Апп эхлэхэд Dart энэ цэгт орно. `WidgetsFlutterBinding.ensureInitialized()` хийж, төхөөрөмжийн тохиргоогоор `Firebase.initializeApp(...)` дуусахыг хүлээнэ. Алдаа баригдвал хэвлээд `runApp(const MyApp())` хүртэл үргэлжилнэ. Эх кодын буцаах төрөл `void`, параметргүй.

Ажиллуулах — `flutter run`

### `MyApp`

[lib/main.dart](lib/main.dart)

**`const MyApp({Key? key})`** · [25-р мөр](lib/main.dart#L25)

`main()`-д аппын үндсэн виджетийг үүсгэнэ. Сонголттой `key` өгч болно.

Жишээ — `runApp(const MyApp());`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget MyApp.build(BuildContext context)` | `MaterialApp` буцааж өнгөний сэдэв, эхний `SplashScreen`, `/onboarding`, `/auth`, `/login`, `/register`, `/homepage` гэсэн таван нэрлэсэн замыг холбодог. [28-р мөр](lib/main.dart#L28) |

### `AuthGate`

[lib/main.dart](lib/main.dart)

**`const AuthGate({Key? key})`** · [49-р мөр](lib/main.dart#L49)

`MyApp`-ийн `/auth` зам нэвтрэлтийн төлөв шалгах виджетийг үүсгэнэ.

Жишээ — `const AuthGate()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget AuthGate.build(BuildContext context)` | `StreamBuilder<User?>` буцаана. Нэвтрэлтийн төлөв ирэхийг хүлээхэд эргэлдэх заагч, алдаанд мессеж, хэрэглэгчтэй бол `MainPage`, хэрэглэгчгүй бол `OnboardingScreen` үзүүлнэ. [51-р мөр](lib/main.dart#L51) |

### `DefaultFirebaseOptions`

[lib/firebase_options.dart](lib/firebase_options.dart)

**`static FirebaseOptions get currentPlatform`** · [18-р мөр](lib/firebase_options.dart#L18)

`main()` үүнийг `Firebase.initializeApp(options: …)`-д дамжуулна. Android дээр тухайн төслийн `FirebaseOptions` объектыг өгнө. Одоогийн тохиргоонд web, iOS, macOS, Windows, Linux болон бусад платформ `UnsupportedError` үүсгэнэ.

Жишээ — `final options = DefaultFirebaseOptions.currentPlatform;`

### `SplashScreen`

[lib/Screens/splash_screen.dart](lib/Screens/splash_screen.dart)

**`const SplashScreen({Key? key})`** · [4-р мөр](lib/Screens/splash_screen.dart#L4)

`MyApp`-ийн `home` нь эхлэлийн дэлгэцийг үүсгэнэ.

Жишээ — `home: const SplashScreen()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<SplashScreen> SplashScreen.createState()` | Flutter `SplashScreen`-ийг виджетийн модонд анх оруулахад дуудна. `_SplashScreenState()` объект үүсгэж буцаана. [7-р мөр](lib/Screens/splash_screen.dart#L7) |
| `void _SplashScreenState.initState()` | Flutter `SplashScreen`-ийн төлөвийг анх модонд холбох үед нэг удаа дуудна. `super.initState()`-ийн дараа 3 секундийн таймер тавина. Хугацаа дуусмагц `/auth` нь эхлэлийн дэлгэцийг орлоно. Таймерын callback ямар ч параметр авдаггүй. Дотор нь `Timer(const Duration(seconds: 3), () => Navigator.pushReplacementNamed(context, '/auth'));`. [12-р мөр](lib/Screens/splash_screen.dart#L12) |
| `Widget _SplashScreenState.build(BuildContext context)` | «Сайн уу?» гэсэн мэндчилгээтэй `Scaffold` буцаана. Дараагийн дэлгэц рүү шилжих хугацааг `initState()` тохируулдаг. [19-р мөр](lib/Screens/splash_screen.dart#L19) |

### `OnboardingScreen`

[lib/Screens/onboarding_screen.dart](lib/Screens/onboarding_screen.dart)

**`const OnboardingScreen({Key? key})`** · [4-р мөр](lib/Screens/onboarding_screen.dart#L4)

`AuthGate` нэвтрээгүй үед болон `/onboarding` замаар энэ танилцуулах дэлгэцийг үүсгэнэ.

Жишээ — `const OnboardingScreen()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget OnboardingScreen.build(BuildContext context)` | Зураг болон «Эхлэх», «Бүртгүүлэх» үйлдэлтэй `Scaffold` буцаана. Эхний товч `/login`, нөгөө нь `/register` рүү `pushNamedAndRemoveUntil` ашиглан шилжиж, өмнөх замуудыг цэвэрлэнэ. [10-р мөр](lib/Screens/onboarding_screen.dart#L10) |

### `MainPage`

[lib/Screens/main_page.dart](lib/Screens/main_page.dart)

**`const MainPage({Key? key})`** · [6-р мөр](lib/Screens/main_page.dart#L6)

`AuthGate`-д хэрэглэгч олдоход болон `/homepage` замаар үндсэн цэсийг үүсгэнэ.

Жишээ — `const MainPage()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<MainPage> MainPage.createState()` | Flutter `MainPage`-ийг виджетийн модонд анх оруулахад дуудна. `_MainPageState()` объект үүсгэж буцаана. [9-р мөр](lib/Screens/main_page.dart#L9) |
| `Widget _MainPageState.build(BuildContext context)` | `IndexedStack` болон `NavigationBar` бүхий `Scaffold` буцаана. `onDestinationSelected(index)` нь 0 — нүүр, 1 — «Статистик» текст, 2 — түрийвч, 3 — профайл гэсэн сонголтыг өөрчилнө. Түрийвчийн `onBack` индексийг 0 болгоно. [16-р мөр](lib/Screens/main_page.dart#L16) |

<a id="auth-ui"></a>

## Нэвтрэлт ба профайлын дэлгэцүүд

### `LoginScreen`

[lib/Screens/login_screen.dart](lib/Screens/login_screen.dart)

**`const LoginScreen({Key? key})`** · [9-р мөр](lib/Screens/login_screen.dart#L9)

`MyApp`-ийн `/login` зам нэвтрэх дэлгэцийг үүсгэнэ.

Жишээ — `const LoginScreen()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<LoginScreen> LoginScreen.createState()` | Flutter `LoginScreen`-ийг виджетийн модонд анх оруулахад дуудна. `_LoginScreenState()` объект үүсгэж буцаана. [12-р мөр](lib/Screens/login_screen.dart#L12) |
| `Widget _LoginScreenState.build(BuildContext context)` | Имэйл, нууц үг, алдааны текст, нэвтрэх товчтой `Scaffold` буцаана. Товчинд `onTap: _submit` дамжуулна. «Бүртгүүлэх» холбоос `/register` рүү орно. [57-р мөр](lib/Screens/login_screen.dart#L57) |
| `void _LoginScreenState.dispose()` | Flutter нэвтрэх формын төлөвийг бүрмөсөн устгах үед дуудна. Имэйл, нууц үгийн хоёр `TextEditingController`-ийг чөлөөлнө. Дотор нь `_email.dispose(); _password.dispose(); super.dispose();`. [23-р мөр](lib/Screens/login_screen.dart#L23) |

**`Future<void> _submit()`** · [29-р мөр](lib/Screens/login_screen.dart#L29)

«Нэвтрэх» товчны callback. Утгуудаа `_email.text`, `_password.text`-ээс авч `trim()` хийнэ. Аль нэг хоосон бол алдаа харуулна. Бүрэн бол `_auth.signIn(...)`-ийг хүлээж, амжилтад `/homepage` руу шилжинэ. Firebase-ийн алдааг `AuthService.errorMessage(e)`-ээр текст болгоно. Ачаалж байх зуур товч түр идэвхгүй байна.

Жишээ — `onTap: _submit`

### `RegisterScreen`

[lib/Screens/register_screen.dart](lib/Screens/register_screen.dart)

**`const RegisterScreen({Key? key})`** · [9-р мөр](lib/Screens/register_screen.dart#L9)

`MyApp`-ийн `/register` зам бүртгүүлэх дэлгэцийг үүсгэнэ.

Жишээ — `const RegisterScreen()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<RegisterScreen> RegisterScreen.createState()` | Flutter `RegisterScreen`-ийг виджетийн модонд анх оруулахад дуудна. `_RegisterScreenState()` объект үүсгэж буцаана. [12-р мөр](lib/Screens/register_screen.dart#L12) |
| `Widget _RegisterScreenState.build(BuildContext context)` | Нэр, имэйл, нууц үг, давтан нууц үгийн талбар бүхий `Scaffold` буцаана. Үндсэн товчинд `onTap: _register` дамжуулна. «Нэвтрэх» холбоос `/login` руу орно. [75-р мөр](lib/Screens/register_screen.dart#L75) |
| `void _RegisterScreenState.dispose()` | Flutter бүртгэлийн формын төлөвийг устгах үед дуудна. Нэр, имэйл, нууц үг, давтан нууц үгийн дөрвөн controller-ийг чөлөөлөөд `super.dispose()` дуудна. Дотор нь `_fullName.dispose(); _email.dispose(); _password.dispose(); _secPassword.dispose();`. [25-р мөр](lib/Screens/register_screen.dart#L25) |

**`Future<void> _register()`** · [33-р мөр](lib/Screens/register_screen.dart#L33)

«Бүртгүүлэх» товч дарагдахад дөрвөн controller-оос текст уншиж `trim()` хийнэ. Нэр, имэйл, үндсэн нууц үг хоосон эсэх, нууц үг 8-аас доош тэмдэгттэй эсэх, давтан утгатай таарах эсэхийг дараалан шалгана. Тэнцвэл `_auth.register(...)`-ийг хүлээгээд `/homepage` руу орно. Алдаанд форм дээр мессеж гарна.

Жишээ — `onTap: _register`

### `AuthTextField`

[lib/Screens/auth_widgets.dart](lib/Screens/auth_widgets.dart)

**`const AuthTextField({Key? key, required TextEditingController controller, required String hint, TextInputType? keyboardType, bool obscureText = false, Widget? suffixIcon})`** · [10-р мөр](lib/Screens/auth_widgets.dart#L10)

`LoginScreen`, `RegisterScreen`, `PasswordField` ашиглана. `controller`-оор текстийг уншина. `hint` нь хоосон үед харагдах үг, `keyboardType` нь гарын төрөл, `obscureText` нь бичвэр далдлах эсэх, `suffixIcon` нь баруун захын виджет.

Жишээ — `AuthTextField(controller: _email, hint: 'Имэйлээ оруулна уу', keyboardType: TextInputType.emailAddress)`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget AuthTextField.build(BuildContext context)` | Тохируулгуудыг `TextField`-д өгч, бөглөх талбарын виджетийг буцаана. Оруулсан текстийг дуудсан тал `controller.text`-ээс уншина. [20-р мөр](lib/Screens/auth_widgets.dart#L20) |

### `PasswordField`

[lib/Screens/auth_widgets.dart](lib/Screens/auth_widgets.dart)

**`const PasswordField({Key? key, required TextEditingController controller, required String hint})`** · [45-р мөр](lib/Screens/auth_widgets.dart#L45)

Нэвтрэх болон бүртгүүлэх дэлгэц энэ талбарыг үүсгэнэ. `controller` нь нууц үгийг уншихад, `hint` нь талбарын тайлбарт хэрэглэгдэнэ.

Жишээ — `PasswordField(controller: _password, hint: 'Нууц үгээ оруулна уу')`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<PasswordField> PasswordField.createState()` | Flutter `PasswordField`-ийг виджетийн модонд анх оруулахад дуудна. `_PasswordFieldState()` объект үүсгэж буцаана. [52-р мөр](lib/Screens/auth_widgets.dart#L52) |
| `Widget _PasswordFieldState.build(BuildContext context)` | `AuthTextField` дотор нууц үг болон нүдний товч үзүүлнэ. Анх `_obscure = true`. Нүд дарахад callback `setState` дотор утгыг сольж, ижил controller-тэй текстийн харагдацыг шинэчилнэ. [59-р мөр](lib/Screens/auth_widgets.dart#L59) |

### `GradientButton`

[lib/Screens/auth_widgets.dart](lib/Screens/auth_widgets.dart)

**`const GradientButton({Key? key, required String text, required VoidCallback onTap, bool isLoading = false})`** · [80-р мөр](lib/Screens/auth_widgets.dart#L80)

Нэвтрэх, бүртгүүлэх формын үндсэн товч. `text` нь товчны бичиг, `onTap` нь дарахад ажиллах параметргүй үйлдэл. `isLoading` орхивол `false`.

Жишээ — `GradientButton(text: 'Нэвтрэх', isLoading: _isLoading, onTap: _submit)`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget GradientButton.build(BuildContext context)` | `GestureDetector` бүхий товч буцаана. Ачаалж байх үед эргэлдэх заагч гаргаж `onTap`-ийг `null` болгоно. Бусад үед бичиг харуулж өгсөн callback-ийг ажиллуулна. [88-р мөр](lib/Screens/auth_widgets.dart#L88) |

### `ProfileScreen`

[lib/Screens/profile_screen.dart](lib/Screens/profile_screen.dart)

**`const ProfileScreen({Key? key})`** · [6-р мөр](lib/Screens/profile_screen.dart#L6)

`_MainPageState.build()` дөрөв дэх табдаа профайл үүсгэнэ.

Жишээ — `const ProfileScreen()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget ProfileScreen.build(BuildContext context)` | Нэр, имэйл, «Гарах» товчтой `Scaffold` буцаана. Нэр байхгүй бол «Хэрэглэгч», имэйл байхгүй бол хоосон мөр харуулна. Товчны `onPressed` нь `await auth.signOut()` хийгээд `context.mounted` бол `/login` руу шилжинэ. [9-р мөр](lib/Screens/profile_screen.dart#L9) |

<a id="home-ui"></a>

## Нүүр хуудас

### `HomePage`

[lib/Screens/homepage.dart](lib/Screens/homepage.dart)

**`const HomePage({Key? key, bool hasUnreadNotifications = false, VoidCallback? onNotificationTap})`** · [13-р мөр](lib/Screens/homepage.dart#L13)

`MainPage` эхний табдаа үүсгэнэ. `hasUnreadNotifications` нь хонхон дээр цэг үзүүлэх эсэх, `onNotificationTap` нь хонх дарах callback. Үндсэн цэс эдгээрийг өгөөгүй тул анхны утгууд үйлчилнэ.

Жишээ — `HomePage()`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<HomePage> HomePage.createState()` | Flutter `HomePage`-ийг виджетийн модонд анх оруулахад дуудна. `_HomePageState()` объект үүсгэж буцаана. [19-р мөр](lib/Screens/homepage.dart#L19) |
| `Widget _HomePageState.build(BuildContext context)` | Хэрэглэгчийн толгой хэсэг болон гүйлгээний урсгалтай `Scaffold` буцаана. `isIncome`-аар гүйлгээг хоёр ангилж нийлбэрлэнэ. `income - expense`-ийг `BalanceCard`-д, жагсаалтын элемент бүрийг `TransactionTile`-д өгнө. Алдаа, хүлээлт, хоосон жагсаалтад тохирох UI гарна. [27-р мөр](lib/Screens/homepage.dart#L27) |

### `HomeHeader`

[lib/Screens/homepage.dart](lib/Screens/homepage.dart)

**`const HomeHeader({Key? key, required String userName, bool hasUnreadNotifications = false, VoidCallback? onNotificationTap})`** · [126-р мөр](lib/Screens/homepage.dart#L126)

`_HomePageState.build()` нэр, уншаагүй мэдэгдлийн төлөв, хонх дарах сонголттой үйлдлийг дамжуулна.

Жишээ —

```dart
HomeHeader(
  userName: _user.displayName ?? 'Хэрэглэгч',
  hasUnreadNotifications: widget.hasUnreadNotifications,
  onNotificationTap: widget.onNotificationTap,
)
```

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget HomeHeader.build(BuildContext context)` | Мэндчилгээ, `userName`, хонх бүхий `Row` буцаана. Мэндчилгээг `_greetingByTime()` өгнө. `hasUnreadNotifications` үнэн бол хонхон дээр цэг тавина. [141-р мөр](lib/Screens/homepage.dart#L141) |

**`String _greetingByTime()`** · [133-р мөр](lib/Screens/homepage.dart#L133)

`HomeHeader.build()` төхөөрөмжийн одоогийн цагаар мэндчилгээ сонгоно. 00–11 цагт «Өглөөний мэнд?», 12–17 цагт «Өдрийн мэнд?», 18–23 цагт «Оройн мэнд?» гэсэн текст өгнө.

Жишээ — `Text(_greetingByTime())`

### `BalanceCard`

[lib/Screens/homepage.dart](lib/Screens/homepage.dart)

**`const BalanceCard({Key? key, required double balance, required double income, required double expense, VoidCallback? onMoreTap})`** · [219-р мөр](lib/Screens/homepage.dart#L219)

Нүүр хуудасны урсгалын builder тооцсон үлдэгдэл, орлого, зарлагыг гурван `double`-оор өгдөг. `onMoreTap` нь нэмэлт цэсний товчны сонголттой үйлдэл.

Жишээ — `BalanceCard(balance: income - expense, income: income, expense: expense)`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget BalanceCard.build(BuildContext context)` | Дээрх гурван дүнг `formatMoney()`-оор хэлбэржүүлсэн карт буцаана. Орлого, зарлагын мөрийг `_SummaryItem` зурна. Одоогийн дуудлагад `onMoreTap` орхигдсон тул нэмэлт товч хоосон callback ажиллуулна. [228-р мөр](lib/Screens/homepage.dart#L228) |

### `_SummaryItem`

[lib/Screens/homepage.dart](lib/Screens/homepage.dart)

**`const _SummaryItem({required IconData icon, required String title, required String amount})`** · [303-р мөр](lib/Screens/homepage.dart#L303)

`BalanceCard.build()` картад орлого ба зарлагыг үзүүлэхдээ ашиглана. `icon` нь дүрс, `title` нь гарчиг, `amount` нь валютын тэмдэгтэй бэлэн текст.

Жишээ — `_SummaryItem(icon: Icons.arrow_downward, title: 'Орлого', amount: '\$1,000')`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _SummaryItem.build(BuildContext context)` | Дүрс, гарчиг, хэлбэржүүлсэн дүнг байрлуулсан `Column` буцаана. [310-р мөр](lib/Screens/homepage.dart#L310) |

### `SectionHeader`

[lib/Screens/homepage.dart](lib/Screens/homepage.dart)

**`const SectionHeader({Key? key, required String title, String actionText = 'Бүгдийг харах', VoidCallback? onActionTap})`** · [345-р мөр](lib/Screens/homepage.dart#L345)

Нүүр хуудасны `title` нь хэсгийн гарчиг. `actionText` нь баруун талын үйлдлийн бичиг. `onActionTap` өгвөл тэр товч дуудаж ажиллуулна.

Жишээ — `const SectionHeader(title: 'Гүйлгээний түүх')`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget SectionHeader.build(BuildContext context)` | Гарчиг ба `TextButton` бүхий `Row` буцаана. Нүүр хуудсан дээр анхны «Бүгдийг харах» бичиг гарна. Тухайн дуудлагад үйлдэл өгөөгүй тул дарахад өөр дэлгэц нээгдэхгүй. [353-р мөр](lib/Screens/homepage.dart#L353) |

### `TransactionTile`

[lib/Screens/homepage.dart](lib/Screens/homepage.dart)

**`const TransactionTile({Key? key, required TransactionItem item})`** · [375-р мөр](lib/Screens/homepage.dart#L375)

Нүүр хуудасны `ListView.builder` тухайн индексийн `TransactionItem`-ийг `item`-аар өгнө.

Жишээ — `TransactionTile(item: items[index])`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget TransactionTile.build(BuildContext context)` | Нэг гүйлгээний нэр, огноо, тэмдэгтэй дүнг зурна. Орлого ногоон `+`, зарлага улаан `-`. Энэ виджет дүнгийн ард `₮` залгадаг. [378-р мөр](lib/Screens/homepage.dart#L378) |

<a id="wallet-ui"></a>

## Түрийвчийн дэлгэц

`_sheetMode` нь харагдах хэсгийг сонгоно. `0` нь үндсэн түрийвч, `1` нь карт ба дансны форм, `2` нь төлбөр нэмэх форм. Үндсэн түрийвчийн `_tabIndex` болон формын `_chargeTab` нь тусдаа сонголтууд.

**Эх кодын одоогийн төлөв.** `_BillDetails` дотор нэр нь дутуу `final` зарлал байна. Энэ нь Dart файл хөрвөхөд саад болж байна. `_BillPayment` болон горим 3, 4-өөс нээх дуудлагууд тайлбар мөр хэлбэртэй. «Төлбөр» товчны хэрэгжүүлсэн үйлдэл нь горим 2-ын формыг нээх юм. [wallet_screen.dart, 295-р мөр](lib/Screens/wallet_screen.dart#L295)

### `WalletScreen`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const WalletScreen({Key? key, bool hasUnreadNotifications = false, VoidCallback? onNotificationTap, VoidCallback? onBack})`** · [24-р мөр](lib/Screens/wallet_screen.dart#L24)

`MainPage` гурав дахь табдаа түрийвч үүсгэж, нүүр рүү буцаах `onBack` дамжуулна. `onNotificationTap` нь хонх дарахад ажиллана. `hasUnreadNotifications` нь хонхон дээрх цэгийг удирдана.

Жишээ — `WalletScreen(onBack: () => setState(() => _currentIndex = 0))`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<WalletScreen> WalletScreen.createState()` | Flutter `WalletScreen`-ийг виджетийн модонд анх оруулахад дуудна. `_WalletScreenState()` объект үүсгэж буцаана. [32-р мөр](lib/Screens/wallet_screen.dart#L32) |
| `Widget _WalletScreenState.build(BuildContext context)` | Дээд мөр, тухайн горимын үндсэн хэсгийг багтаасан `Scaffold` буцаана. `_title` ба `_backAction`-ийг `_WalletTopBar`-д өгч, доор нь `_buildSheet()`-ийн үр дүнг харуулна. [96-р мөр](lib/Screens/wallet_screen.dart#L96) |

**`String get _title`** · [49-р мөр](lib/Screens/wallet_screen.dart#L49)

Түрийвчийн `build()` гарчгийн текстийг уншина. `_sheetMode == 1` үед `_chargeTab == 0` бол «Түрийвч цэнэглэх», бусад табад «Түрийвчтэй холбох». Горим 2-т «Төлбөр нэмэх», бусад үед «Түрийвч».

Жишээ — `_WalletTopBar(title: _title, hasUnreadNotifications: widget.hasUnreadNotifications)`

**`VoidCallback? get _backAction`** · [61-р мөр](lib/Screens/wallet_screen.dart#L61)

`_WalletTopBar`-ын суманд өгөх параметргүй функц эсвэл `null` буцаана. Данс холбох табаас картын таб руу, бусад дэд горимоос үндсэн түрийвч рүү буцна. Үндсэн горимд эцгээс ирсэн `widget.onBack`-ийг ашиглана. Тэр нь `null` бөгөөд өмнөх route байвал `Navigator.pop`, үгүй бол `null` өгнө. Getter-ийг унших мөчид шилжилт хийхгүй.

Жишээ — `onBack: _backAction`

**`Future<void> _pay(PendingPayment p)`** · [75-р мөр](lib/Screens/wallet_screen.dart#L75)

`_buildPendingList()` дахь мөрийн «Төлөх» товч нэг `PendingPayment` өгнө. Тэр ID `_payingIds` дотор байвал шууд дуусна. Үгүй бол ID-г тэмдэглэж `_pendingService.pay(p)`-ийг хүлээнэ. Амжилт эсвэл алдааны `SnackBar` үзүүлж, дэлгэц идэвхтэй бол төгсгөлд ID-г багцаас хасна.

Жишээ — `onPay: _payingIds.contains(p.id) ? null : () => _pay(p)`

**`Widget _buildSheet()`** · [136-р мөр](lib/Screens/wallet_screen.dart#L136)

Түрийвчийн `build()`-д `_sheetMode`-оор харуулах виджетээ сонгоно. 1 → `_ChargeView`, 2 → `_PayView`, 0 ба үндсэн салаа → `_walletFirstTab()`. 3, 4-ийн салаанд одоогоор зөвхөн тайлбар мөр байгаа тул мөн үндсэн салаа руу үргэлжилнэ.

Жишээ — `Expanded(child: _buildSheet())`

**`Widget _walletFirstTab()`** · [170-р мөр](lib/Screens/wallet_screen.dart#L170)

`_buildSheet()`-ийн үндсэн горимд гүйлгээний урсгал сонсдог виджет өгнө. Үлдэгдэлд орлогыг нэмж, зарлагыг хасна. «Нэмэх» нь горим 1, картын таб 0-ийг нээнэ. «Төлбөр» нь горим 2-ыг нээнэ. Доод хэсэгт `_tabIndex`-ээр түүх эсвэл хүлээгдэж буй жагсаалтыг сонгоно.

Жишээ — `return _walletFirstTab();`

**`Widget _buildTransactionList(List<TransactionItem> items)`** · [250-р мөр](lib/Screens/wallet_screen.dart#L250)

`_walletFirstTab()`-д түүхийн таб сонгогдсон үед `items` буюу урсгалаас ирсэн гүйлгээний жагсаалтыг өгнө. Хоосон бол «Гүйлгээ байхгүй байна» гэсэн виджет, бусад үед элемент бүрийг `_TransactionRow` болгох `ListView.builder` буцаана.

Жишээ — `_buildTransactionList(items)`

**`Widget _buildPendingList()`** · [262-р мөр](lib/Screens/wallet_screen.dart#L262)

`_walletFirstTab()`-аас хүлээгдэж буй табад орж `_pendingStream`-ийг сонсдог `StreamBuilder` буцаана. Алдаа, хүлээлт, хоосон төлөвийг харуулна. Төлбөр ирвэл `_PendingRow` үүсгэж, төлөх callback-ийг тухайн `p`-д холбоно.

Жишээ — `_buildPendingList()`

### `_ChargeView`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _ChargeView({required WalletService wallet, required int tab, required ValueChanged<int> onTabChanged, required VoidCallback onDone})`** · [310-р мөр](lib/Screens/wallet_screen.dart#L310)

`_WalletScreenState._buildSheet()`-ийн цэнэглэх горим. `wallet` нь өгөгдөл бичих үйлчилгээ, `tab` нь картын 0 эсвэл дансны 1 индекс. `onTabChanged(int)` сонгосон индексийг эцэг виджетэд өгнө. `onDone()` амжилтын дараа үндсэн түрийвч рүү буцаана.

Жишээ —

```dart
_ChargeView(
  wallet: _wallet,
  tab: _chargeTab,
  onTabChanged: (i) => setState(() => _chargeTab = i),
  onDone: () => setState(() {
    _sheetMode = 0;
    _chargeTab = 0;
  }),
)
```

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<_ChargeView> _ChargeView.createState()` | Flutter `_ChargeView`-ийг виджетийн модонд анх оруулахад дуудна. `_ChargeViewState()` объект үүсгэж буцаана. [318-р мөр](lib/Screens/wallet_screen.dart#L318) |
| `Widget _ChargeViewState.build(BuildContext context)` | `_SheetShell` дотор таб сонгогч болон гүйлгэж харах форм буцаана. `widget.tab == 0` бол `_cardTab()`, бусад үед `_accountTab()`-аас ирсэн элементүүдийг `Column.children`-д задалж нэмнэ. [446-р мөр](lib/Screens/wallet_screen.dart#L446) |
| `void _ChargeViewState.dispose()` | Flutter карт, дансны формын төлөвийг устгахад нэр, дугаар, CVC, хугацаа, үнийн таван controller-ийг чөлөөлөөд `super.dispose()` дуудна. Дотор нь `_name.dispose(); _number.dispose(); _cvc.dispose(); _expiry.dispose(); _value.dispose();`. [347-р мөр](lib/Screens/wallet_screen.dart#L347) |

**`void _snack(String msg)`** · [356-р мөр](lib/Screens/wallet_screen.dart#L356)

`_sendCard()` ба `_linkAccount()` шалгалт, амжилт, алдааны нэг `String msg` өгнө. Одоогийн `context`-ийн `ScaffoldMessenger`-т тухайн тексттэй `SnackBar` үзүүлнэ.

Жишээ — `_snack('Карт хадгалагдлаа');`

**`Future<void> _sendCard()`** · [360-р мөр](lib/Screens/wallet_screen.dart#L360)

Картын «ИЛГЭЭХ» товч нэр, дугаар, хугацаа, CVC, `value`-г controller-уудаас уншина. Нэр заавал байна, дугаар 16, CVC 3 оронтой. Талбарын шошго `YY/MM` боловч функц дөрвөн тэмдэгт `YYMM` уншина. Жишээлбэл, 2035 оны 6-р сар бол `3506`. Одоогийн нөхцөл зөвхөн ирээдүйн жил, 02–11 сарыг нэвтрүүлнэ. Шалгалт өнгөрвөл `widget.wallet.addCard(...)`-ийг хүлээж, мэдэгдэл үзүүлээд `widget.onDone()` дуудна. `value`-г текстээр дамжуулна.

Жишээ — `onTap: _busy ? null : _sendCard`

**`Future<void> _linkAccount()`** · [415-р мөр](lib/Screens/wallet_screen.dart#L415)

«Аккаунт» хэсгийн «ДАРААХ» товч сонгогдсон `_account` индексээр төрлийн нэрийг авна. `widget.wallet.linkAccount(...)` амжилттай бол 1000 нэгжийн туршилтын орлогын мэдэгдэл үзүүлээд `onDone()` дуудна. Алдаанд мэдэгдэл өгч, формын ачааллын төлөвийг сэргээнэ.

Жишээ — `onTap: _busy ? null : _linkAccount`

**`InputDecoration _dec(String label)`** · [430-р мөр](lib/Screens/wallet_screen.dart#L430)

`_cardTab()` картын талбар бүрийн харагдах шошгыг `label`-д өгнө. Тэр текст, зай, энгийн болон фокустай хүрээний тохиргоо бүхий `InputDecoration` буцаана.

Жишээ — `TextField(controller: _name, decoration: _dec('КАРТ ДЭЭРХ НЭР'))`

**`List<Widget> _cardTab()`** · [466-р мөр](lib/Screens/wallet_screen.dart#L466)

`_ChargeViewState.build()` картын табын `Column.children` дотор хэрэглэнэ. Картын урьдчилсан дүрслэл, нэр, дугаар, CVC, хугацаа, `value` талбар, илгээх товчны `List<Widget>` өгнө. `...` нь жагсаалтын элемент бүрийг эцэг жагсаалтад нэмдэг.

Жишээ — `if (widget.tab == 0) ..._cardTab()`

**`List<Widget> _accountTab()`** · [535-р мөр](lib/Screens/wallet_screen.dart#L535)

`_ChargeViewState.build()`-ийн дансны табд оруулах `List<Widget>` өгнө. Сонголтын мөр дарахад `_account = i` болж, хажууд тэмдэг гарна. «ДАРААХ» нь сонгосон нэрийг ашиглах `_linkAccount`-д холбогдоно.

Жишээ — `..._accountTab()`

### `_AccountOption`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _AccountOption(String title, String subtitle, IconData icon)`** · [325-р мөр](lib/Screens/wallet_screen.dart#L325)

`_ChargeViewState._accounts`-д данс холбох нэг сонголт бүтээнэ. Эдгээр нь байрлалаар өгдөг гурван параметр. `title` нь хадгалагдах төрлийн нэр, `subtitle` нь мөрөн дээрх тайлбар, `icon` нь дүрс. Кодод Bank Link, Microdeposits, Paypal гэсэн сонголтууд бий.

Жишээ — `const _AccountOption('Bank Link', 'Connect your bank\naccount to deposit & fund', Icons.account_balance)`

### `_CardPreview`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _CardPreview({required String number, required String name, required String expiry})`** · [595-р мөр](lib/Screens/wallet_screen.dart#L595)

`_ChargeViewState._cardTab()`-ийн `AnimatedBuilder` нэр, дугаар, хугацааны controller өөрчлөгдөх бүрд гурван текстийг өгнө.

Жишээ — `_CardPreview(number: _number.text, name: _name.text, expiry: _expiry.text)`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _CardPreview.build(BuildContext context)` | Картын дүрслэл буцаана. Оруулсан дугаарыг дөрөв дөрвөөр бүлэглэж, дутуу байрыг `•`-ээр нөхнө. Нэрийг том үсгээр бичиж, хоосон нэр болон хугацааны оронд `CARD HOLDER`, `YY/MM` харуулна. [602-р мөр](lib/Screens/wallet_screen.dart#L602) |

### `_PayView`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _PayView({required WalletService wallet, required VoidCallback onDone})`** · [662-р мөр](lib/Screens/wallet_screen.dart#L662)

`_WalletScreenState._buildSheet()`-ийн төлбөр нэмэх горим. `wallet` нь төрлүүд уншиж төлбөр хадгалах үйлчилгээ. `onDone()` нь хадгалсны дараа хүлээгдэж буй төлбөрийн табыг нээнэ.

Жишээ —

```dart
_PayView(
  wallet: _wallet,
  onDone: () => setState(() {
    _sheetMode = 0;
    _tabIndex = 1;
  }),
)
```

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `State<_PayView> _PayView.createState()` | Flutter `_PayView`-ийг виджетийн модонд анх оруулахад дуудна. `_PayViewState()` объект үүсгэж буцаана. [665-р мөр](lib/Screens/wallet_screen.dart#L665) |
| `void _PayViewState.initState()` | Flutter төлбөрийн формын энэ төлөвийг анх үүсгэхэд нэг удаа дуудна. `super.initState()`-ийн дараа сонгох төрлүүдийг бэлдэх үйлдлийг эхлүүлнэ. Төрлийн жагсаалт UI-д `_types` урсгалаар орж ирнэ. Дотор нь `widget.wallet.seedExpenseTypesIfEmpty();`. [677-р мөр](lib/Screens/wallet_screen.dart#L677) |
| `Widget _PayViewState.build(BuildContext context)` | `_SheetShell` дотор төрлийн цэс, үнийн дүн, огноо, төлбөр нэмэх товчтой форм буцаана. Цэсний `onChanged(id)` сонгосон `ExpenseType`-ийг ID-аар олж хадгална. Огнооны талбар `_pickDate`, нэмэх товч `_submit`-ийг дуудна. [746-р мөр](lib/Screens/wallet_screen.dart#L746) |
| `void _PayViewState.dispose()` | Flutter төлбөр нэмэх формын төлөвийг устгахад дүнгийн `TextEditingController`-ийг чөлөөлнө. Дотор нь `_amount.dispose(); super.dispose();`. [683-р мөр](lib/Screens/wallet_screen.dart#L683) |

**`void _snack(String msg)`** · [688-р мөр](lib/Screens/wallet_screen.dart#L688)

`_PayViewState._submit()` нь хэрэглэгчид харуулах `String msg` өгнө. Мессежийг формын `ScaffoldMessenger` дээр `SnackBar` болгож үзүүлнэ.

Жишээ — `_snack('Үнийн дүнг зөв оруулна уу');`

**`Future<void> _pickDate()`** · [692-р мөр](lib/Screens/wallet_screen.dart#L692)

Огнооны талбар дарахад өнөөдрөөс 2100-01-01 хүртэл сонгох `showDatePicker` нээнэ. Сонголт хийвэл `_date`-д хадгалж формоо шинэчилнэ. Цуцалбал өмнөх утга хэвээр байна. Сонгосон огноог энэ функцийн буцаах утгаас авахгүй, формын `_date` талбараас уншина.

Жишээ — `onTap: _pickDate`

**`Future<void> _submit()`** · [706-р мөр](lib/Screens/wallet_screen.dart#L706)

«Төлбөр нэмэх» товч төрлийг `_selected`-ээс, дүнг `_amount.text`-ээс, огноог `_date`-ээс уншина. Аравтын таслалыг цэг болгож `double.tryParse` хийнэ. Төрөл сонгоогүй, дүн задрахгүй эсвэл `<= 0` бол мэдэгдэл харуулна. Зөв оролтод `PendingPayment(id: '', ...)` бүтээж, `widget.wallet.addPending(...)`-ийг хүлээнэ. Амжилтад `onDone()` ажиллаж хүлээгдэж буй жагсаалтад орно.

Жишээ — `onTap: _busy ? null : _submit`

**`Widget _label(String text)`** · [738-р мөр](lib/Screens/wallet_screen.dart#L738)

`_PayViewState.build()`-д гүйлгээний нэр, дүн, огноо, төлбөрийн хэсгийн гарчиг тавина. `text` нь харагдах бичвэр. Түүнийг зайтай `Text` болгон ороосон `Widget` буцаана.

Жишээ — `_label('ҮНИЙН ДҮН')`

### `_SheetShell`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _SheetShell({required Widget child})`** · [868-р мөр](lib/Screens/wallet_screen.dart#L868)

`_ChargeViewState.build()` болон `_PayViewState.build()` нь өөрсдийн формын виджетийг `child`-аар өгдөг.

Жишээ — `_SheetShell(child: SingleChildScrollView(child: Column(children: [_label('ОГНОО')])))`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _SheetShell.build(BuildContext context)` | Дээд булангаа дугуйлсан цагаан `Container` буцааж, `child`-ийг дотор нь байрлуулна. [871-р мөр](lib/Screens/wallet_screen.dart#L871) |

### `_OutlineButton`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _OutlineButton({required String label, required bool busy, required VoidCallback? onTap})`** · [888-р мөр](lib/Screens/wallet_screen.dart#L888)

`_cardTab()`, `_accountTab()` нь `label`-д товчны бичиг, `busy`-д ачааллын төлөв, `onTap`-д үйлдлээ өгнө. `onTap` аргументыг заавал бичих боловч `null` утга зөвшөөрнө.

Жишээ — `_OutlineButton(label: 'ИЛГЭЭХ', busy: _busy, onTap: _busy ? null : _sendCard)`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _OutlineButton.build(BuildContext context)` | `OutlinedButton` буцаана. `busy` дүрслэлийг эргэлдэх заагч болгодог. Товчийг идэвхгүй болгох утгыг эцэг нь `onTap: null` гэж дамжуулна. [895-р мөр](lib/Screens/wallet_screen.dart#L895) |

### `_WalletTopBar`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _WalletTopBar({required String title, required bool hasUnreadNotifications, VoidCallback? onNotificationTap, VoidCallback? onBack})`** · [928-р мөр](lib/Screens/wallet_screen.dart#L928)

Түрийвчийн `build()` гарчиг, уншаагүй мэдэгдлийн төлөв, хонх дарах болон буцах үйлдлийг өгнө.

Жишээ —

```dart
_WalletTopBar(
  title: _title,
  hasUnreadNotifications: widget.hasUnreadNotifications,
  onNotificationTap: widget.onNotificationTap,
  onBack: _backAction,
)
```

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _WalletTopBar.build(BuildContext context)` | Гарчиг, хонх, боломжтой үед буцах сумтай мөр буцаана. `onBack == null` үед сум далд байна. Уншаагүй мэдэгдэлтэй бол хонхны цэгийг зурна. [936-р мөр](lib/Screens/wallet_screen.dart#L936) |

### `_ActionButton`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _ActionButton({required IconData icon, required String label, required VoidCallback onTap})`** · [1012-р мөр](lib/Screens/wallet_screen.dart#L1012)

`_walletFirstTab()` нь `icon`, `label`, параметргүй `onTap` дамжуулж «Нэмэх», «Төлбөр» товч үүсгэнэ.

Жишээ — `_ActionButton(icon: Icons.qr_code_scanner, label: 'Төлбөр', onTap: () => setState(() => _sheetMode = 2))`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _ActionButton.build(BuildContext context)` | `GestureDetector` бүхий дүрстэй товч буцаана. Дарвал өгсөн callback ажиллана. Одоогийн «Төлбөр» товч төлбөр нэмэх формыг нээнэ. [1019-р мөр](lib/Screens/wallet_screen.dart#L1019) |

### `_SegmentedTabs`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _SegmentedTabs({required List<String> labels, required int selectedIndex, required ValueChanged<int> onChanged})`** · [1052-р мөр](lib/Screens/wallet_screen.dart#L1052)

Үндсэн түрийвч болон `_ChargeView` ашиглана. `labels` нь сонголтын нэрс, `selectedIndex` нь одоогийн индекс. `onChanged` нь сонгосон `int` индексийг эцэг виджетэд дамжуулна.

Жишээ — `_SegmentedTabs(labels: const ['Картууд', 'Аккаунт'], selectedIndex: widget.tab, onChanged: widget.onTabChanged)`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _SegmentedTabs.build(BuildContext context)` | Сонголт бүрийн товчийг зурж, `i == selectedIndex` товчийг ялгана. Дарахад `onChanged(i)` ажиллана. Сонголтыг хадгалж, шинэ `selectedIndex` өгөх үүргийг эцэг виджет гүйцэтгэнэ. [1059-р мөр](lib/Screens/wallet_screen.dart#L1059) |

### `_TileIcon`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _TileIcon({required IconData icon})`** · [1117-р мөр](lib/Screens/wallet_screen.dart#L1117)

`_PendingRow` болон `_TransactionRow` дүнгийн хажууд зурах `IconData`-гаа өгдөг.

Жишээ — `_TileIcon(icon: payment.icon)`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _TileIcon.build(BuildContext context)` | `icon`-ийг тогтмол хэмжээтэй, дэвсгэртэй `Container` дотор байрлуулсан виджет буцаана. [1120-р мөр](lib/Screens/wallet_screen.dart#L1120) |

### `_TransactionRow`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _TransactionRow({required TransactionItem item})`** · [1136-р мөр](lib/Screens/wallet_screen.dart#L1136)

`_buildTransactionList()` жагсаалтын нэг `TransactionItem`-ийг өгнө.

Жишээ — `_TransactionRow(item: items[i])`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _TransactionRow.build(BuildContext context)` | Түрийвчийн түүхийн мөр буцаана. Нэр, `formatDate(item.date)`, чиглэлийн сум, орлого эсвэл зарлагын тэмдэг, `$` бүхий дүнг харуулна. [1139-р мөр](lib/Screens/wallet_screen.dart#L1139) |

### `_PendingRow`

[lib/Screens/wallet_screen.dart](lib/Screens/wallet_screen.dart)

**`const _PendingRow({required PendingPayment payment, required VoidCallback? onPay})`** · [1186-р мөр](lib/Screens/wallet_screen.dart#L1186)

`_buildPendingList()` нэг `PendingPayment` болон төлөх callback-ийг өгнө. `onPay` нэрлэсэн аргумент заавал байна. Яг одоо төлж байгаа мөрийн утга `null`.

Жишээ — `_PendingRow(payment: p, onPay: _payingIds.contains(p.id) ? null : () => _pay(p))`

| Flutter-ийн дууддаг арга | Хэзээ ажиллаж, юу өгөх вэ? |
| --- | --- |
| `Widget _PendingRow.build(BuildContext context)` | Хүлээгдэж буй төлбөрийн нэр, дүрс, төлөх огноо, «Төлөх» товчтой мөр буцаана. Товч дарахад `onPay` ажиллана. Энэ мөрөнд `payment.amount`-ийг текстээр харуулдаггүй. [1189-р мөр](lib/Screens/wallet_screen.dart#L1189) |

<a id="services"></a>

## Firebase үйлчилгээ

Доорх бүх дэд цуглуулга `users/{uid}` баримтын доор байна. `uid` нь Firebase Auth-ийн хэрэглэгчийн ID.

| Зам | Юу хадгалах вэ? |
| --- | --- |
| `users/{uid}` | Профайлын нэр, имэйл, үүсгэсэн цаг |
| `users/{uid}/transactions/{id}` | Бүртгэгдсэн орлого, зарлага |
| `users/{uid}/pending_payments/{id}` | Төлөхөөр товлосон төлбөр |
| `users/{uid}/cards/{id}` | Лабораторийн картын оруулсан мэдээлэл |
| `users/{uid}/linkedAccounts/{id}` | Холбохоор сонгосон дансны төрөл |
| `users/{uid}/expenseTypes/{id}` | Төлбөр нэмэх цэсний нэр, дүрсний түлхүүр |

### `AuthService`

`final auth = AuthService();` гэж параметргүй үндсэн байгуулагчаар үүсгэнэ. Дотроо Firebase Auth болон `UserService()`-ийг ашигладаг. [lib/services/auth_service.dart](lib/services/auth_service.dart)

**`User? get currentUser`** · [9-р мөр](lib/services/auth_service.dart#L9)

`HomePage`, `WalletScreen`, `ProfileScreen`-д тухайн мөчийн Firebase хэрэглэгчийг өгнө. Нэвтрээгүй үед `null`. Нүүр, түрийвчийн код `!` хэрэглэдэг тул эдгээр дэлгэц нэвтэрсэн хэрэглэгчийн `uid`-д тулгуурладаг.

Жишээ — `final user = AuthService().currentUser;`

**`Stream<User?> get authStateChanges`** · [10-р мөр](lib/services/auth_service.dart#L10)

Нэвтрэлтийн төлөв өөрчлөгдөх бүрд `User` эсвэл `null` өгдөг урсгал. Жишээний `changes`-ийг `StreamBuilder<User?>`-ийн `stream`-д өгч болно. Одоогийн `AuthGate` яг энэ мэдээллийг SDK-ийн `FirebaseAuth.instance.authStateChanges()` дуудлагаар шууд авдаг.

Жишээ — `final changes = AuthService().authStateChanges;`

**`Future<void> signIn({required String email, required String password})`** · [12-р мөр](lib/services/auth_service.dart#L12)

Нэвтрэх дэлгэцийн `_submit()` хоёр нэрлэсэн утгыг дамжуулна. `email` нь имэйл, `password` нь оруулсан нууц үг. Firebase нэвтрүүлж дуусахад `await` үргэлжилнэ. Буруу мэдээлэл зэрэг алдааг дэлгэц `FirebaseAuthException`-оор барина.

Жишээ — `await _auth.signIn(email: email, password: password);`

**`Future<void> register({required String fullName, required String email, required String password})`** · [16-р мөр](lib/services/auth_service.dart#L16)

Бүртгүүлэх дэлгэцийн `_register()` нэр, имэйл, нууц үг дамжуулна. Firebase Auth бүртгэл үүсгэж, хэрэглэгч ирсэн бол нэрийг шинэчлэн `reload()` хийгээд `users/{uid}`-д профайл бичнэ. `credential.user == null` үед эрт дуусна. Firestore бичилт сүүлд алдаа өгвөл өмнө нь үүссэн Auth бүртгэл үлдэж болно.

Жишээ — `await _auth.register(fullName: fullName, email: email, password: password);`

**`Future<void> signOut()`** · [36-р мөр](lib/services/auth_service.dart#L36)

`ProfileScreen`-ийн «Гарах» товч дуудна. Firebase нэвтрэлтийг дуусгана. Дараагийн `/login` шилжилтийг `await`-ийн дараа товчны callback өөрөө гүйцэтгэдэг.

Жишээ — `await auth.signOut();`

**`static String errorMessage(FirebaseAuthException e)`** · [39-р мөр](lib/services/auth_service.dart#L39)

Нэвтрэх, бүртгүүлэх функцийн `on FirebaseAuthException catch (e)` дотор классын нэрээр дуудна. `e.code`-д тохирох Монгол мессеж өгнө. Жишээ нь `invalid-credential` → «Имэйл эсвэл нууц үг буруу байна». Танихгүй кодод `e.message`, тэр нь `null` бол кодтой текст өгнө.

Жишээ — `final message = AuthService.errorMessage(e);`

| `e.code` | `errorMessage(e)`-ийн харуулах текст |
| --- | --- |
| `invalid-email` | Имэйл хаяг буруу байна |
| `user-disabled` | Энэ хэрэглэгчийн эрх хаагдсан байна |
| `user-not-found`, `wrong-password`, `invalid-credential` | Имэйл эсвэл нууц үг буруу байна |
| `email-already-in-use` | Энэ имэйл аль хэдийн бүртгэлтэй байна |
| `weak-password` | Нууц үг хэт хялбар байна |
| `too-many-requests` | Олон удаа оролдлоо. Түр хүлээгээд дахин оролдоно уу |
| `network-request-failed` | Интернэт холболтоо шалгана уу |

### `UserService`

`final profiles = UserService();` гэж параметргүй үүсгэнэ. Энэ объект Firestore-ийн `users` цуглуулгатай ажилладаг. [lib/services/user_service.dart](lib/services/user_service.dart)

**`Future<void> createUser(AppUser user)`** · [7-р мөр](lib/services/user_service.dart#L7)

`AuthService.register()`-аас нэг `AppUser` авна. `users/{user.uid}` баримтад `user.toMap()`-ийг `set` хийнэ. Ижил ID-тай баримт байвал түүний агуулгыг бүхэлд нь бичнэ.

Жишээ — `await _userService.createUser(AppUser(uid: user.uid, fullName: fullName, email: email));`

**`Future<AppUser?> getUser(String uid)`** · [11-р мөр](lib/services/user_service.dart#L11)

`uid`-тай профайлыг нэг удаа уншина. `await`-ийн дараа баримттай бол `AppUser`, баримт байхгүй бол `null`. Одоогийн дэлгэцүүд энэ аргыг дууддаггүй. Жишээг профайлын мэдээллийг Firestore-оос авах газарт хэрэглэж болно.

Жишээ — `final profile = await UserService().getUser(uid);`

### `TransactionService`

[lib/services/transaction_services.dart](lib/services/transaction_services.dart)

**`TransactionService(String uid)`** · [7-р мөр](lib/services/transaction_services.dart#L7)

Нэвтэрсэн хэрэглэгчийн `uid`-аар зөвхөн тэр хүний гүйлгээний цуглуулгыг заах `TransactionService` объект үүсгэнэ. Нүүр болон түрийвч хоёр өөрсдийн урсгалыг үүгээр авдаг.

Жишээ — `final service = TransactionService(user.uid);`

**`CollectionReference<Map<String, dynamic>> get _col`** · [9-р мөр](lib/services/transaction_services.dart#L9)

`TransactionService` дотроос `users/{uid}/transactions`-ыг заах `CollectionReference` авна. `watchTransactions()`, `addTransaction()`, `deleteTransaction()` гурав энэ замыг хуваалцдаг.

Жишээ — `final ref = _col.doc(id);`

**`Stream<List<TransactionItem>> watchTransactions()`** · [15-р мөр](lib/services/transaction_services.dart#L15)

`HomePage`, `WalletScreen` нь урсгалыг `StreamBuilder<List<TransactionItem>>`-д дамжуулна. Шинэ өгөгдөл ирэх болгонд `date`-аар буурахаар эрэмбэлсэн жагсаалт өгнө. Хамгийн сүүлийн гүйлгээ эхэнд байна.

Жишээ — `final stream = TransactionService(user.uid).watchTransactions();`

**`Future<void> addTransaction(TransactionItem item)`** · [22-р мөр](lib/services/transaction_services.dart#L22)

`item` нь бэлэн `TransactionItem`. `item.toMap()`-ийг `transactions`-д шинэ автомат ID-тай бичнэ. Одоогоор UI-д шууд дуудлагагүй. Данс холбох болон төлөх урсгал тус бүр өөрийн багц бичилтээр гүйлгээ үүсгэдэг.

Жишээ — `await TransactionService(uid).addTransaction(item);`

**`Future<void> deleteTransaction(String id)`** · [26-р мөр](lib/services/transaction_services.dart#L26)

`id` нь устгах гүйлгээний Firestore баримтын ID. Устгал дуусахад `Future` биелнэ. Одоогийн дэлгэцэнд энэ аргад холбосон товч байхгүй.

Жишээ — `await TransactionService(uid).deleteTransaction(item.id);`

### `PendingPaymentService`

[lib/services/pending_payment_service.dart](lib/services/pending_payment_service.dart)

**`PendingPaymentService(String uid)`** · [8-р мөр](lib/services/pending_payment_service.dart#L8)

`uid`-аар хэрэглэгчийн хүлээгдэж буй төлбөр, гүйлгээний замд ханддаг объект үүсгэнэ. Түрийвч төлбөр сонсож, төлөхөд хэрэглэнэ. `WalletService.addPending()` ч энэ үйлчилгээг үүсгэдэг.

Жишээ — `final service = PendingPaymentService(user.uid);`

**`DocumentReference<Map<String, dynamic>> get _userDoc`** · [10-р мөр](lib/services/pending_payment_service.dart#L10)

Энэ классын `_pending`, `_transactions` getter хэрэглэгчийн `users/{uid}` баримтыг заах `DocumentReference`-ээс дэд цуглуулгаа авна.

Жишээ — `final pending = _userDoc.collection('pending_payments');`

**`CollectionReference<Map<String, dynamic>> get _pending`** · [13-р мөр](lib/services/pending_payment_service.dart#L13)

`users/{uid}/pending_payments`-ийн `CollectionReference` өгнө. `watchPending()`, `addPending(p)`, `pay(p)` дотроос төлбөр сонсох, бичих, уншихад ашигладаг.

Жишээ — `final ref = _pending.doc(p.id);`

**`CollectionReference<Map<String, dynamic>> get _transactions`** · [16-р мөр](lib/services/pending_payment_service.dart#L16)

`pay(p)` дотор тухайн хэрэглэгчийн `transactions` цуглуулгын `CollectionReference`-ийг өгнө. Үүгээр төлөгдсөн дүнгийн шинэ зарлагын баримтын замыг үүсгэнэ.

Жишээ — `tx.set(_transactions.doc(), expense.toMap());`

**`Stream<List<PendingPayment>> watchPending()`** · [20-р мөр](lib/services/pending_payment_service.dart#L20)

`_WalletScreenState` урсгалыг хадгалж, `_buildPendingList()`-д сонсоно. Жагсаалт шинэчлэгдэх бүрд `dueDate`-аар өсөх дарааллаар өгнө. Хамгийн эрт төлөх өдөр эхэнд байна.

Жишээ — `final stream = _pendingService.watchPending();`

**`Future<void> addPending(PendingPayment p)`** · [27-р мөр](lib/services/pending_payment_service.dart#L27)

`WalletService.addPending()`-аас `PendingPayment` хүлээн авч `p.toMap()`-ийг `pending_payments`-д автомат ID-тай бичнэ. Шинэ ID-г дараа нь `watchPending()`-ээр ирэх объектын `id`-аас авна.

Жишээ — `await PendingPaymentService(uid).addPending(p);`

**`Future<void> pay(PendingPayment p)`** · [30-р мөр](lib/services/pending_payment_service.dart#L30)

`_WalletScreenState._pay(p)` нь жагсаалтаас авсан, бодит `p.id`-тай төлбөрийг өгнө. Нэг Firestore transaction дотор уг баримт байгаа эсэхийг уншина. Байвал `p.title`, `p.amount`-аар тухайн мөчийн огноотой зарлага үүсгээд хүлээгдэж буй баримтыг устгана. Байхгүй бол нэмэлт зарлага үүсгэхгүй дуусна. Хоёр бичилт хамт баталгаажна.

Жишээ — `await _pendingService.pay(p);`

### `WalletService`

[lib/services/wallet_service.dart](lib/services/wallet_service.dart)

**`WalletService(String uid)`** · [31-р мөр](lib/services/wallet_service.dart#L31)

Тухайн `uid`-ийн карт, холбосон данс, төлбөрийн төрлүүд болон хүлээгдэж буй төлбөртэй ажиллах объект үүсгэнэ. `_WalletScreenState` энэ объектоо `_ChargeView` болон `_PayView` рүү дамжуулдаг.

Жишээ — `final wallet = WalletService(user.uid);`

**`DocumentReference<Map<String, dynamic>> get _user`** · [35-р мөр](lib/services/wallet_service.dart#L35)

`addCard()`, `linkAccount()`, `watchExpenseTypes()`, `seedExpenseTypesIfEmpty()` нь `users/{uid}`-ийг заах энэ `DocumentReference`-ээс дэд цуглуулгаа олно.

Жишээ — `final cards = _user.collection('cards');`

**`Future<void> addCard({required String holderName, required String cardNumber, required String cvc, required String expiry, required String value})`** · [40-р мөр](lib/services/wallet_service.dart#L40)

`_ChargeViewState._sendCard()`-аас нэр, дугаар, CVC, дуусах хугацаа, `value`-г таван `String`-ээр авна. Лабораторийн туршилтын эдгээр утга `users/{uid}/cards`-д өгсөн хэлбэрээрээ, серверийн `createdAt` цагтай хадгалагдана. Жишээнд зохиомол өгөгдөл ашиглав. Үлдэгдлийг `transactions`-оос тооцдог тул дан карт хадгалах үйлдэл үлдэгдэлд нөлөөлөхгүй.

Жишээ —

```dart
await widget.wallet.addCard(
  holderName: 'DEMO USER',
  cardNumber: '0000000000000000',
  cvc: '000',
  expiry: '3506',
  value: '25',
);
```

**`Future<void> linkAccount(String type)`** · [59-р мөр](lib/services/wallet_service.dart#L59)

`_ChargeViewState._linkAccount()` сонгосон дансны төрлийн нэрийг `type`-д өгнө. Firestore-ийн нэг `WriteBatch` нь `linkedAccounts`-д бүртгэл, `transactions`-д `amount: 1000`, `isIncome: true` туршилтын орлогыг хамтад нь бичнэ. Дуудлага бүр шинэ хоёр баримт үүсгэнэ.

Жишээ — `await widget.wallet.linkAccount(_accounts[_account].title);`

**`Stream<List<ExpenseType>> watchExpenseTypes()`** · [80-р мөр](lib/services/wallet_service.dart#L80)

`_PayViewState` төрөл сонгох цэсээ энэ урсгалаас дүүргэнэ. `users/{uid}/expenseTypes` өөрчлөгдөх бүрд `title`-аар өсөх дараалалтай `List<ExpenseType>` өгнө. Төрлийн `id` нь баримтын ID байна.

Жишээ — `final types = widget.wallet.watchExpenseTypes();`

**`Future<void> seedExpenseTypesIfEmpty()`** · [93-р мөр](lib/services/wallet_service.dart#L93)

`_PayViewState.initState()` үүнийг эхлүүлдэг. Нэг баримт байгаа эсэхийг `limit(1).get()`-ээр шалгана. Хоосон бол `Netflix`, `Youtube`, `Spotify` гурвыг нэг багцаар бичнэ. Аль хэдийн нэг ч гэсэн төрөлтэй бол дуусна. Энэ дэлгэц `Future`-ийг хүлээлгүй, өөрчлөлтийг урсгалаараа авдаг.

Жишээ — `widget.wallet.seedExpenseTypesIfEmpty();`

**`Future<void> addPending(PendingPayment p)`** · [112-р мөр](lib/services/wallet_service.dart#L112)

`_PayViewState._submit()`-аас авсан `PendingPayment`-ийг тухайн `uid`-ийн `PendingPaymentService(uid).addPending(p)` рүү шилжүүлнэ. Бичилт дуусмагц формын код хүлээгдэж буй төлбөрийн жагсаалтыг нээнэ.

Жишээ — `await widget.wallet.addPending(p);`

<a id="models"></a>

## Өгөгдлийн загвар ба хэлбэржүүлэлт

### `AppUser`

[lib/models/app_user.dart](lib/models/app_user.dart)

**`const AppUser({required String uid, required String fullName, required String email, DateTime? createdAt})`** · [9-р мөр](lib/models/app_user.dart#L9)

Нэвтрэлтийн `uid`, бүтэн нэр, имэйлээр профайлын объект үүсгэнэ. Сонголттой `createdAt` нь үүссэн цаг, орхивол `null`. `AuthService.register()` бүтээсэн объектоо `UserService.createUser()`-д дамжуулна.

Жишээ — `AppUser(uid: user.uid, fullName: fullName, email: email)`

**`factory AppUser.fromMap(Map<String, dynamic> data)`** · [16-р мөр](lib/models/app_user.dart#L16)

`UserService.getUser()` нь `users/{uid}` баримтын `data()`-г өгнө. `uid`, `fullName`, `email` байхгүй бол хоосон мөр авна. `createdAt` нь Firestore `Timestamp` бол `DateTime`, бусад үед `null` бүхий `AppUser` буцаана.

Жишээ — `final profile = AppUser.fromMap(data);`

**`Map<String, dynamic> toMap()`** · [26-р мөр](lib/models/app_user.dart#L26)

`UserService.createUser()` дотор профайлыг бичихдээ дуудна. `uid`, `fullName`, `email`, `createdAt` түлхүүртэй `Map` өгнө. `createdAt` талбарт `FieldValue.serverTimestamp()` өгдөг тул хадгалагдсан цагийг сервер тогтооно.

Жишээ — `await _users.doc(user.uid).set(user.toMap());`

### `TransactionItem`

[lib/models/transaction_item.dart](lib/models/transaction_item.dart)

**`const TransactionItem({required String id, required String title, required DateTime date, required double amount, required bool isIncome})`** · [10-р мөр](lib/models/transaction_item.dart#L10)

Нэг гүйлгээний объект үүсгэнэ. `id` нь баримтын ID, `title` нь тайлбар, `date` нь гүйлгээ бүртгэсэн огноо, `amount` нь дүн. `isIncome: true` нь орлого, `false` нь зарлага. `WalletService.linkAccount()` орлого, `PendingPaymentService.pay()` зарлага үүсгэхдээ шинэ бичлэгийн `id`-д `''` өгдөг.

Жишээ — `TransactionItem(id: '', title: 'Данс холбосон', date: DateTime.now(), amount: 1000, isIncome: true)`

**`factory TransactionItem.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc)`** · [19-р мөр](lib/models/transaction_item.dart#L19)

`watchTransactions()`-ийн `snap.docs` доторх нэг баримтыг нэг `TransactionItem` болгоно. `id`-г `doc.id`-аас авна. Нэр байхгүй бол `''`, дүн байхгүй бол `0.0`, төрөл байхгүй бол `false`. `amount`-ыг `double` болгоно. `date` нь `Timestamp` бол хөрвүүлж, бусад үед төхөөрөмжийн одоогийн цагийг авна.

Жишээ — `final items = snap.docs.map(TransactionItem.fromDoc).toList();`

**`Map<String, dynamic> toMap()`** · [33-р мөр](lib/models/transaction_item.dart#L33)

`addTransaction()`, `linkAccount()`, `pay()` гүйлгээг хадгалахдаа дуудна. `title`, `amount`, `isIncome`, `date` бүхий `Map` өгнө. Огноог `Timestamp.fromDate(date)` болгоно. `id` нь Firestore баримтын замд хадгалагдана.

Жишээ — `batch.set(_user.collection('transactions').doc(), income.toMap());`

### `PendingPayment`

[lib/models/pending_payment.dart](lib/models/pending_payment.dart)

**`const PendingPayment({required String id, required String title, required double amount, required DateTime dueDate, String iconKey = 'other'})`** · [11-р мөр](lib/models/pending_payment.dart#L11)

Төлөхөөр товлосон нэг төлбөр үүсгэнэ. `id` нь баримтын ID, `title` нь төлбөрийн нэр, `amount` нь дүн, `dueDate` нь төлөх өдөр, `iconKey` нь дүрсний түлхүүр. `_PayViewState._submit()` эхний удаа `id: ''` өгнө. `ExpenseType.icon` ч энэ загварын дүрс сонгох дүрмийг ашигладаг.

Жишээ — `PendingPayment(id: '', title: 'Spotify', amount: 12.5, dueDate: DateTime(2027, 1, 15), iconKey: 'music')`

**`IconData get icon`** · [28-р мөр](lib/models/pending_payment.dart#L28)

`_PendingRow.build()` төлбөрийн дүрсээ авна. `youtube` → `smart_display`, `electricity` → `bolt`, `rent` → `home`, `music` → `music_note`. `other` эсвэл бүртгэлгүй түлхүүрт `Icons.receipt_long` өгнө.

Жишээ — `Icon(payment.icon)`

**`factory PendingPayment.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc)`** · [30-р мөр](lib/models/pending_payment.dart#L30)

`watchPending()` баримт тус бүрийг `PendingPayment` болгоно. `doc.id` нь төлөхөд хэрэглэх бодит ID. `title` байхгүй бол `''`, `amount` байхгүй бол `0.0`, `iconKey` байхгүй бол `'other'`. Тоон дүнг `double`, `Timestamp` төрлийн `dueDate`-ийг `DateTime` болгоно. Огноо өөр төрлийн эсвэл байхгүй бол `DateTime.now()` авна.

Жишээ — `final pending = snap.docs.map(PendingPayment.fromDoc).toList();`

**`Map<String, dynamic> toMap()`** · [43-р мөр](lib/models/pending_payment.dart#L43)

`PendingPaymentService.addPending()` нь `p`-г хадгалахад тохирох `Map` авна. `title`, `amount`, `dueDate`, `iconKey` орно. `dueDate` нь `Timestamp`, `id` нь Firestore-ийн шинээр өгөх баримтын нэр болно.

Жишээ — `_pending.add(p.toMap())`

### `ExpenseType`

[lib/services/wallet_service.dart](lib/services/wallet_service.dart)

**`const ExpenseType({required String id, required String title, required String iconKey})`** · [13-р мөр](lib/services/wallet_service.dart#L13)

Сонгох цэсний нэг сонголт үүсгэнэ. `id` нь цэсний утга, `title` нь харагдах нэр, `iconKey` нь дүрсний түлхүүр. `WalletService.watchExpenseTypes()` баримт бүрээс ийм объект бүтээнэ.

Жишээ — `const ExpenseType(id: 'spotify', title: 'Spotify', iconKey: 'music')`

**`IconData get icon`** · [20-р мөр](lib/services/wallet_service.dart#L20)

`_PayViewState.build()` нь цэсний төрөл бүрийн хажууд зурах `IconData`-г уншина. `PendingPayment.icon`-ийн хөрвүүлэлтийг дахин ашигладаг. Жишээ нь Spotify `music_note`, `netflix` гэсэн түлхүүр ерөнхий `receipt_long` дүрс авна.

Жишээ — `Icon(t.icon)`

### Дүн, огнооны туслах функц

[lib/utils/formatters.dart](lib/utils/formatters.dart)

**`String formatMoney(double value)`** · [2-р мөр](lib/utils/formatters.dart#L2)

`value` нь орлого, зарлага эсвэл үлдэгдлийн тоон дүн. Бүхэл рүү тоймлоод мянгат бүрд таслал оруулсан текст буцаана. `BalanceCard`, `TransactionTile`, `_walletFirstTab()`, `_TransactionRow` дүнгээ үзүүлэхдээ дуудна. Валют болон нэмэх, хасах тэмдгийг тухайн виджет залгадаг.

Жишээ — `final text = formatMoney(1999.6); // '2,000'`

**`String formatDate(DateTime d)`** · [10-р мөр](lib/utils/formatters.dart#L10)

`d` огнооны жил, сар, өдрийг уншиж, сар ба өдрийг хоёр оронтой бичсэн `String` буцаана. `TransactionTile`, `_TransactionRow`, `_PendingRow` болон `_PayViewState.build()`-д ашигладаг.

Жишээ — `final text = formatDate(DateTime(2026, 3, 5)); // '2026-03-05'`

<a id="api"></a>

## Flutter, Firebase ба тест

Эдгээр нь аппын код дотроос дууддаг бэлэн API. Хүснэгтийн жишээ бүрийг зүүн талд дурдсан функцийн орчинд уншина.

| Ашиглах газар | Дуудлага ба буцаах утга |
| --- | --- |
| `main()` | `WidgetsFlutterBinding.ensureInitialized()` нь `WidgetsBinding` өгч, Firebase эхлүүлэхийн өмнө Flutter-ийн холболтыг бэлдэнэ. `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` нь `FirebaseApp` өгнө. `runApp(const MyApp())` нь үндсэн виджетийг холбодог, буцаах төрөл `void`. |
| `MyApp.build()`, `AuthGate.build()` | Нэрлэсэн замын `(context) => const LoginScreen()` нь `BuildContext` авч `Widget` өгнө. `FirebaseAuth.instance.authStateChanges()` нь `Stream<User?>` өгнө. `StreamBuilder`-ийн `builder(context, snapshot)` одоогийн өгөгдлөөр `Widget` буцаадаг. |
| Нэвтрэх, бүртгүүлэх, профайлаас гарах | `Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false)` нь өмнөх замуудыг хасаад шинэ дэлгэц нээнэ. Буцаасан `Future<T?>` нь нээсэн route хаагдахад дуусдаг. `(route) => false` нь хуучин зам бүрийг хасах шийдвэр. |
| `_MainPageState.build()` | `onDestinationSelected: (index) { setState(() => _currentIndex = index); }` дотор `index` нь `int`. `setState(...)` нь төлөвийг өөрчлөөд Flutter-д дахин зурахыг мэдэгддэг, буцаах төрөл `void`. |
| `HomePage`, `WalletScreen` | `items.where((e) => e.isIncome)` нь шүүлттэй `Iterable<TransactionItem>` өгнө. `items.fold<double>(0, (s, e) => s + (e.isIncome ? e.amount : -e.amount))` нь нэг `double` үлдэгдэл өгнө. `ListView.builder`-ийн `itemBuilder(context, i)` нь `i` индексийн нэг мөрийн `Widget`-ийг үүсгэнэ. |
| `_PayViewState` | `double.tryParse(text.replaceAll(',', '.'))` нь тоо эсвэл `null` өгнө. `await showDatePicker(context: context, initialDate: initial, firstDate: today, lastDate: DateTime(2100))` нь сонгосон `DateTime`, цуцалбал `null` өгнө. |
| `AuthService` | `signInWithEmailAndPassword(email: email, password: password)` болон `createUserWithEmailAndPassword(email: email, password: password)` нь SDK түвшинд `Future<UserCredential>` өгнө. `register()` нь `credential.user`-ийг уншина. Гаднаас дууддаг энэ аппын `signIn`, `register` хоёрын зарласан төрөл нь `Future<void>`. |
| `UserService` ба үйлчилгээний getter-үүд | `collection('users').doc(uid)` нь баримтын лавлагаа өгдөг. `.doc()` гэвэл шинэ ID-тай лавлагаа үүснэ. `await ref.get()` нь `DocumentSnapshot`, `snapshot.data()` нь тухайн баримтын өгөгдөл эсвэл `null`. |
| `createUser()`, `addPending()`, `addTransaction()` | `ref.set(data)` нь `Future<void>`. `collection.add(data)` нь SDK түвшинд `Future<DocumentReference>` буцааж шинэ ID-тай баримт бичнэ. Аппын `addPending` ба `addTransaction` гадна талд `Future<void>` гэж зарлагдсан. |
| `watchTransactions()`, `watchPending()`, `watchExpenseTypes()` | `collection.orderBy('date', descending: true).snapshots()` нь эрэмбэлсэн snapshot-уудын урсгал. `snap.docs.map(TransactionItem.fromDoc).toList()` нь нэг snapshot дахь баримтуудыг `List<TransactionItem>` болгоно. |
| `linkAccount()`, `seedExpenseTypesIfEmpty()` | `final batch = _db.batch()` нь `WriteBatch` өгнө. `batch.set(ref, data)` нь бичих үйлдэл нэмнэ. `await batch.commit()` дуусахад бүх бичилт хамт баталгаажна. |
| `PendingPaymentService.pay(p)` | `runTransaction((tx) async { … })` дотор `await tx.get(ref)`-ээр одоогийн баримтыг уншаад `tx.set(...)`, `tx.delete(ref)`-ийг нэг үйлдэл болгон гүйцэтгэнэ. Төлбөрийн энэ дуудлага `Future<void>`-оор дуусна. |
| `fromDoc`, `toMap` | `timestamp.toDate()` нь `DateTime`, `Timestamp.fromDate(date)` нь Firestore-ийн `Timestamp` өгнө. `FieldValue.serverTimestamp()` нь бичилт хийхэд серверийн цаг тавих утга өгдөг. |

Дэлгэцийн кодын хавтас диск дээр `lib/Screens` нэртэй. `main.dart`-ийн таван `import` зам `screens/` гэж жижиг үсгээр эхэлсэн тул том, жижиг үсэг ялгадаг орчинд эдгээр зам зөрнө. [main.dart, 5-р мөр](lib/main.dart#L5)

`AppColors.primary`, `AppColors.primaryDark`, `AppColors.accent` нь UI-д шууд уншдаг `static const Color` талбарууд. [app_colors.dart](lib/constants/app_colors.dart)

### Тестийн эхлэх цэг

**`void main()`** · [13-р мөр](test/widget_test.dart#L13)

Тест ажиллуулагч параметргүй `main()`-ийг дуудаж нэг `testWidgets(...)` бүртгэнэ. Callback нь `WidgetTester tester` авч `MyApp`-ийг зурж, `+` дарсны дараа 0-ээс 1 болохыг хүлээдэг. Энэ нь анхны Flutter counter загварын шалгалт хэвээр байна. Түрийвчийн төлбөрийн урсгалыг уг тест шалгахгүй.

Ажиллуулах — `flutter test test/widget_test.dart`

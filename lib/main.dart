import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';
import 'browser_notifications_stub.dart'
    if (dart.library.js_interop) 'browser_notifications_web.dart'
    as browserNotifications;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AuthApp());
}

// Получение имени пользователя
String userName(User user) {
  if (user.displayName?.isNotEmpty == true) {
    return user.displayName!;
  }
  for (final provider in user.providerData) {
    if (provider.displayName?.isNotEmpty == true) {
      return provider.displayName!;
    }
  }
  return user.email?.split('@').first ?? 'Пользователь';
}

// Получение фотографии
String userPhoto(User user) {
  if (user.photoURL?.isNotEmpty == true) {
    return user.photoURL!;
  }
  for (final provider in user.providerData) {
    if (provider.photoURL?.isNotEmpty == true) {
      return provider.photoURL!;
    }
  }
  return '';
}

// Ссылка на данные пользователя
DatabaseReference userRef(User user) {
  return FirebaseDatabase.instance.ref('users/${user.uid}');
}

// Обработка ошибок
String errorText(Object error) {
  if (error is GoogleSignInException) {
    if (error.code == GoogleSignInExceptionCode.canceled) {
      return 'Авторизация Google отменена.';
    }
    return 'Ошибка Google: ${error.description ?? error.code.name}';
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'wrong-password':
      case 'user-not-found':
        return 'Неверная почта или пароль.';
      case 'email-already-in-use':
        return 'Эта почта уже зарегистрирована.';
      case 'invalid-email':
        return 'Некорректная электронная почта.';
      case 'weak-password':
        return 'Пароль недостаточно надёжный.';
      case 'password-does-not-meet-requirements':
        return 'Пароль не соответствует требованиям.';
      case 'popup-closed-by-user':
      case 'web-context-canceled':
      case 'cancelled-popup-request':
        return 'Авторизация отменена.';
      case 'popup-blocked':
        return 'Разрешите всплывающие окна.';
      case 'account-exists-with-different-credential':
        return 'Войдите первоначальным способом.';
      case 'network-request-failed':
        return 'Проверьте подключение к интернету.';
      case 'too-many-requests':
        return 'Слишком много попыток.';
      case 'unauthorized-domain':
        return 'Домен не разрешён в Firebase.';
      case 'operation-not-allowed':
        return 'Способ входа отключён в Firebase.';
      case 'permission-denied':
      case 'PERMISSION_DENIED':
        return 'Нет доступа к базе данных.';
      case 'user-disabled':
        return 'Аккаунт отключён.';
    }
    return error.message ?? error.code;
  }
  return 'Не удалось выполнить действие.';
}

// Основная кнопка
Widget primaryButton(String text, VoidCallback? action) {
  return FilledButton(
    onPressed: action,
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xFF6552E8),
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
  );
}

// Карточка по центру экрана
class CenterCard extends StatelessWidget {
  final Widget child;
  const CenterCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight > 32
                  ? constraints.maxHeight - 32
                  : 0,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: dark
                        ? const Color(0xFF191B2A)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: dark
                          ? const Color(0xFF34384C)
                          : const Color(0xFFDCE0EE),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(25),
                        blurRadius: 40,
                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Основное приложение
class AuthApp extends StatefulWidget {
  const AuthApp({super.key});

  @override
  State<AuthApp> createState() => _AuthAppState();
}

class _AuthAppState extends State<AuthApp> {
  bool dark = true;

  ThemeData createTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF7460F4),
        brightness: brightness,
      ),
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF10111B)
          : const Color(0xFFF0F2FA),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? const Color(0xFF141624)
            : const Color(0xFFF8F9FD),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark
                ? const Color(0xFF34384C)
                : const Color(0xFFDCE0EE),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Авторизация',
      debugShowCheckedModeBanner: false,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: createTheme(Brightness.light),
      darkTheme: createTheme(Brightness.dark),
      home: AuthPage(
        dark: dark,
        onThemeChanged: () => setState(() => dark = !dark),
      ),
    );
  }
}

// Страница авторизации
class AuthPage extends StatefulWidget {
  final bool dark;
  final VoidCallback onThemeChanged;

  const AuthPage({
    super.key,
    required this.dark,
    required this.onThemeChanged,
  });

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final auth = FirebaseAuth.instance;
  late final Stream<User?> authStream;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  bool register = false;
  bool busy = false;
  bool hidePassword = true;
  bool hideConfirm = true;
  String message = '';
  Future<void>? googleInitialization;

  @override
  void initState() {
    super.initState();
    authStream = auth.userChanges();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  // Проверка сложности пароля
  List<bool> passwordRules(String password) {
    return [
      password.length >= 8,
      RegExp(r'[A-Z]').hasMatch(password),
      RegExp(r'[a-z]').hasMatch(password),
      RegExp(r'[!@#$%^&*(),.?":;{}|<>_+=~`/\\-]')
          .hasMatch(password),
    ];
  }

  void notify(String text) {
    if (!mounted) return;
    setState(() => message = text);
  }

  // Разрешение браузерных уведомлений
  Future<void> enableNotifications() async {
    final permission =
        await browserNotifications.requestPermission();
    if (!mounted) return;
    setState(() {
      message = permission == 'denied'
          ? 'Разрешите уведомления в настройках браузера.'
          : '';
    });
  }

  // Уведомление при успешной авторизации или регистрации
  void notifyAuthSuccess(bool newUser) {
    browserNotifications.show(
      newUser
          ? 'Регистрация успешна!'
          : 'Авторизация успешна!',
      newUser
          ? 'Ваш аккаунт успешно создан.'
          : 'Вы успешно вошли в аккаунт.',
    );
  }

  // Выполнение асинхронных операций
  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await action();
    } catch (error) {
      notify(errorText(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  // Вход и регистрация через электронную почту
  Future<void> authenticate() async {
    if (busy) return;

    final email = emailController.text.trim();
    final password = passwordController.text;
    final name = nameController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      notify('Заполните все поля.');
      return;
    }

    if (register) {
      if (name.isEmpty) {
        notify('Введите имя.');
        return;
      }
      if (!passwordRules(password).every((rule) => rule)) {
        notify('Пароль не соответствует требованиям.');
        return;
      }
      if (password != confirmController.text) {
        notify('Пароли не совпадают.');
        return;
      }
    }

    await run(() async {
      if (register) {
        final result = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        // Событие успешной регистрации
        notifyAuthSuccess(true);

        await result.user?.updateDisplayName(name);
        await result.user?.reload();
      } else {
        await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        // Событие успешной авторизации
        notifyAuthSuccess(false);
      }

      if (!mounted) return;
      passwordController.clear();
      confirmController.clear();
      nameController.clear();
    });
  }

  // Инициализация Google для Android
  Future<void> initializeGoogle() async {
    googleInitialization ??= GoogleSignIn.instance.initialize(
      serverClientId:
          '219230955934-eic4cg7nvkvpccsdvbaddnfvu1dcu5n4.apps.googleusercontent.com',
    );
    await googleInitialization;
  }

  // Вход через Google
  Future<void> googleLogin() async {
    await run(() async {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({
          'prompt': 'select_account',
        });
        final result = await auth.signInWithPopup(provider);
        notifyAuthSuccess(
          result.additionalUserInfo?.isNewUser == true,
        );
      } else {
        await initializeGoogle();

        final googleUser =
            await GoogleSignIn.instance.authenticate();
        final googleAuth = googleUser.authentication;

        if (googleAuth.idToken == null) {
          notify('Не удалось получить токен Google.');
          return;
        }

        final credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );

        await auth.signInWithCredential(credential);
      }
      if (!mounted) return;
      passwordController.clear();
      confirmController.clear();
    });
  }

  // Вход через GitHub
  Future<void> githubLogin() async {
    await run(() async {
      final provider = GithubAuthProvider();
      if (kIsWeb) {
        final result = await auth.signInWithPopup(provider);
        notifyAuthSuccess(
          result.additionalUserInfo?.isNewUser == true,
        );
      } else {
        await auth.signInWithProvider(provider);
      }
      if (!mounted) return;
      passwordController.clear();
      confirmController.clear();
    });
  }

  // Выход из аккаунта
  Future<void> logout() async {
    await run(() async {
      await auth.signOut();

      if (!kIsWeb && googleInitialization != null) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        register = false;
        hidePassword = true;
        hideConfirm = true;
        message = '';
        nameController.clear();
        emailController.clear();
        passwordController.clear();
        confirmController.clear();
      });
    });
  }

  // Основной экран
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: widget.onThemeChanged,
                  icon: Icon(
                    widget.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                  label: Text(
                    widget.dark
                        ? 'Светлая тема'
                        : 'Тёмная тема',
                  ),
                ),
              ),
            ),
            Expanded(
              child: StreamBuilder<User?>(
                stream: authStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return CenterCard(
                      child: Text(errorText(snapshot.error!)),
                    );
                  }

                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  final user = snapshot.data;

                  if (user != null) {
                    return ProfilePage(
                      key: ValueKey(user.uid),
                      user: user,
                      onLogout: logout,
                      busy: busy,
                    );
                  }

                  return CenterCard(child: authPanel());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Переключение между входом и регистрацией
  Widget tabButton(String title, bool value) {
    return TextButton(
      onPressed: busy
          ? null
          : () {
              setState(() {
                register = value;
                message = '';
                passwordController.clear();
                confirmController.clear();
                hidePassword = true;
                hideConfirm = true;
              });
            },
      style: TextButton.styleFrom(
        backgroundColor: register == value
            ? widget.dark
                ? const Color(0xFF212437)
                : Colors.white
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
        ),
      ),
      child: Text(title),
    );
  }

  // Индикатор сложности пароля
  Widget passwordMeter() {
    final checks = passwordRules(passwordController.text);
    final score = checks.where((value) => value).length;

    const labels = [
      'От 8 символов',
      'Заглавная A–Z',
      'Строчная a–z',
      'Спецсимвол',
    ];

    final color = score == 4
        ? Colors.green
        : score >= 2
            ? Colors.orange
            : Colors.redAccent;

    return Column(
      children: [
        Row(
          children: List.generate(4, (index) {
            return Expanded(
              child: Container(
                height: 5,
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: index < score ? color : Colors.grey,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 15,
          runSpacing: 5,
          children: List.generate(4, (index) {
            return Text(
              '${checks[index] ? '✓' : '○'} ${labels[index]}',
              style: TextStyle(
                fontSize: 12,
                color: checks[index]
                    ? Colors.green
                    : Colors.grey,
              ),
            );
          }),
        ),
      ],
    );
  }

  // Форма авторизации
  Widget authPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          register ? 'Создайте аккаунт' : 'С возвращением!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          register
              ? 'Заполните данные для регистрации.'
              : 'Войдите в свой аккаунт.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: widget.dark
                ? const Color(0xFF141624)
                : const Color(0xFFF0F2FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(child: tabButton('Вход', false)),
              Expanded(child: tabButton('Регистрация', true)),
            ],
          ),
        ),
        const SizedBox(height: 24),

        if (register) ...[
          TextField(
            controller: nameController,
            enabled: !busy,
            decoration: const InputDecoration(
              labelText: 'Имя',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 16),
        ],

        TextField(
          controller: emailController,
          enabled: !busy,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Электронная почта',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        const SizedBox(height: 16),

        TextField(
          controller: passwordController,
          enabled: !busy,
          obscureText: hidePassword,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) {
            if (!register) authenticate();
          },
          decoration: InputDecoration(
            labelText: 'Пароль',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              onPressed: busy
                  ? null
                  : () => setState(
                        () => hidePassword = !hidePassword,
                      ),
              icon: Icon(
                hidePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
        ),

        if (register) ...[
          const SizedBox(height: 10),
          passwordMeter(),
          const SizedBox(height: 16),
          TextField(
            controller: confirmController,
            enabled: !busy,
            obscureText: hideConfirm,
            autocorrect: false,
            enableSuggestions: false,
            onSubmitted: (_) => authenticate(),
            decoration: InputDecoration(
              labelText: 'Повторите пароль',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                onPressed: busy
                    ? null
                    : () => setState(
                          () => hideConfirm = !hideConfirm,
                        ),
                icon: Icon(
                  hideConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
        ],

        const SizedBox(height: 20),
        primaryButton(
          register ? 'Зарегистрироваться' : 'Войти',
          busy ? null : authenticate,
        ),
        const SizedBox(height: 22),

        const Row(
          children: [
            Expanded(child: Divider()),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                'или продолжить через',
                style: TextStyle(fontSize: 12),
              ),
            ),
            Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : googleLogin,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Text(
                  'G',
                  style: TextStyle(
                    color: Color(0xFF4285F4),
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                label: const Text('Google'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : githubLogin,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.code),
                label: const Text('GitHub'),
              ),
            ),
          ],
        ),

        // Разрешение уведомлений в браузере
        if (browserNotifications.permission == 'default') ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: busy ? null : enableNotifications,
            icon: const Icon(Icons.notifications_none),
            label: const Text('Разрешить уведомления'),
          ),
        ],

        if (busy) ...[
          const SizedBox(height: 20),
          const Center(child: CircularProgressIndicator()),
        ],

        if (message.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.redAccent),
          ),
        ],
      ],
    );
  }
}

// Личный кабинет пользователя
class ProfilePage extends StatefulWidget {
  final User user;
  final VoidCallback onLogout;
  final bool busy;

  const ProfilePage({
    super.key,
    required this.user,
    required this.onLogout,
    required this.busy,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<DataSnapshot> profileFuture;

  @override
  void initState() {
    super.initState();
    profileFuture = loadData();
  }

  // Чтение данных из Firebase
  Future<DataSnapshot> loadData() async {
    return await userRef(widget.user).get();
  }

  void refreshData() {
    setState(() {
      profileFuture = loadData();
    });
  }

  // Переход на экран редактирования
  Future<void> openEditor(String about) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfilePage(
          user: widget.user,
          about: about,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      refreshData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Данные успешно сохранены в БД.'),
        ),
      );
    }
  }

  // Форматирование времени сохранения
  String formatDate(Object? value) {
    if (value is! num) return '';

    final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
    String two(int number) => number.toString().padLeft(2, '0');

    return '${two(date.day)}.${two(date.month)}.${date.year} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  // Аватар пользователя
  Widget avatar() {
    final name = userName(widget.user);
    final photo = userPhoto(widget.user);

    final letter = Center(
      child: Text(
        name.isEmpty
            ? 'U'
            : String.fromCharCode(name.runes.first).toUpperCase(),
        style: const TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );

    return Center(
      child: Container(
        width: 120,
        height: 120,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              Color(0xFF8C78FF),
              Color(0xFF5142C5),
            ],
          ),
        ),
        child: ClipOval(
          child: photo.startsWith('https://')
              ? Image.network(
                  photo,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => letter,
                )
              : letter,
        ),
      ),
    );
  }

  // Отображение личного кабинета
  @override
  Widget build(BuildContext context) {
    return CenterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          avatar(),
          const SizedBox(height: 24),
          Text(
            userName(widget.user),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),

          // Асинхронная загрузка данных
          FutureBuilder<DataSnapshot>(
            future: profileFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (snapshot.hasError) {
                return Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 36,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      errorText(snapshot.error!),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: refreshData,
                      child: const Text('Повторить загрузку'),
                    ),
                  ],
                );
              }

              final data = snapshot.data;
              final value = data?.child('about').value;
              final about = value is String ? value : '';
              final savedTime =
                  formatDate(data?.child('updatedAt').value);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'О себе',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          about.isEmpty
                              ? 'Информация пока не добавлена.'
                              : about,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  primaryButton(
                    'Редактировать профиль',
                    widget.busy
                        ? null
                        : () => openEditor(about),
                  ),

                  if (savedTime.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Последнее сохранение: $savedTime',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),

          const SizedBox(height: 20),

          OutlinedButton.icon(
            onPressed: widget.busy ? null : widget.onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Выйти из аккаунта'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}

// Экран редактирования профиля
class EditProfilePage extends StatefulWidget {
  final User user;
  final String about;

  const EditProfilePage({
    super.key,
    required this.user,
    required this.about,
  });

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController aboutController;
  bool saving = false;
  String message = '';

  @override
  void initState() {
    super.initState();
    aboutController = TextEditingController(text: widget.about);
  }

  @override
  void dispose() {
    aboutController.dispose();
    super.dispose();
  }

  // Запись данных в Firebase Realtime Database
  Future<void> saveData() async {
    if (saving) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != widget.user.uid) {
      setState(() {
        message = 'Необходимо повторно войти в аккаунт.';
      });
      return;
    }

    final about = aboutController.text.trim();

    if (about.length > 500) {
      setState(() => message = 'Максимум 500 символов.');
      return;
    }

    setState(() {
      saving = true;
      message = '';
    });

    try {
      await userRef(user).update({
        'name': userName(user),
        'email': user.email ?? '',
        'photoURL': userPhoto(user),
        'about': about,
        'updatedAt': ServerValue.timestamp,
      });

      if (!mounted) return;

      // Возврат в личный кабинет
      Navigator.pop(context, true);

    } catch (error) {
      if (!mounted) return;
      setState(() {
        message = errorText(error);
      });
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Редактирование профиля'),
          centerTitle: true,
          automaticallyImplyLeading: false,
          leading: IconButton(
            onPressed: saving
                ? null
                : () => Navigator.pop(context, false),
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: SafeArea(
          child: CenterCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.edit_note,
                  size: 48,
                  color: Color(0xFF8B7BFF),
                ),
                const SizedBox(height: 16),
                const Text(
                  'О себе',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),

                TextField(
                  controller: aboutController,
                  enabled: !saving,
                  maxLength: 500,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Информация о себе',
                    hintText: 'Расскажите о себе...',
                    alignLabelWithHint: true,
                  ),
                ),

                const SizedBox(height: 16),

                primaryButton(
                  'Сохранить данные',
                  saving ? null : saveData,
                ),
                const SizedBox(height: 10),

                OutlinedButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Отмена'),
                ),

                if (saving) ...[
                  const SizedBox(height: 20),
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
                ],

                if (message.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

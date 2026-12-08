import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';

// Запуск приложения и подключение Firebase
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AuthApp());
}

// Основное приложение
class AuthApp extends StatefulWidget {
  const AuthApp({super.key});

  @override
  State<AuthApp> createState() => _AuthAppState();
}

class _AuthAppState extends State<AuthApp> {
  bool dark = true;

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

  // Настройка цветовой палитры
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
  final database = FirebaseDatabase.instance;
  late final Stream<User?> authStream;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  final aboutController = TextEditingController();

  bool register = false;
  bool busy = false;
  bool loadingProfile = false;
  bool hidePassword = true;
  bool hideConfirm = true;
  bool success = false;

  Future<void>? googleInitialization;
  String message = '';
  String? loadedUid;
  String? savedTime;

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
    aboutController.dispose();
    super.dispose();
  }

  // Проверка сложности пароля
  List<bool> passwordRules(String password) {
    return [
      password.length >= 8,
      RegExp(r'[A-Z]').hasMatch(password),
      RegExp(r'[a-z]').hasMatch(password),
      RegExp(r'[!@#$%^&*(),.?":;{}|<>_+=~`/\\-]').hasMatch(password),
    ];
  }

  // Отображение уведомлений
  void notify(String text, {bool ok = false}) {
    if (!mounted) return;
    setState(() {
      message = text;
      success = ok;
    });
  }

  // Обработка ошибок Firebase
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
          return 'Пароль не соответствует требованиям Firebase.';
        case 'popup-closed-by-user':
          return 'Окно авторизации закрыто.';
        case 'popup-blocked':
          return 'Разрешите всплывающие окна.';
        case 'cancelled-popup-request':
        case 'web-context-canceled':
          return 'Авторизация отменена.';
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
        case 'user-disabled':
          return 'Аккаунт отключён.';
        case 'permission-denied':
        case 'PERMISSION_DENIED':
          return 'Проверьте правила доступа к базе.';
        case 'web-context-already-presented':
          return 'Окно авторизации уже открыто.';
      }
      return error.message ?? error.code;
    }
    return 'Не удалось выполнить действие.';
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
      debugPrint(error.toString());
      notify(errorText(error));
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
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
        await result.user?.updateDisplayName(name);
        await result.user?.reload();
      } else {
        await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      if (!mounted) return;
      passwordController.clear();
      confirmController.clear();
      nameController.clear();
    });
  }

  // Инициализация Google Sign-In для Android
  Future<void> initializeGoogle() async {
    googleInitialization ??= GoogleSignIn.instance.initialize(
      serverClientId:
          '219230955934-eic4cg7nvkvpccsdvbaddnfvu1dcu5n4.apps.googleusercontent.com',
    );
    await googleInitialization;
  }

  // Вход через Google на Web и Android
  Future<void> googleLogin() async {
    await run(() async {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({
          'prompt': 'select_account',
        });
        await auth.signInWithPopup(provider);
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

  // Вход через GitHub на Web и Android
  Future<void> githubLogin() async {
    await run(() async {
      final provider = GithubAuthProvider();

      if (kIsWeb) {
        await auth.signInWithPopup(provider);
      } else {
        await auth.signInWithProvider(provider);
      }

      if (!mounted) return;
      passwordController.clear();
      confirmController.clear();
    });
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

  // Получение фотографии аккаунта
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

  // Путь к данным пользователя в Firebase
  DatabaseReference userRef(User user) {
    return database.ref('users/${user.uid}');
  }

  // Запись данных в Realtime Database
  Future<void> saveData(User user) async {
    if (loadingProfile) return;

    await run(() async {
      final currentUser = auth.currentUser;
      if (currentUser == null || currentUser.uid != user.uid) return;

      final about = aboutController.text.trim();

      if (about.length > 500) {
        notify('Максимум 500 символов.');
        return;
      }

      await userRef(currentUser).set({
        'name': userName(currentUser),
        'email': currentUser.email ?? '',
        'photoURL': userPhoto(currentUser),
        'about': about,
        'updatedAt': ServerValue.timestamp,
      });

      if (!mounted || auth.currentUser?.uid != user.uid) return;

      aboutController.text = about;
      notify('Данные успешно сохранены в БД.', ok: true);

      try {
        final snapshot = await userRef(user).get();

        if (!mounted || auth.currentUser?.uid != user.uid) return;
        setSavedTime(snapshot.child('updatedAt').value);
      } catch (_) {
        if (mounted && auth.currentUser?.uid == user.uid) {
          setSavedTime(null);
        }
      }
    });
  }

  // Чтение данных из Realtime Database
  Future<void> loadData(
    User user, {
    bool notifyUser = true,
  }) async {
    final snapshot = await userRef(user).get();

    if (!mounted || auth.currentUser?.uid != user.uid) return;

    final about = snapshot.child('about').value;

    setState(() {
      aboutController.text = about is String ? about : '';
    });

    setSavedTime(snapshot.child('updatedAt').value);

    if (notifyUser) {
      notify(
        snapshot.exists
            ? 'Данные успешно загружены из БД.'
            : 'Сохранённых данных пока нет.',
        ok: true,
      );
    }
  }

  // Отображение времени сохранения
  void setSavedTime(Object? value) {
    if (!mounted) return;

    setState(() {
      if (value is num) {
        final date = DateTime.fromMillisecondsSinceEpoch(
          value.toInt(),
        );

        String two(int number) {
          return number.toString().padLeft(2, '0');
        }

        savedTime =
            '${two(date.day)}.${two(date.month)}.${date.year} '
            '${two(date.hour)}:${two(date.minute)}';
      } else {
        savedTime = null;
      }
    });
  }

  // Автоматическая загрузка данных после входа
  Future<void> autoLoad(User user) async {
    if (!mounted ||
        auth.currentUser?.uid != user.uid ||
        loadedUid == user.uid) return;

    setState(() {
      loadedUid = user.uid;
      loadingProfile = true;
      aboutController.clear();
      savedTime = null;
    });

    try {
      await loadData(user, notifyUser: false);
    } catch (error) {
      if (auth.currentUser?.uid == user.uid) {
        notify(errorText(error));
      }
    } finally {
      if (mounted && auth.currentUser?.uid == user.uid) {
        setState(() => loadingProfile = false);
      }
    }
  }

  // Выход из аккаунта
  Future<void> logout() async {
    await run(() async {
      await auth.signOut();

      // Выход из Google на Android
      if (!kIsWeb && googleInitialization != null) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (error) {
          debugPrint(error.toString());
        }
      }

      if (!mounted) return;

      setState(() {
        loadedUid = null;
        loadingProfile = false;
        savedTime = null;
        register = false;
        hidePassword = true;
        hideConfirm = true;
        message = '';
        aboutController.clear();
        nameController.clear();
        emailController.clear();
        passwordController.clear();
        confirmController.clear();
      });
    });
  }

  // Основной интерфейс приложения
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<User?>(
          stream: authStream,
          builder: (context, snapshot) {
            final user = snapshot.data;

            if (user != null && loadedUid != user.uid) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && auth.currentUser?.uid == user.uid) {
                  autoLoad(user);
                }
              });
            }

            return Column(
              children: [
                // Переключатель темы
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

                // Карточка по центру экрана
                Expanded(
                  child: LayoutBuilder(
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
                              constraints: const BoxConstraints(
                                maxWidth: 440,
                              ),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: widget.dark
                                      ? const Color(0xFF191B2A)
                                      : Colors.white,
                                  borderRadius:
                                      BorderRadius.circular(26),
                                  border: Border.all(
                                    color: widget.dark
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
                                clipBehavior: Clip.antiAlias,
                                child: snapshot.hasError
                                    ? Padding(
                                        padding: const EdgeInsets.all(30),
                                        child: Text(
                                          errorText(snapshot.error!),
                                          textAlign: TextAlign.center,
                                        ),
                                      )
                                    : snapshot.connectionState ==
                                            ConnectionState.waiting
                                        ? const Padding(
                                            padding: EdgeInsets.all(60),
                                            child: Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            ),
                                          )
                                        : user != null
                                            ? profilePanel(user)
                                            : authPanel(),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // Форма авторизации и регистрации
  Widget authPanel() {
    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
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

          // Вкладки входа и регистрации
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

          // Поле имени при регистрации
          if (register) ...[
            field(
              controller: nameController,
              label: 'Имя',
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 16),
          ],

          // Электронная почта
          field(
            controller: emailController,
            label: 'Электронная почта',
            icon: Icons.email_outlined,
          ),
          const SizedBox(height: 16),

          // Пароль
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

          // Подтверждение пароля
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

          // Кнопка входа или регистрации
          primaryButton(
            register ? 'Зарегистрироваться' : 'Войти',
            authenticate,
          ),
          const SizedBox(height: 22),

          // Разделитель способов входа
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

          // Кнопки Google и GitHub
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
          statusPanel(),
        ],
      ),
    );
  }

  // Переключение вкладок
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
        ),
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 5,
        ),
      ),
      child: Text(title),
    );
  }

  // Стандартное поле ввода
  Widget field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      enabled: !busy,
      keyboardType: label == 'Электронная почта'
          ? TextInputType.emailAddress
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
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

  // Личный кабинет пользователя
  Widget profilePanel(User user) {
    final name = userName(user);
    final photo = userPhoto(user);
    final dataBusy = busy || loadingProfile || loadedUid != user.uid;

    return Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Фотография аккаунта
          Center(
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
                        errorBuilder: (context, error, stack) {
                          return avatarLetter(name);
                        },
                      )
                    : avatarLetter(name),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Имя аккаунта
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),

          // Поле данных пользователя
          TextField(
            controller: aboutController,
            enabled: !dataBusy,
            maxLength: 500,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'О себе',
              hintText: 'Расскажите о себе...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 10),

          // Запись данных в базу
          primaryButton(
            'Сохранить данные',
            dataBusy ? null : () => saveData(user),
          ),
          const SizedBox(height: 10),

          // Чтение данных из базы
          OutlinedButton(
            onPressed: dataBusy
                ? null
                : () => run(() => loadData(user)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Загрузить данные'),
          ),

          // Время последнего сохранения
          if (savedTime != null) ...[
            const SizedBox(height: 12),
            Text(
              'Последнее сохранение: $savedTime',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 20),

          // Выход из аккаунта
          OutlinedButton.icon(
            onPressed: busy ? null : logout,
            icon: const Icon(Icons.logout),
            label: const Text('Выйти из аккаунта'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          statusPanel(),
        ],
      ),
    );
  }

  // Аватар при отсутствии фотографии
  Widget avatarLetter(String name) {
    return Center(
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
  }

  // Основная фиолетовая кнопка
  Widget primaryButton(String text, VoidCallback? action) {
    return FilledButton(
      onPressed: busy ? null : action,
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
        style: const TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Индикатор загрузки и уведомления
  Widget statusPanel() {
    return Column(
      children: [
        if (busy || loadingProfile) ...[
          const SizedBox(height: 20),
          const CircularProgressIndicator(),
        ],
        if (message.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: success ? Colors.green : Colors.redAccent,
              ),
            ),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: success ? Colors.green : Colors.redAccent,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:find_job_app/app/FindJobApp.dart';
import 'package:find_job_app/app/FindJobNavigationBar.dart';
import 'package:find_job_app/app/MainShell.dart';
import 'package:find_job_app/core/di/InjectionContainer.dart';
import 'package:find_job_app/core/network/ApiClient.dart';
import 'package:find_job_app/core/error/Failures.dart';
import 'package:find_job_app/features/auth/data/datasources/AuthRemoteDataSource.dart';
import 'package:find_job_app/features/auth/domain/repositories/AuthRepository.dart';
import 'package:find_job_app/features/auth/presentation/pages/ConfirmRegistrationEmailPage.dart';
import 'package:find_job_app/features/notifications/data/PushRegistrationService.dart';
import 'package:find_job_app/core/utils/Result.dart';
import 'package:find_job_app/features/analytics/domain/entities/EventTarget.dart';
import 'package:find_job_app/features/analytics/domain/entities/SkillDemandEntity.dart';
import 'package:find_job_app/features/analytics/domain/repositories/AnalyticsRepository.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileEntity.dart';
import 'package:find_job_app/features/profile/domain/entities/ProfileUpdate.dart';
import 'package:find_job_app/features/profile/domain/entities/WorkPreferences.dart';
import 'package:find_job_app/features/profile/domain/entities/UserEntity.dart';
import 'package:find_job_app/features/profile/domain/repositories/ProfileRepository.dart';
import 'package:find_job_app/features/profile/presentation/widgets/OnboardingWelcome.dart';
import 'package:find_job_app/features/orders/domain/entities/CustomerEntity.dart';
import 'package:find_job_app/features/orders/domain/entities/OrderEntity.dart';
import 'package:find_job_app/features/orders/domain/entities/OrderFilters.dart';
import 'package:find_job_app/features/orders/domain/repositories/OrdersRepository.dart';
import 'package:find_job_app/features/vacancies/domain/entities/CompanyEntity.dart';
import 'package:find_job_app/features/vacancies/domain/entities/SkillEntity.dart';
import 'package:find_job_app/features/vacancies/domain/entities/VacancyEntity.dart';
import 'package:find_job_app/features/vacancies/domain/entities/VacancyFilters.dart';
import 'package:find_job_app/features/vacancies/domain/repositories/VacanciesRepository.dart';

void main() {
  Finder navigationTab(String label) => find.descendant(
    of: find.byType(FindJobNavigationBar),
    matching: find.text(label),
  );

  testWidgets('Confirmation wraps emails at the domain boundary and dots', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 750));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final code = RegistrationEmailCode(
      id: 'test-challenge',
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
      resendAfter: DateTime.now(),
    );

    Future<Finder> showEmail(String email) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ConfirmRegistrationEmailPage(
            email: email,
            initialCode: code,
            onResend: () async => code,
            onConfirm: (_, _) async {},
          ),
        ),
      );
      return find.descendant(
        of: find.bySemanticsLabel(email),
        matching: find.byType(RichText),
      );
    }

    final short = await showEmail('work@example.com');
    expect(tester.getTopLeft(short.last).dy, tester.getTopLeft(short.first).dy);

    final long = await showEmail('long.candidate@example.com');
    expect(tester.getTopLeft(long.last).dy, tester.getBottomLeft(long.first).dy);
    expect(tester.getSize(long.last).height, tester.getSize(long.first).height);

    final veryLong = await showEmail(
      '${'a' * 64}@recruiting.association.example.com',
    );
    expect(tester.getSize(veryLong.first).height, greaterThan(22));
    expect(tester.getSize(veryLong.last).height, greaterThan(22));
    final domain = tester.renderObject<RenderParagraph>(veryLong.last);
    final domainText = domain.text.toPlainText();
    final suffixBoxes = domain.getBoxesForSelection(
      TextSelection(
        baseOffset: domainText.lastIndexOf('.com'),
        extentOffset: domainText.length,
      ),
    );
    expect(suffixBoxes.map((box) => box.top).toSet(), hasLength(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'FindJob tabs, lists, filters and account preview work on mobile',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(() => sl.reset());
      const demoNotifications = MethodChannel('findjob/demo_notifications');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(demoNotifications, (_) async => false);
      addTearDown(
        () => messenger.setMockMethodCallHandler(demoNotifications, null),
      );
      sl.registerSingleton<VacanciesRepository>(_Vacancies());
      sl.registerSingleton<OrdersRepository>(_Orders());
      sl.registerSingleton<AnalyticsRepository>(_Analytics());
      final profiles = _Profile();
      sl.registerSingleton<ProfileRepository>(profiles);
      final auth = _Auth();
      final pushRegistration = _PushRegistration();
      final apiClient = ApiClient.create();
      const registrationEmail =
          'confirmation.test.with.a.long.address@example.com';
      var codeRequests = 0;
      var registrationAttempts = 0;
      apiClient.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.path == '/auth/registration/email-code') {
              expect(options.method, 'POST');
              expect(options.data, {'email': registrationEmail});
              codeRequests++;
              final now = DateTime.now().toUtc();
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  statusCode: 202,
                  data: {
                    'email_verification_id': 'challenge-$codeRequests',
                    'expires_at': now
                        .add(const Duration(minutes: 10))
                        .toIso8601String(),
                    'resend_after':
                        (codeRequests == 1
                                ? now.subtract(const Duration(seconds: 1))
                                : now.add(const Duration(minutes: 5)))
                            .toIso8601String(),
                  },
                ),
              );
            } else if (options.method == 'POST' && options.path == '/users') {
              registrationAttempts++;
              final code = (options.data as Map)['code'];
              expect(options.data, {
                'email': registrationEmail,
                'password': 'testpass123',
                'email_verification_id': 'challenge-$codeRequests',
                'code': code,
              });
              if (code == '012345') {
                handler.resolve(
                  Response<void>(requestOptions: options, statusCode: 201),
                );
              } else {
                handler.reject(
                  DioException.badResponse(
                    statusCode: 400,
                    requestOptions: options,
                    response: Response<Map<String, dynamic>>(
                      requestOptions: options,
                      statusCode: 400,
                      data: {'detail': 'Invalid email verification or code'},
                    ),
                  ),
                );
              }
            } else if (options.path == '/auth/me' && auth.email != null) {
              handler.resolve(
                Response<Map<String, dynamic>>(
                  requestOptions: options,
                  data: {'id': 1, 'email': auth.email},
                  statusCode: 200,
                ),
              );
            } else {
              handler.reject(DioException(requestOptions: options));
            }
          },
        ),
      );
      addTearDown(() => apiClient.dio.close());
      sl.registerSingleton<AuthRepository>(auth);
      sl.registerSingleton<ApiClient>(apiClient);
      sl.registerSingleton<PushRegistrationService>(pushRegistration);

      await tester.pumpWidget(const FindJobApp());
      expect(find.text('Открываем FindJob'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Создать аккаунт'), findsOneWidget);
      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'startup@example.com',
      );
      await tester.enterText(find.byType(TextFormField).last, 'testpass123');
      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pumpAndSettle();
      expect(auth.email, 'startup@example.com');
      expect(pushRegistration.calls, 1);
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.text('Что ищешь?'), findsOneWidget);

      await tester.tap(find.byTooltip('ИИ-помощник'));
      await tester.pumpAndSettle();
      expect(find.text('ИИ-помощник пока недоступен.'), findsOneWidget);
      expect(find.text('Что ищешь?'), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(FindJobNavigationBar)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      final vacanciesTile = find.widgetWithText(ListTile, 'Вакансии');
      await tester.ensureVisible(vacanciesTile);
      await tester.tap(vacanciesTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final tabFade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.byType(IndexedStack),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(tabFade.opacity.value, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(find.text('C/C++ Developer'), findsOneWidget);
      await tester.tap(find.byTooltip('Фильтры'));
      await tester.pumpAndSettle();
      expect(find.text('Показать'), findsOneWidget);
      await tester.ensureVisible(find.text('Показать'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();

      await tester.tap(navigationTab('Заказы'));
      await tester.pumpAndSettle();
      expect(
        find.text('Разработка B2B-сайта на WordPress для рынка России'),
        findsOneWidget,
      );

      await tester.tap(navigationTab('Профиль'));
      await tester.pumpAndSettle();
      expect(find.text('startup@example.com'), findsOneWidget);
      expect(find.text('dev-profile'), findsOneWidget);
      await tester.tap(find.byTooltip('Настройки'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Выйти из аккаунта'));
      await tester.pumpAndSettle();
      expect(auth.email, isNull);
      expect(find.byType(MainShell, skipOffstage: false), findsNothing);
      expect(
        Navigator.of(tester.element(find.text('Войти'))).canPop(),
        isFalse,
      );
      final shortSwipe = await tester.startGesture(
        tester.getCenter(find.text('Создать аккаунт')),
      );
      await shortSwipe.moveBy(const Offset(0, -65));
      await tester.pump();
      expect(find.text('Регистрация'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 150));
      await shortSwipe.up();
      await tester.pumpAndSettle();
      expect(find.text('Регистрация'), findsNothing);
      await tester.fling(
        find.text('Создать аккаунт'),
        const Offset(0, -170),
        750,
      );
      await tester.pumpAndSettle();
      expect(find.text('Регистрация'), findsOneWidget);
      expect(find.text('Введите почту и придумайте пароль'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Получить код'));
      await tester.pumpAndSettle();
      expect(find.text('Введи электронную почту'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        registrationEmail,
      );
      await tester.enterText(find.byType(TextFormField).last, 'testpass123');
      await tester.tap(find.widgetWithText(FilledButton, 'Получить код'));
      await tester.pumpAndSettle();
      expect(find.text('Подтверждение'), findsOneWidget);
      expect(find.text('Введите 6-значный код из письма на'), findsOneWidget);
      final emailLabel = find.bySemanticsLabel(registrationEmail);
      final editEmailButton = find.widgetWithText(TextButton, 'Изменить почту');
      expect(
        tester.getSize(emailLabel).width,
        tester.getSize(find.byType(TextField)).width,
      );
      expect(tester.getSize(emailLabel).height, greaterThan(22));
      expect(
        tester.getBottomLeft(emailLabel).dy,
        lessThanOrEqualTo(tester.getTopLeft(editEmailButton).dy),
      );
      expect(codeRequests, 1);
      expect(registrationAttempts, 0);
      expect(auth.email, isNull);

      await tester.tap(editEmailButton);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        registrationEmail,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Получить код'));
      await tester.pumpAndSettle();
      expect(codeRequests, 1);

      final confirmButton = find.widgetWithText(
        FilledButton,
        'Подтвердить почту',
      );
      expect(tester.widget<FilledButton>(confirmButton).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();
      expect(find.textContaining('Код неверный'), findsOneWidget);
      expect(tester.widget<FilledButton>(confirmButton).onPressed, isNull);
      expect(registrationAttempts, 1);
      expect(auth.email, isNull);

      await tester.tap(find.text('Отправить код снова'));
      await tester.pumpAndSettle();
      expect(codeRequests, 2);
      expect(find.text('Код отправили повторно.'), findsOneWidget);
      final resendButton = find.ancestor(
        of: find.textContaining('Отправить снова через '),
        matching: find.byType(TextButton),
      );
      expect(tester.widget<TextButton>(resendButton).onPressed, isNull);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );

      await tester.enterText(find.byType(TextField), '01 2345');
      await tester.pump();
      await tester.tap(confirmButton);
      for (
        var frame = 0;
        frame < 20 && find.byType(OnboardingWelcome).evaluate().isEmpty;
        frame++
      ) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 480));
      expect(find.text('Привет!'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1150));
      expect(find.text('Это'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(registrationAttempts, 2);
      expect(pushRegistration.calls, 2);
      expect(find.textContaining('Я твой помощник'), findsOneWidget);
      await tester.tap(find.text('Начнём'));
      await tester.pumpAndSettle();
      expect(find.text('Шаг 1 из 3'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Flu');
      await tester.pumpAndSettle();
      expect(find.text('Dart'), findsNothing);
      await tester.tap(find.widgetWithText(FilterChip, 'Flutter'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Дальше'));
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();
      expect(find.text('Шаг 2 из 3'), findsOneWidget);
      await tester.tap(find.text('В офисе'));
      await tester.ensureVisible(find.widgetWithText(FilterChip, 'Гибкий'));
      await tester.tap(find.widgetWithText(FilterChip, 'Гибкий'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Дальше'));
      await tester.pumpAndSettle();
      expect(find.text('Шаг 3 из 3'), findsOneWidget);
      await tester.tap(find.text('Junior'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Не удалось сохранить навыки.'), findsOneWidget);
      expect(find.text('На главную'), findsNothing);
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Подборка готова.'), findsOneWidget);
      expect(find.text('1'), findsNWidgets(2));
      expect(profiles.update?.desiredFormat, 'В офисе');
      expect(profiles.update?.desiredSchedule, WorkSchedule.flexible);
      expect(profiles.update?.desiredGrade, 1);
      expect(profiles.skills, const [SkillEntity(id: 1, name: 'Flutter')]);
      await tester.tap(find.text('На главную'));
      await tester.pumpAndSettle();
      await tester.tap(navigationTab('Профиль'));
      await tester.pumpAndSettle();
      expect(find.text('Вы вошли в аккаунт'), findsOneWidget);
      expect(find.text('Гибкий'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      await tester.tap(find.text('Выйти из аккаунта'));
      await tester.pumpAndSettle();
      expect(auth.email, isNull);
      expect(find.byType(MainShell, skipOffstage: false), findsNothing);

      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();
      expect(find.text('С возвращением!'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        registrationEmail,
      );
      await tester.enterText(find.byType(TextFormField).last, 'testpass123');
      await tester.tap(find.byTooltip('Показать пароль'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Скрыть пароль'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Войти'));
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingWelcome), findsNothing);
      await tester.tap(navigationTab('Профиль'));
      await tester.pumpAndSettle();
      expect(find.text(registrationEmail), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _PushRegistration implements PushRegistrationService {
  var calls = 0;

  @override
  Future<void> registerAfterLogin() async {
    calls++;
  }
}

// This test only implements repository calls made by the tab flow.
abstract class _UnusedCalls {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends _UnusedCalls implements AuthRepository {
  String? email;

  @override
  Future<String?> accessToken() async => email == null ? null : 'test-token';

  @override
  Future<void> login(String email, String password) async {
    this.email = email;
  }

  @override
  Future<void> logout() async {
    email = null;
  }
}

class _Vacancies extends _UnusedCalls implements VacanciesRepository {
  @override
  Future<Result<List<VacancyEntity>>> getVacancies({
    VacancyFilters filters = const VacancyFilters(),
    int offset = 0,
    int limit = 20,
  }) async => const Success([
    VacancyEntity(
      id: 1,
      jobTitle: 'C/C++ Developer',
      salary: null,
      description: '',
      place: 'Новосибирск',
      grade: 1,
      format: 'на месте',
      platform: 'habr',
      platformId: 1,
      siteHref: 'https://example.com',
      skills: [],
      company: CompanyEntity(
        id: 1,
        name: 'Eltex',
        rating: null,
        accreditation: true,
      ),
    ),
  ]);

  @override
  Future<Result<List<String>>> getPlatforms() async => const Success(['habr']);

  @override
  Future<Result<List<VacancyEntity>>> getVacanciesBySkills(
    List<int> skillIds,
  ) => getVacancies();
}

class _Orders extends _UnusedCalls implements OrdersRepository {
  @override
  Future<Result<List<OrderEntity>>> getOrders({
    OrderFilters filters = const OrderFilters(),
    int offset = 0,
    int limit = 20,
  }) async => Success([
    OrderEntity(
      id: 1,
      name: filters.name == 'Flutter'
          ? 'Обновление приложения на Flutter'
          : 'Разработка B2B-сайта на WordPress для рынка России',
      description: 'Разработка сайта и SEO',
      price: 1000,
      publicationTimestamp: DateTime(2026, 10, 8),
      platform: 'kwork',
      platformId: 1,
      siteHref: 'https://example.com',
      customer: const CustomerEntity(
        id: 1,
        name: 'Заказчик',
        href: null,
        platform: 'kwork',
      ),
    ),
  ]);

  @override
  Future<Result<List<String>>> getPlatforms() async => const Success(['kwork']);
}

class _Analytics extends _UnusedCalls implements AnalyticsRepository {
  @override
  Future<Result<List<EventTarget>>> getRecentlyViewed({int limit = 10}) async =>
      const Success([]);

  @override
  Future<Result<List<SkillDemandEntity>>> getTopSkills(int count) async =>
      const Success([]);
}

class _Profile extends _UnusedCalls implements ProfileRepository {
  static const _catalog = [
    SkillEntity(id: 1, name: 'Flutter'),
    SkillEntity(id: 2, name: 'Dart'),
  ];
  ProfileUpdate? update;
  List<SkillEntity> skills = [];
  bool _failSkillsOnce = true;

  @override
  Future<Result<ProfileEntity>> getProfileByUser(int userId) async => Success(
    ProfileEntity(
      id: 1,
      userId: userId,
      username: update?.username ?? 'dev-profile',
      name: update?.name,
      desiredSalary: update?.desiredSalary,
      desiredFormat: update?.desiredFormat,
      desiredSchedule: update?.desiredSchedule,
      desiredGrade: update?.desiredGrade,
      skills: skills,
    ),
  );

  @override
  Future<Result<ProfileEntity>> updateProfile(
    int profileId,
    ProfileUpdate value,
  ) {
    update = value;
    return getProfileByUser(1);
  }

  @override
  Future<Result<List<SkillEntity>>> getSkills() async =>
      const Success(_catalog);

  @override
  Future<Result<ProfileEntity>> setSkills(
    int profileId,
    List<int> skillIds,
  ) async {
    if (_failSkillsOnce) {
      _failSkillsOnce = false;
      return const Failed(NetworkFailure('Не удалось сохранить навыки.'));
    }
    skills = _catalog.where((skill) => skillIds.contains(skill.id)).toList();
    return getProfileByUser(1);
  }

  @override
  Future<Result<UserEntity>> getUser(int userId) async => Success(
    UserEntity(
      id: userId,
      email: 'profile@example.com',
      phone: null,
      role: 'user',
      createdAt: DateTime(2026),
      lastLoginAt: null,
    ),
  );
}

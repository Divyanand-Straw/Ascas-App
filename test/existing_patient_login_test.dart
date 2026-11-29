import 'package:app/core/network/api_client.dart';
import 'package:app/features/auth/data/models/auth_models.dart';
import 'package:app/features/auth/data/repositories/auth_repository.dart';
import 'package:app/features/auth/presentation/existing_patient/otp_verification_screen.dart';
import 'package:app/features/auth/presentation/login_screen.dart';
import 'package:app/features/auth/presentation/new_patient/patient_details_screen.dart';
import 'package:app/features/auth/presentation/new_patient/new_patient_otp_screen.dart';
import 'package:app/features/auth/presentation/new_patient/create_login_credentials_screen.dart';
import 'package:app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _MockAuthRepo extends AuthRepository {
  _MockAuthRepo({required this.onVerifyOtp})
    : super(apiClient: ApiClient(baseUrl: 'https://unit.test/api/v1'));

  final Future<AuthSession> Function({
    required String challengeId,
    required String phone,
    required OtpPurpose purpose,
    required String otp,
    String? deviceInfo,
  })
  onVerifyOtp;

  @override
  Future<AuthSession> verifyOtp({
    required String challengeId,
    required String phone,
    required OtpPurpose purpose,
    required String otp,
    String? deviceInfo,
  }) {
    return onVerifyOtp(
      challengeId: challengeId,
      phone: phone,
      purpose: purpose,
      otp: otp,
      deviceInfo: deviceInfo,
    );
  }

  void dispose() {
    sessionNotifier.dispose();
    isAuthenticatedNotifier.dispose();
    isSuspendedNotifier.dispose();
  }
}

void main() {
  testWidgets('login requires a registered mobile number', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_testApp(const LoginScreen()));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Log in to continue your journey.'), findsOneWidget);
    expect(find.byKey(const ValueKey('login-mobile-field')), findsOneWidget);
    expect(find.textContaining('123456'), findsNothing);

    await tester.ensureVisible(find.byType(ElevatedButton).first);
    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pump();

    expect(find.text('Mobile number is required'), findsOneWidget);
  });

  testWidgets(
    'returning patient with completed profile navigates to DashboardScreen',
    (WidgetTester tester) async {
      final mockRepo = _MockAuthRepo(
        onVerifyOtp:
            ({
              required String challengeId,
              required String phone,
              required OtpPurpose purpose,
              required String otp,
              String? deviceInfo,
            }) async {
              return AuthSession(
                user: AuthUser(
                  id: 'user-123',
                  phone: '+919876543210',
                  role: 'PATIENT',
                  status: 'ACTIVE',
                ),
                profile: PatientProfileData(
                  id: 'profile-123',
                  userId: 'user-123',
                  firstName: 'Priya',
                  lastName: 'Sharma',
                  dob: '1990-05-15',
                  preferredLanguage: 'en',
                  linkingStatus: 'UNLINKED',
                ),
                tokens: AuthTokens(
                  accessToken: 'mock-access',
                  refreshToken: 'mock-refresh',
                  expiresIn: 900,
                ),
                isNewUser: false,
                hasCompletedProfile: true,
              );
            },
      );
      addTearDown(mockRepo.dispose);

      await tester.pumpWidget(
        _testApp(
          OtpVerificationScreen(
            mobileNumber: '+919876543210',
            challengeId: 'challenge-123',
            authRepository: mockRepo,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.pump();
      await tester.tap(find.text('Verify and proceed'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(DashboardScreen), findsOneWidget);
      final dashboard = tester.widget<DashboardScreen>(
        find.byType(DashboardScreen),
      );
      expect(dashboard.patientName, 'Priya Sharma');
      expect(find.byType(PatientDetailsScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'returning patient with missing or incomplete profile navigates to PatientDetailsScreen',
    (WidgetTester tester) async {
      final mockRepo = _MockAuthRepo(
        onVerifyOtp:
            ({
              required String challengeId,
              required String phone,
              required OtpPurpose purpose,
              required String otp,
              String? deviceInfo,
            }) async {
              return AuthSession(
                user: AuthUser(
                  id: 'user-456',
                  phone: '+919876543210',
                  role: 'PATIENT',
                  status: 'ACTIVE',
                ),
                profile: null,
                tokens: AuthTokens(
                  accessToken: 'mock-access',
                  refreshToken: 'mock-refresh',
                  expiresIn: 900,
                ),
                isNewUser: false,
                hasCompletedProfile: false,
              );
            },
      );
      addTearDown(mockRepo.dispose);

      await tester.pumpWidget(
        _testApp(
          OtpVerificationScreen(
            mobileNumber: '+919876543210',
            challengeId: 'challenge-456',
            authRepository: mockRepo,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.pump();
      await tester.tap(find.text('Verify and proceed'));
      await tester.pumpAndSettle();

      expect(find.byType(PatientDetailsScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'NewPatientOtpScreen navigates to DashboardScreen when returning patient has completed profile',
    (WidgetTester tester) async {
      final mockRepo = _MockAuthRepo(
        onVerifyOtp: ({
          required String challengeId,
          required String phone,
          required OtpPurpose purpose,
          required String otp,
          String? deviceInfo,
        }) async {
          return AuthSession(
            user: AuthUser(
              id: 'user-123',
              phone: '+919876543210',
              role: 'PATIENT',
              status: 'ACTIVE',
            ),
            profile: PatientProfileData(
              id: 'profile-123',
              userId: 'user-123',
              firstName: 'Priya',
              lastName: 'Sharma',
              dob: '1990-05-15',
              preferredLanguage: 'en',
              linkingStatus: 'UNLINKED',
            ),
            tokens: AuthTokens(
              accessToken: 'mock-access',
              refreshToken: 'mock-refresh',
              expiresIn: 900,
            ),
            isNewUser: false,
            hasCompletedProfile: true,
          );
        },
      );
      addTearDown(mockRepo.dispose);

      await tester.pumpWidget(
        _testApp(
          NewPatientOtpScreen(
            mobileNumber: '+919876543210',
            challengeId: 'challenge-123',
            purpose: OtpPurpose.existingPatient,
            authRepository: mockRepo,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.pump();
      await tester.tap(find.text('Verify OTP'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(DashboardScreen), findsOneWidget);
      final dashboard = tester.widget<DashboardScreen>(
        find.byType(DashboardScreen),
      );
      expect(dashboard.patientName, 'Priya Sharma');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'NewPatientOtpScreen navigates to CreateLoginCredentialsScreen when new patient verifies registration OTP',
    (WidgetTester tester) async {
      final mockRepo = _MockAuthRepo(
        onVerifyOtp: ({
          required String challengeId,
          required String phone,
          required OtpPurpose purpose,
          required String otp,
          String? deviceInfo,
        }) async {
          return AuthSession(
            user: AuthUser(
              id: 'user-789',
              phone: '+919876543210',
              role: 'PATIENT',
              status: 'ACTIVE',
            ),
            profile: null,
            tokens: AuthTokens(
              accessToken: 'mock-access',
              refreshToken: 'mock-refresh',
              expiresIn: 900,
            ),
            isNewUser: true,
            hasCompletedProfile: false,
          );
        },
      );
      addTearDown(mockRepo.dispose);

      await tester.pumpWidget(
        _testApp(
          NewPatientOtpScreen(
            mobileNumber: '+919876543210',
            challengeId: 'challenge-789',
            purpose: OtpPurpose.registration,
            authRepository: mockRepo,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.pump();
      await tester.tap(find.text('Verify OTP'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateLoginCredentialsScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

Widget _testApp(Widget home) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

import 'package:flutter/material.dart';

import '../repository/repositories.dart';
import 'forgot_password_view.dart';
import 'login_view.dart';
import 'onboarding_view.dart';
import 'sign_up_view.dart';
import 'splash_view.dart';

enum _AuthStage { splash, onboarding, signIn, signUp, forgotPassword }

class AuthFlowView extends StatefulWidget {
  const AuthFlowView({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<AuthFlowView> createState() => _AuthFlowViewState();
}

class _AuthFlowViewState extends State<AuthFlowView> {
  _AuthStage _stage = _AuthStage.splash;

  void _show(_AuthStage stage) => setState(() => _stage = stage);

  @override
  Widget build(BuildContext context) => switch (_stage) {
    _AuthStage.splash => SplashView(
      onGetStarted: () => _show(_AuthStage.onboarding),
    ),
    _AuthStage.onboarding => OnboardingView(
      onComplete: () => _show(_AuthStage.signIn),
      onSkip: () => _show(_AuthStage.signIn),
    ),
    _AuthStage.signIn => LoginView(
      authRepository: widget.authRepository,
      onBack: () => _show(_AuthStage.onboarding),
      onCreateAccount: () => _show(_AuthStage.signUp),
      onForgotPassword: () => _show(_AuthStage.forgotPassword),
    ),
    _AuthStage.signUp => SignUpView(
      authRepository: widget.authRepository,
      onSignIn: () => _show(_AuthStage.signIn),
    ),
    _AuthStage.forgotPassword => ForgotPasswordView(
      authRepository: widget.authRepository,
      onBack: () => _show(_AuthStage.signIn),
    ),
  };
}

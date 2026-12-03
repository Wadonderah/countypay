import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/remote/api_client.dart';
import '../../../data/remote/endpoints.dart' as api;
import '../../../domain/enums/kenyan_county.dart';
import '../../../domain/enums/user_role.dart';
import 'auth_signup_state.dart';

/// Cubit that drives the signup flow without touching [AuthCubit]'s state.
///
/// Use [signUp] to submit registration details. Listen to this cubit's stream
/// for [AuthSignupLoading], [AuthSignupSuccess], and [AuthSignupError] states.
/// On success, trigger login through [AuthCubit] separately.
class SignupCubit extends Cubit<AuthSignupState> {
  final ApiClient _apiClient;

  SignupCubit({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const AuthSignupInitial());

  /// Register a new user account.
  ///
  /// Sends a POST to [Endpoints.register] and emits [AuthSignupSuccess] on a
  /// 2xx response or [AuthSignupError] on any failure. The main [AuthCubit]
  /// state is never modified here.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required KenyanCounty county,
    required String employeeId,
    String? wardId,
  }) async {
    emit(const AuthSignupLoading());
    try {
      await _apiClient.post<dynamic>(
        api.Endpoints.register,
        data: {
          'name': name,
          'email': email,
          'password': password,
          'role': role.toJson(),
          'countyId': county.toJson(),
          'employeeId': employeeId,
          'wardId': wardId,
        },
      );
      emit(const AuthSignupSuccess());
    } catch (e) {
      final message = e is ApiException
          ? e.message
          : e.toString().replaceFirst(RegExp(r'^\w+Exception:\s*'), '');
      emit(AuthSignupError(message));
    }
  }

  /// Reset back to initial state (e.g. when the signup screen is closed).
  void reset() => emit(const AuthSignupInitial());
}

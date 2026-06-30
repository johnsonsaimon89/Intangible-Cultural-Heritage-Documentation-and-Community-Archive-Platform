import 'package:flutter_riverpod/flutter_riverpod.dart';

class RegistrationState {
  final int stage;
  final String email;
  final String password;
  final String fullName;
  final String username;
  final String countryCode;
  final String phone;
  final List<String> intentions;
  final String nationality;
  final String residence;
  final bool residentInSameCountry;
  final String ageRange;
  final bool isLoading;

  const RegistrationState({
    this.stage = 0,
    this.email = '',
    this.password = '',
    this.fullName = '',
    this.username = '',
    this.countryCode = '255',
    this.phone = '',
    this.intentions = const [],
    this.nationality = '',
    this.residence = '',
    this.residentInSameCountry = false,
    this.ageRange = '',
    this.isLoading = false,
  });

  RegistrationState copyWith({
    int? stage,
    String? email,
    String? password,
    String? fullName,
    String? username,
    String? countryCode,
    String? phone,
    List<String>? intentions,
    String? nationality,
    String? residence,
    bool? residentInSameCountry,
    String? ageRange,
    bool? isLoading,
  }) {
    return RegistrationState(
      stage: stage ?? this.stage,
      email: email ?? this.email,
      password: password ?? this.password,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      countryCode: countryCode ?? this.countryCode,
      phone: phone ?? this.phone,
      intentions: intentions ?? this.intentions,
      nationality: nationality ?? this.nationality,
      residence: residence ?? this.residence,
      residentInSameCountry: residentInSameCountry ?? this.residentInSameCountry,
      ageRange: ageRange ?? this.ageRange,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class RegistrationNotifier extends AutoDisposeNotifier<RegistrationState> {
  @override
  RegistrationState build() => const RegistrationState();

  void nextStage() {
    state = state.copyWith(stage: state.stage + 1);
  }

  void previousStage() {
    if (state.stage > 0) {
      state = state.copyWith(stage: state.stage - 1);
    }
  }

  void updateBasics({required String name, required String username, required String countryCode, required String phone, required String email, required String password}) {
    state = state.copyWith(fullName: name, username: username, countryCode: countryCode, phone: phone, email: email, password: password);
    nextStage();
  }

  void toggleIntention(String intention) {
    final current = List<String>.from(state.intentions);
    if (current.contains(intention)) {
      current.remove(intention);
    } else {
      current.add(intention);
    }
    state = state.copyWith(intentions: current);
  }

  void updateNationality(String nationality) {
    state = state.copyWith(nationality: nationality);
  }

  void updateResidence(String residence) {
    state = state.copyWith(residence: residence);
  }

  void updateResidentInSameCountry(bool residentInSameCountry) {
    state = state.copyWith(residentInSameCountry: residentInSameCountry);
  }

  void updateAgeRange(String ageRange) {
    state = state.copyWith(ageRange: ageRange);
  }

  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }
}

final registrationProvider = AutoDisposeNotifierProvider<RegistrationNotifier, RegistrationState>(
  RegistrationNotifier.new,
);

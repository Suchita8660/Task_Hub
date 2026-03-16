import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {

  final supabase = Supabase.instance.client;

  Future signUp(String email, String password) async {
    try {

      final res = await supabase.auth.signUp(
        email: email,
        password: password,
      );

      return res;

    } catch (e) {
      print("Signup Error: $e");
    }
  }

  Future signIn(String email, String password) async {
    await supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future signOut() async {
    await supabase.auth.signOut();
  }
}
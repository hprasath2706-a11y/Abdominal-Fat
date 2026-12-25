import 'package:supabase_flutter/supabase_flutter.dart';
import 'local_db.dart';
import 'screening_model.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  static User? get currentUser => client.auth.currentUser;

  static Future<String> getCurrentRole() async {
    final user = currentUser;
    if (user == null) return 'none';
    try {
      final res = await client
          .from('profiles')
          .select('role')
          .eq('id', user.id)
          .single();
      return (res['role'] as String?) ?? 'user';
    } catch (_) {
      return user.isAnonymous ? 'guest' : 'user';
    }
  }

  static Future<void> signInAsGuest() async {
    if (currentUser != null) return;
    await client.auth.signInAnonymously();
  }

  static Future<void> sendEmailOtp(String email) async {
    await client.auth.signInWithOtp(email: email.trim());
  }

  static Future<void> verifyEmailOtp(String email, String token) async {
    final guestId = currentUser?.isAnonymous == true ? currentUser!.id : null;
    await client.auth.verifyOTP(
      email: email.trim(),
      token: token.trim(),
      type: OtpType.email,
    );
    if (guestId != null) {
      await client.rpc('claim_guest_screening', params: {'guest_user_id': guestId});
    }
  }

  static Future<void> signInWithPassword(String email, String password) async {
    final guestId = currentUser?.isAnonymous == true ? currentUser!.id : null;
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (guestId != null) {
      await client.rpc('claim_guest_screening', params: {'guest_user_id': guestId});
    }
  }

  static Future<void> signUpWithPassword(
    String email,
    String password, {
    String? firstName,
    String? lastName,
  }) async {
    final guestId = currentUser?.isAnonymous == true ? currentUser!.id : null;
    await client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        if (firstName != null && firstName.trim().isNotEmpty)
          'first_name': firstName.trim(),
        if (lastName != null && lastName.trim().isNotEmpty)
          'last_name': lastName.trim(),
      },
    );
    if (guestId != null && currentUser != null && currentUser!.id != guestId) {
      await client.rpc('claim_guest_screening', params: {'guest_user_id': guestId});
    }
  }

  static Future<void> sendPasswordResetOtp(String email) async {
    await client.auth.resetPasswordForEmail(email.trim());
  }

  static Future<void> verifyRecoveryOtp(String email, String token) async {
    await client.auth.verifyOTP(
      email: email.trim(),
      token: token.trim(),
      type: OtpType.recovery,
    );
  }

  static Future<void> updatePassword(String newPassword) async {
    await client.auth.updateUser(UserAttributes(password: newPassword));
  }

  /// Saves optional profile fields into user_metadata without blocking on blanks.
  static Future<void> saveProfileDetails({
    String? firstName,
    String? lastName,
    int? age,
    String? gender,
    String? category,
    double? heightCm,
    double? weightKg,
  }) async {
    final user = currentUser;
    if (user == null || user.isAnonymous) return;
    final existing = Map<String, dynamic>.from(user.userMetadata ?? {});
    if (firstName != null) existing['first_name'] = firstName.trim();
    if (lastName != null) existing['last_name'] = lastName.trim();
    if (age != null) existing['age'] = age;
    if (gender != null) existing['gender'] = gender;
    if (category != null) existing['category'] = category;
    if (heightCm != null) existing['height_cm'] = heightCm;
    if (weightKg != null) existing['weight_kg'] = weightKg;
    await client.auth.updateUser(UserAttributes(data: existing));
  }

  static Future<void> signInWithGoogle() async {
    await client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'edu.mcaphs.whtr://login-callback',
    );
  }

  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  /// Enforce Guest 1-check limit before storing locally or remotely.
  static Future<bool> saveScreening(ScreeningRecord record) async {
    final isGuest = currentUser == null || currentUser!.isAnonymous;
    if (isGuest) {
      final localCount = (await LocalScreeningDb.getAllLocal()).length;
      if (localCount >= 1) {
        throw Exception('GUEST_LIMIT_REACHED: Guests are limited to 1 check.');
      }
    }

    try {
      if (currentUser == null) {
        await signInAsGuest();
      }
      await client.from('screenings').insert(record.toSupabaseJson());
      await LocalScreeningDb.saveOffline(record);
      await LocalScreeningDb.markSynced(record.clientUuid);
      return true;
    } on PostgrestException catch (e) {
      if (e.message.contains('GUEST_LIMIT_REACHED')) {
        rethrow;
      }
      await LocalScreeningDb.saveOffline(record);
      return false; // Queued offline
    } catch (_) {
      await LocalScreeningDb.saveOffline(record);
      return false; // Offline
    }
  }

  static bool _syncInFlight = false;

  static Future<int> syncPendingScreenings() async {
    if (currentUser == null || _syncInFlight) return 0;
    _syncInFlight = true;
    int syncedCount = 0;
    try {
      final pending = await LocalScreeningDb.getUnsynced();
      for (final rec in pending) {
        try {
          await client.from('screenings').insert(rec.toSupabaseJson());
          await LocalScreeningDb.markSynced(rec.clientUuid);
          syncedCount++;
        } on PostgrestException catch (e) {
          // 23505 = unique_violation on client_uuid (already uploaded earlier)
          if (e.code == '23505') {
            await LocalScreeningDb.markSynced(rec.clientUuid);
            syncedCount++;
            continue;
          }
          break;
        } catch (_) {
          // Stop on network/auth error and retry later
          break;
        }
      }
    } finally {
      _syncInFlight = false;
    }
    return syncedCount;
  }

  static Future<List<ScreeningRecord>> fetchRemoteHistory() async {
    final user = currentUser;
    if (user == null) return [];
    final rows = await client
        .from('screenings')
        .select()
        .eq('owner_id', user.id)
        .order('created_at', ascending: false);
    return (rows as List)
        .map((e) => ScreeningRecord.fromMap(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> submitFeedback({
    required int rating,
    String? comment,
  }) async {
    if (currentUser == null) {
      await signInAsGuest();
    }
    await client.from('feedback').insert({
      'rating': rating,
      'comment': comment?.trim().isEmpty == true ? null : comment?.trim(),
    });
  }

  static Future<void> deleteAccount() async {
    final res = await client.functions.invoke('delete-account');
    if (res.status != 200) {
      throw Exception('Account deletion failed: ${res.data}');
    }
    await LocalScreeningDb.clearAllLocal();
    await signOut();
  }
}

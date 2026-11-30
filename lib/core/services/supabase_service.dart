import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/supabase_constants.dart';
import '../localization/locale_keys.dart';
import '../../features/profile/models/user_profile_model.dart';
import 'local_storage_service.dart';

class ProfileValidationException implements Exception {
  final String localeKey;
  final String? field; // 'custom_id', 'phone_number', 'email'
  final String? rawMessage;

  const ProfileValidationException(
    this.localeKey, {
    this.field,
    this.rawMessage,
  });

  @override
  String toString() => rawMessage ?? localeKey;
}

class SupabaseService {
  static bool _isInitialized = false;

  static bool get isReady => _isInitialized && SupabaseConstants.isConfigured;

  static SupabaseClient? get client {
    if (!isReady) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  // Auth getters
  static User? get currentUser => client?.auth.currentUser;
  static bool get isAuthenticated => currentUser != null;
  static String? get currentUserId => currentUser?.id;
  static String? get currentUserEmail => currentUser?.email;
  static String? get currentUserPhone => currentUser?.phone;

  static String? get currentUserDisplayName {
    final fullName = currentUser?.userMetadata?['full_name'] as String?;
    if (fullName != null && fullName.trim().isNotEmpty) {
      return fullName.trim();
    }
    final username = currentUser?.userMetadata?['username'] as String? ??
        currentUser?.userMetadata?['telegram_username'] as String?;
    if (username != null && username.trim().isNotEmpty) {
      return '@${username.trim().replaceFirst('@', '')}';
    }
    if (currentUserEmail != null && currentUserEmail!.isNotEmpty) {
      return currentUserEmail;
    }
    if (currentUserPhone != null && currentUserPhone!.isNotEmpty) {
      return currentUserPhone;
    }
    return currentUser?.id;
  }

  static int? get currentUserTelegramId {
    final raw = currentUser?.userMetadata?['telegram_id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  static String? _preferRealEmail(List<String?> candidates) {
    for (final raw in candidates) {
      final trimmed = raw?.trim();
      if (trimmed != null &&
          trimmed.isNotEmpty &&
          !UserProfileModel.isSyntheticTelegramEmail(trimmed)) {
        return trimmed;
      }
    }
    for (final raw in candidates) {
      final trimmed = raw?.trim();
      if (trimmed != null && trimmed.isNotEmpty) {
        return trimmed;
      }
    }
    return null;
  }

  static Future<bool> _checkUniqueProfileField({
    required String rpcName,
    required String rpcParam,
    required String column,
    required String value,
    required String currentUserId,
  }) async {
    final supabase = client;
    if (supabase == null) return false;

    try {
      final rpcRes = await supabase.rpc(rpcName, params: {rpcParam: value});
      if (rpcRes == true) return true;
    } catch (_) {
      // RPC might not be deployed yet; fallback to direct query
    }

    try {
      final existing = await supabase
          .from('profiles')
          .select('id')
          .eq(column, value)
          .neq('id', currentUserId)
          .maybeSingle();
      if (existing != null) return true;
    } catch (_) {
      // Column might not exist or RLS hides other rows
    }

    return false;
  }

  static Future<bool> isCustomIdTaken(
    String customId, {
    required String currentUserId,
  }) async {
    final clean = UserProfileModel.normalizeCustomId(customId);
    if (clean == null) return false;
    return _checkUniqueProfileField(
      rpcName: 'is_custom_id_taken',
      rpcParam: 'p_custom_id',
      column: 'custom_id',
      value: clean,
      currentUserId: currentUserId,
    );
  }

  static Future<bool> isPhoneNumberTaken(
    String normalizedPhone, {
    required String currentUserId,
  }) async {
    if (normalizedPhone.trim().isEmpty) return false;
    return _checkUniqueProfileField(
      rpcName: 'is_phone_number_taken',
      rpcParam: 'p_phone',
      column: 'phone_number',
      value: normalizedPhone.trim(),
      currentUserId: currentUserId,
    );
  }

  static Future<UserProfileModel?> fetchUserProfile({
    LocalStorageService? localStorage,
  }) async {
    final user = currentUser;
    final supabase = client;
    if (user == null) return null;

    final meta = user.userMetadata ?? {};
    final cachedJson = localStorage?.getUserProfile(userId: user.id);
    final cachedProfile =
        cachedJson != null ? UserProfileModel.fromJson(cachedJson) : null;

    final defaultCustomId =
        UserProfileModel.normalizeCustomId(meta['custom_id'] as String?) ??
            cachedProfile?.customId ??
            UserProfileModel.generateDefaultCustomId(user.id);

    final resolvedFallbackEmail = _preferRealEmail([
      meta['linked_email'] as String?,
      user.email,
      cachedProfile?.email,
    ]);

    // Fallback constructed from live Auth user metadata + cached values
    final fallbackProfile = UserProfileModel(
      id: user.id,
      customId: defaultCustomId,
      fullName: (meta['full_name'] as String?) ??
          (meta['name'] as String?) ??
          cachedProfile?.fullName,
      email: resolvedFallbackEmail,
      phoneNumber: UserProfileModel.normalizePhoneE164(
        (meta['phone_number'] as String?) ??
            user.phone ??
            cachedProfile?.phoneNumber,
      ),
      telegramId: currentUserTelegramId ?? cachedProfile?.telegramId,
      telegramUsername: (meta['telegram_username'] as String?) ??
          (meta['username'] as String?) ??
          cachedProfile?.telegramUsername,
      avatarUrl: (meta['avatar_url'] as String?) ??
          (meta['picture'] as String?) ??
          cachedProfile?.avatarUrl,
      updatedAt: cachedProfile?.updatedAt,
    );

    if (supabase == null) return fallbackProfile;

    try {
      final row = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (row != null) {
        final merged = UserProfileModel(
          id: user.id,
          customId:
              UserProfileModel.normalizeCustomId(row['custom_id'] as String?) ??
                  fallbackProfile.customId,
          fullName: (row['full_name'] as String?) ?? fallbackProfile.fullName,
          email: _preferRealEmail([
            row['email'] as String?,
            fallbackProfile.email,
          ]),
          phoneNumber: UserProfileModel.normalizePhoneE164(
                row['phone_number'] as String?,
              ) ??
              fallbackProfile.phoneNumber,
          telegramId: UserProfileModel.fromJson(row).telegramId ??
              fallbackProfile.telegramId,
          telegramUsername: (row['telegram_username'] as String?) ??
              fallbackProfile.telegramUsername,
          avatarUrl: (row['avatar_url'] as String?) ?? fallbackProfile.avatarUrl,
          updatedAt: row['updated_at'] is String
              ? DateTime.tryParse(row['updated_at'] as String)
              : null,
        );
        await localStorage?.saveUserProfile(merged.toJson(), userId: user.id);
        return merged;
      }

      // Row missing in public.profiles -> auto-create on first load
      final seedPayload = fallbackProfile.toJson();
      try {
        await supabase.from('profiles').upsert(seedPayload);
      } catch (_) {
        try {
          final legacySeed = Map<String, dynamic>.from(seedPayload)
            ..remove('custom_id');
          await supabase.from('profiles').upsert(legacySeed);
        } catch (seedErr) {
          debugPrint('profiles auto-create warning: $seedErr');
        }
      }
    } catch (e) {
      debugPrint('fetchUserProfile note: $e');
    }

    await localStorage?.saveUserProfile(fallbackProfile.toJson(), userId: user.id);
    return fallbackProfile;
  }

  static Future<({UserProfileModel profile, bool emailChangeRequested})>
      updateUserProfileDetailed({
    required String fullName,
    String? customId,
    String? phoneNumber,
    String? email,
    LocalStorageService? localStorage,
  }) async {
    final supabase = client;
    final user = currentUser;
    if (supabase == null || user == null) {
      throw Exception('User must be signed in to update profile');
    }

    final cleanName = fullName.trim();
    final cleanCustomId = UserProfileModel.normalizeCustomId(customId);
    final normalizedPhone = UserProfileModel.normalizePhoneE164(phoneNumber);
    final cleanEmail =
        (email != null && email.trim().isNotEmpty) ? email.trim().toLowerCase() : null;

    if (cleanCustomId != null) {
      final idTaken = await isCustomIdTaken(
        cleanCustomId,
        currentUserId: user.id,
      );
      if (idTaken) {
        throw const ProfileValidationException(
          LocaleKeys.profileIdAlreadyTaken,
          field: 'custom_id',
        );
      }
    }

    if (normalizedPhone != null) {
      final phoneTaken = await isPhoneNumberTaken(
        normalizedPhone,
        currentUserId: user.id,
      );
      if (phoneTaken) {
        throw const ProfileValidationException(
          LocaleKeys.profilePhoneAlreadyTaken,
          field: 'phone_number',
        );
      }
    }

    final currentRealEmail = UserProfileModel.isSyntheticTelegramEmail(user.email)
        ? null
        : user.email?.trim().toLowerCase();
    final emailChanged =
        cleanEmail != null && cleanEmail.isNotEmpty && cleanEmail != currentRealEmail;

    final meta = Map<String, dynamic>.from(user.userMetadata ?? {});
    meta['full_name'] = cleanName.isNotEmpty ? cleanName : null;
    meta['phone_number'] = normalizedPhone;
    if (cleanCustomId != null) {
      meta['custom_id'] = cleanCustomId;
    }
    if (cleanEmail != null && cleanEmail.isNotEmpty) {
      meta['linked_email'] = cleanEmail;
    }

    // 1. Update Auth user metadata (and email if changed)
    try {
      if (emailChanged) {
        await supabase.auth.updateUser(
          UserAttributes(email: cleanEmail, data: meta),
        );
      } else {
        await supabase.auth.updateUser(UserAttributes(data: meta));
      }
    } on AuthException catch (e) {
      final lower = e.message.toLowerCase();
      if (lower.contains('already') ||
          lower.contains('exists') ||
          lower.contains('registered') ||
          lower.contains('taken')) {
        throw const ProfileValidationException(
          LocaleKeys.profileEmailAlreadyTaken,
          field: 'email',
        );
      }
      throw Exception(e.message);
    }

    final effectiveCustomId = cleanCustomId ??
        UserProfileModel.normalizeCustomId(meta['custom_id'] as String?) ??
        UserProfileModel.generateDefaultCustomId(user.id);
    final effectiveEmail =
        (cleanEmail != null && cleanEmail.isNotEmpty) ? cleanEmail : user.email;

    // 2. Upsert into public.profiles
    final profilePayload = <String, dynamic>{
      'id': user.id,
      'custom_id': effectiveCustomId,
      'full_name': cleanName.isNotEmpty ? cleanName : null,
      'email': effectiveEmail,
      'phone_number': normalizedPhone,
      'telegram_id': currentUserTelegramId,
      'telegram_username': (meta['telegram_username'] as String?) ??
          (meta['username'] as String?),
      'avatar_url': (meta['avatar_url'] as String?) ?? (meta['picture'] as String?),
      'updated_at': DateTime.now().toIso8601String(),
    };

    try {
      await supabase.from('profiles').upsert(profilePayload);
    } catch (e) {
      debugPrint('profiles upsert warning: $e');
      final msg = e.toString().toLowerCase();
      if (msg.contains('23505') ||
          msg.contains('unique') ||
          msg.contains('duplicate')) {
        if (msg.contains('custom_id')) {
          throw const ProfileValidationException(
            LocaleKeys.profileIdAlreadyTaken,
            field: 'custom_id',
          );
        }
        if (msg.contains('phone')) {
          throw const ProfileValidationException(
            LocaleKeys.profilePhoneAlreadyTaken,
            field: 'phone_number',
          );
        }
        rethrow;
      }

      if (msg.contains('custom_id') &&
          (msg.contains('column') ||
              msg.contains('schema cache') ||
              msg.contains('pgrst204'))) {
        try {
          final fallbackPayload = Map<String, dynamic>.from(profilePayload)
            ..remove('custom_id');
          await supabase.from('profiles').upsert(fallbackPayload);
        } catch (fallbackErr) {
          final fbMsg = fallbackErr.toString().toLowerCase();
          if (fbMsg.contains('23505') ||
              fbMsg.contains('unique') ||
              fbMsg.contains('duplicate')) {
            throw const ProfileValidationException(
              LocaleKeys.profilePhoneAlreadyTaken,
              field: 'phone_number',
            );
          }
          debugPrint('profiles fallback upsert warning: $fallbackErr');
        }
      }
    }

    final updated = UserProfileModel.fromJson(profilePayload);
    await localStorage?.saveUserProfile(updated.toJson(), userId: user.id);
    return (profile: updated, emailChangeRequested: emailChanged);
  }

  static Future<UserProfileModel> updateUserProfile({
    required String fullName,
    String? customId,
    String? phoneNumber,
    String? email,
    LocalStorageService? localStorage,
  }) async {
    final result = await updateUserProfileDetailed(
      fullName: fullName,
      customId: customId,
      phoneNumber: phoneNumber,
      email: email,
      localStorage: localStorage,
    );
    return result.profile;
  }

  static Future<Map<String, dynamic>> linkTelegramAccountWithOtp({
    required String code,
  }) async {
    final supabase = client;
    final session = supabase?.auth.currentSession;
    final user = currentUser;
    if (supabase == null || session == null || user == null) {
      throw const AuthException('User must be signed in to link Telegram');
    }

    final response = await http
        .post(
          Uri.parse(SupabaseConstants.telegramOtpFunctionUrl),
          headers: {
            'Content-Type': 'application/json',
            'apikey': SupabaseConstants.supabaseAnonKey,
            'Authorization': 'Bearer ${session.accessToken}',
          },
          body: jsonEncode({
            'code': code.trim(),
            'link_user_id': user.id,
          }),
        )
        .timeout(const Duration(seconds: 15));

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    } catch (_) {}

    if (response.statusCode != 200 || data['linked'] != true) {
      throw AuthException(
        (data['error'] as String?) ?? 'Invalid or expired Telegram code',
      );
    }

    // Refresh session so updated user_metadata (telegram_id / username / phone) takes effect immediately
    try {
      await supabase.auth.refreshSession();
    } catch (_) {}

    return data;
  }

  static Stream<AuthState>? get authStateChanges => client?.auth.onAuthStateChange;

  static Future<void> initialize() async {
    if (!SupabaseConstants.isConfigured) {
      _isInitialized = false;
      return;
    }
    try {
      await Supabase.initialize(
        url: SupabaseConstants.supabaseUrl,
        anonKey: SupabaseConstants.supabaseAnonKey,
      );
      _isInitialized = true;
      debugPrint('Supabase initialized successfully.');
    } catch (e) {
      _isInitialized = false;
      debugPrint('Supabase initialization failed: $e');
    }
  }

  // Auth Methods
  static Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }
    return await supabase.auth.signUp(
      email: email,
      password: password,
    );
  }

  static Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }
    return await supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<bool> signInWithGoogle() async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }
    return await supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : 'io.supabase.myplanner://login-callback',
    );
  }

  static Future<void> sendEmailOtp(String email) async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }
    await supabase.auth.signInWithOtp(
      email: email,
    );
  }

  static Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }
    return await supabase.auth.verifyOTP(
      email: email,
      token: token,
      type: OtpType.email,
    );
  }

  static Future<void> sendPhoneOtp(String phone) async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }
    await supabase.auth.signInWithOtp(
      phone: phone,
    );
  }

  static Future<AuthResponse> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }
    return await supabase.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
  }

  static Future<AuthResponse> verifyTelegramOtp({required String code}) async {
    final supabase = client;
    if (supabase == null) {
      throw Exception('Supabase is not initialized');
    }

    final response = await http
        .post(
          Uri.parse(SupabaseConstants.telegramOtpFunctionUrl),
          headers: {
            'Content-Type': 'application/json',
            'apikey': SupabaseConstants.supabaseAnonKey,
            'Authorization': 'Bearer ${SupabaseConstants.supabaseAnonKey}',
          },
          body: jsonEncode({'code': code.trim()}),
        )
        .timeout(const Duration(seconds: 15));

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    } catch (_) {}

    final refreshToken = data['refresh_token'] as String? ??
        (data['session'] is Map ? data['session']['refresh_token'] as String? : null);

    if (response.statusCode != 200 || refreshToken == null || refreshToken.isEmpty) {
      throw AuthException(
        (data['error'] as String?) ?? 'Invalid or expired Telegram code',
      );
    }

    return await supabase.auth.setSession(refreshToken);
  }

  static Future<void> signOut() async {
    final supabase = client;
    if (supabase == null) return;
    await supabase.auth.signOut();
  }

  static Future<void> deleteUserAccount({
    LocalStorageService? localStorage,
  }) async {
    final supabase = client;
    final user = currentUser;
    final session = supabase?.auth.currentSession;
    if (supabase == null || user == null || session == null) {
      throw Exception('User must be signed in to delete account');
    }

    final response = await http
        .post(
          Uri.parse(SupabaseConstants.deleteAccountFunctionUrl),
          headers: {
            'Content-Type': 'application/json',
            'apikey': SupabaseConstants.supabaseAnonKey,
            'Authorization': 'Bearer ${session.accessToken}',
          },
          body: jsonEncode({'user_id': user.id}),
        )
        .timeout(const Duration(seconds: 20));

    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    } catch (_) {}

    if (response.statusCode != 200 || data['deleted'] != true) {
      throw Exception(
        (data['error'] as String?) ?? 'Failed to delete account',
      );
    }

    unsubscribeRealtime();
    final storage = localStorage ?? await LocalStorageService.create();
    await storage.clearAllUserAccountData(user.id);

    try {
      await supabase.auth.signOut();
    } catch (_) {
      try {
        await supabase.auth.signOut(scope: SignOutScope.local);
      } catch (_) {}
    }
  }

  // Update user profile/metadata (e.g. daily reminder settings)
  static Future<void> syncUserReminderPreferences({
    required bool enabled,
    required String time,
    String? message,
  }) async {
    final supabase = client;
    if (supabase == null || !isAuthenticated) return;
    try {
      await supabase.auth.updateUser(
        UserAttributes(
          data: {
            'daily_reminder_enabled': enabled,
            'daily_reminder_time': time,
            if (message != null && message.isNotEmpty) 'daily_reminder_message': message,
          },
        ),
      );
    } catch (e) {
      debugPrint('Supabase reminder preferences sync error: $e');
    }
  }

  // Realtime subscription
  static RealtimeChannel? _realtimeChannel;

  static void subscribeToNotes(VoidCallback onRemoteChange) {
    if (!isReady || client == null) return;
    try {
      _realtimeChannel?.unsubscribe();
      _realtimeChannel = client!
          .channel('public:${SupabaseConstants.tableNameNotes}')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: SupabaseConstants.tableNameNotes,
            callback: (payload) {
              debugPrint('Supabase realtime change event: ${payload.eventType}');
              onRemoteChange();
            },
          )
          .subscribe();
    } catch (e) {
      debugPrint('Supabase realtime subscription notice: $e');
    }
  }

  static void unsubscribeRealtime() {
    try {
      _realtimeChannel?.unsubscribe();
      _realtimeChannel = null;
    } catch (_) {}
  }

  // Fetch all notes from Supabase (Single Source of Truth filtered by user_id)
  static Future<List<Map<String, dynamic>>?> fetchNotes() async {
    final supabase = client;
    if (supabase == null) return null;

    try {
      var query = supabase.from(SupabaseConstants.tableNameNotes).select();

      if (isAuthenticated && currentUserId != null) {
        // Query strictly for authenticated user or legacy unassigned notes
        query = query.or('user_id.eq.$currentUserId,user_id.is.null');
      }

      final response = await query.order(SupabaseConstants.colCreatedAt, ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Supabase fetch error: $e');
      // If table doesn't have user_id column yet, retry plain query
      try {
        final fallbackResponse = await supabase
            .from(SupabaseConstants.tableNameNotes)
            .select()
            .order(SupabaseConstants.colCreatedAt, ascending: false);
        return List<Map<String, dynamic>>.from(fallbackResponse);
      } catch (err) {
        debugPrint('Supabase fallback fetch error: $err');
        return null;
      }
    }
  }

  // Safe Upsert Note: inserts if new, updates if exists (prevents primary key duplication)
  static Future<bool> upsertNote(Map<String, dynamic> noteData) async {
    final supabase = client;
    if (supabase == null) return false;

    final payload = Map<String, dynamic>.from(noteData);
    if (isAuthenticated && currentUserId != null) {
      payload[SupabaseConstants.colUserId] = currentUserId;
    }

    try {
      await supabase
          .from(SupabaseConstants.tableNameNotes)
          .upsert(payload, onConflict: SupabaseConstants.colId);
      return true;
    } catch (e) {
      debugPrint('Supabase upsert error: $e');
      // Tier 2: Strip soft-delete columns if DB migration is not yet applied (keep user_id for RLS)
      try {
        final noTrashPayload = Map<String, dynamic>.from(payload)
          ..remove(SupabaseConstants.colIsDeleted)
          ..remove(SupabaseConstants.colDeletedAt);
        await supabase
            .from(SupabaseConstants.tableNameNotes)
            .upsert(noTrashPayload, onConflict: SupabaseConstants.colId);
        return true;
      } catch (tier2Err) {
        debugPrint('Supabase tier-2 upsert error: $tier2Err');
        // Tier 3: Strip optional columns if legacy schema omits user_id / reminder_time
        try {
          final fallbackPayload = Map<String, dynamic>.from(payload)
            ..remove(SupabaseConstants.colUserId)
            ..remove(SupabaseConstants.colReminderTime)
            ..remove(SupabaseConstants.colIsDeleted)
            ..remove(SupabaseConstants.colDeletedAt);
          await supabase
              .from(SupabaseConstants.tableNameNotes)
              .upsert(fallbackPayload, onConflict: SupabaseConstants.colId);
          return true;
        } catch (err) {
          debugPrint('Supabase fallback upsert error: $err');
          return false;
        }
      }
    }
  }

  // Insert note into Supabase (calls upsert for zero data loss)
  static Future<bool> insertNote(Map<String, dynamic> noteData) async {
    return await upsertNote(noteData);
  }

  // Update note in Supabase
  static Future<bool> updateNote(String id, Map<String, dynamic> noteData) async {
    final supabase = client;
    if (supabase == null) return false;

    final payload = Map<String, dynamic>.from(noteData);
    if (isAuthenticated && currentUserId != null) {
      payload[SupabaseConstants.colUserId] = currentUserId;
    }

    try {
      await supabase
          .from(SupabaseConstants.tableNameNotes)
          .update(payload)
          .eq(SupabaseConstants.colId, id);
      return true;
    } catch (e) {
      debugPrint('Supabase update error: $e');
      // Tier 2: Strip soft-delete columns if DB migration is not yet applied (keep user_id for RLS)
      try {
        final noTrashPayload = Map<String, dynamic>.from(payload)
          ..remove(SupabaseConstants.colIsDeleted)
          ..remove(SupabaseConstants.colDeletedAt);
        await supabase
            .from(SupabaseConstants.tableNameNotes)
            .update(noTrashPayload)
            .eq(SupabaseConstants.colId, id);
        return true;
      } catch (tier2Err) {
        debugPrint('Supabase tier-2 update error: $tier2Err');
        // Tier 3: Strip optional columns if legacy schema omits user_id / reminder_time
        try {
          final fallbackPayload = Map<String, dynamic>.from(payload)
            ..remove(SupabaseConstants.colUserId)
            ..remove(SupabaseConstants.colReminderTime)
            ..remove(SupabaseConstants.colIsDeleted)
            ..remove(SupabaseConstants.colDeletedAt);
          await supabase
              .from(SupabaseConstants.tableNameNotes)
              .update(fallbackPayload)
              .eq(SupabaseConstants.colId, id);
          return true;
        } catch (err) {
          debugPrint('Supabase fallback update error: $err');
          return false;
        }
      }
    }
  }

  // Toggle note completion in Supabase
  static Future<bool> toggleCompleted(String id, bool isCompleted) async {
    final supabase = client;
    if (supabase == null) return false;

    try {
      await supabase
          .from(SupabaseConstants.tableNameNotes)
          .update({
            SupabaseConstants.colIsCompleted: isCompleted,
            SupabaseConstants.colUpdatedAt: DateTime.now().toIso8601String(),
          })
          .eq(SupabaseConstants.colId, id);
      return true;
    } catch (e) {
      debugPrint('Supabase toggle error: $e');
      return false;
    }
  }

  // Delete note from Supabase
  static Future<bool> deleteNote(String id) async {
    final supabase = client;
    if (supabase == null) return false;

    try {
      await supabase
          .from(SupabaseConstants.tableNameNotes)
          .delete()
          .eq(SupabaseConstants.colId, id);
      return true;
    } catch (e) {
      debugPrint('Supabase delete error: $e');
      return false;
    }
  }

  // Permanently delete multiple notes from Supabase (used by Clear Trash)
  static Future<bool> deleteNotes(List<String> ids) async {
    final supabase = client;
    if (supabase == null || ids.isEmpty) return false;

    try {
      await supabase
          .from(SupabaseConstants.tableNameNotes)
          .delete()
          .inFilter(SupabaseConstants.colId, ids);
      return true;
    } catch (e) {
      debugPrint('Supabase bulk delete error: $e');
      return false;
    }
  }
}

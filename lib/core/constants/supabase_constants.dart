class SupabaseConstants {
  static const String supabaseUrl = 'https://mrwwmackzhsscsozcoay.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_l9WwCJFgNKn-ePTyLDSONw_k7ilN8Hs';
  static const String telegramBotUrl = 'https://t.me/my_planner_uz_bot?start=login';
  static const String telegramBotHandle = '@my_planner_uz_bot';
  static const String telegramOtpFunctionUrl = '$supabaseUrl/functions/v1/telegram-otp';
  static const String deleteAccountFunctionUrl = '$supabaseUrl/functions/v1/delete-account';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseUrl.contains('your-project-id');

  // Database Table and Column names
  static const String tableNameNotes = 'notes';
  static const String colId = 'id';
  static const String colUserId = 'user_id';
  static const String colTitle = 'title';
  static const String colDescription = 'description';
  static const String colPeriodType = 'period_type';
  static const String colTargetDate = 'target_date';
  static const String colPriority = 'priority';
  static const String colIsCompleted = 'is_completed';
  static const String colReminderTime = 'reminder_time';
  static const String colIsDeleted = 'is_deleted';
  static const String colDeletedAt = 'deleted_at';
  static const String colCreatedAt = 'created_at';
  static const String colUpdatedAt = 'updated_at';
}
